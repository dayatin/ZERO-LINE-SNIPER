extends RefCounted

## Integration test for Stage 6.4 Cross-Mission Persistence, Checkpoint Save/Load & Corruption Recovery:
## 1. Runs Chapter I (op_frostline_relay) inside BorealOutpostLevel -> saves mid-mission checkpoint,
##    completes S-rank Ghost extraction, awards XP/unlocks & records 'radar_destroyed' into RegionalPersistence.
## 2. Saves profile twice, simulates .dat primary corruption, recovers via .bak, and passes restored
##    regional flags cleanly into op_glass_watchtower BriefingSpec + ContractGenerator.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 6.4 persistence integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var save_dir := "user://test_stage6_4_int"
	var st := StorageAdapter.new(save_dir)
	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(st, prog, reg)

	var mdb := MissionDatabase.new(); mdb.load_all()
	var mission1: MissionSpec = mdb.get_mission("op_frostline_relay")
	var mgr := MissionManager.new()
	mgr.name = "MissionManager"
	level.add_child(mgr)
	mgr.start_mission(mission1, true, level)

	# 1. Partial progress + checkpoint save inside BorealOutpostLevel
	level.radar_hit_zone.apply_hit(level.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	var cp_save: Dictionary = save_ctrl.save_checkpoint(mgr, Vector3(-2.0, 9.0, -45.0), 4, "int_ckpt")
	var cp_load: Dictionary = save_ctrl.load_checkpoint("int_ckpt")

	# Complete Chapter I cleanly
	level.outpost_comms_console.interact(null)
	mgr.step_mission(3.0, mission1.exfil_pos, true)
	var flags1: PackedStringArray = reg.apply_outcome(mgr.last_outcome)
	prog.record_mission_outcome(mgr.last_outcome, flags1)

	# 2. Double atomic save -> simulate primary .dat corruption -> reload cleanly from .bak
	save_ctrl.save_profile("int_career")
	save_ctrl.selected_loadout["primary_weapon_id"] = "s90_whisper"
	save_ctrl.save_profile("int_career")
	var dat_abs: String = ProjectSettings.globalize_path(save_dir).path_join("int_career.dat")
	var cf := FileAccess.open(dat_abs, FileAccess.WRITE)
	cf.store_string("{TRUNCATED")
	cf.close()

	var restored := CampaignSaveController.new(st)
	var rec: Dictionary = restored.load_profile("int_career")
	var r_flags: PackedStringArray = restored.regional.get_region_flags("meridian_north_01")

	# 3. Verify restored persistence modulates Chapter II Briefing & Seeded Contract
	var brief2: BriefingSpec = BriefingSpec.load_for_mission("op_glass_watchtower")
	var notes2: Array[String] = brief2.resolve_dynamic_intel(r_flags)
	var gen := ContractGenerator.new()
	var mod_contract: MissionSpec = gen.generate_contract(512, ContractGenerator.Archetype.HVT_ELIMINATION, r_flags)

	# Clean temp test saves & level
	_clean_test_dir(save_dir)
	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if (
		bool(cp_save["ok"]) and bool(cp_load["ok"])
		and int((cp_load["data"] as Dictionary).get("mag_rounds", 0)) == 4
		and bool(rec["ok"]) and bool(rec["recovered_from_backup"])
		and restored.progression.is_unlocked("s90_whisper")
		and ("radar_destroyed" in r_flags)
		and notes2.size() == 1
		and mod_contract.squad_spawns.size() == 2
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 6.4 integration failed: rec=%s flags=%s notes=%s" % [str(rec), str(r_flags), str(notes2)])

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
