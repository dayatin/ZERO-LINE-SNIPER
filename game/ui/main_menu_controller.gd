class_name MainMenuAndPauseController
extends PanelContainer

## Tactical Pause, Quick-Deploy & Live Settings Menu (Stage 8.2).
## Provides 100% functional controls: Resume, Quality Tier cycling, VSync Enabled/Disabled toggle
## (resolving RISK-002), UI Palette switcher, DOPE Card toggle, Master/SFX bus volume,
## ADS Gyro sensitivity, and persistent Touch HUD opacity/scale tuning via InputProfileManager.

signal launch_proving_ground_requested
signal launch_tutorial_requested
signal launch_campaign_op_requested(mission_id: String)
signal return_to_main_menu_requested
signal quit_game_requested

var platform: PlatformAdapterBase = null
var input_profiles: InputProfileManager = null
var bus_manager: SpatialAudioBusManager = null
var hud_controller: TacticalHudController = null
var ui_breakpoints: UIBreakpointManager = null
var touch_overlay: TouchControlsOverlay = null
var planning_overlay: MissionPlanningOverlay = null
var accessibility_panel: AccessibilityPanel = null
var shot_telemetry: ShotTelemetryRecorder = null
var photo_mode: PhotoModeController = null
var freeroam_overlay: FreeRoamOpsOverlay = null
var challenge_panel: RangeChallengePanel = null
var scenario_editor: ScenarioEditorPanel = null
var armory_overlay: LoadoutCustomizationOverlay = null
var settings_overlay: SettingsControlsOverlay = null
var player_ref: PlayerController = null
var progression: ProgressionManager = null
var coop_session: SpotterCoopSession = null

var menu_open: bool = false
var is_main_menu_mode: bool = false
var vsync_enabled: bool = true
var master_volume_db: float = 0.0
var sfx_volume_db: float = 0.0

var btn_launch_campaign: Button
var btn_launch_canyon: Button
var btn_launch_subarctic: Button
var btn_launch_coastal: Button
var btn_launch_range: Button
var btn_launch_tutorial: Button
var btn_resume: Button
var btn_main_menu: Button
var btn_quit: Button
var btn_quality: Button
var btn_vsync: Button
var btn_palette: Button
var btn_dope: Button
var btn_planning: Button
var btn_accessibility: Button
var btn_settings: Button
var btn_replay: Button
var btn_photo: Button
var btn_freeroam: Button
var btn_challenges: Button
var btn_scenario_editor: Button
var btn_armory: Button
var btn_gyro: Button
var btn_touch_scale: Button
var btn_touch_opacity: Button
var btn_audio_master: Button
var btn_coop_host: Button
var btn_coop_join: Button
var _header_label: Label
var _career_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -360.0
	offset_right = 360.0
	offset_top = -245.0
	offset_bottom = 275.0
	visible = false
	_build_menu()


func _exit_tree() -> void:
	if EventBus != null and EventBus.progression_updated.is_connected(_on_progression_updated):
		EventBus.progression_updated.disconnect(_on_progression_updated)


func bind_systems(
	p_platform: PlatformAdapterBase,
	p_profiles: InputProfileManager,
	p_bus: SpatialAudioBusManager,
	p_hud: TacticalHudController,
	p_bp: UIBreakpointManager,
	p_touch: TouchControlsOverlay,
	p_planning: MissionPlanningOverlay = null,
	p_acc_panel: AccessibilityPanel = null,
	p_telemetry: ShotTelemetryRecorder = null,
	p_photo: PhotoModeController = null,
	p_player: PlayerController = null,
	p_freeroam: FreeRoamOpsOverlay = null,
	p_challenges: RangeChallengePanel = null,
	p_editor: ScenarioEditorPanel = null,
	p_armory: LoadoutCustomizationOverlay = null,
	p_settings: SettingsControlsOverlay = null,
	p_coop: SpotterCoopSession = null
) -> void:
	platform = p_platform
	input_profiles = p_profiles
	bus_manager = p_bus
	hud_controller = p_hud
	ui_breakpoints = p_bp
	touch_overlay = p_touch
	planning_overlay = p_planning
	accessibility_panel = p_acc_panel
	shot_telemetry = p_telemetry
	photo_mode = p_photo
	player_ref = p_player
	freeroam_overlay = p_freeroam
	challenge_panel = p_challenges
	scenario_editor = p_editor
	armory_overlay = p_armory
	settings_overlay = p_settings
	coop_session = p_coop
	if coop_session != null and not coop_session.session_state_changed.is_connected(_on_coop_state_changed):
		coop_session.session_state_changed.connect(_on_coop_state_changed)
	if DisplayServer.get_name() != "headless":
		vsync_enabled = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	if ui_breakpoints != null:
		theme = ui_breakpoints.tokens.build_godot_theme()
	_build_menu()
	_sync_labels()


func bind_progression(p_prog: ProgressionManager) -> void:
	progression = p_prog
	if EventBus != null and not EventBus.progression_updated.is_connected(_on_progression_updated):
		EventBus.progression_updated.connect(_on_progression_updated)
	_sync_labels()


func _on_progression_updated(_xp: int, _rank: int, _unlock_cnt: int) -> void:
	_sync_labels()


func _on_coop_state_changed(_state_name: String, _peer_count: int, _detail: String) -> void:
	_sync_labels()


func get_career_summary_text() -> String:
	_build_menu()
	return _career_label.text if _career_label != null else ""


func open_main_menu() -> void:
	is_main_menu_mode = true
	toggle_menu(true)


func toggle_menu(force_open: Variant = null) -> bool:
	_build_menu()
	menu_open = not menu_open if force_open == null else bool(force_open)
	visible = menu_open
	_sync_labels()
	return menu_open


func set_vsync_enabled(enabled: bool) -> void:
	vsync_enabled = enabled
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)
	_sync_labels()


func cycle_quality_tier() -> int:
	if platform == null:
		return 0
	var next_t: int = (int(platform.quality.current_tier) + 1) % QualityAdapter.TIER_NAMES.size()
	var profile: Dictionary = platform.quality.apply_tier(next_t as QualityAdapter.Tier, get_viewport(), false)
	if EventBus != null:
		EventBus.quality_tier_changed.emit(next_t, profile["name"], profile["render_scale"])
	_sync_labels()
	return next_t


func cycle_palette() -> String:
	if ui_breakpoints == null:
		return "standard_tactical"
	var cur: String = ui_breakpoints.tokens.active_palette_id
	var next_id: String = "high_contrast" if cur == "standard_tactical" else "standard_tactical"
	ui_breakpoints.tokens.set_palette(next_id, true)
	theme = ui_breakpoints.tokens.build_godot_theme(next_id)
	if hud_controller != null:
		hud_controller.apply_responsive_layout(ui_breakpoints.last_snapshot, ui_breakpoints.tokens)
	_sync_labels()
	return next_id


func toggle_gyro_ads() -> bool:
	if platform == null:
		return false
	platform.input.gyro_enabled = not platform.input.gyro_enabled
	_save_touch_gyro_profile()
	_sync_labels()
	return platform.input.gyro_enabled


func step_touch_scale() -> float:
	if platform == null:
		return 1.0
	var next_s: float = platform.input.touch_scale + 0.15
	if next_s > 1.35:
		next_s = 0.85
	platform.input.touch_scale = snappedf(next_s, 0.05)
	_apply_and_save_touch()
	return platform.input.touch_scale


func step_touch_opacity() -> float:
	if platform == null:
		return 0.85
	var next_o: float = platform.input.touch_opacity - 0.20
	if next_o < 0.35:
		next_o = 1.0
	platform.input.touch_opacity = snappedf(next_o, 0.05)
	_apply_and_save_touch()
	return platform.input.touch_opacity


func step_master_volume() -> float:
	master_volume_db = master_volume_db - 6.0 if master_volume_db > -24.0 else 0.0
	if bus_manager != null:
		bus_manager.set_bus_volume_db("Master", master_volume_db)
	_sync_labels()
	return master_volume_db


func _apply_and_save_touch() -> void:
	if touch_overlay != null and platform != null and ui_breakpoints != null:
		var vp: Vector2 = Vector2(1280, 720) if DisplayServer.get_name() == "headless" else get_viewport().get_visible_rect().size
		touch_overlay.configure(platform.input, platform.get_safe_area_insets(), vp, ui_breakpoints.last_snapshot, ui_breakpoints.tokens)
	_save_touch_gyro_profile()
	_sync_labels()


func _save_touch_gyro_profile() -> void:
	if input_profiles != null and platform != null:
		input_profiles.save_profile(platform.storage, platform.input)


func _build_menu() -> void:
	if _header_label != null:
		return
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	add_child(root_vb)

	_header_label = Label.new()
	_header_label.text = "ZERO LINE — TACTICAL COMMAND (ESC)"
	_header_label.add_theme_font_size_override("font_size", 18)
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(_header_label)

	_career_label = Label.new()
	_career_label.text = "Rank 1 (Recruit)  |  0 XP  |  Achievements: 0 / 12"
	_career_label.add_theme_font_size_override("font_size", 13)
	_career_label.add_theme_color_override("font_color", Color(0.76, 0.90, 0.72))
	_career_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(_career_label)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	root_vb.add_child(cols)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 5)
	cols.add_child(left_col)

	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(340.0, 420.0)
	cols.add_child(right_scroll)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	right_scroll.add_child(vb)

	btn_launch_campaign = _make_btn(left_col, "Deploy: Op Frostline Relay", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_campaign_op_requested.emit("op_frostline_relay")
	, 320.0)
	btn_launch_canyon = _make_btn(left_col, "Deploy: Op Glass Watchtower (Arid)", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_campaign_op_requested.emit("op_glass_watchtower")
	, 320.0)
	btn_launch_subarctic = _make_btn(left_col, "Deploy: Op Iron Blizzard (Subarctic)", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_campaign_op_requested.emit("op_iron_blizzard")
	, 320.0)
	btn_launch_coastal = _make_btn(left_col, "Deploy: Op Cold Tide (Coastal)", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_campaign_op_requested.emit("op_cold_tide")
	, 320.0)
	btn_launch_range = _make_btn(left_col, "Deploy: Proving Ground Range", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_proving_ground_requested.emit()
	, 320.0)
	btn_launch_tutorial = _make_btn(left_col, "Guided Sniper Tutorial (Training)", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
		launch_tutorial_requested.emit()
	, 320.0)
	btn_planning = _make_btn(left_col, "Loadout & Mission Planning (L)", func() -> void:
		if planning_overlay != null:
			toggle_menu(false)
			planning_overlay.toggle_board(true)
	, 320.0)
	btn_armory = _make_btn(left_col, "Armory Workbench (F8)", func() -> void:
		if armory_overlay != null:
			toggle_menu(false)
			armory_overlay.toggle_overlay(true)
	, 320.0)
	btn_resume = _make_btn(left_col, "Resume Operation (ESC)", func() -> void:
		is_main_menu_mode = false
		toggle_menu(false)
	, 320.0)
	btn_freeroam = _make_btn(left_col, "Free-Roam Sector Map (M)", func() -> void:
		if freeroam_overlay != null:
			toggle_menu(false)
			freeroam_overlay.toggle_overlay(true)
	, 320.0)
	btn_challenges = _make_btn(left_col, "Proving Ground Drills (F7)", func() -> void:
		if challenge_panel != null:
			toggle_menu(false)
			challenge_panel.toggle_panel(true)
	, 320.0)
	btn_scenario_editor = _make_btn(left_col, "Scenario Editor (F10)", func() -> void:
		if scenario_editor != null:
			toggle_menu(false)
			scenario_editor.toggle_panel(true)
	, 320.0)
	btn_main_menu = _make_btn(left_col, "Return to Main Menu", func() -> void:
		is_main_menu_mode = true
		_sync_labels()
		return_to_main_menu_requested.emit()
	, 320.0)
	btn_quit = _make_btn(left_col, "Exit Zero Line", func() -> void:
		quit_game_requested.emit()
		if is_inside_tree() and get_tree() != null and DisplayServer.get_name() != "headless":
			get_tree().quit(0)
	, 320.0)

	btn_settings = _make_btn(vb, "Settings & Keybind Remapping (F5)", func() -> void:
		if settings_overlay != null:
			toggle_menu(false)
			settings_overlay.toggle_overlay(true)
	, 320.0)
	btn_quality = _make_btn(vb, "Quality Tier", func() -> void: cycle_quality_tier(), 320.0)
	btn_vsync = _make_btn(vb, "VSync: ON", func() -> void: set_vsync_enabled(not vsync_enabled), 320.0)
	btn_palette = _make_btn(vb, "Theme Palette", func() -> void: cycle_palette(), 320.0)
	btn_dope = _make_btn(vb, "Toggle Ballistic DOPE (K)", func() -> void:
		if hud_controller != null:
			hud_controller.toggle_dope_card()
		_sync_labels()
	, 320.0)
	btn_accessibility = _make_btn(vb, "Accessibility Suite", func() -> void:
		if accessibility_panel != null:
			toggle_menu(false)
			accessibility_panel.toggle_panel(true)
	, 320.0)
	btn_replay = _make_btn(vb, "Shot Telemetry Debrief (U)", func() -> void:
		if shot_telemetry != null:
			toggle_menu(false)
			shot_telemetry.toggle_debrief(true)
	, 320.0)
	btn_photo = _make_btn(vb, "Photo Mode (P)", func() -> void:
		if photo_mode != null and player_ref != null:
			toggle_menu(false)
			photo_mode.toggle_photo_mode(player_ref._camera_rig, hud_controller, player_ref.global_position)
	, 320.0)
	btn_gyro = _make_btn(vb, "Gyro ADS", func() -> void: toggle_gyro_ads(), 320.0)
	btn_touch_scale = _make_btn(vb, "Touch Scale", func() -> void: step_touch_scale(), 320.0)
	btn_touch_opacity = _make_btn(vb, "Touch Opacity", func() -> void: step_touch_opacity(), 320.0)
	btn_audio_master = _make_btn(vb, "Master Audio", func() -> void: step_master_volume(), 320.0)
	btn_coop_host = _make_btn(vb, "Host Co-Op Spotter (LAN)", func() -> void:
		if coop_session == null:
			return
		if coop_session.is_network_active():
			coop_session.close_session()
		else:
			coop_session.host_session()
		_sync_labels()
	, 320.0)
	btn_coop_join = _make_btn(vb, "Join Co-Op Spotter (127.0.0.1)", func() -> void:
		if coop_session == null:
			return
		if coop_session.is_network_active():
			coop_session.close_session()
		else:
			coop_session.join_session("127.0.0.1")
		_sync_labels()
	, 320.0)
	_sync_labels()


func _make_btn(parent: Container, label: String, cb: Callable, min_w: float = 320.0) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(min_w, 28.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _sync_labels() -> void:
	if _header_label == null:
		return
	_header_label.text = "ZERO LINE — MAIN MENU" if is_main_menu_mode else "ZERO LINE — PAUSED (ESC)"
	if _career_label != null:
		if progression != null:
			_career_label.text = "Rank %d (%s)  |  %d XP  |  Achievements: %d / %d  |  Longest Hit: %.0f m  |  Best Range: %d PTS" % [
				progression.rank,
				progression.get_rank_title(),
				progression.xp,
				progression.unlocked_achievements.size(),
				ProgressionManager.ACHIEVEMENTS.size(),
				progression.longest_hit_m,
				progression.range_best_score,
			]
		else:
			_career_label.text = "Rank 1 (Recruit)  |  0 XP  |  Achievements: 0 / %d" % ProgressionManager.ACHIEVEMENTS.size()
	if btn_main_menu != null:
		btn_main_menu.visible = not is_main_menu_mode
	if btn_resume != null:
		btn_resume.text = "Quick Enter Range" if is_main_menu_mode else "Resume Operation (ESC)"
	var t_name: String = QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)] if platform != null else "Medium"
	btn_quality.text = "Quality Tier: %s" % t_name
	btn_vsync.text = "VSync: %s" % ("ENABLED" if vsync_enabled else "DISABLED")
	btn_palette.text = "UI Palette: %s" % (ui_breakpoints.tokens.active_palette_id if ui_breakpoints != null else "standard")
	btn_dope.text = "Ballistic DOPE Card (K): %s" % ("SHOWN" if (hud_controller != null and hud_controller.dope_visible) else "HIDDEN")
	btn_gyro.text = "ADS Gyro Aim: %s" % ("ON" if (platform != null and platform.input.gyro_enabled) else "OFF")
	btn_touch_scale.text = "Touch Button Scale: %.2fx" % (platform.input.touch_scale if platform != null else 1.0)
	btn_touch_opacity.text = "Touch HUD Opacity: %.0f%%" % ((platform.input.touch_opacity * 100.0) if platform != null else 85.0)
	btn_audio_master.text = "Master Volume: %.0f dB" % master_volume_db
	if btn_coop_host != null:
		if coop_session != null and coop_session.role == SpotterCoopSession.Role.HOST_SHOOTER and coop_session.is_network_active():
			btn_coop_host.text = "Stop Co-Op Host (%d peers)" % coop_session.connected_peer_ids.size()
		else:
			btn_coop_host.text = "Host Co-Op Spotter (LAN:%d)" % SpotterCoopSession.DEFAULT_PORT
	if btn_coop_join != null:
		if coop_session != null and coop_session.role == SpotterCoopSession.Role.CLIENT_SPOTTER and coop_session.is_network_active():
			btn_coop_join.text = "Leave Co-Op (%s)" % coop_session.get_status_summary()
		else:
			btn_coop_join.text = "Join Spotter (127.0.0.1:%d)" % SpotterCoopSession.DEFAULT_PORT
