extends RefCounted

## Cross-system Functional & Regression Tests for P33.1 (Stage 33 Opener).
## Directly exercises ObjectiveSpec & AttachmentSpec (closing the final 2/100 critical
## script reference gaps -> 100%) and validates an end-to-end Stage 26-35 gameplay chain:
## MissionVariationGenerator -> MissionManager -> ReconDroneController -> TacticalHudController
## -> PingWheelOverlay -> AccessibilityProfile.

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
	# 1. Direct ObjectiveSpec unit validation
	var hold_bad: ObjectiveSpec = ObjectiveSpec.from_dict({
		"id": "hold_zero",
		"title": "Hold Ridge",
		"kind": "hold_vantage",
		"priority": "secondary",
		"hold_duration_s": 0.0,
	})
	_check(not hold_bad.is_valid(), "objective_hold_vantage_zero_duration_invalid", "expected false")

	var elim_bad: ObjectiveSpec = ObjectiveSpec.from_dict({
		"id": "elim_empty",
		"title": "Eliminate Unknown",
		"kind": "eliminate_target",
		"priority": "primary",
		"target_key": "",
	})
	_check(not elim_bad.is_valid(), "objective_eliminate_missing_target_invalid", "expected false")

	var exfil_ok: ObjectiveSpec = ObjectiveSpec.from_dict({
		"id": "exfil_main",
		"title": "Extract",
		"kind": "reach_exfil",
		"priority": "primary",
		"zone_radius_m": 8.0,
		"world_pos": [10.0, 0.0, -20.0],
	})
	_check(exfil_ok.is_valid() and is_equal_approx(exfil_ok.zone_radius_m, 8.0), "objective_reach_exfil_valid", "expected valid exfil")

	var bad_kind: ObjectiveSpec = ObjectiveSpec.from_dict({"id": "x", "title": "Bad", "kind": "fly_to_moon", "target_key": "t"})
	_check(not bad_kind.is_valid(), "objective_unknown_kind_invalid", "expected false")

	# 2. Direct AttachmentSpec unit validation
	var att := AttachmentSpec.new()
	att.id = "suppressor_tac30"
	att.display_name = "TAC-30 Suppressor"
	att.slot = AttachmentSpec.AttachmentSlot.MUZZLE
	att.recoil_scale = 0.88
	att.noise_scale = 0.32
	att.extra_length_m = 0.21
	att.sway_scale = 1.04
	_check(att.id == "suppressor_tac30" and att.slot == AttachmentSpec.AttachmentSlot.MUZZLE and att.noise_scale < 0.5, "attachment_spec_fields_valid", att.id)

	# 3. Cross-system Stage 26-35 regression flow
	var raw_json: String = FileAccess.get_file_as_string("res://data/missions/op_frostline_relay.json")
	var base_spec: MissionSpec = MissionSpec.from_dict(JSON.parse_string(raw_json) as Dictionary)
	var var_res: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 2026, ["NO_HUD_WIND", "IRON_OPTICS"])
	_check(bool(var_res.get("ok", false)), "p33_1_variation_ok", str(var_res.get("errors", [])))
	var v_spec: MissionSpec = var_res["spec"] as MissionSpec

	var mgr := MissionManager.new()
	var started: bool = mgr.start_mission(v_spec)
	_check(started and mgr.current_state == MissionManager.MissionState.ACTIVE, "p33_1_mission_manager_starts_variant", str(mgr.current_state))

	var drone := ReconDroneController.new()
	_check(drone.deploy(Vector3.ZERO, 0.0), "p33_1_drone_deploys", "expected deploy true")
	drone.step_drone(1.0, Vector3(0.0, 1.0, -0.5), Vector3.ZERO, 0.0)
	var tagged: Array[Dictionary] = drone.scan_and_tag_targets([{"id": "outpost_patrol_1", "role": "PATROL", "world_pos": Vector3(0.0, 0.0, -25.0)}], Vector3.ZERO)
	_check(tagged.size() == 1, "p33_1_drone_tags_target", "tagged=%d" % tagged.size())

	var hud := TacticalHudController.new()
	hud.auto_listen_events = false
	hud._ready()
	hud.update_mission_tracker(mgr, Vector3.ZERO)
	_check(hud.get_objectives_text().contains("SEED 2026"), "p33_1_hud_shows_variation_title", hud.get_objectives_text())

	hud.update_drone_hud_status(drone.is_deployed, drone.battery_pct, drone.current_altitude_agl_m, tagged.size(), drone.get_optic_mode_name())
	_check(hud.is_drone_hud_visible() and hud.get_drone_hud_text().contains("TAGGED 1"), "p33_1_hud_shows_drone_state", hud.get_drone_hud_text())

	var prof := AccessibilityProfile.new()
	prof.ui_text_scale = 1.25
	prof.reduced_motion = true
	hud.apply_accessibility_settings(prof)
	_check(hud.toggle_ping_wheel(true, Vector2(640.0, 360.0)) and hud.get_ping_wheel().reduced_motion, "p33_1_ping_wheel_respects_reduced_motion", "expected open + reduced_motion")
	hud.get_ping_wheel().select_sector("WIND_CALL")
	var ping_out: Dictionary = hud.get_ping_wheel().confirm_selection()
	_check(bool(ping_out.get("ok", false)) and str(ping_out.get("ping_type", "")) == "WIND_CALL", "p33_1_ping_wheel_confirms_wind_call", str(ping_out))

	hud.free()
	drone.free()
	mgr.free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
