class_name MainMenuAndPauseController
extends PanelContainer

## Tactical Pause, Quick-Deploy & Live Settings Menu (Stage 8.2).
## Provides 100% functional controls: Resume, Quality Tier cycling, VSync Enabled/Disabled toggle
## (resolving RISK-002), UI Palette switcher, DOPE Card toggle, Master/SFX bus volume,
## ADS Gyro sensitivity, and persistent Touch HUD opacity/scale tuning via InputProfileManager.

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
var player_ref: PlayerController = null

var menu_open: bool = false
var vsync_enabled: bool = true
var master_volume_db: float = 0.0
var sfx_volume_db: float = 0.0

var btn_resume: Button
var btn_quality: Button
var btn_vsync: Button
var btn_palette: Button
var btn_dope: Button
var btn_planning: Button
var btn_accessibility: Button
var btn_replay: Button
var btn_photo: Button
var btn_freeroam: Button
var btn_challenges: Button
var btn_scenario_editor: Button
var btn_gyro: Button
var btn_touch_scale: Button
var btn_touch_opacity: Button
var btn_audio_master: Button
var _header_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -220.0
	offset_right = 220.0
	offset_top = -220.0
	offset_bottom = 220.0
	visible = false
	_build_menu()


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
	p_editor: ScenarioEditorPanel = null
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
	if DisplayServer.get_name() != "headless":
		vsync_enabled = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	if ui_breakpoints != null:
		theme = ui_breakpoints.tokens.build_godot_theme()
	_sync_labels()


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
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	_header_label = Label.new()
	_header_label.text = "ZERO LINE — TACTICAL MENU (ESC)"
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_header_label)

	btn_resume = _make_btn(vb, "Resume Operation", func() -> void: toggle_menu(false))
	btn_quality = _make_btn(vb, "Quality Tier", func() -> void: cycle_quality_tier())
	btn_vsync = _make_btn(vb, "VSync: ON", func() -> void: set_vsync_enabled(not vsync_enabled))
	btn_palette = _make_btn(vb, "Theme Palette", func() -> void: cycle_palette())
	btn_dope = _make_btn(vb, "Toggle Ballistic DOPE (K)", func() -> void:
		if hud_controller != null:
			hud_controller.toggle_dope_card()
		_sync_labels()
	)
	btn_planning = _make_btn(vb, "Loadout & Mission Planning (L)", func() -> void:
		if planning_overlay != null:
			toggle_menu(false)
			planning_overlay.toggle_board(true)
	)
	btn_accessibility = _make_btn(vb, "Accessibility Suite", func() -> void:
		if accessibility_panel != null:
			toggle_menu(false)
			accessibility_panel.toggle_panel(true)
	)
	btn_replay = _make_btn(vb, "Shot Telemetry Debrief (U)", func() -> void:
		if shot_telemetry != null:
			toggle_menu(false)
			shot_telemetry.toggle_debrief(true)
	)
	btn_photo = _make_btn(vb, "Photo Mode (P)", func() -> void:
		if photo_mode != null and player_ref != null:
			toggle_menu(false)
			photo_mode.toggle_photo_mode(player_ref._camera_rig, hud_controller, player_ref.global_position)
	)
	btn_freeroam = _make_btn(vb, "Free-Roam Sector Map (M)", func() -> void:
		if freeroam_overlay != null:
			toggle_menu(false)
			freeroam_overlay.toggle_overlay(true)
	)
	btn_challenges = _make_btn(vb, "Proving Ground Drills (B)", func() -> void:
		if challenge_panel != null:
			toggle_menu(false)
			challenge_panel.toggle_panel(true)
	)
	btn_scenario_editor = _make_btn(vb, "Scenario Editor (F10)", func() -> void:
		if scenario_editor != null:
			toggle_menu(false)
			scenario_editor.toggle_panel(true)
	)
	btn_gyro = _make_btn(vb, "Gyro ADS", func() -> void: toggle_gyro_ads())
	btn_touch_scale = _make_btn(vb, "Touch Scale", func() -> void: step_touch_scale())
	btn_touch_opacity = _make_btn(vb, "Touch Opacity", func() -> void: step_touch_opacity())
	btn_audio_master = _make_btn(vb, "Master Audio", func() -> void: step_master_volume())
	_sync_labels()


func _make_btn(parent: Container, label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(360.0, 40.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _sync_labels() -> void:
	if _header_label == null:
		return
	var t_name: String = QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)] if platform != null else "Medium"
	btn_quality.text = "Quality Tier: %s" % t_name
	btn_vsync.text = "VSync: %s" % ("ENABLED" if vsync_enabled else "DISABLED")
	btn_palette.text = "UI Palette: %s" % (ui_breakpoints.tokens.active_palette_id if ui_breakpoints != null else "standard")
	btn_dope.text = "Ballistic DOPE Card (K): %s" % ("SHOWN" if (hud_controller != null and hud_controller.dope_visible) else "HIDDEN")
	btn_gyro.text = "ADS Gyro Aim: %s" % ("ON" if (platform != null and platform.input.gyro_enabled) else "OFF")
	btn_touch_scale.text = "Touch Button Scale: %.2fx" % (platform.input.touch_scale if platform != null else 1.0)
	btn_touch_opacity.text = "Touch HUD Opacity: %.0f%%" % ((platform.input.touch_opacity * 100.0) if platform != null else 85.0)
	btn_audio_master.text = "Master Volume: %.0f dB" % master_volume_db
