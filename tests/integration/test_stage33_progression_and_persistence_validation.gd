extends RefCounted

## Gameplay, Progression & Persistence Validation Suite (Subphase P33.4).
## Validates atomic save/load roundtrips, SHA-256 .bak corruption recovery, unsupported
## save_version rejection, economy non-negative invariants, injury/lives/checkpoint
## serialization, and MissionRecoveryController restore behavior.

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
	var storage := StorageAdapter.new()
	var slot_name: String = "p33_4_validation_profile"
	var cp_slot: String = "p33_4_validation_checkpoint"

	# 1. Profile v2 atomic save/load + .bak corruption recovery
	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var prof := PlayerProfile.new()
	prof.requisition_credits = 650
	prog.record_live_shot_hit(420.0, true)
	var save_ctrl := CampaignSaveController.new(storage, prog, reg, prof)
	var s1: Dictionary = save_ctrl.save_profile(slot_name)
	_check(bool(s1.get("ok", false)), "p33_4_save_profile_first", str(s1))
	# Second save ensures .bak holds valid previous snapshot
	prog.record_spotter_assist("SpotTarget", 360.0, 90)
	var s2: Dictionary = save_ctrl.save_profile(slot_name)
	_check(bool(s2.get("ok", false)), "p33_4_save_profile_second", str(s2))

	# Corrupt primary .dat file directly to verify automatic SHA-256 .bak rollback
	var slot_path: String = "user://saves/%s.dat" % slot_name
	if FileAccess.file_exists(slot_path):
		var f := FileAccess.open(slot_path, FileAccess.WRITE)
		if f != null:
			f.store_string("{CORRUPTED_TRUNCATED_JSON!!!")
			f.close()
	var prog_rec := ProgressionManager.new()
	var reg_rec := RegionalPersistence.new()
	var prof_rec := PlayerProfile.new()
	var rec_ctrl := CampaignSaveController.new(storage, prog_rec, reg_rec, prof_rec)
	var loaded_rec: Dictionary = rec_ctrl.load_profile(slot_name)
	_check(bool(loaded_rec.get("ok", false)) and bool(loaded_rec.get("recovered_from_backup", false)), "p33_4_corrupt_save_recovers_from_bak", str(loaded_rec))
	_check(prog_rec.xp > 0 and prof_rec.requisition_credits >= 0, "p33_4_recovered_profile_valid", "xp=%d credits=%d" % [prog_rec.xp, prof_rec.requisition_credits])

	# 2. Unsupported save_version rejection
	var bad_ver_slot: String = "p33_4_bad_ver"
	storage.save_slot(bad_ver_slot, {"save_version": 999, "progression": {}})
	var bad_res: Dictionary = rec_ctrl.load_profile(bad_ver_slot)
	_check(not bool(bad_res.get("ok", true)), "p33_4_rejects_future_save_version", str(bad_res))

	# 3. EquipmentEconomyController invariants (no negative balance, no duplicate buy)
	var econ := EquipmentEconomyController.new()
	var econ_prof := PlayerProfile.new()
	var econ_prog := ProgressionManager.new()
	econ_prof.requisition_credits = 10
	var first_item_id: String = str((econ.items[0] as Dictionary).get("id", "")) if not econ.items.is_empty() else ""
	if not first_item_id.is_empty():
		var item_def: Dictionary = econ.get_item(first_item_id)
		var cost: int = int(item_def.get("cost_credits", 100))
		econ_prof.rank_level = maxi(econ_prof.rank_level, int(item_def.get("min_rank", 1)))
		econ_prog.rank = econ_prof.rank_level
		var fail_buy: Dictionary = econ.purchase_item(first_item_id, econ_prof, econ_prog)
		_check(not bool(fail_buy.get("ok", true)) and econ_prof.requisition_credits == 10, "p33_4_insufficient_credits_blocked", str(fail_buy))
		econ_prof.requisition_credits = cost + 500
		var ok_buy: Dictionary = econ.purchase_item(first_item_id, econ_prof, econ_prog)
		_check(bool(ok_buy.get("ok", false)) and econ_prof.requisition_credits >= 0, "p33_4_valid_purchase_succeeds", str(ok_buy))
		var is_consumable: bool = bool(item_def.get("consumable", false))
		if not is_consumable:
			var dup_buy: Dictionary = econ.purchase_item(first_item_id, econ_prof, econ_prog)
			_check(not bool(dup_buy.get("ok", true)), "p33_4_duplicate_purchase_blocked", str(dup_buy))

	# 4. PlayerSurvivalSystem lives, trauma, bleed, treatment & roundtrip
	var surv := PlayerSurvivalSystem.new()
	surv.configure_for_difficulty(DifficultyProfile.Tier.REALISM, 2, 1)
	_check(surv.max_lives == 1, "p33_4_realism_single_life", "lives=%d" % surv.max_lives)
	surv.configure_for_difficulty(DifficultyProfile.Tier.MARKSMAN, 2, 1)
	_check(surv.max_lives == 3, "p33_4_marksman_three_lives", "lives=%d" % surv.max_lives)
	surv.apply_hit(25.0, "ARM")
	_check(surv.bleeding_dps > 0.0 and float(surv.zone_trauma["ARM"]) > 0.0, "p33_4_localized_hit_triggers_bleed", "bleed=%.2f" % surv.bleeding_dps)
	_check(bool(surv.start_treatment("bandage").get("ok", false)), "p33_4_bandage_starts", "expected ok")
	surv.step_survival(PlayerSurvivalSystem.BANDAGE_BASE_DURATION_S + 0.1)
	_check(is_equal_approx(surv.bleeding_dps, 0.0), "p33_4_bandage_stops_bleed", "bleed=%.2f" % surv.bleeding_dps)
	var surv_dict: Dictionary = surv.to_dict()
	var surv2 := PlayerSurvivalSystem.new()
	surv2.from_dict(surv_dict)
	_check(surv2.lives_remaining == surv.lives_remaining and is_equal_approx(surv2.health, surv.health), "p33_4_survival_roundtrip", "h1=%.1f h2=%.1f" % [surv.health, surv2.health])

	# 5. MissionRecoveryController checkpoint capture & retry restore
	var raw_json: String = FileAccess.get_file_as_string("res://data/missions/op_frostline_relay.json")
	var spec: MissionSpec = MissionSpec.from_dict(JSON.parse_string(raw_json) as Dictionary)
	var mgr := MissionManager.new()
	mgr.start_mission(spec)
	var recovery := MissionRecoveryController.new()
	recovery.auto_listen_events = false
	recovery.configure(save_ctrl, mgr, null, null, null, cp_slot)
	var cap: Dictionary = recovery.capture_checkpoint("cp_mid", Vector3(5.0, 1.0, -30.0), 7, 82.0)
	_check(bool(cap.get("ok", false)) and recovery.checkpoints_saved_count == 1, "p33_4_checkpoint_captured", str(cap))
	mgr.fail_mission("player_kia")
	var ret: Dictionary = recovery.retry_from_checkpoint(spec)
	_check(bool(ret.get("ok", false)) and mgr.current_state == MissionManager.MissionState.ACTIVE, "p33_4_checkpoint_retry_restores_active", str(ret))
	recovery.free()
	mgr.free()

	# Clean up temp save files
	for sn: String in [slot_name, cp_slot, bad_ver_slot]:
		for ext: String in [".dat", ".bak"]:
			var p: String = "user://saves/%s%s" % [sn, ext]
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed, "errors": _errors}
