extends RefCounted

## Subphase P26.2 Integration & Unit Suite — Advanced Mission Architecture.
## Verifies:
##   1. MissionSpec schema v2 validation (phases, branches, vantage_points, checkpoints) + negative error catches.
##   2. 100% backward compatibility with all existing v3.1.0 schema_version 1 mission JSONs.
##   3. Multi-phase state transitions (Phase 1 Recon -> Phase 2 Sabotage -> Phase 3 Exfil) + auto-checkpoints.
##   4. New objective kinds: RECON_SURVEIL, HOLD_VANTAGE (timed hold), and EXTRACT_INTEL.
##   5. Conditional branch activation (on_combat_alert cancelling stealth goal & unlocking alternate branch) without soft-locks.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func _build_multiphase_dict() -> Dictionary:
	return {
		"schema_version": 2,
		"id": "op_p26_2_multiphase_test",
		"title": "Operation Meridian Echo",
		"mission_kind": "campaign",
		"region_id": "reg_boreal",
		"biome_id": "boreal_alpine",
		"weather_id": "clear_day",
		"time_of_day_hours": 10.0,
		"insertion_pos": [0.0, 0.0, 0.0],
		"exfil_pos": [30.0, 0.0, 0.0],
		"exfil_radius_m": 5.0,
		"phases": [
			{"id": "phase_recon", "title": "Phase 1: Overwatch Recon", "auto_checkpoint": false},
			{"id": "phase_strike", "title": "Phase 2: Intel & Sabotage", "auto_checkpoint": true},
			{"id": "phase_exfil", "title": "Phase 3: Extraction", "auto_checkpoint": false},
		],
		"vantage_points": [
			{"id": "vp_ridge", "title": "North Ridge", "world_pos": [5.0, 2.0, -5.0], "radius_m": 4.0, "concealment_bonus": 0.25},
		],
		"checkpoints": [
			{"id": "cp_recon_done", "phase_id": "phase_recon", "world_pos": [5.0, 2.0, -5.0], "trigger_on_objective": "obj_surveil"},
			{"id": "cp_mid_trail", "phase_id": "phase_strike", "world_pos": [15.0, 0.0, 0.0], "radius_m": 4.0},
		],
		"branches": [
			{
				"id": "branch_loud_fallback",
				"title": "Compromised — Eliminate Spotter Chief",
				"trigger_kind": "on_combat_alert",
				"trigger_key": "Combat",
				"consequence_flag": "garrison_escalated",
				"cancel_objectives": ["obj_stealth_intel"],
			},
		],
		"objectives": [
			{
				"id": "obj_hold_ridge",
				"title": "Establish Ridge Overwatch",
				"kind": "hold_vantage",
				"priority": "primary",
				"phase_id": "phase_recon",
				"world_pos": [5.0, 2.0, -5.0],
				"zone_radius_m": 4.0,
				"hold_duration_s": 2.0,
			},
			{
				"id": "obj_surveil",
				"title": "Surveil Officer Convoy",
				"kind": "recon_surveil",
				"priority": "primary",
				"phase_id": "phase_recon",
				"target_key": "officer_alpha",
				"unlocks_on_objectives": ["obj_hold_ridge"],
			},
			{
				"id": "obj_stealth_intel",
				"title": "Extract Cipher Ledger Quietly",
				"kind": "extract_intel",
				"priority": "primary",
				"phase_id": "phase_strike",
				"target_key": "cipher_ledger",
				"consequence_flag": "cipher_recovered",
			},
			{
				"id": "obj_branch_elim",
				"title": "Neutralize Alerted Commander",
				"kind": "eliminate_target",
				"priority": "primary",
				"phase_id": "phase_strike",
				"branch_id": "branch_loud_fallback",
				"target_key": "cmd_bravo",
			},
			{
				"id": "obj_exfil",
				"title": "Reach Extraction Point",
				"kind": "reach_exfil",
				"priority": "primary",
				"phase_id": "phase_exfil",
				"world_pos": [30.0, 0.0, 0.0],
				"zone_radius_m": 5.0,
			},
		],
	}


func run_tests_with_host(host: Node) -> Dictionary:
	# 1. Existing v3.1.0 MissionDatabase backward compatibility
	var db := MissionDatabase.new()
	var load_res: Dictionary = db.load_all()
	_check(bool(load_res.get("ok", false)) and int(load_res.get("missions", 0)) >= 7, "All v3.1.0 schema_version 1 mission JSONs still validate cleanly")

	# 2. Schema v2 validation positive & negative checks
	var valid_spec: MissionSpec = MissionSpec.from_dict(_build_multiphase_dict())
	_check(valid_spec.validate().is_empty(), "Valid schema v2 multi-phase/branch MissionSpec passes validation")

	var bad_dict: Dictionary = _build_multiphase_dict()
	(bad_dict["objectives"][0] as Dictionary)["phase_id"] = "nonexistent_phase"
	(bad_dict["branches"][0] as Dictionary)["trigger_kind"] = "invalid_trigger"
	var bad_spec: MissionSpec = MissionSpec.from_dict(bad_dict)
	var bad_errs: Array[String] = bad_spec.validate()
	_check(bad_errs.size() >= 2, "Malformed phase_id & branch trigger_kind rejected by MissionSpec.validate()")

	# 3. Runtime multi-phase progression + HOLD_VANTAGE + RECON_SURVEIL + EXTRACT_INTEL (unactivated branch does not block)
	var mgr := MissionManager.new()
	host.add_child(mgr)

	var phase_log: Array[String] = []
	var branch_log: Array[String] = []
	var cp_log: Array[String] = []
	var on_phase := func(_mid: String, _prev: String, new_p: String, _title: String) -> void: phase_log.append(new_p)
	var on_branch := func(_mid: String, bid: String, _reason: String) -> void: branch_log.append(bid)
	var on_cp := func(_mid: String, cid: String, _pos: Vector3) -> void: cp_log.append(cid)
	EventBus.mission_phase_changed.connect(on_phase)
	EventBus.mission_branch_activated.connect(on_branch)
	EventBus.mission_checkpoint_reached.connect(on_cp)

	_check(mgr.start_mission(valid_spec), "Multi-phase mission starts cleanly")
	_check(mgr.get_active_phase_id() == "phase_recon", "Initial phase is phase_recon")
	_check(mgr.get_objective_status("obj_hold_ridge") == MissionManager.ObjectiveStatus.ACTIVE, "Phase 1 obj_hold_ridge starts ACTIVE")
	_check(mgr.get_objective_status("obj_stealth_intel") == MissionManager.ObjectiveStatus.LOCKED, "Phase 2 obj_stealth_intel starts LOCKED")
	_check(mgr.get_objective_status("obj_branch_elim") == MissionManager.ObjectiveStatus.LOCKED, "Branch objective starts LOCKED")

	# Hold vantage for 2.1s
	mgr.step_mission(1.0, Vector3(5.0, 2.0, -5.0), true)
	_check(mgr.get_objective_status("obj_hold_ridge") == MissionManager.ObjectiveStatus.ACTIVE, "HOLD_VANTAGE still active at 1.0s / 2.0s")
	mgr.step_mission(1.1, Vector3(5.0, 2.0, -5.0), true)
	_check(mgr.get_objective_status("obj_hold_ridge") == MissionManager.ObjectiveStatus.COMPLETED, "HOLD_VANTAGE completes after hold_duration_s")
	_check(mgr.get_objective_status("obj_surveil") == MissionManager.ObjectiveStatus.ACTIVE, "RECON_SURVEIL unlocks after HOLD_VANTAGE")

	# Surveil target -> advances to Phase 2 + triggers cp_recon_done & phase_cp_phase_strike
	EventBus.recon_target_surveilled.emit("officer_alpha", "binoculars", Vector3(20.0, 0.0, -40.0))
	_check(mgr.get_objective_status("obj_surveil") == MissionManager.ObjectiveStatus.COMPLETED, "RECON_SURVEIL completes on recon_target_surveilled")
	_check(mgr.get_active_phase_id() == "phase_strike", "Phase automatically advances to phase_strike")
	_check("cp_recon_done" in cp_log and "phase_cp_phase_strike" in cp_log, "Objective & phase auto-checkpoints emitted cleanly")
	_check(mgr.get_objective_status("obj_stealth_intel") == MissionManager.ObjectiveStatus.ACTIVE, "Phase 2 EXTRACT_INTEL unlocks on phase transition")

	# Walk through spatial checkpoint cp_mid_trail
	mgr.step_mission(0.1, Vector3(15.0, 0.0, 0.0), true)
	_check("cp_mid_trail" in cp_log, "Spatial checkpoint cp_mid_trail triggers when player enters radius")

	# Complete stealth intel (without triggering combat branch) -> advances to Phase 3 Exfil
	EventBus.intel_extracted.emit("cipher_ledger", Vector3(18.0, 0.0, -6.0))
	_check(mgr.get_active_phase_id() == "phase_exfil", "Unactivated branch objective does not block transition to phase_exfil")
	_check(mgr.current_state == MissionManager.MissionState.EXFIL_READY, "Mission enters EXFIL_READY in phase_exfil")

	# Reach exfil -> Mission COMPLETED
	mgr.step_mission(0.1, Vector3(30.0, 0.0, 0.0), true)
	_check(mgr.current_state == MissionManager.MissionState.COMPLETED, "Multi-phase stealth run completes cleanly")

	# 4. Conditional Branching Run: trigger Combat alert in Phase 2 -> cancels obj_stealth_intel & activates obj_branch_elim
	branch_log.clear()
	_check(mgr.start_mission(valid_spec), "Restart mission for branching test")
	mgr.step_mission(2.1, Vector3(5.0, 2.0, -5.0), true)
	EventBus.recon_target_surveilled.emit("officer_alpha", "drone", Vector3(20.0, 0.0, -40.0))
	EventBus.ai_state_changed.emit("guard_1", "Alerted", "Combat", "gunshot")
	_check(mgr.is_branch_active("branch_loud_fallback") and "branch_loud_fallback" in branch_log, "Combat alert activates branch_loud_fallback")
	_check(mgr.get_objective_status("obj_stealth_intel") == MissionManager.ObjectiveStatus.CANCELLED, "Branch cancels superseded obj_stealth_intel")
	_check(mgr.get_objective_status("obj_branch_elim") == MissionManager.ObjectiveStatus.ACTIVE, "Branch activates obj_branch_elim")
	EventBus.ai_eliminated.emit("cmd_bravo", true, Vector3(22.0, 0.0, -10.0))
	_check(mgr.get_active_phase_id() == "phase_exfil" and mgr.current_state == MissionManager.MissionState.EXFIL_READY, "Completing branch primary unlocks exfil")
	mgr.step_mission(0.1, Vector3(30.0, 0.0, 0.0), true)
	var out_flags: PackedStringArray = mgr.last_outcome.get("consequence_flags", PackedStringArray())
	_check(mgr.current_state == MissionManager.MissionState.COMPLETED and ("garrison_escalated" in out_flags), "Branched run records branch consequence_flag in outcome")

	EventBus.mission_phase_changed.disconnect(on_phase)
	EventBus.mission_branch_activated.disconnect(on_branch)
	EventBus.mission_checkpoint_reached.disconnect(on_cp)
	mgr.queue_free()

	return {"passed": _passed, "failed": _failed, "errors": _errors}
