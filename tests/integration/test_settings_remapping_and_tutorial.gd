extends RefCounted

## SceneTree Integration Tests for Subphase 23.2:
## 1. SettingsControlsOverlay conflict-safe keybind remapping + ESC cancel + InputProfileManager persistence + defaults reset.
## 2. Live Sensitivity, Invert-Y, Base FOV (PlayerCameraRig), AudioServer bus volumes & BulletFollowCamera policy + persistence.
## 3. Full 6-stage SniperTutorialController playthrough in ProvingGroundLevel + XP award + clean completion.
## 4. MainMenuAndPauseController integration buttons (Settings & Guided Tutorial launch).


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 23.2 settings/tutorial test"]}

	var tree: SceneTree = host.get_tree()
	var plat: PlatformAdapterBase = PlatformFactory.create_for_os("Windows")
	var test_dir: String = "user://test_subphase_23_2_%d" % Time.get_ticks_usec()
	plat.storage.base_dir = test_dir
	plat.storage.ensure_dir()

	var ipm := InputProfileManager.new()
	ipm.apply_defaults()
	var bus_mgr := SpatialAudioBusManager.new()
	bus_mgr.ensure_buses()
	var bp := UIBreakpointManager.new()
	var acc_prof := AccessibilityProfile.new()
	var director := SceneDirector.new()
	var mgr := MissionManager.new()
	host.add_child(mgr)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)
	director.switch_level(host, "proving_ground", player, mgr)
	await tree.process_frame

	var bfc := BulletFollowCamera.new()
	host.add_child(bfc)
	var hud := TacticalHudController.new()
	host.add_child(hud)

	var settings := SettingsControlsOverlay.new()
	host.add_child(settings)
	settings.bind_systems(plat, ipm, bus_mgr, bp, player, null, hud, acc_prof, bfc)
	settings.toggle_overlay(true)

	# 1. Conflict-safe keybind capture & persistence
	settings.begin_rebind("interact")
	var kev_esc := InputEventKey.new()
	kev_esc.keycode = KEY_ESCAPE
	kev_esc.pressed = true
	var esc_res: Dictionary = settings.handle_capture_event(kev_esc)
	var esc_ok: bool = bool(esc_res.get("handled", false)) and bool(esc_res.get("cancelled", false)) and settings.listening_action.is_empty()

	settings.begin_rebind("interact")
	var kev_r := InputEventKey.new()
	kev_r.keycode = KEY_R
	kev_r.pressed = true
	var r_res: Dictionary = settings.handle_capture_event(kev_r)
	var reload_conflict_cleared: bool = true
	for ev: InputEvent in InputMap.action_get_events("reload"):
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_R:
			reload_conflict_cleared = false
	var interact_bound_r: bool = false
	for ev2: InputEvent in InputMap.action_get_events("interact"):
		if ev2 is InputEventKey and (ev2 as InputEventKey).keycode == KEY_R:
			interact_bound_r = true

	# Verify persistence across fresh InputProfileManager load
	var ipm2 := InputProfileManager.new()
	var plat2: PlatformAdapterBase = PlatformFactory.create_for_os("Windows")
	plat2.storage.base_dir = test_dir
	ipm2.load_profile(plat2.storage, plat2.input)
	var persisted_r: bool = false
	for ev3: InputEvent in InputMap.action_get_events("interact"):
		if ev3 is InputEventKey and (ev3 as InputEventKey).keycode == KEY_R:
			persisted_r = true

	settings.restore_all_defaults()
	var restored_f: bool = false
	for ev4: InputEvent in InputMap.action_get_events("interact"):
		if ev4 is InputEventKey and (ev4 as InputEventKey).keycode == KEY_F:
			restored_f = true

	if esc_ok and bool(r_res.get("handled", false)) and str(r_res.get("conflict_cleared", "")) == "reload" and reload_conflict_cleared and interact_bound_r and persisted_r and restored_f:
		passed += 1
	else:
		failed += 1
		errors.append("Keybind remapping/conflict/persistence failed: esc=%s r_res=%s cleared=%s bound=%s persisted=%s restored=%s" % [
			str(esc_ok), str(r_res), str(reload_conflict_cleared), str(interact_bound_r), str(persisted_r), str(restored_f)
		])

	# 2. Sensitivity, FOV, Audio Bus Volume & Bullet-Cam Policy + persistence
	settings.set_mouse_sensitivity(0.0044)
	settings.set_ads_sensitivity_multiplier(0.75)
	settings.set_invert_y(true)
	settings.set_base_fov_deg(85.0)
	settings.set_bus_volume_db("Music", -12.0)
	settings.set_bullet_cam_policy(BulletFollowCamera.Policy.CRITICAL_ONLY)

	var m_idx: int = AudioServer.get_bus_index("Music")
	var live_set_ok: bool = (
		is_equal_approx(plat.input.mouse_sensitivity, 0.0044)
		and is_equal_approx(plat.input.ads_sensitivity_multiplier, 0.75)
		and plat.input.invert_y
		and is_equal_approx(player._camera_rig.base_fov, 85.0)
		and is_equal_approx(player._camera_rig.camera.fov, 85.0)
		and m_idx != -1 and is_equal_approx(AudioServer.get_bus_volume_db(m_idx), -12.0)
		and bfc.policy == BulletFollowCamera.Policy.CRITICAL_ONLY
	)

	var settings2 := SettingsControlsOverlay.new()
	host.add_child(settings2)
	settings2.bind_systems(plat2, ipm2, bus_mgr, bp, player, null, hud, AccessibilityProfile.new(), bfc)
	var load_res: Dictionary = settings2.load_and_apply_saved_settings()
	var persist_set_ok: bool = bool(load_res.get("ok", false)) and is_equal_approx(settings2.base_fov_deg, 85.0) and is_equal_approx(settings2.music_volume_db, -12.0) and settings2.bullet_cam_policy == BulletFollowCamera.Policy.CRITICAL_ONLY
	settings.restore_all_defaults()

	if live_set_ok and persist_set_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Settings live/persistence check failed: live=%s persist=%s load=%s" % [str(live_set_ok), str(persist_set_ok), str(load_res)])

	# 3. 6-Stage Guided Sniper Tutorial complete walkthrough + XP award
	var prog := ProgressionManager.new()
	var prev_prog: Variant = ServiceRegistry.get_service(&"progression_manager") if ServiceRegistry.has_service(&"progression_manager") else null
	ServiceRegistry.register_service(&"progression_manager", prog)

	var tut := SniperTutorialController.new()
	host.add_child(tut)
	tut.attach_ui_parent(host, hud)
	var tut_started: bool = tut.start_tutorial(player, hud)

	# Stage 1 -> Movement & Stance
	player.position += Vector3(2.0, 0.0, 0.0)
	player.request_stance(PlayerController.Stance.CROUCHING)
	tut.step_tutorial(0.1, player)
	var s2_ok: bool = (tut.current_step == SniperTutorialController.Step.BINOCULAR_RECON)

	# Stage 2 -> Binocular Recon
	EventBus.target_spotted.emit("SteelTarget_200m", Vector3(0.0, 1.0, -200.0), 200.0)
	tut.step_tutorial(0.1, player)
	var s3_ok: bool = (tut.current_step == SniperTutorialController.Step.OPTIC_ZERO_WIND)

	# Stage 3 -> Optic Zero / Wind calibration
	player.weapon_controller.optic_controller.cycle_zero_distance(1)
	tut.step_tutorial(0.1, player)
	var s4_ok: bool = (tut.current_step == SniperTutorialController.Step.BREATH_STABILITY)

	# Stage 4 -> Breath control stability
	player.is_holding_breath = true
	tut.step_tutorial(0.35, player)
	player.is_holding_breath = false
	var s5_ok: bool = (tut.current_step == SniperTutorialController.Step.PRECISION_ELIMINATION)

	# Stage 5 -> Precision target impact >= 100 m
	EventBus.projectile_impacted.emit({"is_target_hit": true, "distance_m": 200.0, "zone": "TORSO"})
	tut.step_tutorial(0.1, player)
	var s6_ok: bool = (tut.current_step == SniperTutorialController.Step.WEAPONS_AND_AMMO)

	# Stage 6 -> Switch weapon slot & cycle ammo
	player.weapon_controller.equip_loadout(["mr762_talon", "p9c_kestrel"])
	player.weapon_controller.switch_slot(1)
	tut.step_tutorial(0.05, player)
	player.weapon_controller.switch_slot(0)
	player.weapon_controller.cycle_ammo_type()
	tut.step_tutorial(0.1, player)

	if tut_started and s2_ok and s3_ok and s4_ok and s5_ok and s6_ok and not tut.tutorial_active and tut.completed_runs == 1 and prog.xp >= 80:
		passed += 1
	else:
		failed += 1
		errors.append("Guided tutorial walkthrough failed: start=%s steps=%s,%s,%s,%s,%s active=%s runs=%d xp=%d" % [
			str(tut_started), str(s2_ok), str(s3_ok), str(s4_ok), str(s5_ok), str(s6_ok), str(tut.tutorial_active), tut.completed_runs, prog.xp
		])

	# 4. MainMenuAndPauseController button wiring
	var menu := MainMenuAndPauseController.new()
	host.add_child(menu)
	menu.bind_systems(plat, ipm, bus_mgr, hud, bp, null, null, null, null, null, player, null, null, null, null, settings)
	var tut_sig := [0]
	menu.launch_tutorial_requested.connect(func() -> void: tut_sig[0] += 1)
	menu.btn_launch_tutorial.pressed.emit()
	settings.toggle_overlay(false)
	menu.btn_settings.pressed.emit()
	if menu.btn_settings != null and menu.btn_launch_tutorial != null and tut_sig[0] == 1 and settings.overlay_open:
		passed += 1
	else:
		failed += 1
		errors.append("MainMenu Settings/Tutorial button wiring failed: sig=%d open=%s" % [tut_sig[0], str(settings.overlay_open)])

	# Cleanup & state restoration
	ipm.apply_defaults()
	for b_name: String in ["Master", "SFX", "Weapons", "Music", "Ambience"]:
		bus_mgr.set_bus_volume_db(b_name, 0.0)
	if prev_prog != null:
		ServiceRegistry.register_service(&"progression_manager", prev_prog)
	else:
		ServiceRegistry.unregister_service(&"progression_manager")
	director.unload_active_level(host)
	menu.queue_free()
	tut.queue_free()
	settings2.queue_free()
	settings.queue_free()
	hud.queue_free()
	bfc.queue_free()
	mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
