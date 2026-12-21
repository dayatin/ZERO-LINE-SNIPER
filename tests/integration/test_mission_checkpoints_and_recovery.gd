extends RefCounted

## Subphase P26.6 Integration Suite — Mission Failure, Atomic Checkpoints, Recovery & Replay.
## Verifies:
##   1. Auto-checkpointing on EventBus.mission_checkpoint_reached saves atomic SHA-256 mission/vantage/adaptive state.
##   2. Mission failure (player_kia) -> MissionRecoveryController.retry_from_checkpoint() restores phase, objectives, vantage heat, and player state.
##   3. Primary checkpoint file corruption automatically recovers from .bak backup.
##   4. Clean full-operation replay via restart_mission() resets mission, vantage, and adaptive state.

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
	var storage := StorageAdapter.new()
	var save_ctrl := CampaignSaveController.new(storage)
	var slot_name := "test_p26_6_checkpoint_slot"

	var spec: MissionSpec = MissionSpec.from_dict({
		"schema_version": 2,
		"id": "op_p26_6_recovery",
		"title": "Checkpoint Recovery Test",
		"biome_id": "boreal_alpine",
		"insertion_pos": [0.0, 0.0, 0.0],
		"exfil_pos": [40.0, 0.0, 0.0],
		"phases": [
			{"id": "ph_1", "title": "Phase 1 Recon", "auto_checkpoint": false},
			{"id": "ph_2", "title": "Phase 2 Strike", "auto_checkpoint": true},
		],
		"vantage_points": [
			{"id": "vp_alpha", "title": "Alpha Ridge", "world_pos": [8.0, 3.0, -4.0], "radius_m": 5.0},
		],
		"checkpoints": [
			{"id": "cp_after_recon", "phase_id": "ph_1", "world_pos": [8.0, 3.0, -4.0], "trigger_on_objective": "obj_recon"},
		],
		"objectives": [
			{"id": "obj_recon", "title": "Recon Target", "kind": "recon_surveil", "priority": "primary", "phase_id": "ph_1", "target_key": "radar_truck"},
			{"id": "obj_strike", "title": "Destroy Radar", "kind": "destroy_hitzone", "priority": "primary", "phase_id": "ph_2", "target_key": "RadarDish"},
			{"id": "obj_exfil", "title": "Exfil", "kind": "reach_exfil", "priority": "primary", "phase_id": "ph_2", "world_pos": [40.0, 0.0, 0.0], "zone_radius_m": 5.0},
		],
	})

	var mgr := MissionManager.new()
	var adaptive := AdaptiveScenarioDirector.new()
	var recovery := MissionRecoveryController.new()
	var vantage := VantagePointSystem.new()
	host.add_child(mgr)
	host.add_child(adaptive)
	host.add_child(recovery)

	vantage.load_from_mission(spec)
	adaptive.configure(spec.id, null, {})
	recovery.configure(save_ctrl, mgr, null, vantage, adaptive, slot_name)

	var restored_events: Array[int] = []
	var on_restored := func(_mid: String, _cid: String, attempt: int) -> void: restored_events.append(attempt)
	EventBus.mission_checkpoint_restored.connect(on_restored)

	_check(mgr.start_mission(spec), "Mission starts cleanly in Phase 1")
	vantage.step_vantage(0.1, Vector3(8.0, 3.0, -4.0), "Prone", 0.0)
	vantage.record_shot_from_position(Vector3(8.0, 3.0, -4.0), true, false)
	recovery.update_player_state(Vector3(8.0, 3.0, -4.0), 7, 88.0)

	# Completing obj_recon triggers cp_after_recon & phase_cp_ph_2 -> auto-saves checkpoint
	EventBus.recon_target_surveilled.emit("radar_truck", "binoculars", Vector3(25.0, 0.0, -30.0))
	_check(mgr.get_active_phase_id() == "ph_2", "Mission advanced to Phase 2")
	_check(recovery.checkpoints_saved_count >= 1, "Auto-checkpoint saved on checkpoint signal")

	# Save a second checkpoint so .bak exists for corruption recovery test
	var cp2: Dictionary = recovery.capture_checkpoint("cp_manual_ph2", Vector3(12.0, 3.0, -4.0), 6, 82.0)
	_check(bool(cp2.get("ok", false)), "Manual checkpoint capture succeeds")

	# Simulate KIA failure
	mgr.fail_mission("player_kia")
	_check(mgr.current_state == MissionManager.MissionState.FAILED, "Mission enters FAILED on player_kia")

	# Retry from checkpoint restores Phase 2, obj_recon COMPLETED, obj_strike ACTIVE, vantage heat & player state
	var retry_res: Dictionary = recovery.retry_from_checkpoint(spec)
	_check(bool(retry_res.get("ok", false)), "retry_from_checkpoint succeeds after KIA")
	_check(mgr.current_state == MissionManager.MissionState.ACTIVE, "Mission state restored to ACTIVE")
	_check(mgr.get_active_phase_id() == "ph_2", "Restored active phase is ph_2")
	_check(mgr.get_objective_status("obj_recon") == MissionManager.ObjectiveStatus.COMPLETED, "Completed obj_recon stays COMPLETED after checkpoint restore")
	_check(mgr.get_objective_status("obj_strike") == MissionManager.ObjectiveStatus.ACTIVE, "Pending obj_strike restored to ACTIVE")
	_check(int(retry_res.get("mag_rounds", 0)) == 6 and is_equal_approx(float(retry_res.get("player_health", 0.0)), 82.0), "Player ammo & health restored from checkpoint")
	_check(vantage.get_vantage("vp_alpha").shots_fired_here == 1, "Vantage shot heat state restored from checkpoint")
	_check(restored_events.size() == 1 and restored_events[0] == 2, "mission_checkpoint_restored signal emitted with attempt_count=2")

	# Corrupt primary slot file and verify automatic .bak recovery
	var slot_paths: Dictionary = storage._slot_paths(slot_name)
	var f := FileAccess.open(str(slot_paths["dat"]), FileAccess.WRITE)
	if f != null:
		f.store_string("{CORRUPTED_CHECKPOINT_JSON")
		f.close()
	var bak_res: Dictionary = recovery.retry_from_checkpoint(spec)
	_check(bool(bak_res.get("ok", false)) and bool(bak_res.get("recovered_from_backup", false)), "Corrupted checkpoint automatically recovers from .bak backup")

	# Clean full replay via restart_mission
	var replay_res: Dictionary = recovery.restart_mission(spec)
	_check(bool(replay_res.get("ok", false)) and int(replay_res.get("replay_count", 0)) == 1, "restart_mission starts clean replay")
	_check(mgr.get_active_phase_id() == "ph_1" and mgr.get_objective_status("obj_recon") == MissionManager.ObjectiveStatus.ACTIVE, "Replay resets mission to Phase 1")
	_check(vantage.get_vantage("vp_alpha").shots_fired_here == 0, "Replay resets vantage shot heat")

	# Clean up test checkpoint files
	DirAccess.remove_absolute(str(slot_paths["dat"]))
	DirAccess.remove_absolute(str(slot_paths["bak"]))

	EventBus.mission_checkpoint_restored.disconnect(on_restored)
	recovery.queue_free()
	adaptive.queue_free()
	mgr.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
