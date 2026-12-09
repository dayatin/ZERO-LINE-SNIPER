extends RefCounted

## SceneTree Integration Tests for Subphase 21.1 (Live Progression, Ranks, Achievements & Save/Load):
## 1. Live shot hits + Gold drill award XP, rank promotion, telemetry stats, and HUD achievement toast.
## 2. S-rank op_frostline_relay completion updates RegionalPersistence, weapon/ammo unlocks, DebriefOverlay & MainMenu summary.
## 3. Atomic CampaignSaveController.save_profile() + fresh load_profile() round-trips full career telemetry & 12-achievement flags.
## 4. Corrupting primary .dat file triggers transparent .bak recovery without data loss or crash.


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 21.1 progression integration test"]}

	var tree: SceneTree = host.get_tree()
	var save_dir := "user://test_21_1_saves"
	_clean_test_dir(save_dir)
	var storage := StorageAdapter.new(save_dir)
	var platform := PlatformFactory.create_for_os(OS.get_name())
	platform.storage = storage
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var bp := UIBreakpointManager.new()

	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(storage, prog, reg)

	var hud := TacticalHudController.new()
	host.add_child(hud)
	var debrief := MissionDebriefOverlay.new()
	debrief.auto_listen_events = false
	debrief.bind_progression(prog)
	host.add_child(debrief)
	var menu := MainMenuAndPauseController.new()
	host.add_child(menu)
	menu.bind_systems(platform, profiles, null, hud, bp, null)
	menu.bind_progression(prog)

	# 1. Live hits (310 m steel + 490 m headshot) + Gold drill -> XP, rank promotion, telemetry, HUD toast
	var r1: Dictionary = prog.record_live_shot_hit(310.0, false, 150, 150)
	var r2: Dictionary = prog.record_live_shot_hit(490.0, true, 270, 420)
	var r3: Dictionary = prog.record_drill_result("drill_long_range", 420.0, "GOLD")
	await tree.process_frame
	var toast_txt: String = hud.get_toast_text()
	var toast_ok: bool = hud.is_toast_visible() and ("ACHIEVEMENT UNLOCKED" in toast_txt)
	if (
		prog.xp == (int(r1["xp_earned"]) + int(r2["xp_earned"]) + int(r3["xp_earned"]))
		and prog.xp >= 185
		and prog.career_hits == 2
		and is_equal_approx(prog.longest_hit_m, 490.0)
		and prog.range_best_score == 420
		and prog.has_achievement("ach_first_blood")
		and prog.has_achievement("ach_steel_100")
		and prog.has_achievement("ach_long_shot_300")
		and prog.has_achievement("ach_ghost_500")
		and prog.has_achievement("ach_drill_medal")
		and toast_ok
	):
		passed += 1
	else:
		failed += 1
		errors.append("Live shot + drill progression check failed (xp=%d hits=%d longest=%.1f toast=%s)" % [prog.xp, prog.career_hits, prog.longest_hit_m, toast_txt])

	# 2. S-rank op_frostline_relay outcome -> unlocks, rank-up, Debrief & MainMenu career display
	var outcome := {
		"mission_id": "op_frostline_relay",
		"region_id": "meridian_north_01",
		"operational_mode": "campaign",
		"status": "COMPLETED",
		"grade": "S",
		"elapsed_s": 134.5,
		"shots_fired": 4,
		"headshots": 2,
		"combat_alerts": 0,
		"secondary_completed": 1,
		"secondary_total": 1,
		"stealth_ghost": true,
		"reason": "objectives_complete",
		"consequence_flags": PackedStringArray(["radar_destroyed", "ghost_extract"]),
	}
	var reg_flags: PackedStringArray = reg.apply_outcome(outcome)
	var m_res: Dictionary = prog.record_mission_outcome(outcome, reg_flags)
	var enriched: Dictionary = outcome.duplicate(true)
	enriched["xp_earned"] = int(m_res["xp_earned"])
	enriched["career_xp"] = prog.xp
	enriched["prev_rank"] = int(m_res["prev_rank"])
	enriched["new_rank"] = int(m_res["new_rank"])
	enriched["rank"] = prog.rank
	enriched["rank_title"] = prog.get_rank_title()
	enriched["new_achievements"] = m_res["new_achievements"]
	enriched["newly_unlocked"] = m_res["newly_unlocked"]
	debrief.show_outcome(enriched)
	await tree.process_frame
	var debrief_txt: String = debrief.get_career_text()
	var menu_txt: String = menu.get_career_summary_text()
	if (
		prog.rank >= 3
		and prog.has_achievement("ach_s_rank")
		and prog.has_achievement("ach_silent_valley")
		and prog.has_achievement("ach_radar_saboteur")
		and prog.has_achievement("ach_rank_marksman")
		and prog.is_unlocked("s90_whisper")
		and prog.is_unlocked("762_ap")
		and ("+" + str(int(m_res["xp_earned"])) + " XP" in debrief_txt)
		and ("s90_whisper" in debrief_txt)
		and (prog.get_rank_title() in menu_txt)
		and ("490 m" in menu_txt)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Mission outcome / Debrief / MainMenu display check failed (rank=%d debrief='%s' menu='%s')" % [prog.rank, debrief_txt, menu_txt])

	# 3. Atomic save & fresh restart reload round-trip
	var sv1: Dictionary = save_ctrl.save_profile()
	var reloaded := CampaignSaveController.new(StorageAdapter.new(save_dir))
	var ld1: Dictionary = reloaded.load_profile()
	if (
		bool(sv1["ok"]) and bool(ld1["ok"]) and not bool(ld1["recovered_from_backup"])
		and reloaded.progression.xp == prog.xp
		and reloaded.progression.rank == prog.rank
		and reloaded.progression.career_hits == 2
		and reloaded.progression.range_best_score == 420
		and is_equal_approx(reloaded.progression.longest_hit_m, 490.0)
		and reloaded.progression.unlocked_achievements.size() == prog.unlocked_achievements.size()
		and reloaded.progression.has_achievement("ach_ghost_500")
		and is_equal_approx(float(reloaded.progression.best_times_s.get("op_frostline_relay", 0.0)), 134.5)
		and ("radar_destroyed" in reloaded.regional.get_region_flags("meridian_north_01"))
	):
		passed += 1
	else:
		failed += 1
		errors.append("Profile save/reload round-trip failed: ld1=%s xp=%d" % [str(ld1), reloaded.progression.xp])

	# 4. Corrupt primary .dat -> transparent .bak recovery
	prog.xp += 120
	var sv2: Dictionary = save_ctrl.save_profile()
	var dat_abs: String = ProjectSettings.globalize_path(save_dir).path_join(CampaignSaveController.PROFILE_SLOT + ".dat")
	var f_corrupt := FileAccess.open(dat_abs, FileAccess.WRITE)
	f_corrupt.store_string("CORRUPT_HEADER_TAMPERED")
	f_corrupt.close()

	var recovered := CampaignSaveController.new(StorageAdapter.new(save_dir))
	var ld_bak: Dictionary = recovered.load_profile()
	_clean_test_dir(save_dir)
	if (
		bool(sv2["ok"])
		and bool(ld_bak["ok"])
		and bool(ld_bak["recovered_from_backup"])
		and recovered.progression.missions_completed == 1
		and recovered.progression.has_achievement("ach_s_rank")
	):
		passed += 1
	else:
		failed += 1
		errors.append("Corrupt .dat -> .bak recovery check failed: %s" % str(ld_bak))

	menu.queue_free()
	debrief.queue_free()
	hud.queue_free()
	await tree.process_frame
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
