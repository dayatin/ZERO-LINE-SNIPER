extends RefCounted

## Integration tests for P32.7 — Immersion & gameplay polish (UX-32-06).
## Validates recon drone HUD status & EventBus wiring, breath-hold pulse ring
## respecting reduced_motion, cutscene hiding, and stealth status icon clarity.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s (%s)" % [label, detail])


func run_tests() -> Dictionary:
	var hud := TacticalHudController.new()
	hud.auto_listen_events = false
	hud._ready()

	# 1. Drone HUD status update, warning colors & hide on recall
	_check(not hud.is_drone_hud_visible(), "drone_hud_hidden_by_default", "expected hidden")
	hud.update_drone_hud_status(true, 82.4, 24.0, 3, "THERMAL")
	_check(hud.is_drone_hud_visible(), "drone_hud_visible_when_active", "expected visible")
	var txt: String = hud.get_drone_hud_text()
	_check(txt.contains("THERMAL") and txt.contains("82%") and txt.contains("24m") and txt.contains("TAGGED 3"), "drone_hud_text_complete", txt)

	hud.update_drone_hud_status(true, 12.0, 10.0, 4, "DAYLIGHT")
	_check(hud.get_drone_hud_text().contains("12%") and hud._drone_status_label.get_theme_color("font_color").r > 0.9, "drone_hud_low_battery_red", hud.get_drone_hud_text())

	# Simulate EventBus callbacks directly
	hud._on_recon_target_surveilled("guard_alpha", "recon_drone_thermal", Vector3(10, 0, -50))
	_check(hud.get_drone_hud_text().contains("TAGGED 5"), "drone_hud_increments_on_surveil", hud.get_drone_hud_text())

	hud._on_recon_drone_state_changed(false, 100.0, 0.0, "DAYLIGHT")
	_check(not hud.is_drone_hud_visible() and hud.get_drone_hud_text().is_empty(), "drone_hud_hides_on_recall", hud.get_drone_hud_text())

	# 2. Breath-hold pulse ring respects stamina, BPM phase & reduced_motion
	hud.update_breath_hold_pulse(true, 45.0, 120.0)
	var st0: Dictionary = hud.get_breath_hold_state()
	hud._process(0.125)
	var st1: Dictionary = hud.get_breath_hold_state()
	_check(bool(st0["holding"]) and float(st1["pulse_alpha"]) > float(st0["pulse_alpha"]) - 0.001 and hud._breath_pulse_ring.visible, "breath_pulse_active_and_animated", "%s -> %s" % [str(st0), str(st1)])
	_check(float(st1["ring_radius_px"]) != float(st0["ring_radius_px"]), "breath_pulse_radius_advances", "%s -> %s" % [str(st0), str(st1)])

	var prof := AccessibilityProfile.new()
	prof.reduced_motion = true
	hud.apply_accessibility_settings(prof)
	var rm0: Dictionary = hud.get_breath_hold_state()
	hud._process(0.25)
	var rm1: Dictionary = hud.get_breath_hold_state()
	_check(bool(rm1["reduced_motion"]) and is_equal_approx(float(rm0["ring_radius_px"]), float(rm1["ring_radius_px"])), "breath_pulse_respects_reduced_motion", "%s -> %s" % [str(rm0), str(rm1)])

	# Cutscene hides both drone HUD and breath-hold ring
	hud.update_drone_hud_status(true, 65.0, 30.0, 1, "DAYLIGHT")
	hud.set_cutscene_hidden(true)
	_check(not hud.is_drone_hud_visible() and not hud._breath_pulse_ring.visible, "cutscene_hides_drone_and_breath_ring", "expected hidden")
	hud.set_cutscene_hidden(false)
	_check(hud.is_drone_hud_visible() and hud._breath_pulse_ring.visible, "cutscene_exit_restores_drone_and_breath_ring", "expected restored")

	# 3. Stealth status icon clarity across awareness tiers
	hud._on_ai_awareness_summary(0.0, "Unaware", 0)
	_check(hud.get_stealth_status_text().contains("○ UNDETECTED"), "stealth_icon_undetected", hud.get_stealth_status_text())
	hud._on_ai_awareness_summary(0.5, "Curious", 0)
	_check(hud.get_stealth_status_text().contains("? SUSPICIOUS"), "stealth_icon_suspicious", hud.get_stealth_status_text())
	hud._on_ai_awareness_summary(0.8, "AlertedSearching", 1)
	_check(hud.get_stealth_status_text().contains("! ALERT SEARCHING"), "stealth_icon_alert", hud.get_stealth_status_text())
	hud._on_ai_awareness_summary(1.0, "Combat", 2)
	_check(hud.get_stealth_status_text().contains("▲ COMBAT"), "stealth_icon_combat", hud.get_stealth_status_text())

	hud.free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
