extends Node3D

## Zero Line — Production Application Root (Stage 1.1)
## Wires platform adapters, adaptive quality/hysteresis, shader prewarming,
## lifecycle events, and CLI test/smoke modes.

var platform: PlatformAdapterBase
var input_profiles: InputProfileManager = InputProfileManager.new()
var pool_manager: PoolManager = PoolManager.new()
var telemetry: PerfTelemetry = PerfTelemetry.new()
var prewarmer: ShaderPrewarmer = ShaderPrewarmer.new()
var ui_breakpoints: UIBreakpointManager = UIBreakpointManager.new()

var _status_label: Label
var _prompt_label: Label
var _prompt_chip: TacticalActionChip
var _safe_container: ResponsiveSafeContainer
var _tactical_hud: TacticalHudController
var _pause_menu: MainMenuAndPauseController
var _mission_planning: MissionPlanningOverlay
var _armory_overlay: LoadoutCustomizationOverlay
var _mission_debrief: MissionDebriefOverlay
var _scene_director: SceneDirector = SceneDirector.new()
var _accessibility_panel: AccessibilityPanel
var _accessibility_profile: AccessibilityProfile = AccessibilityProfile.new()
var _shot_telemetry: ShotTelemetryRecorder
var _photo_mode: PhotoModeController
var _open_world_director: OpenWorldDirector
var _freeroam_overlay: FreeRoamOpsOverlay
var _range_director: RangeChallengeDirector
var _challenge_panel: RangeChallengePanel
var _scenario_editor_panel: ScenarioEditorPanel
var _touch_overlay: TouchControlsOverlay
var _app_mission_mgr: MissionManager
var _app_progression: ProgressionManager = ProgressionManager.new()
var _app_regional: RegionalPersistence = RegionalPersistence.new()
var _app_save_ctrl: CampaignSaveController = null
var _async_ghost_sync: AsyncGhostChallengeSync = AsyncGhostChallengeSync.new()
var _spotter_relay: SpotterCoopRelay
var _coop_session: SpotterCoopSession = null
var _bench_stage8_photo_ok: bool = false
var _bench_stage9_ghost_ok: bool = false
var _scope_overlay: ScopeOverlay
var _binoculars_overlay: BinocularsOverlay
var _last_modal_open: bool = false
var _touch_preview_forced: bool = false
var _player: PlayerController
var _proving_ground: ProvingGroundLevel
var _boreal_outpost: BorealOutpostLevel
var _arid_canyon: AridCanyonLevel
var _coastal_harbor: CoastalHarborLevel
var _subarctic_fortress: SubarcticFortressLevel
var _ambience_ctrl: EnvironmentalAmbienceController = null
var _music_director: AdaptiveMusicDirector = null
var _audio_bus_mgr: SpatialAudioBusManager = null
var _settings_overlay: SettingsControlsOverlay = null
var _tutorial_ctrl: SniperTutorialController = null
var _cin_rig: CinematicCameraRig = null
var _cin_sequencer: CinematicSequencer = null
var _cutscene_director: CutsceneDirector = null
var _bullet_follow_cam: BulletFollowCamera = null
var _cinematic_fade_rect: ColorRect = null
var _telemetry_accum: float = 0.0
var _smoke_boot: bool = false
var _skip_main_menu: bool = false
var _smoke_frames: int = 0
var _visual_baseline_dir: String = ""
var _visual_baseline_scene: String = "proving_ground"
var _visual_baseline_tag: String = "forward_plus"
var _visual_baseline_fov: float = 0.0
var _visual_baseline_view: String = ""
var _visual_baseline_frames: int = 0
var _visual_baseline_cam: Camera3D = null
var _bench_mode: bool = false
var _bench_stage_label: String = "1.6"
var _bench_out_path: String = ""
var _bench_elapsed: float = 0.0
var _bench_duration_s: float = 5.0
var _bench_frame_ms: Array[float] = []
var _bench_phase: int = 0
var _bench_enemy: CharacterVisualRig = null
var _bench_squad: SquadCoordinator = null
var _bench_ai_lod: AiLodScheduler = null
var _bench_mission: MissionManager = null
var _bench_dialogue: DialogueController = null
var _bench_save_ok: bool = false
var _bench_director: CutsceneDirector = null
var _bench_ambience: EnvironmentalAmbienceController = null
var _bench_music: AdaptiveMusicDirector = null
var _bench_stage24_scenes: Dictionary = {}
var _last_warmup_ms: float = 0.0
var recovered_from_unclean_shutdown: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()

	if "--run-tests" in args:
		set_process(false)
		_run_test_suites()
		return

	for a: String in args:
		if a == "--smoke-boot":
			_smoke_boot = true
		elif a == "--skip-main-menu":
			_skip_main_menu = true
		elif a == "--benchmark-stage1":
			_bench_mode = true
			_bench_stage_label = "1.6"
		elif a == "--benchmark-stage2" or a == "--benchmark":
			_bench_mode = true
			_bench_stage_label = "2.7"
		elif a == "--benchmark-stage3":
			_bench_mode = true
			_bench_stage_label = "3.6"
		elif a == "--benchmark-stage4":
			_bench_mode = true
			_bench_stage_label = "4.6"
		elif a == "--benchmark-stage5":
			_bench_mode = true
			_bench_stage_label = "5.6"
		elif a == "--benchmark-stage6":
			_bench_mode = true
			_bench_stage_label = "6.5"
		elif a == "--benchmark-stage7":
			_bench_mode = true
			_bench_stage_label = "7.5"
		elif a == "--benchmark-stage8":
			_bench_mode = true
			_bench_stage_label = "8.5"
		elif a == "--benchmark-stage9":
			_bench_mode = true
			_bench_stage_label = "9.4"
		elif a == "--benchmark-stage10":
			_bench_mode = true
			_bench_stage_label = "10.1"
		elif a == "--benchmark-stage24":
			_bench_mode = true
			_bench_stage_label = "24.1"
			_bench_duration_s = 60.0
		elif a.begins_with("--benchmark-duration="):
			_bench_duration_s = maxf(float(a.substr("--benchmark-duration=".length())), 3.0)
		elif a == "--no-vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		elif a.begins_with("--benchmark-out="):
			_bench_out_path = a.substr("--benchmark-out=".length())
		elif a.begins_with("--capture-visual-baseline="):
			_visual_baseline_dir = a.substr("--capture-visual-baseline=".length())
		elif a.begins_with("--baseline-scene="):
			_visual_baseline_scene = a.substr("--baseline-scene=".length())
		elif a.begins_with("--baseline-tag="):
			_visual_baseline_tag = a.substr("--baseline-tag=".length())
		elif a.begins_with("--baseline-fov="):
			_visual_baseline_fov = float(a.substr("--baseline-fov=".length()))
		elif a.begins_with("--baseline-view="):
			_visual_baseline_view = a.substr("--baseline-view=".length())

	_bootstrap_services()
	_build_bootstrap_world_and_player()
	_build_bootstrap_overlay()


func _bootstrap_services() -> void:
	platform = PlatformFactory.create_for_os(OS.get_name())
	var gpu_name: String = "headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
	var rec_tier: QualityAdapter.Tier = platform.quality.detect_recommended_tier(platform.platform_id, gpu_name)
	var profile: Dictionary = platform.quality.apply_tier(rec_tier, get_viewport(), false)

	ServiceRegistry.register_service(&"platform", platform)
	ServiceRegistry.register_service(&"input_adapter", platform.input)
	ServiceRegistry.register_service(&"input_profiles", input_profiles)
	ServiceRegistry.register_service(&"pool_manager", pool_manager)
	ServiceRegistry.register_service(&"telemetry", telemetry)
	ServiceRegistry.register_service(&"ui_breakpoints", ui_breakpoints)
	ServiceRegistry.register_service(&"progression_manager", _app_progression)
	ServiceRegistry.register_service(&"regional_persistence", _app_regional)
	_app_save_ctrl = CampaignSaveController.new(platform.storage, _app_progression, _app_regional)
	ServiceRegistry.register_service(&"campaign_save_controller", _app_save_ctrl)
	if _bench_mode:
		platform.power_governor.allow_engine_fps_cap = false

	input_profiles.load_profile(platform.storage, platform.input)
	_app_save_ctrl.load_profile()
	var prev_meta: Dictionary = platform.storage.load_slot("autosave_meta")
	if bool(prev_meta.get("ok", false)):
		var meta_dict: Dictionary = prev_meta.get("data", {}) as Dictionary
		if not bool(meta_dict.get("clean_shutdown", true)) or bool(prev_meta.get("recovered_from_backup", false)):
			recovered_from_unclean_shutdown = true
	platform.storage.save_slot("autosave_meta", {
		"last_lifecycle": "boot",
		"clean_shutdown": false,
		"tier": int(platform.quality.current_tier),
	})
	if not EventBus.input_device_changed.is_connected(_on_input_device_changed):
		EventBus.input_device_changed.connect(_on_input_device_changed)
	if not EventBus.interaction_prompt_changed.is_connected(_on_interaction_prompt_changed):
		EventBus.interaction_prompt_changed.connect(_on_interaction_prompt_changed)
	if not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)
	if not EventBus.memory_pressure_warning.is_connected(_on_memory_pressure_warning):
		EventBus.memory_pressure_warning.connect(_on_memory_pressure_warning)
	if not EventBus.projectile_impacted.is_connected(_on_app_projectile_impacted):
		EventBus.projectile_impacted.connect(_on_app_projectile_impacted)
	if not EventBus.challenge_updated.is_connected(_on_app_challenge_updated):
		EventBus.challenge_updated.connect(_on_app_challenge_updated)
	if not EventBus.mission_outcome_recorded.is_connected(_on_app_mission_outcome_recorded):
		EventBus.mission_outcome_recorded.connect(_on_app_mission_outcome_recorded)

	_audio_bus_mgr = SpatialAudioBusManager.new()
	_audio_bus_mgr.ensure_buses()
	ServiceRegistry.register_service(&"spatial_audio_bus_manager", _audio_bus_mgr)

	_ambience_ctrl = EnvironmentalAmbienceController.new()
	_ambience_ctrl.name = "AppAmbienceController"
	_ambience_ctrl.bus_manager = _audio_bus_mgr
	add_child(_ambience_ctrl)
	ServiceRegistry.register_service(&"environmental_ambience", _ambience_ctrl)

	_music_director = AdaptiveMusicDirector.new()
	_music_director.name = "AppMusicDirector"
	_music_director.bus_manager = _audio_bus_mgr
	add_child(_music_director)
	ServiceRegistry.register_service(&"adaptive_music", _music_director)

	var warm_mats: Array[Material] = []
	if _bench_stage_label in ["4.6", "5.6", "6.5", "7.5", "8.5", "9.4", "10.1"] or (not _visual_baseline_dir.is_empty() and _visual_baseline_scene == "boreal_outpost"):
		var bo_scene: PackedScene = load("res://scenes/boreal_outpost.tscn")
		_boreal_outpost = bo_scene.instantiate() as BorealOutpostLevel
		add_child(_boreal_outpost)
		_scene_director.active_level_id = "boreal_outpost"
		_scene_director.active_level_node = _boreal_outpost
		_scene_director.boreal_outpost_ref = _boreal_outpost
		warm_mats = _boreal_outpost.warmup_materials.duplicate()
	elif not _visual_baseline_dir.is_empty() and _visual_baseline_scene == "arid_canyon":
		var ac_scene: PackedScene = load("res://scenes/arid_canyon.tscn")
		_arid_canyon = ac_scene.instantiate() as AridCanyonLevel
		add_child(_arid_canyon)
		_scene_director.active_level_id = "arid_canyon"
		_scene_director.active_level_node = _arid_canyon
		_scene_director.arid_canyon_ref = _arid_canyon
		warm_mats = _arid_canyon.warmup_materials.duplicate()
	elif not _visual_baseline_dir.is_empty() and _visual_baseline_scene == "coastal_harbor":
		var ch_scene: PackedScene = load("res://scenes/coastal_harbor.tscn")
		_coastal_harbor = ch_scene.instantiate() as CoastalHarborLevel
		add_child(_coastal_harbor)
		_scene_director.active_level_id = "coastal_harbor"
		_scene_director.active_level_node = _coastal_harbor
		_scene_director.coastal_harbor_ref = _coastal_harbor
		warm_mats = _coastal_harbor.warmup_materials.duplicate()
	else:
		var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn")
		_proving_ground = pg_scene.instantiate() as ProvingGroundLevel
		add_child(_proving_ground)
		_scene_director.active_level_id = "proving_ground"
		_scene_director.active_level_node = _proving_ground
		_scene_director.proving_ground_ref = _proving_ground
		warm_mats = _proving_ground.warmup_materials.duplicate()

	var warm_res: Dictionary = prewarmer.warmup_materials(self, warm_mats)
	_last_warmup_ms = float(warm_res["duration_ms"])

	EventBus.quality_tier_changed.emit(int(rec_tier), profile["name"], profile["render_scale"])
	EventBus.shader_warmup_completed.emit(int(warm_res["compiled"]), _last_warmup_ms)


func _build_bootstrap_world_and_player() -> void:
	var player_scene: PackedScene = load("res://scenes/player_rig.tscn")
	_player = player_scene.instantiate() as PlayerController
	if _boreal_outpost != null:
		_player.global_transform = _boreal_outpost.get_player_spawn_transform()
		if _boreal_outpost.foliage_field != null:
			_boreal_outpost.foliage_field.trample_target = _player
		if _boreal_outpost.wildlife_flocks != null:
			_boreal_outpost.wildlife_flocks.disturbance_source = _player
		if _boreal_outpost.streaming_controller != null:
			_boreal_outpost.streaming_controller.viewer_node = _player
	elif _arid_canyon != null:
		_player.global_transform = _arid_canyon.get_player_spawn_transform()
		if _arid_canyon.atmosphere_controller != null:
			_arid_canyon.atmosphere_controller.precipitation_anchor = _player
		if _arid_canyon.foliage_field != null:
			_arid_canyon.foliage_field.trample_target = _player
		if _arid_canyon.wildlife_flocks != null:
			_arid_canyon.wildlife_flocks.disturbance_source = _player
		if _arid_canyon.streaming_controller != null:
			_arid_canyon.streaming_controller.viewer_node = _player
	elif _coastal_harbor != null:
		_player.global_transform = _coastal_harbor.get_player_spawn_transform()
		if _coastal_harbor.atmosphere_controller != null:
			_coastal_harbor.atmosphere_controller.precipitation_anchor = _player
		if _coastal_harbor.foliage_field != null:
			_coastal_harbor.foliage_field.trample_target = _player
		if _coastal_harbor.wildlife_flocks != null:
			_coastal_harbor.wildlife_flocks.disturbance_source = _player
		if _coastal_harbor.streaming_controller != null:
			_coastal_harbor.streaming_controller.viewer_node = _player
	else:
		_player.position = Vector3(0.0, 0.08, 0.0)
		if _proving_ground != null and _proving_ground.atmosphere_controller != null:
			_proving_ground.atmosphere_controller.precipitation_anchor = _player
	add_child(_player)


func _build_bootstrap_overlay() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	_safe_container = ResponsiveSafeContainer.new()
	canvas.add_child(_safe_container)

	var hud_box := Control.new()
	hud_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_container.add_child(hud_box)

	var panel := PanelContainer.new()
	panel.position = Vector2.ZERO
	panel.visible = false
	hud_box.add_child(panel)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", ui_breakpoints.tokens.get_font_size("body", false))
	panel.add_child(_status_label)

	_tactical_hud = TacticalHudController.new()
	hud_box.add_child(_tactical_hud)
	ServiceRegistry.register_service(&"tactical_hud", _tactical_hud)

	_prompt_chip = TacticalActionChip.new()
	_prompt_chip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_chip.offset_left = -150.0
	_prompt_chip.offset_right = 150.0
	_prompt_chip.offset_top = -96.0
	_prompt_chip.offset_bottom = -48.0
	_prompt_chip.visible = false
	_prompt_chip.configure_chip("interact", "Interact", ui_breakpoints.tokens, platform.input, platform.supports_touch, platform.input.active_glyph_family)
	hud_box.add_child(_prompt_chip)

	_prompt_label = Label.new()
	_prompt_label.visible = false
	hud_box.add_child(_prompt_label)

	_scope_overlay = ScopeOverlay.new()
	_scope_overlay.configure_pip_mode(platform.quality.pip_scope_enabled, self)
	canvas.add_child(_scope_overlay)

	_binoculars_overlay = BinocularsOverlay.new()
	canvas.add_child(_binoculars_overlay)
	ServiceRegistry.register_service(&"binoculars_overlay", _binoculars_overlay)
	if EventBus != null and not EventBus.target_spotted.is_connected(_on_target_spotted):
		EventBus.target_spotted.connect(_on_target_spotted)
	if EventBus != null and not EventBus.player_killed.is_connected(_on_player_killed):
		EventBus.player_killed.connect(_on_player_killed)

	_touch_overlay = TouchControlsOverlay.new()
	_touch_overlay.visible = platform.supports_touch or _touch_preview_forced
	canvas.add_child(_touch_overlay)

	_app_mission_mgr = MissionManager.new()
	add_child(_app_mission_mgr)

	_mission_planning = MissionPlanningOverlay.new()
	canvas.add_child(_mission_planning)
	_mission_planning.initialize_board("op_frostline_relay", _app_mission_mgr, _boreal_outpost, _player, _app_progression, _app_regional)
	ServiceRegistry.register_service(&"mission_planning", _mission_planning)
	if _app_progression != null:
		ServiceRegistry.register_service(&"progression_manager", _app_progression)

	_armory_overlay = LoadoutCustomizationOverlay.new()
	if ui_breakpoints != null and ui_breakpoints.tokens != null:
		_armory_overlay.theme = ui_breakpoints.tokens.build_godot_theme()
	canvas.add_child(_armory_overlay)
	var a_pm: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_proving_ground.projectile_manager if _proving_ground != null else null)
	_armory_overlay.bind_systems(_mission_planning.weapon_db, _app_progression, _player, _app_save_ctrl, _mission_planning.recon_planner, a_pm.solver if a_pm != null else null)
	if _app_save_ctrl != null and not _app_save_ctrl.selected_loadout.is_empty():
		var sl_d: Dictionary = _app_save_ctrl.selected_loadout
		var try_saved: Dictionary = _armory_overlay.workbench.try_select_loadout(
			str(sl_d.get("primary_weapon_id", "mr762_talon")),
			str(sl_d.get("primary_ammo_id", "762_match")),
			str(sl_d.get("primary_optic_id", "optic_ffp_4_16")),
			str(sl_d.get("primary_muzzle_id", "suppressor")),
			bool(sl_d.get("primary_bipod_attached", true))
		)
		if bool(try_saved.get("ok", false)) and _player != null:
			if sl_d.has("ghillie_id"):
				_armory_overlay.workbench.try_select_ghillie(str(sl_d.get("ghillie_id", "boreal_ghillie")))
			_armory_overlay.workbench.apply_to_player(_player)
			if _player.tactical_gear != null:
				_player.tactical_gear.from_dict(sl_d)
	_armory_overlay.loadout_applied.connect(func(_r: Dictionary) -> void:
		if _mission_planning != null and _mission_planning.loadout_panel != null:
			_mission_planning.loadout_panel.bind_inventory(_mission_planning.weapon_db, _app_progression, _mission_planning.recon_planner)
			_mission_planning._refresh_board()
	)
	ServiceRegistry.register_service(&"armory_overlay", _armory_overlay)

	_accessibility_profile.load_from_storage(platform.storage)
	ServiceRegistry.register_service(&"accessibility_profile", _accessibility_profile)

	_accessibility_panel = AccessibilityPanel.new()
	canvas.add_child(_accessibility_panel)
	_accessibility_panel.bind_systems(_accessibility_profile, platform, input_profiles, ui_breakpoints, _player, _scope_overlay, _tactical_hud)

	_shot_telemetry = ShotTelemetryRecorder.new()
	var s_pm: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_proving_ground.projectile_manager if _proving_ground != null else null)
	var s_wdb: WeaponDatabase = _player.weapon_controller.database if (_player != null and _player.weapon_controller != null) else null
	_shot_telemetry.bind_ballistics(s_pm.solver if s_pm != null else null, s_wdb)
	canvas.add_child(_shot_telemetry)
	ServiceRegistry.register_service(&"shot_telemetry", _shot_telemetry)

	_photo_mode = PhotoModeController.new()
	canvas.add_child(_photo_mode)
	ServiceRegistry.register_service(&"photo_mode", _photo_mode)

	_open_world_director = OpenWorldDirector.new()
	add_child(_open_world_director)
	_open_world_director.bind_world_systems(
		_boreal_outpost.atmosphere_controller if _boreal_outpost != null else null,
		_boreal_outpost.streaming_controller if _boreal_outpost != null else null,
		null
	)
	ServiceRegistry.register_service(&"open_world_director", _open_world_director)

	_freeroam_overlay = FreeRoamOpsOverlay.new()
	canvas.add_child(_freeroam_overlay)
	_freeroam_overlay.bind_systems(_open_world_director, _app_mission_mgr, _boreal_outpost, _player)

	_range_director = RangeChallengeDirector.new()
	add_child(_range_director)
	_range_director.bind_storage(platform.storage)
	if _proving_ground != null:
		_range_director.bind_proving_ground(_proving_ground)
	ServiceRegistry.register_service(&"range_challenges", _range_director)

	_spotter_relay = SpotterCoopRelay.new()
	add_child(_spotter_relay)
	_coop_session = SpotterCoopSession.new()
	_coop_session.name = "AppCoopSpotterSession"
	add_child(_coop_session)
	_spotter_relay.coop_session = _coop_session
	_coop_session.session_state_changed.connect(func(_st: String, _pc: int, detail: String) -> void:
		if _tactical_hud != null:
			_tactical_hud.set_coop_state(_coop_session.get_status_summary(), _coop_session.active_peer_pins)
			if not detail.is_empty() and _st != "OFFLINE":
				_tactical_hud.show_progression_toast("CO-OP SPOTTER", detail)
	)
	_coop_session.peer_target_pin_received.connect(func(pin: Dictionary) -> void:
		if _tactical_hud != null:
			_tactical_hud.set_coop_state(_coop_session.get_status_summary(), _coop_session.active_peer_pins)
			_tactical_hud.show_progression_toast("SPOTTER PIN: %s" % str(pin.get("target_name", "TARGET")), "%.0f m | %s" % [float(pin.get("distance_m", 0.0)), str(pin.get("callsign", "Spotter"))])
	)
	_coop_session.peer_dope_callout_received.connect(func(callout: Dictionary) -> void:
		if EventBus != null:
			EventBus.spotter_callout_received.emit(
				str(callout.get("callsign", "Spotter")),
				float(callout.get("range_m", 0.0)),
				float(callout.get("elev_mil", 0.0)),
				float(callout.get("wind_mil", 0.0)),
				str(callout.get("note", ""))
			)
		if _tactical_hud != null:
			_tactical_hud.show_progression_toast("SPOTTER DOPE [%s]" % str(callout.get("callsign", "Spotter")), str(callout.get("note", "")))
	)
	ServiceRegistry.register_service(&"async_ghost_sync", _async_ghost_sync)
	ServiceRegistry.register_service(&"spotter_relay", _spotter_relay)
	ServiceRegistry.register_service(&"coop_session", _coop_session)

	_challenge_panel = RangeChallengePanel.new()
	canvas.add_child(_challenge_panel)
	_challenge_panel.ghost_sync = _async_ghost_sync
	_challenge_panel.bind_director(_range_director)

	_scenario_editor_panel = ScenarioEditorPanel.new()
	canvas.add_child(_scenario_editor_panel)
	_scenario_editor_panel.bind_systems(platform.storage, _app_mission_mgr, _boreal_outpost)
	ServiceRegistry.register_service(&"scenario_editor", _scenario_editor_panel)

	_pause_menu = MainMenuAndPauseController.new()
	canvas.add_child(_pause_menu)

	_cin_rig = CinematicCameraRig.new()
	_cin_rig.name = "AppCinCameraRig"
	add_child(_cin_rig)
	_cin_sequencer = CinematicSequencer.new()
	_cin_sequencer.name = "AppCinSequencer"
	add_child(_cin_sequencer)
	_cin_sequencer.bind_rigs(_cin_rig, _player._camera_rig if _player != null else null, null)
	_cutscene_director = CutsceneDirector.new()
	_cutscene_director.name = "AppCutsceneDirector"
	_cutscene_director.restore_atmosphere_on_finish = false
	add_child(_cutscene_director)
	_bind_cutscene_director_to_active_level()
	if _player != null and _player.tactical_gear != null:
		_player.tactical_gear.current_biome_id = "boreal_alpine"
		_player.tactical_gear.clear_deployed_gadgets()
		_player.tactical_gear.replenish_gadgets()
	ServiceRegistry.register_service(&"cutscene_director", _cutscene_director)

	_bullet_follow_cam = BulletFollowCamera.new()
	_bullet_follow_cam.name = "AppBulletFollowCamera"
	_bullet_follow_cam.policy = BulletFollowCamera.Policy.CINEMATIC
	_bullet_follow_cam.min_qualify_distance_m = 85.0
	_bullet_follow_cam.cin_rig = _cin_rig
	_bullet_follow_cam.player_rig = _player._camera_rig if _player != null else null
	_bullet_follow_cam.bus_manager = _audio_bus_mgr
	add_child(_bullet_follow_cam)
	ServiceRegistry.register_service(&"bullet_follow_camera", _bullet_follow_cam)

	_settings_overlay = SettingsControlsOverlay.new()
	canvas.add_child(_settings_overlay)
	_settings_overlay.bind_systems(platform, input_profiles, _audio_bus_mgr, ui_breakpoints, _player, _scope_overlay, _tactical_hud, _accessibility_profile, _bullet_follow_cam)
	_settings_overlay.load_and_apply_saved_settings()
	_settings_overlay.overlay_closed.connect(func() -> void: sync_mouse_capture_mode())
	_settings_overlay.settings_changed.connect(func(_snap: Dictionary) -> void:
		if _pause_menu != null:
			_pause_menu._sync_labels()
	)
	ServiceRegistry.register_service(&"settings_overlay", _settings_overlay)

	_tutorial_ctrl = SniperTutorialController.new()
	_tutorial_ctrl.name = "AppSniperTutorial"
	add_child(_tutorial_ctrl)
	_tutorial_ctrl.attach_ui_parent(canvas, _tactical_hud)
	ServiceRegistry.register_service(&"sniper_tutorial", _tutorial_ctrl)

	_pause_menu.bind_systems(platform, input_profiles, _audio_bus_mgr, _tactical_hud, ui_breakpoints, _touch_overlay, _mission_planning, _accessibility_panel, _shot_telemetry, _photo_mode, _player, _freeroam_overlay, _challenge_panel, _scenario_editor_panel, _armory_overlay, _settings_overlay, _coop_session)
	_pause_menu.bind_progression(_app_progression)
	ServiceRegistry.register_service(&"pause_menu", _pause_menu)

	_mission_debrief = MissionDebriefOverlay.new()
	_mission_debrief.auto_listen_events = false
	_mission_debrief.bind_progression(_app_progression)
	if ui_breakpoints != null and ui_breakpoints.tokens != null:
		_mission_debrief.theme = ui_breakpoints.tokens.build_godot_theme()
	canvas.add_child(_mission_debrief)
	ServiceRegistry.register_service(&"mission_debrief", _mission_debrief)

	_cinematic_fade_rect = ColorRect.new()
	_cinematic_fade_rect.name = "AppCinematicFadeRect"
	_cinematic_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cinematic_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinematic_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	canvas.add_child(_cinematic_fade_rect)

	_pause_menu.launch_proving_ground_requested.connect(func() -> void: switch_to_proving_ground())
	_pause_menu.launch_tutorial_requested.connect(func() -> void: start_guided_tutorial())
	_pause_menu.launch_campaign_op_requested.connect(func(mid: String) -> void: deploy_to_campaign_op(mid))
	_pause_menu.return_to_main_menu_requested.connect(func() -> void: sync_mouse_capture_mode())
	_mission_planning.deployment_confirmed.connect(_on_planning_deployment_confirmed)
	_mission_debrief.replay_requested.connect(func(mid: String) -> void: deploy_to_campaign_op(mid))
	_mission_debrief.planning_requested.connect(func() -> void:
		if _mission_planning != null:
			_mission_planning.toggle_board(true)
			sync_mouse_capture_mode()
	)
	_mission_debrief.main_menu_requested.connect(func() -> void:
		if _pause_menu != null:
			_pause_menu.open_main_menu()
			sync_mouse_capture_mode()
	)

	if DisplayServer.get_name() != "headless" and get_viewport() != null and not get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.connect(_update_responsive_layout)

	_update_responsive_layout()
	_refresh_overlay()
	if not is_cli_automated_mode() and not _skip_main_menu:
		_pause_menu.open_main_menu()
	sync_mouse_capture_mode()


func _cancel_active_cinematics() -> void:
	if _bullet_follow_cam != null and _bullet_follow_cam.phase != BulletFollowCamera.Phase.INACTIVE:
		_bullet_follow_cam.cancel_follow()
	if _cutscene_director != null and _cutscene_director.sequencer != null and _cutscene_director.sequencer.is_playing:
		_cutscene_director.skip_cutscene()
	Engine.time_scale = 1.0


func _bind_cutscene_director_to_active_level() -> void:
	if _cutscene_director == null or _cin_sequencer == null:
		return
	var act_vfx: ImpactVfxManager = null
	var act_atmo: AtmosphereController = null
	if _boreal_outpost != null:
		act_vfx = _boreal_outpost.impact_vfx_manager
		act_atmo = _boreal_outpost.atmosphere_controller
	elif _arid_canyon != null:
		act_vfx = _arid_canyon.impact_vfx_manager
		act_atmo = _arid_canyon.atmosphere_controller
	elif _coastal_harbor != null:
		act_vfx = _coastal_harbor.impact_vfx_manager
		act_atmo = _coastal_harbor.atmosphere_controller
	elif _subarctic_fortress != null:
		act_vfx = _subarctic_fortress.impact_vfx_manager
		act_atmo = _subarctic_fortress.atmosphere_controller
	elif _proving_ground != null:
		act_vfx = _proving_ground.impact_vfx_manager
		act_atmo = _proving_ground.atmosphere_controller
	var p_rig: PlayerCameraRig = _player._camera_rig if _player != null else null
	_cin_sequencer.bind_rigs(_cin_rig, p_rig, null)
	if _bullet_follow_cam != null:
		_bullet_follow_cam.cin_rig = _cin_rig
		_bullet_follow_cam.player_rig = p_rig
	_cutscene_director.bind_systems(_cin_sequencer, act_vfx, act_atmo, _player.character_rig if _player != null else null)


func set_bullet_cam_policy(new_policy: int) -> void:
	if _bullet_follow_cam != null:
		_bullet_follow_cam.policy = clampi(new_policy, BulletFollowCamera.Policy.OFF, BulletFollowCamera.Policy.CINEMATIC) as BulletFollowCamera.Policy


func cycle_bullet_cam_policy() -> int:
	if _bullet_follow_cam == null:
		return BulletFollowCamera.Policy.OFF
	var nxt: int = (int(_bullet_follow_cam.policy) + 1) % 3
	set_bullet_cam_policy(nxt)
	var names := ["OFF", "CRITICAL ONLY", "CINEMATIC"]
	if _tactical_hud != null:
		_tactical_hud.show_progression_toast("BULLET CAM: %s" % names[nxt], "F6 to cycle policy | Space / Esc to skip")
	return nxt


func switch_to_proving_ground() -> Dictionary:
	_cancel_active_cinematics()
	var res: Dictionary = _scene_director.switch_level(
		self,
		"proving_ground",
		_player,
		_app_mission_mgr,
		"",
		{},
		_mission_planning,
		_open_world_director,
		_range_director,
		_scenario_editor_panel,
		_shot_telemetry,
		_freeroam_overlay,
		prewarmer
	)
	_proving_ground = _scene_director.proving_ground_ref
	_boreal_outpost = _scene_director.boreal_outpost_ref
	_arid_canyon = _scene_director.arid_canyon_ref
	_coastal_harbor = _scene_director.coastal_harbor_ref
	_bind_cutscene_director_to_active_level()
	if _player != null and _player.tactical_gear != null:
		_player.tactical_gear.current_biome_id = "boreal_alpine"
		_player.tactical_gear.clear_deployed_gadgets()
		_player.tactical_gear.replenish_gadgets()
	if _ambience_ctrl != null:
		_ambience_ctrl.set_environment_state("clear_day", false)
	if _tactical_hud != null:
		_tactical_hud.difficulty_assists_enabled = true
	_refresh_overlay()
	sync_mouse_capture_mode()
	return res


func start_guided_tutorial() -> bool:
	if _proving_ground == null:
		switch_to_proving_ground()
	if _player != null:
		_player.position = Vector3(0.0, 0.08, 0.0)
	if _tutorial_ctrl == null:
		return false
	var ok: bool = _tutorial_ctrl.start_tutorial(_player, _tactical_hud)
	sync_mouse_capture_mode()
	return ok


func deploy_to_campaign_op(mission_id: String = "op_frostline_relay", planning_env: Dictionary = {}) -> Dictionary:
	_cancel_active_cinematics()
	if _tutorial_ctrl != null and _tutorial_ctrl.tutorial_active:
		_tutorial_ctrl.cancel_tutorial()
	var tgt_level: String = "subarctic_fortress" if mission_id == "op_iron_blizzard" else ("coastal_harbor" if mission_id == "op_cold_tide" else ("arid_canyon" if mission_id == "op_glass_watchtower" else "boreal_outpost"))
	var res: Dictionary = _scene_director.switch_level(
		self,
		tgt_level,
		_player,
		_app_mission_mgr,
		mission_id,
		planning_env,
		_mission_planning,
		_open_world_director,
		_range_director,
		_scenario_editor_panel,
		_shot_telemetry,
		_freeroam_overlay,
		prewarmer
	)
	_proving_ground = _scene_director.proving_ground_ref
	_boreal_outpost = _scene_director.boreal_outpost_ref
	_arid_canyon = _scene_director.arid_canyon_ref
	_coastal_harbor = _scene_director.coastal_harbor_ref
	_subarctic_fortress = _scene_director.subarctic_fortress_ref
	_bind_cutscene_director_to_active_level()
	var active_atmo: AtmosphereController = _boreal_outpost.atmosphere_controller if _boreal_outpost != null else (_arid_canyon.atmosphere_controller if _arid_canyon != null else (_coastal_harbor.atmosphere_controller if _coastal_harbor != null else (_subarctic_fortress.atmosphere_controller if _subarctic_fortress != null else null)))
	if _player != null and _player.tactical_gear != null:
		_player.tactical_gear.current_biome_id = "subarctic_snow" if tgt_level == "subarctic_fortress" else (tgt_level if (tgt_level == "arid_canyon" or tgt_level == "coastal_harbor") else "boreal_alpine")
		_player.tactical_gear.clear_deployed_gadgets()
		_player.tactical_gear.replenish_gadgets()
	if _ambience_ctrl != null and active_atmo != null:
		_ambience_ctrl.set_environment_state(active_atmo.current_weather_id, false)
	if _tactical_hud != null and _app_mission_mgr != null:
		_tactical_hud.difficulty_assists_enabled = bool(DifficultyProfile.get_spec(_app_mission_mgr.difficulty_tier).get("hud_assists", true))
	if not is_cli_automated_mode() and _cutscene_director != null:
		var est_seq: String = "establishing_coastal_harbor" if tgt_level == "coastal_harbor" else ("establishing_arid_canyon" if tgt_level == "arid_canyon" else "establishing_boreal_valley")
		var w_id: String = active_atmo.current_weather_id if active_atmo != null else ""
		var tod_h: float = active_atmo.time_of_day_hours if active_atmo != null else -1.0
		var q_tier: int = int(platform.quality.current_tier) if platform != null else QualityAdapter.Tier.MEDIUM
		_cutscene_director.start_establishing_shot(w_id, tod_h, q_tier, est_seq)
	_refresh_overlay()
	sync_mouse_capture_mode()
	return res


func _on_planning_deployment_confirmed(plan_res: Dictionary) -> void:
	var m_id: String = str(plan_res.get("mission_id", "op_frostline_relay"))
	var need_canyon: bool = (m_id == "op_glass_watchtower")
	var need_coastal: bool = (m_id == "op_cold_tide")
	var need_subarctic: bool = (m_id == "op_iron_blizzard")
	if (need_subarctic and _subarctic_fortress == null) or (need_coastal and _coastal_harbor == null) or (need_canyon and _arid_canyon == null) or (not need_canyon and not need_coastal and not need_subarctic and _boreal_outpost == null):
		deploy_to_campaign_op(m_id, plan_res)
	elif _app_mission_mgr != null:
		var m_sp: MissionSpec = plan_res.get("mission_spec", null) as MissionSpec
		var diff_t: int = int(plan_res.get("difficulty_tier", DifficultyProfile.Tier.VETERAN))
		_app_mission_mgr.set_difficulty_tier(diff_t)
		if _subarctic_fortress != null:
			_subarctic_fortress.setup_live_garrison(m_sp, _player, diff_t)
		elif _coastal_harbor != null:
			_coastal_harbor.setup_live_garrison(m_sp, _player, diff_t)
		elif _arid_canyon != null:
			_arid_canyon.setup_live_garrison(m_sp, _player, diff_t)
		elif _boreal_outpost != null:
			_boreal_outpost.setup_live_garrison(m_sp, _player, diff_t)
	if _player != null and _player.weapon_controller != null:
		var p_wid: String = str(plan_res.get("primary_weapon_id", "mr762_talon"))
		var s_wid: String = str(plan_res.get("sidearm_weapon_id", "p9c_kestrel"))
		_player.weapon_controller.equip_loadout([p_wid, s_wid])
		_player.weapon_controller.apply_armory_configuration(
			str(plan_res.get("primary_ammo_id", "762_match")),
			str(plan_res.get("primary_optic_id", "optic_ffp_4_16")),
			str(plan_res.get("primary_muzzle_id", "suppressor")),
			bool(plan_res.get("primary_bipod_attached", true)),
			0
		)
	if _tactical_hud != null and _app_mission_mgr != null:
		_tactical_hud.difficulty_assists_enabled = bool(DifficultyProfile.get_spec(_app_mission_mgr.difficulty_tier).get("hud_assists", true))
	_refresh_overlay()
	sync_mouse_capture_mode()


func is_cli_automated_mode() -> bool:
	return _smoke_boot or _bench_mode or not _visual_baseline_dir.is_empty() or DisplayServer.get_name() == "headless"


func is_any_modal_open() -> bool:
	if _pause_menu != null and _pause_menu.menu_open:
		return true
	if _mission_planning != null and _mission_planning.planning_open:
		return true
	if _armory_overlay != null and _armory_overlay.overlay_open:
		return true
	if _accessibility_panel != null and _accessibility_panel.panel_open:
		return true
	if _settings_overlay != null and _settings_overlay.overlay_open:
		return true
	if _shot_telemetry != null and _shot_telemetry.debrief_open:
		return true
	if _freeroam_overlay != null and _freeroam_overlay.overlay_open:
		return true
	if _challenge_panel != null and _challenge_panel.panel_open:
		return true
	if _scenario_editor_panel != null and _scenario_editor_panel.panel_open:
		return true
	if _mission_debrief != null and _mission_debrief.debrief_open:
		return true
	if _photo_mode != null and _photo_mode.active:
		return true
	return false


func sync_mouse_capture_mode(force_release: bool = false) -> void:
	if platform == null:
		return
	var modal_open: bool = force_release or is_any_modal_open()
	_last_modal_open = modal_open
	platform.input.set_gameplay_input_locked(modal_open)
	if is_cli_automated_mode():
		return
	var is_touch_mode: bool = platform.supports_touch or _touch_preview_forced or platform.input.active_device == InputAdapter.DeviceType.TOUCH
	if modal_open or is_touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_target_spotted(target_name: String, world_pos: Vector3, distance_m: float) -> void:
	if _binoculars_overlay != null:
		_binoculars_overlay.notify_target_spotted(target_name, distance_m)
	if _spotter_relay != null and _coop_session != null and _coop_session.is_connected_to_peer():
		var act_pm: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_arid_canyon.projectile_manager if _arid_canyon != null else (_proving_ground.projectile_manager if _proving_ground != null else null))
		var act_solver: BallisticsSolver = act_pm.solver if act_pm != null else null
		var act_ammo: AmmoSpec = _player.weapon_controller.get_active_ammo() if (_player != null and _player.weapon_controller != null) else null
		var p_pos: Vector3 = _player.global_position if _player != null else Vector3.ZERO
		_spotter_relay.broadcast_target_pin(target_name, world_pos, distance_m, act_solver, act_ammo, p_pos)


func _on_player_killed(reason: String) -> void:
	if _app_mission_mgr != null and _app_mission_mgr.current_state in [MissionManager.MissionState.ACTIVE, MissionManager.MissionState.EXFIL_READY]:
		_app_mission_mgr.fail_mission(reason)
	sync_mouse_capture_mode()


func _save_career_profile() -> void:
	if _app_save_ctrl == null or _bench_mode or not _visual_baseline_dir.is_empty():
		return
	var sv: Dictionary = _app_save_ctrl.save_profile()
	if bool(sv.get("ok", false)) and EventBus != null:
		EventBus.save_completed.emit(CampaignSaveController.PROFILE_SLOT, false)


func _on_app_projectile_impacted(impact: Dictionary) -> void:
	if not bool(impact.get("is_target_hit", false)) or _app_progression == null:
		return
	var hz: Dictionary = impact.get("hit_zone", {}) as Dictionary
	var is_hs: bool = str(hz.get("zone", "")) == "HEAD"
	var dist_m: float = float(impact.get("distance_m", 0.0))
	var pts: int = int(impact.get("points", 0))
	var range_sc: int = int(_range_director.active_score) if _range_director != null else 0
	var p_res: Dictionary = _app_progression.record_live_shot_hit(dist_m, is_hs, pts, range_sc)
	if _spotter_relay != null:
		var assist_res: Dictionary = _spotter_relay.check_spotter_assist(impact, _app_progression)
		if bool(assist_res.get("awarded", false)) and _tactical_hud != null:
			_tactical_hud.set_coop_state(_coop_session.get_status_summary() if _coop_session != null else "", _coop_session.active_peer_pins if _coop_session != null else [])
			_tactical_hud.show_progression_toast("SPOTTER ASSIST +%d XP" % int(assist_res.get("xp_bonus", 65)), "%s @ %.0fm (%s)" % [str(assist_res.get("target_name", "Target")), dist_m, str(assist_res.get("spotter_callsign", "Spotter"))])
	if int(p_res.get("new_rank", 1)) > int(p_res.get("prev_rank", 1)) and PackedStringArray(p_res.get("new_achievements", PackedStringArray())).is_empty() and _tactical_hud != null:
		_tactical_hud.show_progression_toast("RANK UP: %s (RANK %d)" % [_app_progression.get_rank_title().to_upper(), _app_progression.rank], "+%d XP Earned" % int(p_res.get("xp_earned", 0)))
	_save_career_profile()


func _on_app_challenge_updated(drill_id: String, state_name: String, score: float, medal: String) -> void:
	if state_name != "COMPLETED" or _app_progression == null:
		return
	var p_res: Dictionary = _app_progression.record_drill_result(drill_id, score, medal)
	if int(p_res.get("new_rank", 1)) > int(p_res.get("prev_rank", 1)) and PackedStringArray(p_res.get("new_achievements", PackedStringArray())).is_empty() and _tactical_hud != null:
		_tactical_hud.show_progression_toast("RANK UP: %s (RANK %d)" % [_app_progression.get_rank_title().to_upper(), _app_progression.rank], "Drill %s (+%d XP)" % [medal, int(p_res.get("xp_earned", 0))])
	_save_career_profile()


func _on_app_mission_outcome_recorded(_mission_id: String, outcome: Dictionary) -> void:
	if str(outcome.get("reason", "")) == "switched_to_range":
		return
	var r_flags: PackedStringArray = _app_regional.apply_outcome(outcome) if _app_regional != null else PackedStringArray()
	var p_res: Dictionary = _app_progression.record_mission_outcome(outcome, r_flags) if _app_progression != null else {}
	var enriched: Dictionary = outcome.duplicate(true)
	enriched["xp_earned"] = int(p_res.get("xp_earned", 0))
	enriched["career_xp"] = _app_progression.xp if _app_progression != null else 0
	enriched["prev_rank"] = int(p_res.get("prev_rank", 1))
	enriched["new_rank"] = int(p_res.get("new_rank", 1))
	enriched["rank"] = _app_progression.rank if _app_progression != null else 1
	enriched["rank_title"] = _app_progression.get_rank_title() if _app_progression != null else "Recruit"
	enriched["new_achievements"] = p_res.get("new_achievements", PackedStringArray())
	enriched["newly_unlocked"] = p_res.get("newly_unlocked", PackedStringArray())
	if not r_flags.is_empty():
		var c_flags: PackedStringArray = enriched.get("consequence_flags", PackedStringArray()) as PackedStringArray
		for rf: String in r_flags:
			if not (rf in c_flags):
				c_flags.append(rf)
		enriched["consequence_flags"] = c_flags
	if int(p_res.get("new_rank", 1)) > int(p_res.get("prev_rank", 1)) and PackedStringArray(p_res.get("new_achievements", PackedStringArray())).is_empty() and _tactical_hud != null:
		_tactical_hud.show_progression_toast("RANK UP: %s (RANK %d)" % [_app_progression.get_rank_title().to_upper(), _app_progression.rank], "+%d XP Earned" % int(p_res.get("xp_earned", 0)))
	_save_career_profile()
	if _pause_menu != null:
		_pause_menu._sync_labels()
	if _mission_debrief != null:
		_mission_debrief.show_outcome(enriched)
		sync_mouse_capture_mode()


func _update_responsive_layout() -> void:
	if platform == null or ui_breakpoints == null:
		return
	var vp_size: Vector2 = Vector2(1280, 720) if DisplayServer.get_name() == "headless" else get_viewport().get_visible_rect().size
	var snap: Dictionary = ui_breakpoints.evaluate_layout(
		vp_size,
		platform.get_safe_area_insets(),
		platform.get_dpi_scale(),
		platform.display_form_factor,
		platform.supports_touch,
		_touch_preview_forced,
		platform.input.active_glyph_family
	)
	if _safe_container != null:
		_safe_container.apply_layout_snapshot(snap, ui_breakpoints.tokens)
	if _tactical_hud != null:
		_tactical_hud.apply_responsive_layout(snap, ui_breakpoints.tokens)
	if _touch_overlay != null:
		_touch_overlay.configure(platform.input, platform.get_safe_area_insets(), vp_size, snap, ui_breakpoints.tokens)
	if _prompt_chip != null:
		_prompt_chip.touch_mode = bool(snap.get("is_touch_layout", false))
		_prompt_chip.set_glyph_family(platform.input.active_glyph_family)


func _refresh_overlay() -> void:
	if _status_label == null or platform == null:
		return
	var snap: Dictionary = telemetry.get_snapshot()
	var gpu_name: String = "Headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
	var tier_name: String = QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)]
	var stance_str: String = PlayerController.STANCE_NAMES[int(_player.stance)] if _player != null else "N/A"
	var spd: float = _player.current_speed_mps if _player != null else 0.0
	var stam: float = _player.stamina if _player != null else 100.0
	var bpm: float = _player.heart_rate_bpm if _player != null else 62.0
	var noise_r: float = _player.noise_radius_m if _player != null else 0.4
	var cam_mode: String = "FP" if (_player == null or _player._camera_rig == null or _player._camera_rig.is_first_person_active) else "TP"
	var trav_name: String = PlayerController.TRAVERSAL_NAMES[int(_player.traversal_state)] if _player != null else "None"
	var weap_line: String = "Weapon: N/A"
	if _player != null and _player.weapon_controller != null:
		var slot: WeaponController.WeaponSlotInstance = _player.weapon_controller.get_active_slot()
		if slot != null:
			var ch_str: String = "1+" if slot.chambered else "0+"
			weap_line = "Weapon: %s [%s] | Ammo: %s%d / %d | State: %s%s" % [
				slot.spec.display_name,
				slot.ammo_id,
				ch_str,
				slot.mag_rounds,
				slot.reserve_rounds,
				WeaponController.STATE_NAMES[int(_player.weapon_controller.state)],
				" [BRACED]" if _player.weapon_controller.is_braced else "",
			]
	var ballistics_line: String = "Wind: N/A"
	if _proving_ground != null and _proving_ground.projectile_manager != null:
		var pm: ProjectileManager = _proving_ground.projectile_manager
		var w_vec: Vector3 = pm.solver.wind_field.sample_wind_at(_player.global_position if _player != null else Vector3.ZERO, true)
		var imp_str: String = "Ready"
		if not pm.last_impact.is_empty():
			var hz: Dictionary = pm.last_impact.get("hit_zone", {})
			var hz_str: String = (" [%s %.0fdmg]" % [hz.get("zone", ""), hz.get("damage", 0.0)]) if not hz.is_empty() else ""
			imp_str = "%s %s (%s) @ %.1fm (%.0fm/s)%s" % [
				pm.last_impact.get("outcome", "STOP"),
				pm.last_impact["collider_name"],
				pm.last_impact.get("surface_material", "concrete"),
				pm.last_impact["distance_m"],
				pm.last_impact["impact_speed_mps"],
				hz_str,
			]
		var ac_str: String = ""
		if _proving_ground.acoustic_controller != null and not _proving_ground.acoustic_controller.last_event.is_empty():
			var ev: Dictionary = _proving_ground.acoustic_controller.last_event
			ac_str = " | Sound: %s (+%.2fs)" % [str(ev.get("event_type", "")), float(ev.get("delay_s", 0.0))]
		ballistics_line = "Wind: (%.1f, %.1f) m/s | %s%s" % [w_vec.x, w_vec.z, imp_str, ac_str]
	_status_label.text = (
		"ZERO LINE — Stage 2.6 Ballistics, VFX & Acoustics (%s / %s)\n"
		+ "GPU: %s | Tier: %s | FPS: %.1f (p95: %.2f ms) | RAM: %.1f MB\n"
		+ "Stance: %s | Trav: %s | Lean: %.2f | Speed: %.2f m/s | Stam: %.0f%% | HR: %.0f BPM | Cam: %s (V)\n"
		+ "%s | %s\n"
		+ "Input: %s (%s) | F9 Touch HUD"
	) % [
		platform.platform_id.to_upper(),
		platform.display_form_factor,
		gpu_name,
		tier_name,
		snap["avg_fps"],
		snap["p95_frame_ms"],
		snap["static_ram_mb"],
		stance_str,
		trav_name,
		_player._camera_rig.current_lean_amount if (_player != null and _player._camera_rig != null) else 0.0,
		spd,
		stam,
		bpm,
		cam_mode,
		weap_line,
		ballistics_line,
		InputAdapter.DEVICE_NAMES[int(platform.input.active_device)],
		platform.input.active_glyph_family,
	]
	if _tactical_hud != null:
		var act_pm: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_arid_canyon.projectile_manager if _arid_canyon != null else (_coastal_harbor.projectile_manager if _coastal_harbor != null else (_subarctic_fortress.projectile_manager if _subarctic_fortress != null else (_proving_ground.projectile_manager if _proving_ground != null else null))))
		var act_solver: BallisticsSolver = act_pm.solver if act_pm != null else null
		var act_wind: WindField3D = act_solver.wind_field if act_solver != null else null
		var m_line: String = "OP FROSTLINE" if _boreal_outpost != null else ("OP GLASS WATCHTOWER" if _arid_canyon != null else ("OP IRON BLIZZARD" if _subarctic_fortress != null else ("OP COLD TIDE" if _coastal_harbor != null else "PROVING GROUND")))
		_tactical_hud.update_state(_player, act_solver, act_wind, snap, tier_name, m_line)


func _input(event: InputEvent) -> void:
	if platform == null:
		return
	if _settings_overlay != null and _settings_overlay.overlay_open and not _settings_overlay.listening_action.is_empty():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var is_touch_mode: bool = platform.supports_touch or _touch_preview_forced
			if not is_cli_automated_mode() and not is_any_modal_open() and not is_touch_mode and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_ESCAPE:
			if _bullet_follow_cam != null and _bullet_follow_cam.phase != BulletFollowCamera.Phase.INACTIVE:
				_bullet_follow_cam.cancel_follow()
				get_viewport().set_input_as_handled()
				return
			if _cutscene_director != null and _cutscene_director.sequencer != null and _cutscene_director.sequencer.is_playing:
				_cutscene_director.skip_cutscene()
				get_viewport().set_input_as_handled()
				return
		if kc == KEY_F5 and _settings_overlay != null:
			_settings_overlay.toggle_overlay()
			sync_mouse_capture_mode()
		elif kc == KEY_F6:
			cycle_bullet_cam_policy()
		elif kc == KEY_F9:
			_touch_preview_forced = not _touch_preview_forced
			if _touch_overlay != null:
				_touch_overlay.visible = platform.supports_touch or _touch_preview_forced
			_update_responsive_layout()
			sync_mouse_capture_mode()
		elif kc == KEY_K and _tactical_hud != null:
			_tactical_hud.toggle_dope_card()
		elif kc == KEY_L and _mission_planning != null:
			_mission_planning.toggle_board()
			sync_mouse_capture_mode()
		elif kc == KEY_U and _shot_telemetry != null:
			_shot_telemetry.toggle_debrief()
			sync_mouse_capture_mode()
		elif kc == KEY_P and _photo_mode != null and _player != null:
			_photo_mode.toggle_photo_mode(_player._camera_rig, _tactical_hud, _player.global_position)
			sync_mouse_capture_mode()
		elif kc == KEY_M and _freeroam_overlay != null:
			_freeroam_overlay.toggle_overlay()
			sync_mouse_capture_mode()
		elif kc == KEY_F7 and _challenge_panel != null:
			_challenge_panel.toggle_panel()
			sync_mouse_capture_mode()
		elif kc == KEY_F8 and _armory_overlay != null:
			_armory_overlay.toggle_overlay()
			sync_mouse_capture_mode()
		elif kc == KEY_F10 and _scenario_editor_panel != null:
			_scenario_editor_panel.toggle_panel()
			sync_mouse_capture_mode()
		elif kc == KEY_ESCAPE and _pause_menu != null:
			if _settings_overlay != null and _settings_overlay.overlay_open:
				_settings_overlay.toggle_overlay(false)
				sync_mouse_capture_mode()
				return
			_pause_menu.toggle_menu()
			sync_mouse_capture_mode()
	platform.input.process_input_event(event)


func _on_input_device_changed(_dev_name: String, _glyph: String) -> void:
	if _touch_overlay != null and platform != null:
		_touch_overlay.visible = platform.supports_touch or _touch_preview_forced or platform.input.active_device == InputAdapter.DeviceType.TOUCH
	_update_responsive_layout()
	_refresh_overlay()
	sync_mouse_capture_mode()


func _on_interaction_prompt_changed(is_visible: bool, prompt_text: String) -> void:
	if _prompt_chip != null:
		_prompt_chip.visible = is_visible
		if is_visible:
			_prompt_chip.action_label = prompt_text
			_prompt_chip.set_glyph_family(platform.input.active_glyph_family if platform != null else "kb_mouse")
	if _prompt_label != null:
		_prompt_label.visible = false
		_prompt_label.text = "[F / USE] " + prompt_text if is_visible else ""


func _on_quality_tier_changed(new_tier: int, _tier_name: String, _render_scale: float) -> void:
	if _scope_overlay != null and platform != null:
		_scope_overlay.configure_pip_mode(platform.quality.pip_scope_enabled, self)
		if _player != null and _player._camera_rig != null:
			_player._camera_rig.pip_scope_active = _scope_overlay.pip_mode_enabled
	if _proving_ground != null and _proving_ground.atmosphere_controller != null:
		_proving_ground.atmosphere_controller.apply_quality_tier(new_tier)
	if _arid_canyon != null and _arid_canyon.atmosphere_controller != null:
		_arid_canyon.atmosphere_controller.apply_quality_tier(new_tier)
	if _coastal_harbor != null and _coastal_harbor.atmosphere_controller != null:
		_coastal_harbor.atmosphere_controller.apply_quality_tier(new_tier)
	if _subarctic_fortress != null and _subarctic_fortress.atmosphere_controller != null:
		_subarctic_fortress.atmosphere_controller.apply_quality_tier(new_tier)


func _on_memory_pressure_warning(_level: int) -> void:
	if pool_manager != null:
		pool_manager.trim_half_all()


func _process(delta: float) -> void:
	if platform == null:
		return
	if platform.supports_gyro and platform.input.gyro_enabled:
		platform.input.feed_gyro_sample(Input.get_gyroscope(), delta)
	telemetry.record_frame(delta)
	if _range_director != null:
		_range_director.step_drill(delta)
	if _tutorial_ctrl != null:
		_tutorial_ctrl.step_tutorial(delta, _player)
	if _app_mission_mgr != null and _player != null:
		_app_mission_mgr.step_mission(delta, _player.global_position, true)
	if _tactical_hud != null:
		_tactical_hud.update_mission_tracker(_app_mission_mgr, _player.global_position if _player != null else Vector3.ZERO)
	if platform.quality.evaluate_hysteresis(delta, telemetry.get_p95_frame_ms(), get_viewport()):
		var t_idx: int = int(platform.quality.current_tier)
		EventBus.quality_tier_changed.emit(t_idx, QualityAdapter.TIER_NAMES[t_idx], platform.quality.render_scale)

	var real_dt: float = clampf(delta / maxf(Engine.time_scale, 0.05), 0.001, 0.1)
	if _cutscene_director != null:
		_cutscene_director.step_cutscene(real_dt)
		if _cinematic_fade_rect != null and _cin_sequencer != null:
			_cinematic_fade_rect.color.a = clampf(_cin_sequencer.fade_alpha, 0.0, 1.0) if _cin_sequencer.is_playing else 0.0
	if _bullet_follow_cam != null:
		var space_st: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
		_bullet_follow_cam.step_bullet_cam(real_dt, space_st)

	var modal_now: bool = is_any_modal_open()
	if modal_now != _last_modal_open:
		sync_mouse_capture_mode()

	var act_pm: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_arid_canyon.projectile_manager if _arid_canyon != null else (_coastal_harbor.projectile_manager if _coastal_harbor != null else (_proving_ground.projectile_manager if _proving_ground != null else null)))
	var act_solver: BallisticsSolver = act_pm.solver if act_pm != null else null
	var act_wind: WindField3D = act_solver.wind_field if act_solver != null else null
	if _music_director != null:
		_music_director.step_music(delta)
	if _ambience_ctrl != null and _player != null:
		if _boreal_outpost != null:
			_ambience_ctrl.update_listener_zone(_player.global_position, {"forest": 0.78, "water_pos": Vector3(-19.5, 0.0, -24.5)}, delta)
		elif _arid_canyon != null:
			_ambience_ctrl.update_listener_zone(_player.global_position, {"forest": 0.05, "water": 0.0, "ridge": 0.72}, delta)
		elif _coastal_harbor != null:
			_ambience_ctrl.update_listener_zone(_player.global_position, {"forest": 0.20, "water_pos": Vector3(0.0, -0.45, -138.0), "water": 0.90}, delta)
		else:
			_ambience_ctrl.update_listener_zone(_player.global_position, {"forest": 0.25, "water": 0.0}, delta)

	if _scope_overlay != null and _player != null and _player._camera_rig != null:
		_scope_overlay.update_overlay(
			platform.input.is_action_active(&"ads"),
			_player.weapon_controller.optic_controller,
			_player.weapon_controller,
			_player._camera_rig.camera,
			_player._camera_rig.base_fov
		)
		_player.optic_overlay_active = _scope_overlay.visible
		if _binoculars_overlay != null:
			_binoculars_overlay.update_overlay(_player, act_wind, act_solver, delta)
		if _player.viewmodel_rig != null:
			var hide_vm: bool = (_scope_overlay.visible and not _player._camera_rig.pip_scope_active) or (_binoculars_overlay != null and _binoculars_overlay.visible)
			_player.viewmodel_rig.visible = _player._camera_rig.is_first_person_active and not hide_vm
		if _tactical_hud != null:
			var slot: WeaponController.WeaponSlotInstance = _player.weapon_controller.get_active_slot() if _player.weapon_controller != null else null
			var blocked_or_empty: bool = (_player.weapon_controller != null and _player.weapon_controller.is_barrel_obstructed) or (slot != null and not slot.chambered and slot.mag_rounds == 0)
			_tactical_hud.update_crosshair_state(_player, blocked_or_empty, modal_now)

	_telemetry_accum += delta
	if _telemetry_accum >= 0.25:
		_telemetry_accum = 0.0
		if platform != null and not _bench_mode:
			platform.power_governor.evaluate_power_and_thermals(platform.quality, platform.quality.is_mobile_platform, get_viewport())
		var snap: Dictionary = telemetry.get_snapshot()
		EventBus.telemetry_updated.emit(snap)
		if _player != null:
			EventBus.player_vitals_updated.emit(_player.stamina, _player.heart_rate_bpm, _player.noise_radius_m)
		_refresh_overlay()

	if _bench_mode:
		_step_stage1_benchmark(delta)
		return

	if not _visual_baseline_dir.is_empty():
		if _visual_baseline_frames == 0 and not _visual_baseline_view.is_empty():
			_apply_baseline_view_preset()
		if _visual_baseline_fov > 0.5 and get_viewport() != null and get_viewport().get_camera_3d() != null:
			get_viewport().get_camera_3d().fov = _visual_baseline_fov
		_visual_baseline_frames += 1
		if _visual_baseline_frames >= 12:
			_capture_visual_baseline_and_quit()
		return

	if _smoke_boot:
		_smoke_frames += 1
		if _smoke_frames >= 10:
			var caps: Dictionary = platform.get_capabilities()
			var gpu_name: String = "headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
			print("[SMOKE] Zero Line Stage 10.2 bootstrap verified (%d frames, os=%s, platform=%s, api=%s, gpu=%s, tier=%s)" % [
				_smoke_frames,
				OS.get_name(),
				caps.get("platform_id", "unknown"),
				caps.get("graphics_api", "unknown"),
				gpu_name,
				QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)],
			])
			get_tree().quit(0)


func _step_stage1_benchmark(delta: float) -> void:
	_bench_elapsed += delta
	_bench_frame_ms.append(delta * 1000.0)

	# Exercise real gameplay systems during the 5s GPU pass
	if _bench_stage_label == "2.7":
		_step_stage2_benchmark(delta)
		return
	if _bench_stage_label == "3.6":
		_step_stage3_benchmark(delta)
		return
	if _bench_stage_label == "4.6":
		_step_stage4_benchmark(delta)
		return
	if _bench_stage_label == "5.6":
		_step_stage5_benchmark(delta)
		return
	if _bench_stage_label == "6.5":
		_step_stage6_benchmark(delta)
		return
	if _bench_stage_label == "7.5":
		_step_stage7_benchmark(delta)
		return
	if _bench_stage_label == "8.5":
		_step_stage8_benchmark(delta)
		return
	if _bench_stage_label == "9.4":
		_step_stage9_benchmark(delta)
		return
	if _bench_stage_label == "10.1":
		_step_stage10_benchmark(delta)
		return
	if _bench_stage_label == "24.1":
		_step_stage24_benchmark(delta)
		return

	if _bench_phase == 0 and _bench_elapsed >= 0.5:
		_bench_phase = 1
		if _proving_ground != null and _proving_ground.floodlight_switch != null:
			_proving_ground.floodlight_switch.interact(_player)
	elif _bench_phase == 1 and _bench_elapsed >= 1.5:
		_bench_phase = 2
		if _player != null:
			_player.request_stance(PlayerController.Stance.CROUCHING)
			platform.input.set_touch_move_vector(Vector2(0.0, -1.0))
	elif _bench_phase == 2 and _bench_elapsed >= 3.0:
		_bench_phase = 3
		if _player != null:
			_player.request_stance(PlayerController.Stance.STANDING)
			if _player._camera_rig != null:
				_player._camera_rig.third_person_requested = true
	elif _bench_phase == 3 and _bench_elapsed >= 4.0:
		_bench_phase = 4
		platform.input.set_touch_move_vector(Vector2.ZERO)
		if _player != null and _player._camera_rig != null:
			_player._camera_rig.third_person_requested = false

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _write_stage1_benchmark() -> void:
	var sorted_ms: Array[float] = _bench_frame_ms.duplicate()
	sorted_ms.sort()
	var n: int = sorted_ms.size()
	var sum_ms: float = 0.0
	for v: float in sorted_ms:
		sum_ms += v
	var avg_ms: float = sum_ms / maxf(float(n), 1.0)
	var p95_ms: float = sorted_ms[clampi(int(float(n) * 0.95), 0, max(n - 1, 0))] if n > 0 else 0.0
	var p99_ms: float = sorted_ms[clampi(int(float(n) * 0.99), 0, max(n - 1, 0))] if n > 0 else 0.0

	var pm_ref: ProjectileManager = _boreal_outpost.projectile_manager if (_boreal_outpost != null) else (_proving_ground.projectile_manager if _proving_ground != null else null)
	var vfx_ref: ImpactVfxManager = _boreal_outpost.impact_vfx_manager if (_boreal_outpost != null) else (_proving_ground.impact_vfx_manager if _proving_ground != null else null)
	var ac_ref: AcousticBallisticsController = _boreal_outpost.acoustic_controller if (_boreal_outpost != null) else (_proving_ground.acoustic_controller if _proving_ground != null else null)

	var report := {
		"stage": _bench_stage_label,
		"engine_version": Engine.get_version_info().string,
		"os_name": OS.get_name(),
		"gpu_adapter": RenderingServer.get_video_adapter_name(),
		"rendering_method": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"quality_tier": QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)],
		"render_scale": platform.quality.render_scale,
		"shader_warmup_ms": snappedf(_last_warmup_ms, 0.01),
		"frames_sampled": n,
		"duration_s": snappedf(_bench_elapsed, 0.01),
		"avg_fps": snappedf(1000.0 / maxf(avg_ms, 0.001), 0.1),
		"one_percent_low_fps": snappedf(PerfTelemetry.compute_low_fps_from_ms(_bench_frame_ms, 0.01), 0.1),
		"point_one_percent_low_fps": snappedf(PerfTelemetry.compute_low_fps_from_ms(_bench_frame_ms, 0.001), 0.1),
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p95_frame_ms": snappedf(p95_ms, 0.01),
		"p99_frame_ms": snappedf(p99_ms, 0.01),
		"static_ram_mb": snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1),
		"peak_ram_mb": snappedf(float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0), 0.1),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"shots_fired_total": _player.weapon_controller.shots_fired_total if _player != null else 0,
		"impacts_recorded": pm_ref.total_impacts if pm_ref != null else 0,
		"vfx_spawned": vfx_ref.total_vfx_spawned if vfx_ref != null else 0,
		"audio_dispatched": ac_ref.total_events_dispatched if ac_ref != null else 0,
		"foliage_clumps": _boreal_outpost.foliage_field.clump_count if (_boreal_outpost != null and _boreal_outpost.foliage_field != null) else 0,
		"lod_switches": _boreal_outpost.streaming_controller.lod_switch_count if (_boreal_outpost != null and _boreal_outpost.streaming_controller != null) else 0,
		"hlod_active": _boreal_outpost.streaming_controller.active_hlod_count if (_boreal_outpost != null and _boreal_outpost.streaming_controller != null) else 0,
		"ai_agents_total": _bench_ai_lod.slots.size() if _bench_ai_lod != null else 0,
		"ai_ticks_executed": _bench_ai_lod.ticks_executed if _bench_ai_lod != null else 0,
		"ai_ticks_skipped": _bench_ai_lod.ticks_skipped if _bench_ai_lod != null else 0,
		"ai_step_ms_avg": snappedf(_bench_ai_lod.get_avg_step_ms(), 0.001) if _bench_ai_lod != null else 0.0,
		"ai_step_ms_max": snappedf(_bench_ai_lod.max_step_ms, 0.001) if _bench_ai_lod != null else 0.0,
		"mission_completed": _bench_mission != null and _bench_mission.current_state == MissionManager.MissionState.COMPLETED,
		"dialogue_cues_played": _bench_dialogue.history_log.size() if _bench_dialogue != null else 0,
		"save_verified": _bench_save_ok,
		"cutscene_vfx_fired": _bench_director.synced_vfx_fired_count if _bench_director != null else 0,
		"spatial_audio_cues": _bench_ambience.spatial_cues_played if _bench_ambience != null else 0,
		"telemetry_shots_recorded": _shot_telemetry.records.size() if _shot_telemetry != null else 0,
		"photo_mode_verified": _bench_stage8_photo_ok,
		"open_world_sector": _open_world_director.active_sector_id if _open_world_director != null else "",
		"spotter_callouts": _spotter_relay.callout_log.size() if _spotter_relay != null else 0,
		"async_ghost_verified": _bench_stage9_ghost_ok,
		"video_mem_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
		"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"fps_cap": platform.power_governor.target_fps_cap if platform != null else 0,
		"stage24_scenes": _bench_stage24_scenes,
	}
	var out_json: String = JSON.stringify(report, "  ")
	if not _bench_out_path.is_empty():
		var f := FileAccess.open(_bench_out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(out_json + "\n")
			f.close()
	print("[BENCHMARK STAGE %s]\n%s" % [_bench_stage_label, out_json])


func _step_stage2_benchmark(_delta: float) -> void:
	if _bench_phase == 0 and _bench_elapsed >= 0.4:
		_bench_phase = 1
		if _player != null and _player._camera_rig != null:
			_player.request_stance(PlayerController.Stance.PRONE)
			_player.weapon_controller.bipod_deployed = true
			_player.weapon_controller.optic_controller.zero_distance_idx = 2 # 300 m
			_player._camera_rig.pitch = atan2(0.85 - 0.38, 300.0)
			platform.input.feed_touch_action(&"ads", true)
	elif _bench_phase == 1 and _bench_elapsed >= 1.2:
		_bench_phase = 2
		platform.input.feed_touch_action(&"fire", true)
	elif _bench_phase == 2 and _bench_elapsed >= 1.35:
		_bench_phase = 3
		platform.input.feed_touch_action(&"fire", false)
		platform.input.feed_touch_action(&"ads", false)
	elif _bench_phase == 3 and _bench_elapsed >= 2.8:
		_bench_phase = 4
		platform.input.feed_touch_action(&"switch_weapon", true)
	elif _bench_phase == 4 and _bench_elapsed >= 2.95:
		_bench_phase = 5
		platform.input.feed_touch_action(&"switch_weapon", false)
	elif _bench_phase == 5 and _bench_elapsed >= 3.8:
		_bench_phase = 6
		platform.input.feed_touch_action(&"fire", true)
	elif _bench_phase == 6 and _bench_elapsed >= 4.0:
		_bench_phase = 7
		platform.input.feed_touch_action(&"fire", false)

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage3_benchmark(delta: float) -> void:
	if _bench_enemy == null and _proving_ground != null:
		_bench_enemy = CharacterVisualRig.new()
		_bench_enemy.name = "BenchEnemyRifleman"
		_bench_enemy.character_glb_path = "res://assets/characters/chr_enemy_rifleman_v1.glb"
		_bench_enemy.enable_hit_zones = true
		_bench_enemy.position = Vector3(-4.0, 0.0, -35.0)
		_proving_ground.add_child(_bench_enemy)
		_bench_enemy.set_equipped_weapon("mr762_talon", "")

	if _bench_enemy != null and _proving_ground != null and _proving_ground.get_world_3d() != null:
		var sp := _proving_ground.get_world_3d().direct_space_state
		_bench_enemy.update_locomotion(delta, 0, 1.8 if _bench_phase < 3 else 0.0, false, false, 0.0, sp, [], 0.0, true)

	if _bench_phase == 0 and _bench_elapsed >= 0.5:
		_bench_phase = 1
		if _player != null and _player._camera_rig != null:
			_player._camera_rig.third_person_requested = true
			platform.input.set_touch_move_vector(Vector2(0.0, -1.0))
	elif _bench_phase == 1 and _bench_elapsed >= 1.8:
		_bench_phase = 2
		platform.input.set_touch_move_vector(Vector2.ZERO)
		if _player != null and _player._camera_rig != null:
			_player._camera_rig.third_person_requested = false
			if _bench_enemy != null and _bench_enemy.chest_hit_zone != null:
				_bench_enemy.chest_hit_zone.apply_hit(_bench_enemy.chest_hit_zone.global_position, 100.0, 6.0)
	elif _bench_phase == 2 and _bench_elapsed >= 3.2:
		_bench_phase = 3
		if _bench_enemy != null and _bench_enemy.head_hit_zone != null:
			_bench_enemy.head_hit_zone.apply_hit(_bench_enemy.head_hit_zone.global_position, 100.0, 18.0)

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage4_benchmark(_delta: float) -> void:
	if _bench_phase == 0 and _bench_elapsed >= 0.4:
		_bench_phase = 1
		if _boreal_outpost != null and _boreal_outpost.atmosphere_controller != null:
			_boreal_outpost.atmosphere_controller.transition_weather("alpine_blizzard", 1.8)
			_boreal_outpost.atmosphere_controller.set_time_of_day(17.8) # Dusk sunset
		if _player != null:
			platform.input.set_touch_move_vector(Vector2(0.0, -1.0))
	elif _bench_phase == 1 and _bench_elapsed >= 1.8:
		_bench_phase = 2
		platform.input.set_touch_move_vector(Vector2.ZERO)
		if _player != null and _boreal_outpost != null:
			var sp: Vector3 = _boreal_outpost.get_outpost_interior_center_pos()
			_player.global_position = sp
			_player._camera_rig.yaw = 0.0
			if _boreal_outpost.radar_dish_node != null:
				var eye_p: Vector3 = sp + Vector3(0.0, 1.68, 0.0)
				var d_vec: Vector3 = (_boreal_outpost.radar_dish_node.global_position + Vector3(0.0, 1.45, 0.0)) - eye_p
				_player._camera_rig.pitch = atan2(d_vec.y, Vector2(d_vec.x, d_vec.z).length())
			else:
				_player._camera_rig.pitch = 0.02
			platform.input.feed_touch_action(&"ads", true)
	elif _bench_phase == 2 and _bench_elapsed >= 2.8:
		_bench_phase = 3
		platform.input.feed_touch_action(&"fire", true)
	elif _bench_phase == 3 and _bench_elapsed >= 3.0:
		_bench_phase = 4
		platform.input.feed_touch_action(&"fire", false)
		platform.input.feed_touch_action(&"ads", false)
		if _boreal_outpost != null and _boreal_outpost.forensic_traces != null and _player != null:
			_boreal_outpost.forensic_traces.record_footprint(_player.global_position, 0.0, "soil", true)
			_boreal_outpost.forensic_traces.record_brass_casing(_player.global_position, 0.0)

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage5_benchmark(delta: float) -> void:
	if _bench_ai_lod == null and _boreal_outpost != null:
		_bench_ai_lod = AiLodScheduler.new()
		_bench_ai_lod.apply_quality_tier(int(platform.quality.current_tier))
		_bench_squad = SquadCoordinator.new()
		_bench_squad.name = "BenchSquadStage5"
		_boreal_outpost.add_child(_bench_squad)
		_bench_squad.set_rally_point(_boreal_outpost.get_outpost_interior_center_pos())
		_bench_ai_lod.register_squad(_bench_squad)

		# Distribute 12 NPCs across Close (<=55m), Mid (55-125m), and Far (>125m) around player spawn (0,0,0)
		var ring_coords: Array[Vector2] = [
			Vector2(-6.0, -36.0), Vector2(6.0, -38.0), Vector2(-12.0, -44.0), Vector2(12.0, -46.0),
			Vector2(-18.0, -70.0), Vector2(16.0, -76.0), Vector2(-10.0, -86.0), Vector2(10.0, -92.0),
			Vector2(-30.0, -134.0), Vector2(28.0, -138.0), Vector2(-24.0, -148.0), Vector2(24.0, -152.0),
		]
		for idx: int in range(ring_coords.size()):
			var xz: Vector2 = ring_coords[idx]
			var ag := TacticalNpcAgent.new()
			ag.npc_id = "bench_npc_%d" % idx
			ag.numeric_id = 100 + idx
			var hy: float = _boreal_outpost.terrain_chunk.sample_height_at(xz.x, xz.y) if _boreal_outpost.terrain_chunk != null else 0.0
			ag.position = Vector3(xz.x, hy, xz.y)
			ag.patrol_waypoints = [ag.position, ag.position + Vector3(8.0, 0.0, 0.0)]
			ag.bind_world(_boreal_outpost.nav_manager, _boreal_outpost.cover_graph, _boreal_outpost.terrain_chunk, _boreal_outpost.atmosphere_controller, _boreal_outpost.forensic_traces)
			ag.squad_coordinator = _bench_squad
			_bench_squad.add_child(ag)
			var role_id: int = SquadCoordinator.Role.RADIO_OPERATOR if idx == 1 else (SquadCoordinator.Role.COUNTER_SNIPER if idx == 7 else SquadCoordinator.Role.PATROL)
			_bench_squad.register_member(ag, role_id)
			_bench_ai_lod.register_agent(ag)

	var viewer_p: Vector3 = _player.global_position if _player != null else Vector3.ZERO
	if _bench_ai_lod != null and _boreal_outpost != null:
		_bench_ai_lod.step_all(delta, viewer_p, _player, _boreal_outpost.foliage_field)

	if _bench_phase == 0 and _bench_elapsed >= 0.6:
		_bench_phase = 1
		if _boreal_outpost != null and _boreal_outpost.forensic_traces != null:
			_boreal_outpost.forensic_traces.record_footprint(Vector3(-6.0, 9.0, -36.0), 0.0, "soil", true)
			_boreal_outpost.forensic_traces.record_brass_casing(Vector3(-5.0, 9.0, -36.5), 0.0)
	elif _bench_phase == 1 and _bench_elapsed >= 1.6:
		_bench_phase = 2
		if _bench_squad != null and _bench_squad.members.size() > 0:
			_bench_squad.broadcast_threat_intel(_bench_squad.members[0].agent, viewer_p, 0.88)
			_bench_squad.assign_squad_tactics(viewer_p)
			_bench_squad.deploy_smoke_screen(Vector3(-6.0, 9.0, -38.0), 6.5, 16.0)
	elif _bench_phase == 2 and _bench_elapsed >= 3.0:
		_bench_phase = 3
		if _boreal_outpost != null and _boreal_outpost.atmosphere_controller != null:
			_boreal_outpost.atmosphere_controller.transition_weather("alpine_blizzard", 1.2)

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage6_benchmark(delta: float) -> void:
	if _bench_mission == null and _boreal_outpost != null:
		var db := MissionDatabase.new(); db.load_all()
		var spec: MissionSpec = db.get_mission("op_frostline_relay")
		_bench_dialogue = DialogueController.new()
		_bench_dialogue.name = "BenchDialogueStage6"
		_boreal_outpost.add_child(_bench_dialogue)
		_bench_mission = MissionManager.new()
		_bench_mission.name = "BenchMissionStage6"
		_boreal_outpost.add_child(_bench_mission)
		if spec != null:
			_bench_mission.start_mission(spec, false, _boreal_outpost)

	if _bench_ai_lod == null and _boreal_outpost != null:
		_bench_ai_lod = AiLodScheduler.new()
		_bench_ai_lod.apply_quality_tier(int(platform.quality.current_tier))
		_bench_squad = SquadCoordinator.new()
		_bench_squad.name = "BenchSquadStage6"
		_boreal_outpost.add_child(_bench_squad)
		_bench_ai_lod.register_squad(_bench_squad)
		for idx: int in range(12):
			var ag := TacticalNpcAgent.new()
			ag.npc_id = "s6_npc_%d" % idx
			ag.numeric_id = 200 + idx
			ag.position = Vector3(float(idx - 6) * 4.0, 9.0, -38.0 - float(idx) * 9.0)
			ag.bind_world(_boreal_outpost.nav_manager, _boreal_outpost.cover_graph, _boreal_outpost.terrain_chunk, _boreal_outpost.atmosphere_controller, _boreal_outpost.forensic_traces)
			_bench_squad.add_child(ag)
			_bench_squad.register_member(ag)
			_bench_ai_lod.register_agent(ag)

	var viewer_p: Vector3 = _player.global_position if _player != null else Vector3.ZERO
	if _bench_ai_lod != null and _boreal_outpost != null:
		_bench_ai_lod.step_all(delta, viewer_p, _player, _boreal_outpost.foliage_field)
	if _bench_dialogue != null:
		_bench_dialogue.step_dialogue(delta)

	if _bench_phase == 0 and _bench_elapsed >= 0.8 and _boreal_outpost != null:
		_bench_phase = 1
		if _boreal_outpost.radar_hit_zone != null:
			_boreal_outpost.radar_hit_zone.apply_hit(_boreal_outpost.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	elif _bench_phase == 1 and _bench_elapsed >= 1.8 and _boreal_outpost != null:
		_bench_phase = 2
		if _boreal_outpost.outpost_comms_console != null:
			_boreal_outpost.outpost_comms_console.interact(_player)
	elif _bench_phase == 2 and _bench_elapsed >= 2.8 and _bench_mission != null and _bench_mission.active_mission != null:
		_bench_phase = 3
		_bench_mission.step_mission(delta, _bench_mission.active_mission.exfil_pos, true)
		var st := StorageAdapter.new("user://bench_stage6_tmp")
		var ctrl := CampaignSaveController.new(st)
		var r1: Dictionary = ctrl.save_profile("bench_s6")
		var r2: Dictionary = ctrl.load_profile("bench_s6")
		_bench_save_ok = bool(r1.get("ok", false)) and bool(r2.get("ok", false))
		var abs_d: String = ProjectSettings.globalize_path("user://bench_stage6_tmp")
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

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage7_benchmark(delta: float) -> void:
	if _bench_director == null and _boreal_outpost != null:
		_bench_dialogue = DialogueController.new(); _bench_dialogue.name = "BenchDlg7"; _boreal_outpost.add_child(_bench_dialogue)
		var cin_rig := CinematicCameraRig.new(); cin_rig.name = "BenchCinRig7"; _boreal_outpost.add_child(cin_rig)
		var seq := CinematicSequencer.new(); seq.name = "BenchSeq7"; _boreal_outpost.add_child(seq)
		seq.bind_rigs(cin_rig, _player._camera_rig if _player != null else null, _bench_dialogue)
		_bench_ambience = EnvironmentalAmbienceController.new(); _bench_ambience.name = "BenchAmb7"; _boreal_outpost.add_child(_bench_ambience)
		_bench_music = AdaptiveMusicDirector.new(); _bench_music.name = "BenchMusic7"; _boreal_outpost.add_child(_bench_music)
		_bench_director = CutsceneDirector.new(); _bench_director.name = "BenchDir7"; _boreal_outpost.add_child(_bench_director)
		_bench_director.bind_systems(seq, _boreal_outpost.impact_vfx_manager, _boreal_outpost.atmosphere_controller, _player.character_rig if _player != null else null)
		_bench_director.start_cutscene("cutscene_radar_sabotage", int(platform.quality.current_tier))

	if _bench_director != null:
		_bench_director.step_cutscene(delta)
	if _bench_dialogue != null:
		_bench_dialogue.step_dialogue(delta)
	if _bench_music != null:
		_bench_music.step_music(delta)

	if _bench_phase == 0 and _bench_elapsed >= 1.5 and _boreal_outpost != null:
		_bench_phase = 1
		if _boreal_outpost.wildlife_flocks != null:
			_boreal_outpost.wildlife_flocks.check_disturbance(Vector3(-15.0, 0.0, -34.0), 8.0, "gunshot")
		if _bench_music != null:
			_bench_music.request_state(AdaptiveMusicDirector.MusicState.OPEN_COMBAT)
	elif _bench_phase == 1 and _bench_elapsed >= 3.4:
		_bench_phase = 2
		if _bench_music != null:
			_bench_music.request_state(AdaptiveMusicDirector.MusicState.EXFIL_TRIUMPH, true)

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage8_benchmark(_delta: float) -> void:
	if _bench_phase == 0 and _bench_elapsed >= 0.4:
		_bench_phase = 1
		if _mission_planning != null:
			_mission_planning.toggle_board(true)
			_mission_planning.toggle_primary_poi()
			_mission_planning.confirm_deployment()
		if _tactical_hud != null:
			_tactical_hud.toggle_dope_card(true)
		if _accessibility_panel != null:
			_accessibility_panel.cycle_palette()
	elif _bench_phase == 1 and _bench_elapsed >= 1.4 and _boreal_outpost != null and _player != null:
		_bench_phase = 2
		var muzzle_p: Vector3 = _player.global_position + Vector3(0.0, 1.5, 0.0)
		var radar_p: Vector3 = _boreal_outpost.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0) if _boreal_outpost.radar_hit_zone != null else (muzzle_p + Vector3(0.0, 0.0, -70.0))
		var dir: Vector3 = (radar_p - muzzle_p).normalized()
		var ammo: AmmoSpec = _player.weapon_controller.database.get_ammo("762_ap")
		_boreal_outpost.projectile_manager.spawn_projectile(muzzle_p, dir, ammo, "mr762_talon")
	elif _bench_phase == 2 and _bench_elapsed >= 2.2:
		_bench_phase = 3
		if _shot_telemetry != null:
			_shot_telemetry.toggle_debrief(true)
	elif _bench_phase == 3 and _bench_elapsed >= 3.2 and _photo_mode != null and _player != null:
		_bench_phase = 4
		if _shot_telemetry != null:
			_shot_telemetry.toggle_debrief(false)
		_photo_mode.enter_photo_mode(_player._camera_rig, _tactical_hud, _player.global_position)
		_photo_mode.move_freecam(Vector3(3.0, 1.5, -2.0))
		_photo_mode.set_lens_controls(38.0, 4.0, true, 16.0)
		_bench_stage8_photo_ok = _photo_mode.active and _tactical_hud.is_cutscene_hidden
	elif _bench_phase == 4 and _bench_elapsed >= 4.2 and _photo_mode != null:
		_bench_phase = 5
		_photo_mode.exit_photo_mode()
		_bench_stage8_photo_ok = _bench_stage8_photo_ok and not _photo_mode.active and not _tactical_hud.is_cutscene_hidden

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage9_benchmark(_delta: float) -> void:
	if _bench_phase == 0 and _bench_elapsed >= 0.4 and _open_world_director != null and _player != null:
		_bench_phase = 1
		_open_world_director.step_director(Vector3(280.0, 0.0, -45.0))
		_open_world_director.resupply_at_fob(_player, 2.0)
	elif _bench_phase == 1 and _bench_elapsed >= 1.4 and _scenario_editor_panel != null:
		_bench_phase = 2
		_scenario_editor_panel.cycle_objective_preset()
		_scenario_editor_panel.launch_playtest()
	elif _bench_phase == 2 and _bench_elapsed >= 2.4 and _spotter_relay != null and _boreal_outpost != null and _player != null:
		_bench_phase = 3
		var ammo: AmmoSpec = _player.weapon_controller.database.get_ammo("762_ap")
		var tgt_p: Vector3 = _boreal_outpost.radar_hit_zone.global_position if _boreal_outpost.radar_hit_zone != null else Vector3(0.0, 4.0, -90.0)
		_spotter_relay.request_range_wind_callout(_player.global_position, tgt_p, _boreal_outpost.projectile_manager.solver, ammo)
	elif _bench_phase == 3 and _bench_elapsed >= 3.4:
		_bench_phase = 4
		var pkt: String = _async_ghost_sync.export_ghost_packet("Falcon-One", {"drill_id": "drill_cold_bore_300m", "medal": "GOLD", "score": 965.0, "spread_moa": 0.72, "elapsed_s": 5.4, "hits": 1}, _spotter_relay.callout_log if _spotter_relay != null else [])
		var imp: Dictionary = _async_ghost_sync.verify_and_import_packet(pkt)
		_bench_stage9_ghost_ok = bool(imp.get("ok", false))

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _step_stage10_benchmark(delta: float) -> void:
	if _bench_ai_lod == null and _boreal_outpost != null:
		_bench_ai_lod = AiLodScheduler.new()
		_bench_ai_lod.apply_quality_tier(int(platform.quality.current_tier))
		_bench_squad = SquadCoordinator.new()
		_bench_squad.name = "BenchSquad10"
		_boreal_outpost.add_child(_bench_squad)
		_bench_ai_lod.register_squad(_bench_squad)
		for idx: int in range(12):
			var ag := TacticalNpcAgent.new()
			ag.npc_id = "s10_npc_%d" % idx
			ag.numeric_id = 300 + idx
			ag.position = Vector3(float(idx - 6) * 4.0, 9.0, -40.0 - float(idx) * 8.0)
			ag.bind_world(_boreal_outpost.nav_manager, _boreal_outpost.cover_graph, _boreal_outpost.terrain_chunk, _boreal_outpost.atmosphere_controller, _boreal_outpost.forensic_traces)
			_bench_squad.add_child(ag)
			_bench_squad.register_member(ag)
			_bench_ai_lod.register_agent(ag)

	var viewer_p: Vector3 = _player.global_position if _player != null else Vector3.ZERO
	if _bench_ai_lod != null and _boreal_outpost != null:
		_bench_ai_lod.step_all(delta, viewer_p, _player, _boreal_outpost.foliage_field)

	if _bench_phase == 0 and _bench_elapsed >= 0.5 and _tactical_hud != null:
		_bench_phase = 1
		_tactical_hud.toggle_dope_card(true)
	elif _bench_phase == 1 and _bench_elapsed >= 1.5 and _open_world_director != null:
		_bench_phase = 2
		_open_world_director.step_director(Vector3(280.0, 0.0, -45.0))
	elif _bench_phase == 2 and _bench_elapsed >= 2.8 and _boreal_outpost != null and _player != null:
		_bench_phase = 3
		var ammo: AmmoSpec = _player.weapon_controller.database.get_ammo("762_ap")
		_boreal_outpost.projectile_manager.spawn_projectile(_player.global_position + Vector3(0.0, 1.5, 0.0), Vector3.FORWARD, ammo, "mr762_talon")

	if _bench_elapsed >= _bench_duration_s:
		_write_stage1_benchmark()
		get_tree().quit(0)


func _record_stage24_scene_snapshot(scene_key: String) -> void:
	_bench_stage24_scenes[scene_key] = {
		"at_s": snappedf(_bench_elapsed, 0.1),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"fps": snappedf(Performance.get_monitor(Performance.TIME_FPS), 0.1),
		"static_ram_mb": snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1),
		"peak_ram_mb": snappedf(float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0), 0.1),
		"video_mem_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
	}


func _step_stage24_benchmark(delta: float) -> void:
	var third_s: float = _bench_duration_s / 3.0
	if _bench_phase == 0 and _bench_elapsed >= third_s - 0.5:
		_record_stage24_scene_snapshot("proving_ground")
		_bench_phase = 1
		deploy_to_campaign_op("op_frostline_relay")
	elif _bench_phase == 1 and _bench_elapsed >= third_s * 1.4 and _boreal_outpost != null:
		_bench_phase = 2
		if _boreal_outpost.atmosphere_controller != null:
			_boreal_outpost.atmosphere_controller.transition_weather("alpine_blizzard", 0.0)
	elif _bench_phase == 2 and _bench_elapsed >= third_s * 2.0 - 0.5:
		_record_stage24_scene_snapshot("boreal_outpost")
		_bench_phase = 3
		deploy_to_campaign_op("op_glass_watchtower")
	elif _bench_phase == 3 and _bench_elapsed >= third_s * 2.4 and _arid_canyon != null:
		_bench_phase = 4
		if _arid_canyon.atmosphere_controller != null:
			_arid_canyon.atmosphere_controller.transition_weather("clear_day", 0.0)

	if _boreal_outpost != null and _boreal_outpost.streaming_controller != null and _player != null:
		_boreal_outpost.streaming_controller.update_streaming(_player.global_position)
	if _arid_canyon != null and _arid_canyon.streaming_controller != null and _player != null:
		_arid_canyon.streaming_controller.update_streaming(_player.global_position)
	var _unused_d := delta

	if _bench_elapsed >= _bench_duration_s:
		_record_stage24_scene_snapshot("arid_canyon")
		_write_stage1_benchmark()
		get_tree().quit(0)


func _notification(what: int) -> void:
	if platform == null:
		return
	if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT:
		sync_mouse_capture_mode(true)
	elif what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN:
		sync_mouse_capture_mode(false)
	var state_str: String = platform.lifecycle.handle_notification(what)
	if not state_str.is_empty():
		EventBus.lifecycle_state_changed.emit(state_str)
	if what == MainLoop.NOTIFICATION_APPLICATION_PAUSED or what == Node.NOTIFICATION_WM_CLOSE_REQUEST or what == MainLoop.NOTIFICATION_CRASH:
		# Flush clean runtime state on background/exit/crash notification
		var autosave := {
			"last_lifecycle": state_str if not state_str.is_empty() else "crash_or_exit",
			"clean_shutdown": what != MainLoop.NOTIFICATION_CRASH,
			"tier": int(platform.quality.current_tier),
		}
		var res: Dictionary = platform.storage.save_slot("autosave_meta", autosave)
		if res.get("ok", false):
			EventBus.save_completed.emit("autosave_meta", false)
		_save_career_profile()


func _apply_baseline_view_preset() -> void:
	if _visual_baseline_cam == null:
		_visual_baseline_cam = Camera3D.new()
		_visual_baseline_cam.name = "BaselinePresetCam"
		_visual_baseline_cam.near = 0.05
		_visual_baseline_cam.far = 2000.0
		add_child(_visual_baseline_cam)
	var pos := Vector3.ZERO
	var tgt := Vector3(0.0, 2.0, -30.0)
	var fov := 54.0
	if _visual_baseline_view == "vista" and (_boreal_outpost != null or _arid_canyon != null or _coastal_harbor != null):
		if _coastal_harbor != null:
			pos = Vector3(-34.0, 20.0, -56.0)
			tgt = Vector3(-2.0, 2.0, -165.0)
			fov = 56.0
		else:
			var cy0: float = _arid_canyon.sample_canyon_height_at(0.0, -48.0) if _arid_canyon != null else 6.0
			pos = Vector3(-28.0, cy0 + 22.0, 20.0)
			tgt = Vector3(-4.0, cy0 + 4.0, -48.0)
			fov = 56.0
	elif _visual_baseline_view == "character" and _boreal_outpost != null and not _boreal_outpost.placed_civilians.is_empty():
		var civ: Node3D = _boreal_outpost.placed_civilians[0]
		var cy: float = civ.global_position.y
		pos = Vector3(civ.global_position.x + 0.65, cy + 1.48, civ.global_position.z + 1.85)
		tgt = Vector3(civ.global_position.x, cy + 1.32, civ.global_position.z)
		fov = 38.0
	elif _visual_baseline_view == "interior" and _boreal_outpost != null:
		var oy: float = _boreal_outpost.terrain_chunk.sample_height_at(0.0, -45.0)
		pos = Vector3(1.15, oy + 1.55, -43.3)
		tgt = Vector3(-0.6, oy + 1.25, -45.8)
		fov = 58.0
	elif _visual_baseline_view == "water" and _boreal_outpost != null:
		var ty: float = _boreal_outpost.terrain_chunk.sample_height_at(-19.5, -24.5)
		pos = Vector3(-12.2, ty + 2.8, -20.2)
		tgt = Vector3(-19.5, ty + 0.95, -24.5)
		fov = 48.0
	elif _visual_baseline_view == "closeup_rifle" and _player != null and _player._camera_rig != null:
		_visual_baseline_fov = 32.0
		_player._camera_rig.base_fov = 32.0
		_player._camera_rig.camera.fov = 32.0
		if _player.viewmodel_rig != null:
			_player.viewmodel_rig.position = Vector3(0.08, -0.06, -0.08)
		return
	elif _visual_baseline_view == "main_menu" and _pause_menu != null:
		_pause_menu.open_main_menu()
		sync_mouse_capture_mode()
		return
	elif _visual_baseline_view == "armory" and _armory_overlay != null:
		_armory_overlay.toggle_overlay(true)
		sync_mouse_capture_mode()
		return
	elif _visual_baseline_view == "settings_overlay" and _settings_overlay != null:
		_settings_overlay.toggle_overlay(true)
		sync_mouse_capture_mode()
		return
	elif _visual_baseline_view == "tutorial" and _tutorial_ctrl != null:
		start_guided_tutorial()
		return
	elif _visual_baseline_view == "live_op" and _boreal_outpost != null:
		deploy_to_campaign_op("op_frostline_relay")
		_pause_menu.toggle_menu(false)
		sync_mouse_capture_mode()
		return
	elif _visual_baseline_view == "debrief" and _mission_debrief != null:
		_mission_debrief.show_outcome({
			"mission_id": "op_frostline_relay",
			"operational_mode": "campaign",
			"status": "COMPLETED",
			"grade": "S",
			"elapsed_s": 142.6,
			"shots_fired": 5,
			"headshots": 2,
			"combat_alerts": 0,
			"secondary_completed": 1,
			"secondary_total": 1,
			"stealth_ghost": true,
			"reason": "objectives_complete",
			"xp_earned": 590,
			"career_xp": 840,
			"prev_rank": 3,
			"new_rank": 4,
			"rank": 4,
			"rank_title": "Recon Specialist",
			"new_achievements": PackedStringArray(["ach_s_rank", "ach_silent_valley", "ach_radar_saboteur"]),
			"newly_unlocked": PackedStringArray(["s90_whisper", "762_ap"]),
			"consequence_flags": PackedStringArray(["radar_destroyed", "comms_compromised", "vanguard_officer_down", "ghost_extract"]),
		})
		sync_mouse_capture_mode()
		return
	elif _visual_baseline_view == "binoculars_hud" and _player != null and _player._camera_rig != null:
		_player.binoculars_active = true
		_player.binocular_zoom_idx = 1
		_player._camera_rig.pitch = -0.0025
		_player._camera_rig.binoculars_active = true
		_player._camera_rig.binoculars_fov = _player.compute_binocular_fov_deg(_player._camera_rig.base_fov)
		_player._camera_rig.camera.fov = _player._camera_rig.binoculars_fov
		_visual_baseline_fov = _player._camera_rig.binoculars_fov
		return
	elif _visual_baseline_view == "scoped_hud" and _player != null and _player._camera_rig != null and platform != null:
		_player._camera_rig.pitch = -0.0025
		platform.input.set_toggle_mode(&"ads", true)
		var rmb := InputEventMouseButton.new()
		rmb.button_index = MOUSE_BUTTON_RIGHT
		rmb.pressed = true
		platform.input.process_input_event(rmb)
		_player._camera_rig.ads_fov = _player.weapon_controller.optic_controller.compute_optical_fov_deg(_player._camera_rig.base_fov)
		_player._camera_rig.camera.fov = _player._camera_rig.ads_fov
		_visual_baseline_fov = _player._camera_rig.ads_fov
		return
	elif _visual_baseline_view == "thermal_scope" and _player != null and _player._camera_rig != null and platform != null:
		if _player.tactical_gear != null:
			_player.tactical_gear.set_optic_mode(TacticalGearController.OpticMode.THERMAL_WH)
			_player.tactical_gear.toggle_kestrel(true)
		if _tactical_hud != null:
			_tactical_hud.toggle_dope_card(true)
		_player._camera_rig.pitch = -0.0025
		platform.input.set_toggle_mode(&"ads", true)
		var rmb_t := InputEventMouseButton.new()
		rmb_t.button_index = MOUSE_BUTTON_RIGHT
		rmb_t.pressed = true
		platform.input.process_input_event(rmb_t)
		_player._camera_rig.ads_fov = _player.weapon_controller.optic_controller.compute_optical_fov_deg(_player._camera_rig.base_fov)
		_player._camera_rig.camera.fov = _player._camera_rig.ads_fov
		_visual_baseline_fov = _player._camera_rig.ads_fov
		return
	elif _visual_baseline_view == "hit_feedback" and _player != null and _proving_ground != null:
		_player.weapon_controller.try_fire(0)
		var hit_tgt: Node3D = _proving_ground.placed_targets[2] if _proving_ground.placed_targets.size() >= 3 else null
		if hit_tgt != null:
			_proving_ground.trigger_target_reaction(hit_tgt, "VITAL_TORSO")
		if EventBus != null:
			EventBus.projectile_impacted.emit({
				"weapon_id": "mr762_talon",
				"ammo_id": "762_match",
				"collider_name": "SteelTarget_300m",
				"target_name": "SteelTarget_300m",
				"surface_material": "ar500_steel",
				"outcome": "STOP",
				"hit_zone": {"zone": "VITAL_TORSO", "damage": 180.0, "armor_defeated": true, "health_remaining": 9820.0},
				"is_target_hit": true,
				"points": 350,
				"hit_pos": Vector3(0.0, 1.0, -300.0),
				"hit_normal": Vector3(0.0, 0.0, 1.0),
				"distance_m": 300.0,
				"time_of_flight_s": 0.38,
				"impact_speed_mps": 652.0,
				"kinetic_energy_j": 2415.0,
			})
		_refresh_overlay()
		return
	if _player != null and _player.viewmodel_rig != null:
		_player.viewmodel_rig.visible = false
	if _player != null and _player._camera_rig != null and is_instance_valid(_player._camera_rig.camera):
		_player._camera_rig.camera.current = false
	_visual_baseline_cam.position = pos
	_visual_baseline_cam.fov = fov
	_visual_baseline_cam.look_at(tgt, Vector3.UP)
	_visual_baseline_cam.current = true


func _capture_visual_baseline_and_quit() -> void:
	DirAccess.make_dir_recursive_absolute(_visual_baseline_dir)
	var png_name: String = "%s_%s.png" % [_visual_baseline_scene, _visual_baseline_tag]
	var png_path: String = _visual_baseline_dir.path_join(png_name)
	var img_w: int = 0
	var img_h: int = 0
	if DisplayServer.get_name() != "headless":
		var tex: ViewportTexture = get_viewport().get_texture()
		if tex != null:
			var img: Image = tex.get_image()
			if img != null and not img.is_empty():
				img_w = img.get_width()
				img_h = img.get_height()
				img.save_png(png_path)

	var snap: Dictionary = telemetry.get_snapshot()
	var gpu_name: String = "headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
	var entry := {
		"scene": _visual_baseline_scene,
		"tag": _visual_baseline_tag,
		"png_file": png_name,
		"image_width": img_w,
		"image_height": img_h,
		"gpu_adapter": gpu_name,
		"rendering_method": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus")),
		"quality_tier": QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)],
		"avg_fps": snap.get("avg_fps", 0.0),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives_in_frame": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"static_ram_mb": snap.get("static_ram_mb", 0.0),
		"video_mem_mb": snap.get("video_mem_mb", 0.0),
		"object_count": snap.get("object_count", 0),
		"shader_warmup_ms": snappedf(_last_warmup_ms, 0.01),
	}

	var metrics_path: String = _visual_baseline_dir.path_join("baseline_metrics.json")
	var payload: Dictionary = {"baseline_version": "1.0.0", "captures": {}}
	if FileAccess.file_exists(metrics_path):
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(metrics_path)) == OK and typeof(parser.data) == TYPE_DICTIONARY:
			payload = parser.data as Dictionary
			if not payload.has("captures") or not (payload["captures"] is Dictionary):
				payload["captures"] = {}
	(payload["captures"] as Dictionary)["%s_%s" % [_visual_baseline_scene, _visual_baseline_tag]] = entry
	var f := FileAccess.open(metrics_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "  ") + "\n")
		f.close()
	print("[VISUAL BASELINE] Saved %s (%dx%d, draw_calls=%d, prims=%d)" % [png_name, img_w, img_h, int(entry["draw_calls"]), int(entry["primitives_in_frame"])])
	get_tree().quit(0)


func _run_test_suites() -> void:
	var tests_root: String = ""
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in user_args:
		if a.begins_with("--tests-root="):
			tests_root = a.substr("--tests-root=".length())
	var runner_script: Script = load("res://core/test_harness.gd")
	var runner: Object = runner_script.new()
	var rc: int = await runner.call("run_all", self, tests_root)
	get_tree().quit(rc)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _freeroam_overlay != null:
		_freeroam_overlay.level_ref = null
	if _scenario_editor_panel != null:
		_scenario_editor_panel.level_ref = null
	if _mission_planning != null:
		_mission_planning.level_ref = null
	if _open_world_director != null:
		_open_world_director.bind_world_systems(null, null, null)
	if _scene_director != null:
		_scene_director.unload_active_level(self)
	for lvl: Node in [_boreal_outpost, _arid_canyon, _coastal_harbor, _subarctic_fortress]:
		if is_instance_valid(lvl):
			var pl: PbrMaterialLibrary = lvl.get("pbr_library") as PbrMaterialLibrary
			if pl != null:
				pl.clear_cache()
	_proving_ground = null
	_boreal_outpost = null
	_arid_canyon = null
	_coastal_harbor = null
	_subarctic_fortress = null
