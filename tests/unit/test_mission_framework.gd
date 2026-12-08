extends RefCounted

## Unit tests for Stage 6.1 Data-Driven Mission Framework:
## 1. MissionDatabase loading & strict schema_version / validation error checks.
## 2. Branching optional failure & stealth compromise without soft-locking EXFIL_READY / COMPLETED.
## 3. Primary objective failure terminating mission cleanly as FAILED (Grade F).


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Database load & schema validation
	var db := MissionDatabase.new()
	var load_res: Dictionary = db.load_all()
	var frost: MissionSpec = db.get_mission("op_frostline_relay")
	var bad_ver: Dictionary = db.load_from_dict({"schema_version": 99, "id": "bad_1", "title": "Bad", "biome_id": "boreal_alpine", "objectives": []})
	var bad_dep: Dictionary = db.load_from_dict({
		"schema_version": 1, "id": "bad_dep", "title": "Bad Dep", "biome_id": "boreal_alpine",
		"objectives": [{"id": "o1", "title": "Exfil", "kind": "reach_exfil", "priority": "primary", "unlocks_on_objectives": ["missing_id"]}]
	})
	if bool(load_res["ok"]) and frost != null and frost.objectives.size() == 5 and not bool(bad_ver["ok"]) and not bool(bad_dep["ok"]):
		passed += 1
	else:
		failed += 1
		errors.append("MissionDatabase load or schema validation failed: %s" % str(load_res))

	# 2. Branching optional failure & alert downgrade still finishes cleanly at Grade B
	var mgr := MissionManager.new()
	mgr.auto_listen_events = false
	mgr.start_mission(frost)
	mgr._on_hit_zone_damaged("ObjectiveRadarDish_HitZone", "TORSO", 400.0, true, 0.0)
	mgr._on_world_interaction_triggered("OutpostCommsInteractable", true)
	mgr.fail_objective("eliminate_hvt", "hvt_escaped")
	mgr._on_ai_state_changed("patrol_1", "Alerted", "Combat", "visual")
	var exfil_unlocked: bool = (mgr.current_state == MissionManager.MissionState.EXFIL_READY)
	mgr.step_mission(1.5, frost.exfil_pos, true)
	var out: Dictionary = mgr.last_outcome
	var flags: PackedStringArray = out.get("consequence_flags", PackedStringArray())
	if (
		exfil_unlocked
		and mgr.current_state == MissionManager.MissionState.COMPLETED
		and str(out.get("grade", "")) == "B"
		and not bool(out.get("stealth_ghost", true))
		and ("radar_destroyed" in flags)
		and not ("ghost_extract" in flags)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Non-soft-lock optional fail / Grade B outcome failed: %s" % str(out))

	# 3. Primary objective failure marks mission FAILED with Grade F
	var mgr_fail := MissionManager.new()
	mgr_fail.auto_listen_events = false
	mgr_fail.start_mission(frost)
	mgr_fail.fail_objective("sabotage_radar", "target_evacuated")
	if mgr_fail.current_state == MissionManager.MissionState.FAILED and str(mgr_fail.last_outcome.get("grade", "")) == "F":
		passed += 1
	else:
		failed += 1
		errors.append("Primary failure outcome check failed: state=%d outcome=%s" % [mgr_fail.current_state, str(mgr_fail.last_outcome)])

	mgr.free()
	mgr_fail.free()
	return {"passed": passed, "failed": failed, "errors": errors}
