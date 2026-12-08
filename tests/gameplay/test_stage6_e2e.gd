extends RefCounted

## Stage 6 End-to-End Campaign, Briefings, Survival Contracts, Progression & Crash Recovery (Subphase 6.5):
##  1. Loads CampaignArcSpec & MissionDatabase; briefs/plans Chapter I via ReconPlanner + unlocked gate.
##  2. Completes Chapter I (op_frostline_relay) inside live BorealOutpostLevel with DialogueController,
##     saves checkpoint, scores S-rank Ghost extraction, unlocks s90_whisper, saves profile twice,
##     corrupts primary .dat, and recovers cleanly from SHA-256 .bak backup.
##  3. Restores regional 'radar_destroyed' into Chapter II (ProvingGroundLevel op_glass_watchtower),
##     unlocks Chapter III (op_iron_blizzard), and verifies seeded Survival Contract without leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 6 E2E test"]}

	var tree: SceneTree = host.get_tree()
	var save_dir := "user://test_stage6_e2e_saves"
	var storage := StorageAdapter.new(save_dir)
	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(storage, prog, reg)

	var mdb := MissionDatabase.new(); mdb.load_all()
	var arc := CampaignArcSpec.load_arc()
	var wdb := WeaponDatabase.new(); wdb.load_all()

	# 1. Chapter I inside BorealOutpostLevel (ReconPlanner -> Dialogue -> MissionManager -> Checkpoint -> S-Rank)
	var bo_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level1: BorealOutpostLevel = bo_scene.instantiate() as BorealOutpostLevel
	host.add_child(level1)
	var player1: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player1.set_physics_process(false)
	level1.add_child(player1)
	var dlg1 := DialogueController.new(); dlg1.name = "Stage6Dlg1"; level1.add_child(dlg1)
	var mgr1 := MissionManager.new(); mgr1.name = "Stage6Mgr1"; level1.add_child(mgr1)
	await tree.physics_frame

	var ch1: MissionSpec = mdb.get_mission("op_frostline_relay")
	var brief1: BriefingSpec = BriefingSpec.load_for_mission("op_frostline_relay")
	var planner := ReconPlanner.new()
	planner.initialize(ch1, brief1, wdb, reg.get_region_flags("meridian_north_01"))
	planner.set_progression_gate(prog)
	var denied_locked: Dictionary = planner.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8")
	planner.select_insertion_window("overcast_day")
	planner.select_loadout("mr762_talon", "762_match", "optic_ffp_4_16", "p9c_kestrel")
	planner.confirm_and_apply(mgr1, level1, player1)

	level1.radar_hit_zone.apply_hit(level1.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	save_ctrl.save_checkpoint(mgr1, player1.position, 5, "s6_ckpt")
	level1.outpost_comms_console.interact(player1)
	mgr1.step_mission(4.0, ch1.exfil_pos, true)
	for _d: int in range(25):
		dlg1.step_dialogue(0.5)

	var r_flags1: PackedStringArray = reg.apply_outcome(mgr1.last_outcome)
	prog.record_mission_outcome(mgr1.last_outcome, r_flags1)
	save_ctrl.save_profile("s6_career")
	save_ctrl.selected_loadout["primary_weapon_id"] = "s90_whisper"
	save_ctrl.save_profile("s6_career")

	# Corrupt primary .dat -> verify .bak recovery restores unlocked career & flags
	var dat_path: String = ProjectSettings.globalize_path(save_dir).path_join("s6_career.dat")
	var cf := FileAccess.open(dat_path, FileAccess.WRITE)
	cf.store_string("CORRUPT_HEADER_GARBAGE")
	cf.close()
	var recovered_ctrl := CampaignSaveController.new(storage)
	var load_res: Dictionary = recovered_ctrl.load_profile("s6_career")

	var ch1_done: bool = (mgr1.current_state == MissionManager.MissionState.COMPLETED)
	level1.queue_free()
	await tree.process_frame
	await tree.process_frame

	if (
		not bool(denied_locked["ok"])
		and ch1_done
		and bool(load_res["ok"]) and bool(load_res["recovered_from_backup"])
		and recovered_ctrl.progression.is_unlocked("s90_whisper")
		and ("radar_destroyed" in recovered_ctrl.regional.get_region_flags("meridian_north_01"))
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 6 E2E Chapter I + save recovery failed: load=%s" % str(load_res))

	# 2. Chapter II (op_glass_watchtower on ProvingGroundLevel) with unlocked S-90 Whisper & regional intel -> unlocks Chapter III
	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var level2: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(level2)
	var player2: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player2.set_physics_process(false)
	level2.add_child(player2)
	var mgr2 := MissionManager.new(); level2.add_child(mgr2)
	var marksman := TacticalNpcAgent.new(); marksman.npc_id = "hvt_marksman"; marksman.position = Vector3(0.0, 0.0, -300.0)
	level2.add_child(marksman)
	await tree.physics_frame

	var rec_flags: PackedStringArray = recovered_ctrl.regional.get_region_flags("meridian_north_01")
	var ch2: MissionSpec = mdb.get_mission("op_glass_watchtower")
	var brief2: BriefingSpec = BriefingSpec.load_for_mission("op_glass_watchtower")
	var planner2 := ReconPlanner.new()
	planner2.initialize(ch2, brief2, wdb, rec_flags)
	planner2.set_progression_gate(recovered_ctrl.progression)
	var load_s90_ok: Dictionary = planner2.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8")
	planner2.confirm_and_apply(mgr2, null, player2)

	level2.floodlight_switch.interact(player2)
	marksman._ensure_rig()
	marksman.visual_rig.head_hit_zone.apply_hit(marksman.visual_rig.head_hit_zone.global_position, 220.0, 18.0)
	mgr2.step_mission(3.0, ch2.exfil_pos, true)

	var reg2_flags: PackedStringArray = recovered_ctrl.regional.apply_outcome(mgr2.last_outcome)
	recovered_ctrl.progression.record_mission_outcome(mgr2.last_outcome, reg2_flags)
	var unlocked_chapters: PackedStringArray = arc.get_unlocked_missions(recovered_ctrl.progression.completed_mission_ids)

	# Seeded survival contract modulated by persistence
	var gen := ContractGenerator.new()
	var surv := SurvivalOpsModifier.new(); surv.configure(true, 1.4)
	surv.apply_to_player(player2)
	var contract: MissionSpec = gen.generate_contract(2026, ContractGenerator.Archetype.GHOST_RECON, reg2_flags)

	var ch2_done: bool = (mgr2.current_state == MissionManager.MissionState.COMPLETED)
	var surv_res_ok: bool = (player2.weapon_controller.slots[0].reserve_rounds <= 6)
	_clean_test_dir(save_dir)
	level2.queue_free()
	await tree.process_frame
	await tree.process_frame

	if (
		bool(load_s90_ok["ok"])
		and ch2_done
		and ("op_iron_blizzard" in unlocked_chapters)
		and contract.validate().is_empty()
		and contract.squad_spawns.size() == 2
		and surv_res_ok
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 6 E2E Chapter II / Chapter III unlock / Survival contract failed: ch=%s" % str(unlocked_chapters))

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
