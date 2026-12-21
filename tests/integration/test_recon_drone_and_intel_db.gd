extends RefCounted

## Subphase P26.8 Integration Suite — Reconnaissance Drone, Surveillance & Intelligence Database.
## Verifies:
##   1. ReconDroneController deployment, flight, tether-range clamping, low-altitude noise vs. high-altitude silence.
##   2. DAYLIGHT vs THERMAL scan ranges, aerial tagging completing MissionManager RECON_SURVEIL objectives.
##   3. Battery depletion auto-recall & stowed recharge.
##   4. IntelligenceDatabase dossier recording, elimination tracking, intel extraction, and to_dict/from_dict round-trip.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var drone := ReconDroneController.new()
	var mgr := MissionManager.new()
	var intel_db := IntelligenceDatabase.new()
	host.add_child(drone)
	host.add_child(mgr)

	var spec: MissionSpec = MissionSpec.from_dict({
		"schema_version": 2,
		"id": "op_drone_recon_test",
		"title": "Aerial Recon & Intel Test",
		"biome_id": "subarctic_snow",
		"objectives": [
			{"id": "obj_drone_tag", "title": "Surveil Hunter via Drone", "kind": "recon_surveil", "priority": "primary", "target_key": "hunter_sniper"},
			{"id": "obj_intel", "title": "Extract Cipher Key", "kind": "extract_intel", "priority": "primary", "target_key": "arctic_cipher"},
		],
	})
	_check(mgr.start_mission(spec), "Recon test mission starts cleanly")

	# 1. Deploy drone at low altitude -> produces acoustic noise
	var op_pos := Vector3.ZERO
	_check(drone.deploy(op_pos, 0.0), "ReconDrone deploys cleanly")
	var low_st: Dictionary = drone.step_drone(0.5, Vector3(0.0, 0.0, -1.0), op_pos, 0.0)
	_check(float(low_st.get("acoustic_noise_radius_m", 0.0)) > 10.0, "Low-altitude drone hover emits acoustic noise (>10 m)")

	# 2. Climb above silent_altitude_m (18m) -> silent flight
	var high_st: Dictionary = drone.step_drone(2.0, Vector3(0.0, 1.0, 0.0), op_pos, 0.0)
	_check(float(high_st.get("altitude_agl_m", 0.0)) >= 18.0 and is_equal_approx(float(high_st.get("acoustic_noise_radius_m", 1.0)), 0.0), "High-altitude drone flight (>=18m) is acoustically silent")

	# 3. Tether clamping at max_tether_range_m (180m)
	var tether_st: Dictionary = drone.step_drone(20.0, Vector3(0.0, 0.0, -1.0), op_pos, 0.0)
	_check(float(tether_st.get("tether_dist_m", 999.0)) <= drone.max_tether_range_m + 0.1, "Drone horizontal range clamped to max_tether_range_m (180m)")

	# 4. Switch to THERMAL optic and tag target at 110m -> completes RECON_SURVEIL & populates IntelligenceDatabase
	_check(drone.cycle_optic_mode() == "THERMAL", "Drone switches to THERMAL optic mode")
	var far_target_pos: Vector3 = drone.position + Vector3(0.0, -10.0, -105.0)
	var tagged: Array[Dictionary] = drone.scan_and_tag_targets([
		{"id": "hunter_sniper", "role": "COUNTER_SNIPER", "world_pos": far_target_pos},
	], op_pos, intel_db, "subarctic_snow")
	_check(tagged.size() == 1 and str(tagged[0].get("id", "")) == "hunter_sniper", "THERMAL drone tags target at ~105m")
	_check(mgr.get_objective_status("obj_drone_tag") == MissionManager.ObjectiveStatus.COMPLETED, "Drone surveillance completes MissionManager RECON_SURVEIL objective")
	_check(intel_db.get_dossier("hunter_sniper").get("role", "") == "COUNTER_SNIPER", "IntelligenceDatabase records target dossier")

	# 5. Extract intel -> completes EXTRACT_INTEL & completes mission
	intel_db.record_extracted_intel("arctic_cipher", "Arctic Cipher Key", spec.id, Vector3(12.0, 0.0, -50.0))
	_check(mgr.current_state == MissionManager.MissionState.COMPLETED, "IntelligenceDatabase.record_extracted_intel completes EXTRACT_INTEL mission")
	intel_db.mark_target_eliminated("hunter_sniper")
	intel_db.record_mission_summary(mgr.last_outcome)

	# 6. Battery depletion auto-recall & recharge
	var depleted_st: Dictionary = drone.step_drone(40.0, Vector3.ZERO, op_pos, 0.0)
	_check(not drone.is_deployed and bool(depleted_st.get("auto_recalled", false)), "Drone auto-recalls when battery reaches 0%")
	var rech_st: Dictionary = drone.step_drone(5.0, Vector3.ZERO, op_pos, 0.0)
	_check(float(rech_st.get("battery_pct", 0.0)) >= 35.0, "Stowed drone recharges battery cleanly")

	# 7. IntelligenceDatabase serialization round-trip
	var snap: Dictionary = intel_db.to_dict()
	var db2 := IntelligenceDatabase.new()
	db2.from_dict(snap)
	var sum2: Dictionary = db2.get_summary()
	_check(int(sum2.get("dossiers_count", 0)) == 1 and int(sum2.get("eliminated_dossiers", 0)) == 1, "Restored IntelligenceDatabase preserves dossiers & elimination status")
	_check(int(sum2.get("extracted_intel_count", 0)) == 1 and int(sum2.get("mission_records", 0)) == 1, "Restored IntelligenceDatabase preserves extracted intel & mission records")

	drone.queue_free()
	mgr.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
