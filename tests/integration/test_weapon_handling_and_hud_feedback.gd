extends RefCounted

## Integration tests for Subphase P32.2:
## Verifies WeaponHandlingFeedback recoil recovery, arm-injury/breathing sway scaling,
## hit-confirmation signatures, and TacticalHudController live player_injury_updated readout.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var whf := WeaponHandlingFeedback.new()
	whf.trigger_shot_recoil(1.8, 0, false)
	var stand_kick: float = whf.recoil_pitch_deg
	var whf_prone := WeaponHandlingFeedback.new()
	whf_prone.trigger_shot_recoil(1.8, 2, true)
	var prone_kick: float = whf_prone.recoil_pitch_deg
	if stand_kick > prone_kick and prone_kick > 0.0:
		passed += 1
	else:
		failed += 1
		errors.append("Recoil scaling failed (stand=%.2f prone=%.2f)" % [stand_kick, prone_kick])

	# Recovery decays recoil pitch toward zero
	for _i: int in range(10):
		whf.step(0.08, 72.0, false, 0.0, 0)
	if whf.recoil_pitch_deg < stand_kick * 0.25:
		passed += 1
	else:
		failed += 1
		errors.append("Recoil did not recover cleanly: %.3f" % whf.recoil_pitch_deg)

	# Arm injury amplifies sway; breath-hold dampens sway
	var s_injured: Dictionary = whf.step(0.05, 92.0, false, 0.85, 0)
	var s_held: Dictionary = whf.step(0.05, 92.0, true, 0.85, 0)
	if float(s_injured["sway_amplitude_deg"]) > float(s_held["sway_amplitude_deg"]) * 2.0:
		passed += 1
	else:
		failed += 1
		errors.append("Breath-hold/arm-injury sway scaling failed")

	# Distinct hit-confirmation signatures
	var hs: Dictionary = whf.trigger_hit_confirmation("HEADSHOT")
	var df: Dictionary = whf.trigger_hit_confirmation("ARMOR_DEFLECT")
	if float(hs["audio_pitch"]) > float(df["audio_pitch"]) and whf.hit_confirm_alpha >= 0.99:
		passed += 1
	else:
		failed += 1
		errors.append("Hit-confirmation signature differentiation failed")

	# TacticalHudController live player_injury_updated trauma/bleed/lives HUD wiring
	if host != null:
		var hud := TacticalHudController.new()
		host.add_child(hud)
		await host.get_tree().process_frame
		EventBus.player_injury_updated.emit("ARM", 0.60, 2.5, 2)
		var txt_on: String = hud.get_injury_status_text()
		EventBus.player_injury_updated.emit("ARM", 0.0, 0.0, 2)
		var txt_off: String = hud.get_injury_status_text()
		if "ARM 60%" in txt_on and "BLEED 2.5/s" in txt_on and "LIVES 2" in txt_on and txt_off.is_empty():
			passed += 1
		else:
			failed += 1
			errors.append("TacticalHudController injury HUD mismatch (on='%s' off='%s')" % [txt_on, txt_off])
		hud.queue_free()
		await host.get_tree().process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
