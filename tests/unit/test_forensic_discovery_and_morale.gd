extends RefCounted

## Unit tests for Stage 5.5: ForensicDiscoverySensor, Morale Collapse & Rally Hysteresis,
## and Living-World Schedule Shifts.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Forensic trace detection, footprint trail extrapolation, and dedup
	var ft := ForensicTraceManager.new()
	ft.auto_listen_events = false
	ft.record_footprint(Vector3(0.0, 0.0, 0.0), 0.0, "soil", true)
	ft.record_footprint(Vector3(0.0, 0.0, -2.5), 0.0, "soil", false)
	ft.record_brass_casing(Vector3(1.0, 0.0, -3.5), 0.2)

	var sensor := ForensicDiscoverySensor.new()
	var res1: Array[Dictionary] = sensor.scan_environment(Vector3.ZERO, Vector3(0.0, 1.6, 0.0), ft, [], null, 1.0)
	var res_dup: Array[Dictionary] = sensor.scan_environment(Vector3.ZERO, Vector3(0.0, 1.6, 0.0), ft, [], null, 1.0)
	var footprint_extrap_ok: bool = false
	for item: Dictionary in res1:
		if str(item.get("clue_kind", "")) == "footprint" and (item.get("inferred_target", Vector3.ZERO) as Vector3).z < -5.0:
			footprint_extrap_ok = true
	if res1.size() == 3 and res_dup.is_empty() and sensor.footprints_found == 2 and sensor.casings_found == 1 and footprint_extrap_ok:
		passed += 1
	else:
		failed += 1
		errors.append("ForensicDiscoverySensor failed trace count, extrap, or dedup")

	# Far trace skipped under storm visibility factor (0.2 -> radius ~5.5m)
	ft.record_impact_scar(Vector3(8.5, 0.5, 0.0), Vector3.BACK, "concrete")
	var storm_res: Array[Dictionary] = sensor.scan_environment(Vector3.ZERO, Vector3(0.0, 1.6, 0.0), ft, [], null, 0.1)
	var clear_res: Array[Dictionary] = sensor.scan_environment(Vector3.ZERO, Vector3(0.0, 1.6, 0.0), ft, [], null, 1.0)
	if storm_res.is_empty() and clear_res.size() == 1 and sensor.scars_found == 1:
		passed += 1
	else:
		failed += 1
		errors.append("Weather-scaled forensic scan radius failed (storm=%d clear=%d)" % [storm_res.size(), clear_res.size()])
	ft.free()

	# 2. Morale collapse -> RETREATING -> rally hysteresis
	var mem := AiMemoryBlackboard.new()
	var fsm := AiCognitiveStateMachine.new()
	mem.record_body_discovered("buddy_1", Vector3(2.0, 0.0, -4.0), 0.85)
	var st1: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.1, mem, 0.0, false)
	mem.morale = 0.36
	var st_hold: AiCognitiveStateMachine.State = fsm.evaluate_transitions(2.0, mem, 0.0, false)
	for _k: int in range(10):
		mem.step_morale_recovery(0.5, true, false)
	var st_rally: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.5, mem, 0.0, false)
	if st1 == AiCognitiveStateMachine.State.RETREATING and st_hold == AiCognitiveStateMachine.State.RETREATING and st_rally == AiCognitiveStateMachine.State.ALERTED_SEARCHING:
		passed += 1
	else:
		failed += 1
		errors.append("Morale collapse/rally hysteresis failed (st1=%d hold=%d rally=%d morale=%.2f)" % [st1, st_hold, st_rally, mem.morale])

	# 3. SquadCoordinator living schedule mode transitions
	var sq := SquadCoordinator.new()
	sq.auto_listen_world_events = false
	var a := TacticalNpcAgent.new()
	sq.add_child(a)
	sq.register_member(a)
	var m1: String = sq.update_living_schedule("alpine_blizzard", 14.0)
	var m2: String = sq.update_living_schedule("clear_day", 22.5)
	var m3: String = sq.update_living_schedule("clear_day", 11.0)
	if m1 == "shelter_storm" and m2 == "night_watch" and m3 == "day_patrol" and a.schedule_mode == "day_patrol":
		passed += 1
	else:
		failed += 1
		errors.append("Schedule mode transition check failed")
	sq.free()

	return {"passed": passed, "failed": failed, "errors": errors}
