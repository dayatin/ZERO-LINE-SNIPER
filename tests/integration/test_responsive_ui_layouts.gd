extends RefCounted

## SceneTree integration tests for Stage 8.1: ResponsiveSafeContainer, TacticalActionChip,
## TouchControlsOverlay safe-area bounds, ultrawide pillar-boxing & live EventBus glyph swaps.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for responsive UI test"]}

	var bp := UIBreakpointManager.new()
	var adapter := InputAdapter.new()

	var safe_box := ResponsiveSafeContainer.new()
	host.add_child(safe_box)

	var full_edge_box := ResponsiveSafeContainer.new()
	full_edge_box.respect_ultrawide_bounds = false
	host.add_child(full_edge_box)

	var chip := TacticalActionChip.new()
	safe_box.add_child(chip)
	chip.configure_chip("interact", "Open Gate", bp.tokens, adapter, true, "touch")

	var touch_hud := TouchControlsOverlay.new()
	host.add_child(touch_hud)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	# 1. Mobile notch layout pushes SafeContainer margins & keeps TouchControlsOverlay inside safe bounds
	var mob_snap: Dictionary = bp.evaluate_layout(Vector2(844, 390), Rect2i(52, 0, 752, 360), 2.0, "phone", true, false, "touch", true)
	safe_box.apply_layout_snapshot(mob_snap, bp.tokens)
	touch_hud.configure(adapter, Rect2i(52, 0, 752, 360), Vector2(844, 390), mob_snap, bp.tokens)
	await tree.process_frame

	var btn_root: Control = touch_hud.get_child(0) as Control
	var first_btn: Button = btn_root.get_child(0) as Button
	var touch_bounds_ok: bool = (
		int(safe_box.current_margins.get("left", 0)) >= 52
		and int(safe_box.current_margins.get("bottom", 0)) >= 30
		and chip.custom_minimum_size.x >= 48.0
		and chip.custom_minimum_size.y >= 48.0
		and first_btn.size.x >= 84.0
		and first_btn.size.y >= 48.0
		and first_btn.position.x + first_btn.size.x <= 844.0 - 24.0
	)
	if touch_bounds_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Mobile notch safe margins or TouchControlsOverlay bounds failed")

	# 2. Ultrawide layout clamps HUD safe box while optional edge box stays full-width
	var uw_snap: Dictionary = bp.evaluate_layout(Vector2(3440, 1440), Rect2i(0, 0, 3440, 1440), 1.0, "desktop", false, false, "kb_mouse", true)
	safe_box.apply_layout_snapshot(uw_snap, bp.tokens)
	full_edge_box.apply_layout_snapshot(uw_snap, bp.tokens)
	await tree.process_frame

	if int(safe_box.current_margins.get("left", 0)) > 300 and int(full_edge_box.current_margins.get("left", 999)) <= 24:
		passed += 1
	else:
		failed += 1
		errors.append("Ultrawide pillar-box margin enforcement mismatch")

	# 3. Live EventBus input glyph switching & chip action dispatch
	EventBus.input_device_changed.emit("gamepad", "playstation")
	var ps_ok: bool = chip.text.begins_with("[SQUARE]")
	EventBus.input_device_changed.emit("kb_mouse", "kb_mouse")
	var kbm_ok: bool = chip.text.begins_with("[F]")
	chip._on_chip_down()
	var act_down_ok: bool = adapter.is_action_active(&"interact")
	chip._on_chip_up()
	var act_up_ok: bool = not adapter.is_action_active(&"interact")

	safe_box.queue_free()
	full_edge_box.queue_free()
	touch_hud.queue_free()
	await tree.process_frame
	await tree.process_frame

	if ps_ok and kbm_ok and act_down_ok and act_up_ok:
		passed += 1
	else:
		failed += 1
		errors.append("TacticalActionChip dynamic glyph swap or InputAdapter dispatch failed")

	return {"passed": passed, "failed": failed, "errors": errors}
