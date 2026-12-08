extends RefCounted

## Integration test verifying responsive DPI, notched/Dynamic Island safe areas,
## TouchControlsOverlay clamping, and mobile Quality/Thermal contracts across OS targets.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host_node == null:
		return {"passed": 0, "failed": 1, "errors": ["Missing host_node for integration test."]}

	var ui_mgr := UIBreakpointManager.new()

	# Test 1: macOS Retina (2.0x DPI, desktop 2560x1440) scales typography cleanly and avoids touch overlay
	var mac_adapter: PlatformAdapterBase = PlatformFactory.create_for_os("macOS")
	var mac_snap: Dictionary = ui_mgr.evaluate_layout(
		Vector2(2560.0, 1440.0),
		Rect2i(0, 0, 2560, 1440),
		2.0,
		mac_adapter.display_form_factor,
		mac_adapter.supports_touch,
		false,
		"kb_mouse",
		false
	)
	if String(mac_snap.get("layout_name", "")) == "DESKTOP_STANDARD" and float(mac_snap.get("ui_scale", 0.0)) > 1.3 and not mac_adapter.supports_touch:
		passed += 1
	else:
		failed += 1
		errors.append("macOS Retina DPI layout scaling check failed: " + str(mac_snap))

	# Test 2: iOS / Android notched landscape right-edge notch safe-area keeps right touch buttons inside safe bounds
	var ios_adapter: PlatformAdapterBase = PlatformFactory.create_for_os("iOS")
	var vp := Vector2(2532.0, 1170.0)
	var notched_sa := Rect2i(0, 0, 2390, 1136) # Asymmetric right notch + bottom home indicator
	var ios_snap: Dictionary = ui_mgr.evaluate_layout(
		vp,
		notched_sa,
		2.0,
		"phone",
		ios_adapter.supports_touch,
		false,
		"touch",
		false
	)
	var touch_overlay := TouchControlsOverlay.new()
	host_node.add_child(touch_overlay)
	touch_overlay.configure(ios_adapter.input, notched_sa, vp, ios_snap, ui_mgr.tokens)
	var buttons_ok: bool = false
	if touch_overlay._buttons_root != null and touch_overlay._buttons_root.get_child_count() == TouchControlsOverlay.BUTTON_DEFINITIONS.size():
		buttons_ok = true
		for child: Node in touch_overlay._buttons_root.get_children():
			if child is Control:
				var ctrl := child as Control
				if ctrl.position.x + ctrl.size.x > float(notched_sa.end.x) + 0.5 or ctrl.position.y + ctrl.size.y > float(notched_sa.end.y) + 0.5:
					buttons_ok = false
					errors.append("Touch button '%s' clipped outside safe area: pos=%s size=%s sa_end=%s" % [ctrl.name, str(ctrl.position), str(ctrl.size), str(notched_sa.end)])
	if buttons_ok and touch_overlay._safe_right_px >= float(vp.x - notched_sa.end.x):
		passed += 1
	else:
		failed += 1
		if errors.is_empty():
			errors.append("iOS/Android right-notch TouchControlsOverlay safe area verification failed.")

	touch_overlay.queue_free()
	await host_node.get_tree().process_frame

	# Test 3: Android & iOS adapters enforce mobile QualityAdapter + ThermalAndPowerGovernor ceilings
	var android_adapter: PlatformAdapterBase = PlatformFactory.create_for_os("Android")
	var rec_android: QualityAdapter.Tier = android_adapter.quality.detect_recommended_tier("android", "Adreno 740")
	var therm: Dictionary = android_adapter.power_governor.evaluate_power_and_thermals(
		android_adapter.quality,
		true,
		null,
		25,
		ThermalAndPowerGovernor.ThermalState.SERIOUS,
		900.0
	)
	if int(rec_android) >= int(QualityAdapter.Tier.LOW) and int(therm.get("target_fps_cap", 0)) == 45 and android_adapter.quality.is_mobile_platform:
		passed += 1
	else:
		failed += 1
		errors.append("Android mobile quality/thermal contract failed: tier=%s therm=%s" % [str(rec_android), str(therm)])

	return {"passed": passed, "failed": failed, "errors": errors}
