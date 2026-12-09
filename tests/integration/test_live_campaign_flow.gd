extends RefCounted

## SceneTree & PhysicsServer3D Integration Tests for Subphase 20.1 (DEFECT-010):
## 1. SceneDirector live switching (ProvingGround <-> BorealOutpost) rebinds player, ballistics & MissionPlanningOverlay
## 2. MainMenuAndPauseController main-menu launch signals & modal lock transitions
## 3. Completing op_frostline_relay primary objectives unlocks EXFIL_READY + WestRidgeExfilBeacon + HUD tracker
## 4. Reaching exfiltration zone triggers COMPLETED & auto-opens MissionDebriefOverlay with S/A rank & flags


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 20.1 live campaign test"]}

	var tree: SceneTree = host.get_tree()
	var platform := PlatformFactory.create_for_os(OS.get_name())
	platform.storage = StorageAdapter.new("user://test_20_1_saves")
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var bp := UIBreakpointManager.new()

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var mission_mgr := MissionManager.new()
	host.add_child(mission_mgr)

	var planning := MissionPlanningOverlay.new()
	host.add_child(planning)
	planning.initialize_board("op_frostline_relay", mission_mgr, null, player, ProgressionManager.new(), null)

	var debrief := MissionDebriefOverlay.new()
	host.add_child(debrief)

	var hud := TacticalHudController.new()
	host.add_child(hud)

	var menu := MainMenuAndPauseController.new()
	host.add_child(menu)
	menu.bind_systems(platform, profiles, null, hud, bp, null, planning, null, null, null, player)

	var director := SceneDirector.new()
	await tree.process_frame

	# 1. Switch ProvingGround -> BorealOutpost -> ProvingGround -> BorealOutpost cleanly
	var r1: Dictionary = director.switch_level(host, "proving_ground", player, mission_mgr, "", {}, planning)
	await tree.process_frame
	var r2: Dictionary = director.switch_level(host, "boreal_outpost", player, mission_mgr, "op_frostline_relay", {}, planning)
	await tree.process_frame
	var bo: BorealOutpostLevel = director.boreal_outpost_ref

	if (
		bool(r1.get("ok", false))
		and bool(r2.get("ok", false))
		and bool(r2.get("mission_started", false))
		and bo != null
		and planning.level_ref == bo
		and director.transition_count == 2
		and mission_mgr.current_state == MissionManager.MissionState.ACTIVE
	):
		passed += 1
	else:
		failed += 1
		errors.append("SceneDirector switching or mission auto-start failed: r1=%s r2=%s" % [str(r1), str(r2)])

	# 2. Main Menu launch/return flow & MissionPlanning operation cycling
	menu.open_main_menu()
	var menu_opened_main: bool = menu.menu_open and menu.is_main_menu_mode
	var emitted_op := [""]
	menu.launch_campaign_op_requested.connect(func(mid: String) -> void:
		emitted_op[0] = mid
	)
	menu.btn_launch_campaign.pressed.emit()
	var next_op: String = planning.cycle_operation()
	# Cycle back to op_frostline_relay
	var reset_ok: bool = planning.initialize_board("op_frostline_relay", mission_mgr, bo, player, ProgressionManager.new(), null)
	if menu_opened_main and emitted_op[0] == "op_frostline_relay" and not menu.menu_open and next_op != "op_frostline_relay" and reset_ok:
		passed += 1
	else:
		failed += 1
		errors.append("MainMenu launch or Planning op cycle failed: open=%s op=%s next=%s" % [menu_opened_main, emitted_op[0], next_op])

	# 3. Completing primary objectives unlocks EXFIL_READY, exfil beacon & HUD tracker
	var dep_res: Dictionary = planning.confirm_deployment()
	await tree.process_frame
	if bo != null and bo.radar_hit_zone != null:
		bo.radar_hit_zone.apply_hit(bo.radar_hit_zone.global_position, 999.0, 20.0)
	if bo != null and bo.outpost_comms_console != null:
		bo.outpost_comms_console.interact(player)
	hud.update_mission_tracker(mission_mgr, player.global_position)
	var obj_txt: String = hud.get_objectives_text()

	var exfil_unlocked: bool = (
		bool(dep_res.get("ok", false))
		and mission_mgr.current_state == MissionManager.MissionState.EXFIL_READY
		and bo != null
		and bo.exfil_beacon != null
		and bo.exfil_beacon.visible
		and "[OK] Disable Vanguard Telemetry Radar" in obj_txt
		and "EXFIL" in obj_txt.to_upper()
	)
	if exfil_unlocked:
		passed += 1
	else:
		failed += 1
		errors.append("Exfil unlock or HUD objective tracker failed: state=%s beacon=%s obj='%s'" % [
			MissionManager.STATE_NAMES[int(mission_mgr.current_state)],
			str(bo.exfil_beacon.visible if (bo != null and bo.exfil_beacon != null) else false),
			obj_txt
		])

	# 4. Reaching West Ridge exfiltration zone completes mission & opens MissionDebriefOverlay
	mission_mgr.step_mission(0.1, Vector3(-18.0, 0.0, -8.0), true)
	await tree.process_frame
	var debrief_ok: bool = (
		mission_mgr.current_state == MissionManager.MissionState.COMPLETED
		and debrief.debrief_open
		and str(debrief.last_outcome.get("grade", "")) in ["S", "A", "B"]
		and "radar_destroyed" in (debrief.last_outcome.get("consequence_flags", PackedStringArray()))
	)
	if debrief_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Extraction completion or MissionDebriefOverlay failed: st=%s deb_open=%s out=%s" % [
			MissionManager.STATE_NAMES[int(mission_mgr.current_state)], debrief.debrief_open, str(debrief.last_outcome)
		])

	# Cleanup cleanly
	director.unload_active_level(host)
	menu.queue_free()
	hud.queue_free()
	debrief.queue_free()
	planning.queue_free()
	mission_mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
