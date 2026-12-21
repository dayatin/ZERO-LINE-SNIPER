extends RefCounted

## Subphase P27.6 End-to-End Stage 27 Suite — Career Statistics & Persistent Progression.
## Exercises the full Stage 27 pipeline:
##   ProgressionManager -> PlayerProfile v2 -> SkillPerkController -> EquipmentEconomyController
##   -> PlayerSurvivalSystem -> CareerStatisticsTracker -> CampaignSaveController SHA-256 round-trip.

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
	var storage := StorageAdapter.new()
	var slot_name := "test_p27_6_career_e2e"
	var save_ctrl := CampaignSaveController.new(storage)
	var perks := SkillPerkController.new()
	var econ := EquipmentEconomyController.new()
	var surv := PlayerSurvivalSystem.new()

	# 1. Record mission & shot career telemetry
	save_ctrl.progression.record_mission_outcome({
		"mission_id": "op_frostline_relay",
		"status": "COMPLETED",
		"grade": "S",
		"secondary_completed": 1,
		"headshots": 0,
		"stealth_ghost": true,
		"elapsed_s": 215.0,
	}, PackedStringArray(["radar_destroyed"]))
	save_ctrl.profile.sync_from_progression(save_ctrl.progression)

	CareerStatisticsTracker.record_shot(save_ctrl.profile, true, 340.5, true)
	CareerStatisticsTracker.record_shot(save_ctrl.profile, true, 285.0, false)
	CareerStatisticsTracker.record_shot(save_ctrl.profile, false, 0.0, false)
	CareerStatisticsTracker.record_shot(save_ctrl.profile, true, 415.0, true)

	surv.configure_for_difficulty(DifficultyProfile.Tier.VETERAN, 2, 1)
	surv.apply_hit(26.0, "TORSO")
	surv.start_treatment("bandage")
	surv.step_survival(2.1)
	CareerStatisticsTracker.record_mission_telemetry(save_ctrl.profile, {"status": "COMPLETED", "stealth_ghost": true, "elapsed_s": 215.0}, surv)
	CareerStatisticsTracker.record_mission_telemetry(save_ctrl.profile, {"status": "FAILED", "elapsed_s": 60.0})

	# 2. Spend earned skill point & requisition credits
	var p_res: Dictionary = perks.unlock_perk("steady_lungs_1", save_ctrl.profile)
	var e_res: Dictionary = econ.purchase_item("recon_micro_uav", save_ctrl.profile, save_ctrl.progression)
	_check(bool(p_res.get("ok", false)) and bool(e_res.get("ok", false)), "Earned SP & credits spend cleanly across perk tree and economy")

	# 3. Verify derived career KPIs
	var dossier: Dictionary = CareerStatisticsTracker.build_career_dossier(save_ctrl.profile)
	_check(is_equal_approx(float(dossier.get("accuracy_pct", 0.0)), 75.0), "Accuracy KPI computed accurately (3/4 = 75.0%)")
	_check(is_equal_approx(float(dossier.get("headshot_ratio_pct", 0.0)), 66.7), "Headshot ratio KPI computed accurately (2/3 = 66.7%)")
	_check(is_equal_approx(float(dossier.get("longest_kill_m", 0.0)), 415.0), "Longest kill tracked at 415.0 m")
	_check(int(dossier.get("injuries_treated", 0)) == 1, "Injuries treated tracked cleanly (1)")
	_check(int(dossier.get("perks_unlocked_count", 0)) == 1 and int(dossier.get("total_medals", 0)) >= 2, "Dossier summarizes unlocked perks and medals")

	# 4. Atomic SHA-256 persistence round-trip
	var sv_res: Dictionary = save_ctrl.save_profile(slot_name)
	_check(bool(sv_res.get("ok", false)), "Full Stage 27 career profile saves atomically")
	var loaded_ctrl := CampaignSaveController.new(storage)
	var ld_res: Dictionary = loaded_ctrl.load_profile(slot_name)
	_check(bool(ld_res.get("ok", false)), "Full Stage 27 career profile loads cleanly")

	var dossier2: Dictionary = CareerStatisticsTracker.build_career_dossier(loaded_ctrl.profile)
	_check(is_equal_approx(float(dossier2.get("accuracy_pct", 0.0)), 75.0) and is_equal_approx(float(dossier2.get("longest_kill_m", 0.0)), 415.0), "Persisted career KPIs match 100% after reload")
	_check("steady_lungs_1" in loaded_ctrl.profile.unlocked_perks and "recon_micro_uav" in loaded_ctrl.profile.owned_equipment, "Persisted perks and purchased equipment survive reload")
	_check(int(dossier2.get("injuries_treated", 0)) == 1 and is_equal_approx(float(dossier2.get("total_play_time_s", 0.0)), 275.0), "Persisted injury treatments and total playtime survive reload")

	var sp: Dictionary = storage._slot_paths(slot_name)
	DirAccess.remove_absolute(str(sp["dat"]))
	DirAccess.remove_absolute(str(sp["bak"]))
	return {"passed": _passed, "failed": _failed, "errors": _errors}
