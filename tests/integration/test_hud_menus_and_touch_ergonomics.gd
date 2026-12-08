extends RefCounted

## SceneTree integration tests for Stage 8.2: TacticalHudController cutscene hiding & dialogue subtitles,
## MainMenuAndPauseController live VSync/Quality/Palette/Audio controls & persistent Touch/Gyro profile round-trip.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 8.2 UI test"]}

	var platform := PlatformFactory.create_for_os(OS.get_name())
	platform.storage = StorageAdapter.new("user://test_8_2_saves")
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var bus := SpatialAudioBusManager.new()
	bus.ensure_buses()
	var bp := UIBreakpointManager.new()
	var snap: Dictionary = bp.evaluate_layout(Vector2(1280, 720), Rect2i(0, 0, 1280, 720), 1.0, "desktop", false, false, "kb_mouse", false)

	var hud := TacticalHudController.new()
	host.add_child(hud)
	var touch := TouchControlsOverlay.new()
	host.add_child(touch)
	var menu := MainMenuAndPauseController.new()
	host.add_child(menu)
	menu.bind_systems(platform, profiles, bus, hud, bp, touch)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	# 1. HUD live dialogue banner + cutscene hide/restore + DOPE toggle
	var solver := BallisticsSolver.new()
	var wdb := WeaponDatabase.new(); wdb.load_all()
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)
	await tree.process_frame

	hud.update_state(player, solver, solver.wind_field, snap, "Medium", "OP FROSTLINE")
	await tree.process_frame
	var wp_end: float = hud._weapon_panel.position.x + hud._weapon_panel.size.x
	var tc_start: float = hud._top_center_panel.position.x
	var tc_end: float = tc_start + hud._top_center_panel.size.x
	var vp_start: float = hud._vitals_panel.position.x
	var hud_no_overlap: bool = (hud._weapon_panel.position.x >= 0.0 and wp_end < tc_start and tc_end < vp_start)
	hud.toggle_dope_card(true)
	EventBus.dialogue_line_started.emit("c1", "OVERWATCH", "Hold steady.", 2.0)
	var sub_on: bool = hud.subtitle_active
	EventBus.cinematic_started.emit("intro", 1)
	var hidden_ok: bool = hud.is_cutscene_hidden and not hud.dope_card.visible
	EventBus.cinematic_finished.emit("intro", false)
	EventBus.dialogue_line_finished.emit("c1")
	var restored_ok: bool = not hud.is_cutscene_hidden and hud.dope_card.visible and not hud.subtitle_active

	if hud_no_overlap and sub_on and hidden_ok and restored_ok and hud.dope_card.rows.size() == 10:
		passed += 1
	else:
		failed += 1
		errors.append("TacticalHudController layout/overlap or cutscene failed: wp_end=%.1f tc=%.1f..%.1f vp=%.1f" % [wp_end, tc_start, tc_end, vp_start])

	# 2. Functional Pause/Settings menu mutations + persistent Touch/Gyro profile reload
	var init_tier: int = int(platform.quality.current_tier)
	menu.toggle_menu(true)
	menu.set_vsync_enabled(false)
	var new_tier: int = menu.cycle_quality_tier()
	var new_pal: String = menu.cycle_palette()
	var vol_db: float = menu.step_master_volume()
	var gyro_on: bool = menu.toggle_gyro_ads()
	var t_scale: float = menu.step_touch_scale()
	var t_op: float = menu.step_touch_opacity()

	var fresh_adapter := InputAdapter.new()
	var reload_res: Dictionary = profiles.load_profile(platform.storage, fresh_adapter)

	var menu_ok: bool = (
		menu.menu_open
		and not menu.vsync_enabled
		and new_tier != init_tier
		and new_pal == "high_contrast"
		and vol_db < 0.0
		and gyro_on
		and reload_res.get("ok", false)
		and fresh_adapter.gyro_enabled
		and is_equal_approx(fresh_adapter.touch_scale, t_scale)
		and is_equal_approx(fresh_adapter.touch_opacity, t_op)
		and is_equal_approx(touch.modulate.a, t_op)
	)

	player.queue_free()
	hud.queue_free()
	touch.queue_free()
	menu.queue_free()
	await tree.process_frame
	await tree.process_frame

	if menu_ok:
		passed += 1
	else:
		failed += 1
		errors.append("MainMenuAndPauseController controls or persistent Touch/Gyro reload failed")

	return {"passed": passed, "failed": failed, "errors": errors}
