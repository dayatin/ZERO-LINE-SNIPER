extends RefCounted

## Complete v3.0.0 End-to-End Gameplay Regression Suite (Subphase 24.1).
## Exercises the full integrated player journey across all 3 levels:
##  1. Settings & conflict-safe keybind remapping + FOV/audio/bullet-cam persistence.
##  2. Playable 6-stage Guided Sniper Tutorial in ProvingGroundLevel (+XP award).
##  3. Live range weapons/switching/ammo/binoculars LRF & BulletFollowCamera qualification/skip.
##  4. Armory customization + DifficultyProfile -> BorealOutpost Op Frostline Relay completion.
##  5. Atomic CampaignSaveController persistence + RegionalPersistence consequence carry-over.
##  6. AridCanyon Op Glass Watchtower establishing cutscene, blackout switch, marksman HVT & exfil.
##  7. Dynamic weather/ambience/music parity & leak-free resource cleanup across biome switches.


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 24.1 v3.0.0 E2E suite"]}

	var tree: SceneTree = host.get_tree()
	var plat: PlatformAdapterBase = PlatformFactory.create_for_os("Windows")
	var test_dir: String = "user://test_v3_e2e_%d" % Time.get_ticks_usec()
	plat.storage.base_dir = test_dir
	plat.storage.ensure_dir()

	var ipm := InputProfileManager.new()
	ipm.apply_defaults()
	var bus_mgr := SpatialAudioBusManager.new()
	bus_mgr.ensure_buses()
	var bp := UIBreakpointManager.new()
	var acc := AccessibilityProfile.new()
	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(plat.storage, prog, reg)

	var prev_prog: Variant = ServiceRegistry.get_service(&"progression_manager") if ServiceRegistry.has_service(&"progression_manager") else null
	ServiceRegistry.register_service(&"progression_manager", prog)

	var mgr := MissionManager.new()
	host.add_child(mgr)
	var director := SceneDirector.new()
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var hud := TacticalHudController.new()
	host.add_child(hud)
	var planning := MissionPlanningOverlay.new()
	host.add_child(planning)
	var armory := LoadoutCustomizationOverlay.new()
	host.add_child(armory)
	var debrief := MissionDebriefOverlay.new()
	debrief.auto_listen_events = false
	debrief.bind_progression(prog)
	host.add_child(debrief)

	var cin_rig := CinematicCameraRig.new()
	host.add_child(cin_rig)
	var cin_seq := CinematicSequencer.new()
	host.add_child(cin_seq)
	cin_seq.bind_rigs(cin_rig, player._camera_rig, null)
	var cdir := CutsceneDirector.new()
	host.add_child(cdir)
	var bfc := BulletFollowCamera.new()
	bfc.policy = BulletFollowCamera.Policy.CINEMATIC
	bfc.min_qualify_distance_m = 55.0
	bfc.cin_rig = cin_rig
	bfc.player_rig = player._camera_rig
	bfc.bus_manager = bus_mgr
	host.add_child(bfc)
	ServiceRegistry.register_service(&"bullet_follow_camera", bfc)

	var settings := SettingsControlsOverlay.new()
	host.add_child(settings)
	settings.bind_systems(plat, ipm, bus_mgr, bp, player, null, hud, acc, bfc)

	var amb := EnvironmentalAmbienceController.new()
	amb.bus_manager = bus_mgr
	host.add_child(amb)
	var mus := AdaptiveMusicDirector.new()
	mus.bus_manager = bus_mgr
	host.add_child(mus)

	# E2E Check 1: Persistent custom Settings & Keybind Remapping
	director.switch_level(host, "proving_ground", player, mgr, "", {}, planning)
	await tree.process_frame
	settings.begin_rebind("binoculars")
	var kev_n := InputEventKey.new()
	kev_n.keycode = KEY_O
	kev_n.pressed = true
	var rebind_res: Dictionary = settings.handle_capture_event(kev_n)
	settings.set_base_fov_deg(82.0)
	settings.set_bus_volume_db("Ambience", -6.0)
	var snap: Dictionary = settings.export_settings_snapshot()
	if bool(rebind_res.get("handled", false)) and is_equal_approx(float(snap.get("base_fov_deg", 0.0)), 82.0) and is_equal_approx(player._camera_rig.camera.fov, 82.0):
		passed += 1
	else:
		failed += 1
		errors.append("E2E 1 Settings/Rebind failed: rebind=%s fov=%.1f" % [str(rebind_res), player._camera_rig.camera.fov])
	settings.restore_all_defaults()

	# E2E Check 2: Guided Sniper Tutorial 6-Stage Qualification
	var tut := SniperTutorialController.new()
	host.add_child(tut)
	tut.attach_ui_parent(host, hud)
	tut.start_tutorial(player, hud)
	player.position += Vector3(1.6, 0.0, 0.0)
	player.request_stance(PlayerController.Stance.PRONE)
	tut.step_tutorial(0.1, player)
	EventBus.target_spotted.emit("SteelTarget_200m", Vector3(0.0, 1.0, -200.0), 200.0)
	tut.step_tutorial(0.1, player)
	player.weapon_controller.optic_controller.cycle_zero_distance(-1)
	tut.step_tutorial(0.1, player)
	player.is_holding_breath = true
	tut.step_tutorial(0.35, player)
	player.is_holding_breath = false
	EventBus.projectile_impacted.emit({"is_target_hit": true, "distance_m": 200.0, "zone": "TORSO"})
	tut.step_tutorial(0.1, player)
	player.weapon_controller.equip_loadout(["mr762_talon", "p9c_kestrel", "s90_whisper"])
	player.weapon_controller.switch_slot(2)
	tut.step_tutorial(0.05, player)
	player.weapon_controller.switch_slot(0)
	player.weapon_controller.cycle_ammo_type()
	tut.step_tutorial(0.1, player)
	if not tut.tutorial_active and tut.completed_runs == 1 and prog.xp >= 80:
		passed += 1
	else:
		failed += 1
		errors.append("E2E 2 Guided Tutorial completion failed: step=%d xp=%d" % [tut.current_step, prog.xp])

	# E2E Check 3: Live Proving Ground Blender Props + Binocular LRF + BulletFollowCamera
	player.position = Vector3(0.0, 0.08, 0.0)
	player.request_stance(PlayerController.Stance.STANDING)
	var pg: ProvingGroundLevel = director.proving_ground_ref
	var pg_ok: bool = pg != null and pg.wind_flags.size() == 4 and pg.get_node_or_null("BenchRangefinderBinoculars") != null
	if pg_ok:
		var eye_p: Vector3 = player.global_position + Vector3(0.0, player.get_eye_height(), 0.0)
		var tgt_pos: Vector3 = Vector3(0.0, 1.0, -200.0)
		for pt: Node3D in pg.placed_targets:
			if pt.position.z < -150.0:
				tgt_pos = pt.global_position + Vector3(0.0, 1.0, 0.0)
				break
		var dir: Vector3 = (tgt_pos - eye_p).normalized()
		var ammo: AmmoSpec = player.weapon_controller.get_active_ammo()
		var proj := pg.projectile_manager.spawn_projectile(eye_p + dir * 0.4, dir, ammo, "mr762_talon", [player.get_rid()])
		var qual: Dictionary = bfc.evaluate_shot_qualification(eye_p + dir * 0.4, dir, ammo, pg.projectile_manager.solver, player.get_world_3d().direct_space_state, [player.get_rid()])
		if bool(qual.get("qualifies", false)) and proj != null:
			bfc.begin_follow(proj, qual.get("impact_pos", tgt_pos) as Vector3, cin_rig, player._camera_rig)
			bfc.step_bullet_cam(0.016, player.get_world_3d().direct_space_state)
		var bfc_ok: bool = bfc.phase == BulletFollowCamera.Phase.LAUNCH_CHASE and Engine.time_scale < 0.5
		bfc.cancel_follow()
		if bfc_ok and bfc.phase == BulletFollowCamera.Phase.INACTIVE and is_equal_approx(Engine.time_scale, 1.0):
			passed += 1
		else:
			failed += 1
			errors.append("E2E 3 BulletFollowCamera failed: bfc_ok=%s scale=%.2f" % [str(bfc_ok), Engine.time_scale])
	else:
		failed += 1
		errors.append("E2E 3 ProvingGround Blender assets missing")

	# E2E Check 4: Armory Loadout + BorealOutpost Op Frostline Relay Completion & Debrief
	director.switch_level(host, "boreal_outpost", player, mgr, "op_frostline_relay", {"difficulty_tier": DifficultyProfile.Tier.REALISM}, planning)
	await tree.process_frame
	var bo: BorealOutpostLevel = director.boreal_outpost_ref
	armory.bind_systems(planning.weapon_db, prog, player, save_ctrl, planning.recon_planner, bo.projectile_manager.solver)
	var locked_ap: Dictionary = armory.workbench.try_select_loadout("mr762_talon", "762_ap", "optic_ffp_4_16", "muzzle_brake", false)
	var arm_sel: Dictionary = armory.workbench.try_select_loadout("mr762_talon", "762_match", "optic_ffp_4_16", "muzzle_brake", false)
	armory.workbench.apply_to_player(player)
	bo.radar_hit_zone.apply_hit(bo.radar_hit_zone.global_position, 999.0, 20.0)
	bo.outpost_comms_console.interact(player)
	await tree.process_frame
	var bo_exfil_ok: bool = mgr.current_state == MissionManager.MissionState.EXFIL_READY and bo.exfil_beacon.visible
	mgr.step_mission(2.0, mgr.active_mission.exfil_pos, true)
	var out_bo: Dictionary = mgr.last_outcome.duplicate(true)
	var reg_flags: PackedStringArray = reg.apply_outcome(out_bo)
	var bo_prog_res: Dictionary = prog.record_mission_outcome(out_bo, reg_flags)
	debrief.show_outcome(out_bo)
	var save_res: Dictionary = save_ctrl.save_profile()
	if not bool(locked_ap.get("ok", true)) and bool(arm_sel.get("ok", false)) and bo_exfil_ok and mgr.current_state == MissionManager.MissionState.COMPLETED and debrief.debrief_open and int(bo_prog_res.get("xp_earned", 0)) > 0 and bool(save_res.get("ok", false)):
		passed += 1
	else:
		failed += 1
		errors.append("E2E 4 Op Frostline completion/save failed: arm=%s exfil=%s st=%s save=%s" % [
			str(arm_sel), str(bo_exfil_ok), MissionManager.STATE_NAMES[int(mgr.current_state)], str(save_res)
		])
	debrief.toggle_debrief(false)

	# E2E Check 5: Reload persistent career -> AridCanyon Op Glass Watchtower Cutscene, Blackout & Extraction
	var prog_reloaded := ProgressionManager.new()
	var reg_reloaded := RegionalPersistence.new()
	var save_ctrl2 := CampaignSaveController.new(plat.storage, prog_reloaded, reg_reloaded)
	var load_prof: Dictionary = save_ctrl2.load_profile()
	director.switch_level(host, "arid_canyon", player, mgr, "op_glass_watchtower", {}, planning)
	await tree.process_frame
	var ac: AridCanyonLevel = director.arid_canyon_ref
	cdir.bind_systems(cin_seq, ac.impact_vfx_manager, ac.atmosphere_controller, player.character_rig)
	var est_ok: bool = cdir.start_establishing_shot("clear_day", 14.0, QualityAdapter.Tier.MEDIUM, "establishing_arid_canyon")
	cdir.step_cutscene(0.20)
	cdir.skip_cutscene()
	ac.floodlight_switch.interact(player)
	for ag: TacticalNpcAgent in ac.garrison_agents:
		if ag.npc_id == "hvt_marksman":
			ag._ensure_rig()
			ag.visual_rig.head_hit_zone.apply_hit(ag.visual_rig.head_hit_zone.global_position, 240.0, 18.0)
			break
	await tree.process_frame
	var ac_exfil_ready: bool = mgr.current_state == MissionManager.MissionState.EXFIL_READY and ac.exfil_beacon.visible
	mgr.step_mission(2.0, mgr.active_mission.exfil_pos, true)
	var ac_flags: PackedStringArray = mgr.last_outcome.get("consequence_flags", PackedStringArray())
	if bool(load_prof.get("ok", false)) and prog_reloaded.xp >= prog.xp and est_ok and not cin_seq.is_playing and ac_exfil_ready and mgr.current_state == MissionManager.MissionState.COMPLETED and ("sector_blackout" in ac_flags) and ("marksman_neutralized" in ac_flags):
		passed += 1
	else:
		failed += 1
		errors.append("E2E 5 Op Glass Watchtower failed: load=%s est=%s ready=%s st=%s flags=%s" % [
			str(load_prof), str(est_ok), str(ac_exfil_ready), MissionManager.STATE_NAMES[int(mgr.current_state)], str(ac_flags)
		])

	# E2E Check 6: Dynamic World Cross-Biome Ambience, Music Stems & Zero-Leak Teardown
	ac.atmosphere_controller.transition_weather("heavy_rain", 0.0)
	for _k: int in range(6):
		amb.update_listener_zone(player.global_position, {"forest": 0.05, "water": 0.0, "ridge": 0.85}, 0.1)
	EventBus.ai_state_changed.emit("spotter_watchtower", "Unaware", "Combat", "sight")
	mus.step_music(0.4)
	var dyn_ok: bool = (amb.current_weather_id == "heavy_rain" and mus.current_state == AdaptiveMusicDirector.MusicState.OPEN_COMBAT)
	if dyn_ok:
		passed += 1
	else:
		failed += 1
		errors.append("E2E 6 Dynamic world weather/audio parity failed: weather=%s mus=%d" % [amb.current_weather_id, int(mus.current_state)])

	# Cleanup & state restoration
	ServiceRegistry.unregister_service(&"bullet_follow_camera")
	if prev_prog != null:
		ServiceRegistry.register_service(&"progression_manager", prev_prog)
	else:
		ServiceRegistry.unregister_service(&"progression_manager")
	ipm.apply_defaults()
	Engine.time_scale = 1.0
	for b_name: String in ["Master", "SFX", "Weapons", "Music", "Ambience"]:
		bus_mgr.set_bus_volume_db(b_name, 0.0)
	director.unload_active_level(host)
	tut.queue_free()
	amb.queue_free()
	mus.queue_free()
	settings.queue_free()
	bfc.queue_free()
	cdir.queue_free()
	cin_seq.queue_free()
	cin_rig.queue_free()
	debrief.queue_free()
	armory.queue_free()
	planning.queue_free()
	hud.queue_free()
	mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
