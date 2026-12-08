extends RefCounted

## Unit tests for Stage 6.4 Progression, Unlocks, Regional Persistence & Crash-Safe Save/Load:
## 1. Career XP, Rank upgrades, unlock_catalog.json evaluation & ReconPlanner lock enforcement.
## 2. RegionalPersistence flags + alert heat evolution across stealth vs. combat outcomes.
## 3. CampaignSaveController atomic save, .dat tamper corruption -> .bak transparent recovery, & checkpoints.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. ProgressionManager unlock gating & ReconPlanner enforcement
	var prog := ProgressionManager.new()
	var locked_s90_init: bool = not prog.is_unlocked("s90_whisper")
	var unlocked_mr_init: bool = prog.is_unlocked("mr762_talon")

	var planner := ReconPlanner.new()
	var mdb := MissionDatabase.new(); mdb.load_all()
	planner.initialize(mdb.get_mission("op_frostline_relay"), BriefingSpec.load_for_mission("op_frostline_relay"))
	planner.set_progression_gate(prog)
	var try_locked: Dictionary = planner.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8")

	# Record S-rank Ghost completion with radar_destroyed -> unlocks s90_whisper, 762_subsonic, 762_ap, optic_ffp_1_8
	var s_out := {
		"mission_id": "op_frostline_relay", "region_id": "meridian_north_01",
		"status": "COMPLETED", "grade": "S", "stealth_ghost": true, "secondary_completed": 1,
		"headshots": 1, "combat_alerts": 0, "consequence_flags": PackedStringArray(["radar_destroyed"]),
	}
	var reg := RegionalPersistence.new()
	var flags: PackedStringArray = reg.apply_outcome(s_out)
	var gain: Dictionary = prog.record_mission_outcome(s_out, flags)
	var try_unlocked: Dictionary = planner.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8")
	if (
		locked_s90_init and unlocked_mr_init
		and not bool(try_locked["ok"])
		and bool(try_unlocked["ok"])
		and prog.rank >= 2
		and prog.is_unlocked("762_ap")
		and int(gain["xp_earned"]) >= 500
	):
		passed += 1
	else:
		failed += 1
		errors.append("Progression unlock gating failed: rank=%d gain=%s try_unlocked=%s" % [prog.rank, str(gain), str(try_unlocked)])

	# 2. RegionalPersistence alert heat escalation vs. Ghost cooling
	var noisy_out := {"region_id": "meridian_north_01", "status": "COMPLETED", "stealth_ghost": false, "combat_alerts": 2, "consequence_flags": ["sector_blackout"]}
	reg.apply_outcome(noisy_out)
	var heat_after_combat: float = reg.get_alert_heat("meridian_north_01")
	reg.apply_outcome(s_out)
	var heat_after_ghost: float = reg.get_alert_heat("meridian_north_01")
	var all_flags: PackedStringArray = reg.get_region_flags("meridian_north_01")
	if heat_after_combat > 0.35 and heat_after_ghost < heat_after_combat and ("radar_destroyed" in all_flags) and ("sector_blackout" in all_flags):
		passed += 1
	else:
		failed += 1
		errors.append("RegionalPersistence heat/flags check failed (heat=%.2f->%.2f)" % [heat_after_combat, heat_after_ghost])

	# 3. Crash-safe SHA-256 save + .dat corruption -> transparent .bak recovery + cleanup
	var save_dir := "user://test_stage6_4_unit"
	var st := StorageAdapter.new(save_dir)
	var ctrl := CampaignSaveController.new(st, prog, reg)
	ctrl.selected_loadout["primary_weapon_id"] = "s90_whisper"
	var sv1: Dictionary = ctrl.save_profile("career_unit")
	# Save second time so valid v1 moves into .bak, then corrupt .dat with invalid bytes
	prog.xp += 100
	var sv2: Dictionary = ctrl.save_profile("career_unit")
	var dat_abs: String = ProjectSettings.globalize_path(save_dir).path_join("career_unit.dat")
	var f_corrupt := FileAccess.open(dat_abs, FileAccess.WRITE)
	f_corrupt.store_string("CORRUPTED_PRIMARY_DATA")
	f_corrupt.close()

	var ctrl_reload := CampaignSaveController.new(st)
	var ld_res: Dictionary = ctrl_reload.load_profile("career_unit")
	_clean_test_dir(save_dir)
	if (
		bool(sv1["ok"]) and bool(sv2["ok"])
		and bool(ld_res["ok"])
		and bool(ld_res["recovered_from_backup"])
		and ctrl_reload.progression.missions_completed == 1
		and ("radar_destroyed" in ctrl_reload.regional.get_region_flags("meridian_north_01"))
	):
		passed += 1
	else:
		failed += 1
		errors.append("Crash-safe save/bak recovery failed: %s" % str(ld_res))

	return {"passed": passed, "failed": failed, "errors": errors}


func _clean_test_dir(user_dir: String) -> void:
	var abs_d: String = ProjectSettings.globalize_path(user_dir)
	var da := DirAccess.open(abs_d)
	if da != null:
		da.list_dir_begin()
		var fn: String = da.get_next()
		while not fn.is_empty():
			if not da.current_is_dir():
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
		DirAccess.remove_absolute(abs_d)
