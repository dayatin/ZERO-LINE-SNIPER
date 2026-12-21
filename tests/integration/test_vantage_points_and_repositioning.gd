extends RefCounted

## Subphase P26.4 Integration & Unit Suite — Dynamic Vantage Points, Stealth & Repositioning.
## Verifies:
##   1. Loading vantage points from MissionSpec + occupancy entry/exit EventBus signals.
##   2. Stance-aware concealment, sway damping, wind-shelter, and StealthCamouflageEvaluator coupling.
##   3. Loud vs. suppressed/subsonic shot nest-heat accumulation and compromised-nest repositioning signal.
##   4. Unoccupied nest heat decay & recovery + to_dict()/from_dict() checkpoint serialization.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	var spec: MissionSpec = MissionSpec.from_dict({
		"schema_version": 2,
		"id": "op_vantage_test",
		"title": "Vantage Reposition Test",
		"biome_id": "boreal_alpine",
		"vantage_points": [
			{"id": "vp_north_ridge", "title": "North Ridge", "world_pos": [0.0, 4.0, 0.0], "radius_m": 5.0, "concealment_bonus": 0.35, "wind_shelter": 0.40},
			{"id": "vp_east_bluff", "title": "East Bluff", "world_pos": [45.0, 6.0, -10.0], "radius_m": 6.0, "concealment_bonus": 0.40, "wind_shelter": 0.30},
		],
		"objectives": [
			{"id": "obj_1", "title": "Test", "kind": "reach_exfil", "priority": "primary"},
		],
	})

	var vps := VantagePointSystem.new()
	_check(vps.load_from_mission(spec) == 2, "Loaded 2 vantage points from MissionSpec")

	var state_events: Array[String] = []
	var comp_events: Array[Dictionary] = []
	var on_vstate := func(vid: String, occ: bool, _cb: float, _sw: float, _nh: float) -> void:
		state_events.append("%s:%s" % [vid, "in" if occ else "out"])
	var on_vcomp := func(vid: String, _pos: Vector3, heat: float, repo: String) -> void:
		comp_events.append({"id": vid, "heat": heat, "repo": repo})

	EventBus.vantage_state_changed.connect(on_vstate)
	EventBus.vantage_compromised.connect(on_vcomp)

	# 1. Enter North Ridge prone -> strong concealment, reduced sway & wind shelter
	var st_prone: Dictionary = vps.step_vantage(0.1, Vector3(1.0, 4.0, 0.5), "Prone", 0.0)
	_check(bool(st_prone.get("occupied", false)) and str(st_prone.get("vantage_id", "")) == "vp_north_ridge", "Player enters vp_north_ridge")
	_check("vp_north_ridge:in" in state_events, "vantage_state_changed emitted on entry")
	_check(float(st_prone.get("sway_multiplier", 1.0)) < 0.80, "Prone vantage applies sway damping (<0.80)")
	_check(float(st_prone.get("concealment_bonus", 0.0)) >= 0.30, "Prone vantage grants concealment bonus")
	_check(float(st_prone.get("stealth_multiplier", 1.0)) < 0.75, "Cool prone vantage lowers stealth multiplier")

	# 2. Verify StealthCamouflageEvaluator coupling
	var vis_open: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.PRONE, 0.0, "boreal_ghillie", "boreal_alpine", 0.3, 1.0, 0.0, 1.0, 0.0, 1.0
	)
	var vis_vantage: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.PRONE, 0.0, "boreal_ghillie", "boreal_alpine", 0.3, 1.0, 0.0, 1.0, 0.0, vps.get_effective_stealth_modifier()
	)
	_check(float(vis_vantage.get("effective_detect_range_m", 999.0)) < float(vis_open.get("effective_detect_range_m", 0.0)), "Vantage concealment measurably reduces AI detection range")

	# 3. Suppressed+subsonic shot adds minimal heat; 2 loud shots compromise nest and recommend vp_east_bluff
	var sub_shot: Dictionary = vps.record_shot_from_position(Vector3(1.0, 4.0, 0.5), true, true)
	_check(not bool(sub_shot.get("compromised", true)) and float(sub_shot.get("nest_heat", 1.0)) < 0.15, "Suppressed subsonic shot keeps nest heat low (<0.15)")
	vps.record_shot_from_position(Vector3(1.0, 4.0, 0.5), false, false)
	var loud_2: Dictionary = vps.record_shot_from_position(Vector3(1.0, 4.0, 0.5), false, false)
	_check(bool(loud_2.get("compromised", false)), "Repeated loud shots compromise sniper nest")
	_check(str(loud_2.get("recommended_reposition_id", "")) == "vp_east_bluff", "Compromised nest recommends uncompromised vp_east_bluff")
	_check(comp_events.size() == 1 and str(comp_events[0].get("repo", "")) == "vp_east_bluff", "vantage_compromised signal emitted with reposition target")

	# 4. Reposition to East Bluff -> exits North Ridge, enters East Bluff; North Ridge cools down over time
	var st_repo: Dictionary = vps.step_vantage(0.1, Vector3(45.0, 6.0, -10.0), "Crouching", 0.0)
	_check(str(st_repo.get("vantage_id", "")) == "vp_east_bluff", "Player repositions to vp_east_bluff")
	_check("vp_north_ridge:out" in state_events and "vp_east_bluff:in" in state_events, "Exit and re-entry signals emitted on reposition")
	vps.step_vantage(15.0, Vector3(45.0, 6.0, -10.0), "Crouching", 0.0)
	_check(not vps.get_vantage("vp_north_ridge").compromised, "Unoccupied compromised nest cools down and clears compromised state")

	# 5. Serialization round-trip
	vps.record_shot_from_position(Vector3(45.0, 6.0, -10.0), false, false)
	var snap: Dictionary = vps.to_dict()
	var vps2 := VantagePointSystem.new()
	vps2.load_from_mission(spec)
	vps2.from_dict(snap)
	_check(vps2.active_vantage_id == "vp_east_bluff" and vps2.get_vantage("vp_east_bluff").shots_fired_here == 1, "VantagePointSystem to_dict/from_dict preserves active vantage & shot heat")

	EventBus.vantage_state_changed.disconnect(on_vstate)
	EventBus.vantage_compromised.disconnect(on_vcomp)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
