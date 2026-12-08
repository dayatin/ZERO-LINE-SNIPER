extends RefCounted

## SceneTree integration tests for Stage 8.3: MissionPlanningOverlay + LoadoutCustomizationPanel
## live insertion window & POI pinning + Synergy advisory + Deployment onto BorealOutpostLevel & PlayerController.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for MissionPlanningOverlay sim test"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var mgr := MissionManager.new()
	level.add_child(mgr)

	var prog := ProgressionManager.new()
	prog.record_mission_outcome({
		"status": "COMPLETED",
		"mission_id": "op_frostline_relay",
		"grade": "S",
		"secondary_completed": 1,
		"headshots": 2,
		"stealth_ghost": true,
	}, PackedStringArray(["radar_destroyed"]))

	var reg := RegionalPersistence.new()
	reg.apply_outcome({"region_id": "meridian_north_01", "consequence_flags": ["radar_destroyed"], "status": "COMPLETED"})

	var board := MissionPlanningOverlay.new()
	host.add_child(board)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	var init_ok: bool = board.initialize_board("op_frostline_relay", mgr, level, player, prog, reg)
	board.toggle_board(true)
	board.cycle_insertion_window()
	var win_next: String = board.cycle_insertion_window()
	var pinned: bool = board.toggle_primary_poi()
	var sel_res: Dictionary = board.loadout_panel.try_select_loadout("s90_whisper", "762_subsonic", "optic_ffp_4_16")
	await tree.process_frame

	var rd: Dictionary = board.recon_planner.evaluate_readiness()
	var has_synergy: bool = false
	for adv: String in rd.get("advisories", []):
		if adv.begins_with("SYNERGY"):
			has_synergy = true
			break

	if init_ok and board.planning_open and not win_next.is_empty() and pinned and bool(sel_res.get("ok", false)) and has_synergy:
		passed += 1
	else:
		failed += 1
		errors.append("MissionPlanningOverlay initialization, window/POI interaction, or stealth advisory failed")

	# 2. Confirm deployment -> closes board, updates mission/weather, equips custom rifle & ammo onto player
	var dep_res: Dictionary = board.confirm_deployment()
	var slot: WeaponController.WeaponSlotInstance = player.weapon_controller.get_active_slot()
	var dep_ok: bool = (
		bool(dep_res.get("ok", false))
		and not board.planning_open
		and mgr.current_state == MissionManager.MissionState.ACTIVE
		and level.atmosphere_controller.current_weather_id == str(rd.get("weather_id", ""))
		and slot != null
		and slot.spec.id == "s90_whisper"
		and slot.ammo_id == "762_subsonic"
	)

	board.queue_free()
	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if dep_ok:
		passed += 1
	else:
		failed += 1
		errors.append("MissionPlanningOverlay confirm_deployment failed to apply weather or loadout onto live level/player")

	return {"passed": passed, "failed": failed, "errors": errors}
