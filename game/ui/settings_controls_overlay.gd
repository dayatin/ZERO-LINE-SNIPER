class_name SettingsControlsOverlay
extends PanelContainer

## Interactive Settings, Display/Audio & Conflict-Safe Keybind Remapping Overlay (Stage 23, Subphase 23.2).
## Persists KB+M/Gamepad remappings & sensitivities via InputProfileManager ("input_profile"),
## accessibility presets via AccessibilityProfile, and FOV/Audio/Graphics/Bullet-Cam in "user_settings".

signal overlay_closed
signal settings_changed(snapshot: Dictionary)

const USER_SETTINGS_SLOT := "user_settings"

const REBINDABLE_ACTIONS := [
	{"action": "move_forward", "label": "Move Forward"},
	{"action": "move_backward", "label": "Move Backward"},
	{"action": "move_left", "label": "Strafe Left"},
	{"action": "move_right", "label": "Strafe Right"},
	{"action": "fire", "label": "Fire Weapon"},
	{"action": "ads", "label": "Aim Down Sights (ADS)"},
	{"action": "hold_breath", "label": "Hold Breath / Stabilize"},
	{"action": "sprint", "label": "Sprint"},
	{"action": "crouch", "label": "Crouch"},
	{"action": "prone", "label": "Prone"},
	{"action": "lean_left", "label": "Lean Left"},
	{"action": "lean_right", "label": "Lean Right"},
	{"action": "jump_vault", "label": "Jump / Vault / Climb"},
	{"action": "interact", "label": "Interact / Spot Target"},
	{"action": "binoculars", "label": "Toggle Binoculars / LRF"},
	{"action": "zoom_in", "label": "Optic Zoom In"},
	{"action": "zoom_out", "label": "Optic Zoom Out"},
	{"action": "zero_up", "label": "Scope Zero Up"},
	{"action": "zero_down", "label": "Scope Zero Down"},
	{"action": "windage_left", "label": "Windage Dial Left"},
	{"action": "windage_right", "label": "Windage Dial Right"},
	{"action": "reload", "label": "Reload Weapon"},
	{"action": "switch_weapon", "label": "Cycle Weapon"},
	{"action": "cycle_ammo", "label": "Cycle Ammunition"},
	{"action": "toggle_bipod", "label": "Toggle Bipod"},
	{"action": "toggle_suppressor", "label": "Toggle Suppressor"},
	{"action": "camera_reset", "label": "Reset Camera"},
	{"action": "toggle_camera_view", "label": "First / Third Person View"},
]

var platform: PlatformAdapterBase = null
var input_profiles: InputProfileManager = null
var bus_manager: SpatialAudioBusManager = null
var ui_breakpoints: UIBreakpointManager = null
var player_ref: PlayerController = null
var scope_overlay: ScopeOverlay = null
var hud_controller: TacticalHudController = null
var accessibility_profile: AccessibilityProfile = null
var bullet_follow_cam: BulletFollowCamera = null

var overlay_open: bool = false
var listening_action: String = ""

var base_fov_deg: float = 70.0
var master_volume_db: float = 0.0
var sfx_volume_db: float = 0.0
var music_volume_db: float = 0.0
var ambience_volume_db: float = 0.0
var vsync_enabled: bool = true
var bullet_cam_policy: int = BulletFollowCamera.Policy.CINEMATIC

var _ui_built: bool = false
var _syncing_ui: bool = false
var _status_label: Label
var _action_buttons: Dictionary = {}

var _sl_mouse_sens: HSlider
var _lbl_mouse_sens: Label
var _sl_ads_sens: HSlider
var _lbl_ads_sens: Label
var _sl_gp_sens: HSlider
var _lbl_gp_sens: Label
var _chk_invert_y: CheckButton
var _chk_gyro_ads: CheckButton
var _chk_ads_toggle: CheckButton

var _sl_fov: HSlider
var _lbl_fov: Label
var _btn_quality: Button
var _btn_vsync: Button
var _btn_bullet_cam: Button
var _sl_vol_master: HSlider
var _lbl_vol_master: Label
var _sl_vol_sfx: HSlider
var _lbl_vol_sfx: Label
var _sl_vol_music: HSlider
var _lbl_vol_music: Label
var _sl_vol_amb: HSlider
var _lbl_vol_amb: Label

var _btn_palette: Button
var _btn_ui_scale: Button
var _btn_assist: Button
var _btn_shake: Button
var _btn_subtitles: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -410.0
	offset_right = 410.0
	offset_top = -290.0
	offset_bottom = 290.0
	visible = false
	_build_ui()


func bind_systems(
	p_platform: PlatformAdapterBase,
	p_profiles: InputProfileManager,
	p_bus: SpatialAudioBusManager,
	p_bp: UIBreakpointManager,
	p_player: PlayerController,
	p_scope: ScopeOverlay,
	p_hud: TacticalHudController,
	p_acc: AccessibilityProfile,
	p_bullet_cam: BulletFollowCamera = null
) -> void:
	platform = p_platform
	input_profiles = p_profiles
	bus_manager = p_bus
	ui_breakpoints = p_bp
	player_ref = p_player
	scope_overlay = p_scope
	hud_controller = p_hud
	accessibility_profile = p_acc
	bullet_follow_cam = p_bullet_cam
	if DisplayServer.get_name() != "headless":
		vsync_enabled = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	if ui_breakpoints != null and ui_breakpoints.tokens != null:
		theme = ui_breakpoints.tokens.build_godot_theme()
	if bullet_follow_cam != null:
		bullet_cam_policy = int(bullet_follow_cam.policy)
	_sync_ui()


func rebind_runtime_refs(p_player: PlayerController, p_bullet_cam: BulletFollowCamera = null) -> void:
	player_ref = p_player
	if p_bullet_cam != null:
		bullet_follow_cam = p_bullet_cam
	_apply_runtime_fov()
	if bullet_follow_cam != null:
		bullet_follow_cam.policy = clampi(bullet_cam_policy, BulletFollowCamera.Policy.OFF, BulletFollowCamera.Policy.CINEMATIC) as BulletFollowCamera.Policy


func toggle_overlay(force_open: Variant = null) -> bool:
	_build_ui()
	overlay_open = not overlay_open if force_open == null else bool(force_open)
	visible = overlay_open
	if not overlay_open:
		listening_action = ""
	else:
		_sync_ui()
	return overlay_open


func load_and_apply_saved_settings() -> Dictionary:
	if platform == null or platform.storage == null:
		return {"ok": false, "used_defaults": true}
	var res: Dictionary = platform.storage.load_slot(USER_SETTINGS_SLOT)
	if not bool(res.get("ok", false)):
		return {"ok": false, "used_defaults": true}
	var data: Dictionary = res.get("data", {}) as Dictionary
	if data.has("base_fov_deg"):
		base_fov_deg = clampf(float(data["base_fov_deg"]), 60.0, 95.0)
	if data.has("master_volume_db"):
		master_volume_db = clampf(float(data["master_volume_db"]), -36.0, 0.0)
	if data.has("sfx_volume_db"):
		sfx_volume_db = clampf(float(data["sfx_volume_db"]), -36.0, 0.0)
	if data.has("music_volume_db"):
		music_volume_db = clampf(float(data["music_volume_db"]), -36.0, 0.0)
	if data.has("ambience_volume_db"):
		ambience_volume_db = clampf(float(data["ambience_volume_db"]), -36.0, 0.0)
	if data.has("vsync_enabled"):
		vsync_enabled = bool(data["vsync_enabled"])
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
	if data.has("bullet_cam_policy"):
		bullet_cam_policy = clampi(int(data["bullet_cam_policy"]), BulletFollowCamera.Policy.OFF, BulletFollowCamera.Policy.CINEMATIC)
	if data.has("quality_tier"):
		var qt: int = clampi(int(data["quality_tier"]), 0, QualityAdapter.TIER_NAMES.size() - 1)
		platform.quality.apply_tier(qt as QualityAdapter.Tier, get_viewport(), false)
	_apply_runtime_fov()
	_apply_runtime_audio()
	_apply_runtime_bullet_cam()
	_sync_ui()
	return {"ok": true, "used_defaults": false}


func export_settings_snapshot() -> Dictionary:
	return {
		"base_fov_deg": base_fov_deg,
		"master_volume_db": master_volume_db,
		"sfx_volume_db": sfx_volume_db,
		"music_volume_db": music_volume_db,
		"ambience_volume_db": ambience_volume_db,
		"vsync_enabled": vsync_enabled,
		"bullet_cam_policy": bullet_cam_policy,
		"quality_tier": int(platform.quality.current_tier) if platform != null else 1,
		"mouse_sensitivity": platform.input.mouse_sensitivity if platform != null else 0.0022,
		"ads_sensitivity_multiplier": platform.input.ads_sensitivity_multiplier if platform != null else 0.50,
		"invert_y": platform.input.invert_y if platform != null else false,
	}


func save_all_settings() -> void:
	if platform != null and platform.storage != null:
		if input_profiles != null and platform.input != null:
			input_profiles.save_profile(platform.storage, platform.input)
		platform.storage.save_slot(USER_SETTINGS_SLOT, export_settings_snapshot())
		if accessibility_profile != null:
			accessibility_profile.save_to_storage(platform.storage)
	settings_changed.emit(export_settings_snapshot())


func begin_rebind(action_name: String) -> bool:
	if not InputMap.has_action(action_name):
		return false
	listening_action = action_name
	if _status_label != null:
		_status_label.text = "Listening for [%s]: press any Key or Mouse Button (ESC to cancel)..." % _label_for_action(action_name)
	_sync_action_buttons()
	return true


func find_key_conflict(target_action: String, keycode: Key) -> String:
	if input_profiles == null or target_action in InputProfileManager.SHARED_MODIFIER_ACTIONS:
		return ""
	for other: String in input_profiles.get_all_actions():
		if other == target_action or other in InputProfileManager.SHARED_MODIFIER_ACTIONS:
			continue
		for ev: InputEvent in InputMap.action_get_events(other):
			if ev is InputEventKey and (ev as InputEventKey).keycode == keycode:
				return other
	return ""


func handle_capture_event(event: InputEvent) -> Dictionary:
	if listening_action.is_empty():
		return {"handled": false}
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return {"handled": false}
		if kev.keycode == KEY_ESCAPE:
			var cancelled_act: String = listening_action
			listening_action = ""
			if _status_label != null:
				_status_label.text = "Cancelled rebinding '%s'." % _label_for_action(cancelled_act)
			_sync_action_buttons()
			return {"handled": true, "cancelled": true}
		if input_profiles == null:
			listening_action = ""
			return {"handled": false}
		var act: String = listening_action
		var conflict: String = find_key_conflict(act, kev.keycode)
		input_profiles.rebind_action_key(act, kev.keycode)
		listening_action = ""
		save_all_settings()
		_sync_action_buttons()
		if _status_label != null:
			var kstr: String = OS.get_keycode_string(kev.keycode)
			if not conflict.is_empty():
				_status_label.text = "Rebound '%s' to [%s] (cleared conflict from '%s')." % [_label_for_action(act), kstr, _label_for_action(conflict)]
			else:
				_status_label.text = "Rebound '%s' to [%s]." % [_label_for_action(act), kstr]
		return {"handled": true, "cancelled": false, "action": act, "keycode": int(kev.keycode), "conflict_cleared": conflict}
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return {"handled": false}
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return {"handled": false}
		if input_profiles == null:
			listening_action = ""
			return {"handled": false}
		var act_m: String = listening_action
		input_profiles.rebind_action_mouse(act_m, mb.button_index)
		listening_action = ""
		save_all_settings()
		_sync_action_buttons()
		if _status_label != null:
			_status_label.text = "Rebound '%s' mouse trigger to [%s]." % [_label_for_action(act_m), _mouse_button_label(mb.button_index)]
		return {"handled": true, "cancelled": false, "action": act_m, "mouse_button": int(mb.button_index), "conflict_cleared": ""}
	return {"handled": false}


func _input(event: InputEvent) -> void:
	if not overlay_open or listening_action.is_empty():
		return
	var res: Dictionary = handle_capture_event(event)
	if bool(res.get("handled", false)) and is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func set_mouse_sensitivity(val: float, persist: bool = true) -> void:
	if platform != null and platform.input != null:
		platform.input.mouse_sensitivity = clampf(val, 0.0005, 0.0080)
	if persist:
		save_all_settings()
	_sync_ui()


func set_ads_sensitivity_multiplier(val: float, persist: bool = true) -> void:
	if platform != null and platform.input != null:
		platform.input.ads_sensitivity_multiplier = clampf(val, 0.15, 1.25)
	if persist:
		save_all_settings()
	_sync_ui()


func set_gamepad_sensitivity(val: float, persist: bool = true) -> void:
	if platform != null and platform.input != null:
		platform.input.gamepad_look_sensitivity = clampf(val, 0.6, 6.0)
	if persist:
		save_all_settings()
	_sync_ui()


func set_invert_y(enabled: bool, persist: bool = true) -> void:
	if platform != null and platform.input != null:
		platform.input.invert_y = enabled
	if persist:
		save_all_settings()
	_sync_ui()


func set_gyro_ads_enabled(enabled: bool, persist: bool = true) -> void:
	if platform != null and platform.input != null:
		platform.input.gyro_enabled = enabled
	if persist:
		save_all_settings()
	_sync_ui()


func set_ads_toggle_mode(use_toggle: bool, persist: bool = true) -> void:
	if accessibility_profile != null:
		accessibility_profile.ads_toggle = use_toggle
	if platform != null and platform.input != null:
		platform.input.set_toggle_mode(&"ads", use_toggle)
	if persist:
		save_all_settings()
	_sync_ui()


func set_base_fov_deg(fov_deg: float, persist: bool = true) -> void:
	base_fov_deg = clampf(fov_deg, 60.0, 95.0)
	_apply_runtime_fov()
	if persist:
		save_all_settings()
	_sync_ui()


func set_bus_volume_db(bus_name: String, db: float, persist: bool = true) -> void:
	var clamped: float = clampf(db, -36.0, 0.0)
	match bus_name:
		"Master":
			master_volume_db = clamped
		"SFX":
			sfx_volume_db = clamped
		"Music":
			music_volume_db = clamped
		"Ambience":
			ambience_volume_db = clamped
	_apply_runtime_audio()
	if persist:
		save_all_settings()
	_sync_ui()


func cycle_quality_tier() -> int:
	if platform == null:
		return 0
	var nxt: int = (int(platform.quality.current_tier) + 1) % QualityAdapter.TIER_NAMES.size()
	var prof: Dictionary = platform.quality.apply_tier(nxt as QualityAdapter.Tier, get_viewport(), false)
	if EventBus != null:
		EventBus.quality_tier_changed.emit(nxt, str(prof.get("name", "Medium")), float(prof.get("render_scale", 1.0)))
	save_all_settings()
	_sync_ui()
	return nxt


func set_vsync_enabled(enabled: bool, persist: bool = true) -> void:
	vsync_enabled = enabled
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)
	if persist:
		save_all_settings()
	_sync_ui()


func cycle_bullet_cam_policy() -> int:
	bullet_cam_policy = (bullet_cam_policy + 1) % 3
	_apply_runtime_bullet_cam()
	save_all_settings()
	_sync_ui()
	return bullet_cam_policy


func set_bullet_cam_policy(new_policy: int, persist: bool = true) -> void:
	bullet_cam_policy = clampi(new_policy, BulletFollowCamera.Policy.OFF, BulletFollowCamera.Policy.CINEMATIC)
	_apply_runtime_bullet_cam()
	if persist:
		save_all_settings()
	_sync_ui()


func restore_all_defaults() -> void:
	listening_action = ""
	if input_profiles != null:
		input_profiles.apply_defaults()
	if platform != null and platform.input != null:
		platform.input.mouse_sensitivity = 0.0022
		platform.input.ads_sensitivity_multiplier = 0.50
		platform.input.gamepad_look_sensitivity = 2.6
		platform.input.invert_y = false
		platform.input.gyro_enabled = false
		platform.input.set_toggle_mode(&"ads", false)
	base_fov_deg = 70.0
	master_volume_db = 0.0
	sfx_volume_db = 0.0
	music_volume_db = 0.0
	ambience_volume_db = 0.0
	vsync_enabled = true
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	bullet_cam_policy = BulletFollowCamera.Policy.CINEMATIC
	if accessibility_profile != null:
		accessibility_profile.reset_defaults()
		_apply_accessibility_profile()
	_apply_runtime_fov()
	_apply_runtime_audio()
	_apply_runtime_bullet_cam()
	save_all_settings()
	if _status_label != null:
		_status_label.text = "Restored all Controls, Display, Audio & Accessibility settings to defaults."
	_sync_ui()


func get_action_binding_text(action_name: String) -> String:
	var parts: Array[String] = []
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			parts.append(OS.get_keycode_string((ev as InputEventKey).keycode))
		elif ev is InputEventMouseButton:
			parts.append(_mouse_button_label((ev as InputEventMouseButton).button_index))
	return "UNBOUND" if parts.is_empty() else " / ".join(parts)


func _apply_runtime_fov() -> void:
	if player_ref != null and player_ref._camera_rig != null:
		player_ref._camera_rig.base_fov = base_fov_deg
		var ads_or_bino: bool = player_ref.binoculars_active or player_ref.optic_overlay_active
		if not ads_or_bino and is_instance_valid(player_ref._camera_rig.camera):
			player_ref._camera_rig.camera.fov = base_fov_deg


func _apply_runtime_audio() -> void:
	if bus_manager != null:
		bus_manager.set_bus_volume_db("Master", master_volume_db)
		bus_manager.set_bus_volume_db("SFX", sfx_volume_db)
		bus_manager.set_bus_volume_db("Weapons", sfx_volume_db)
		bus_manager.set_bus_volume_db("Music", music_volume_db)
		bus_manager.set_bus_volume_db("Ambience", ambience_volume_db)


func _apply_runtime_bullet_cam() -> void:
	if bullet_follow_cam != null:
		bullet_follow_cam.policy = clampi(bullet_cam_policy, BulletFollowCamera.Policy.OFF, BulletFollowCamera.Policy.CINEMATIC) as BulletFollowCamera.Policy


func _apply_accessibility_profile() -> void:
	if accessibility_profile == null:
		return
	var toks: UiDesignTokens = ui_breakpoints.tokens if ui_breakpoints != null else null
	var i_adp: InputAdapter = platform.input if platform != null else null
	accessibility_profile.apply_to_systems(toks, ui_breakpoints, i_adp, player_ref, scope_overlay, hud_controller)
	if toks != null:
		theme = toks.build_godot_theme(accessibility_profile.palette_id)


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(root_vb)

	var header := Label.new()
	header.text = "SETTINGS, CONTROLS & KEYBIND REMAPPING (F5)"
	header.add_theme_font_size_override("font_size", 18)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(header)

	_status_label = Label.new()
	_status_label.text = "Click any action to rebind. Changes save automatically."
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.74))
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(_status_label)

	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(770.0, 420.0)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(tabs)

	# --- TAB 1: CONTROLS & KEYBINDS ---
	var controls_tab := VBoxContainer.new()
	controls_tab.name = "Controls & Keybinds"
	controls_tab.add_theme_constant_override("separation", 8)
	tabs.add_child(controls_tab)

	var sens_grid := GridContainer.new()
	sens_grid.columns = 3
	sens_grid.add_theme_constant_override("h_separation", 12)
	sens_grid.add_theme_constant_override("v_separation", 6)
	controls_tab.add_child(sens_grid)

	_sl_mouse_sens = _add_slider_row(sens_grid, "Mouse Look Sensitivity", 0.0005, 0.0060, 0.0001, 0.0022, func(v: float) -> void:
		if not _syncing_ui: set_mouse_sensitivity(v)
	)
	_lbl_mouse_sens = _last_slider_value_label
	_sl_ads_sens = _add_slider_row(sens_grid, "ADS / Optic Multiplier", 0.15, 1.20, 0.05, 0.50, func(v: float) -> void:
		if not _syncing_ui: set_ads_sensitivity_multiplier(v)
	)
	_lbl_ads_sens = _last_slider_value_label
	_sl_gp_sens = _add_slider_row(sens_grid, "Gamepad Look Sensitivity", 0.6, 6.0, 0.1, 2.6, func(v: float) -> void:
		if not _syncing_ui: set_gamepad_sensitivity(v)
	)
	_lbl_gp_sens = _last_slider_value_label

	var chk_row := HBoxContainer.new()
	chk_row.add_theme_constant_override("separation", 16)
	controls_tab.add_child(chk_row)
	_chk_invert_y = CheckButton.new()
	_chk_invert_y.text = "Invert Y Axis"
	_chk_invert_y.toggled.connect(func(on: bool) -> void:
		if not _syncing_ui: set_invert_y(on)
	)
	chk_row.add_child(_chk_invert_y)
	_chk_gyro_ads = CheckButton.new()
	_chk_gyro_ads.text = "ADS Gyro Aim"
	_chk_gyro_ads.toggled.connect(func(on: bool) -> void:
		if not _syncing_ui: set_gyro_ads_enabled(on)
	)
	chk_row.add_child(_chk_gyro_ads)
	_chk_ads_toggle = CheckButton.new()
	_chk_ads_toggle.text = "ADS Toggle Mode"
	_chk_ads_toggle.toggled.connect(func(on: bool) -> void:
		if not _syncing_ui: set_ads_toggle_mode(on)
	)
	chk_row.add_child(_chk_ads_toggle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(740.0, 240.0)
	controls_tab.add_child(scroll)

	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	kb_grid.add_theme_constant_override("h_separation", 14)
	kb_grid.add_theme_constant_override("v_separation", 5)
	scroll.add_child(kb_grid)

	for spec: Dictionary in REBINDABLE_ACTIONS:
		var act: String = str(spec["action"])
		var row_hb := HBoxContainer.new()
		row_hb.custom_minimum_size = Vector2(350.0, 30.0)
		var lbl := Label.new()
		lbl.text = str(spec["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(145.0, 28.0)
		btn.pressed.connect(func() -> void: begin_rebind(act))
		row_hb.add_child(btn)
		kb_grid.add_child(row_hb)
		_action_buttons[act] = btn

	# --- TAB 2: DISPLAY & AUDIO ---
	var disp_tab := VBoxContainer.new()
	disp_tab.name = "Display & Audio"
	disp_tab.add_theme_constant_override("separation", 10)
	tabs.add_child(disp_tab)

	var disp_grid := GridContainer.new()
	disp_grid.columns = 3
	disp_grid.add_theme_constant_override("h_separation", 12)
	disp_grid.add_theme_constant_override("v_separation", 8)
	disp_tab.add_child(disp_grid)

	_sl_fov = _add_slider_row(disp_grid, "Camera Base FOV (deg)", 60.0, 95.0, 1.0, 70.0, func(v: float) -> void:
		if not _syncing_ui: set_base_fov_deg(v)
	)
	_lbl_fov = _last_slider_value_label
	_sl_vol_master = _add_slider_row(disp_grid, "Master Volume (dB)", -36.0, 0.0, 1.0, 0.0, func(v: float) -> void:
		if not _syncing_ui: set_bus_volume_db("Master", v)
	)
	_lbl_vol_master = _last_slider_value_label
	_sl_vol_sfx = _add_slider_row(disp_grid, "Weapons & SFX Volume (dB)", -36.0, 0.0, 1.0, 0.0, func(v: float) -> void:
		if not _syncing_ui: set_bus_volume_db("SFX", v)
	)
	_lbl_vol_sfx = _last_slider_value_label
	_sl_vol_music = _add_slider_row(disp_grid, "Music Volume (dB)", -36.0, 0.0, 1.0, 0.0, func(v: float) -> void:
		if not _syncing_ui: set_bus_volume_db("Music", v)
	)
	_lbl_vol_music = _last_slider_value_label
	_sl_vol_amb = _add_slider_row(disp_grid, "World Ambience (dB)", -36.0, 0.0, 1.0, 0.0, func(v: float) -> void:
		if not _syncing_ui: set_bus_volume_db("Ambience", v)
	)
	_lbl_vol_amb = _last_slider_value_label

	var gfx_hb := HBoxContainer.new()
	gfx_hb.add_theme_constant_override("separation", 12)
	disp_tab.add_child(gfx_hb)
	_btn_quality = Button.new()
	_btn_quality.custom_minimum_size = Vector2(220.0, 34.0)
	_btn_quality.pressed.connect(func() -> void: cycle_quality_tier())
	gfx_hb.add_child(_btn_quality)
	_btn_vsync = Button.new()
	_btn_vsync.custom_minimum_size = Vector2(200.0, 34.0)
	_btn_vsync.pressed.connect(func() -> void: set_vsync_enabled(not vsync_enabled))
	gfx_hb.add_child(_btn_vsync)
	_btn_bullet_cam = Button.new()
	_btn_bullet_cam.custom_minimum_size = Vector2(260.0, 34.0)
	_btn_bullet_cam.pressed.connect(func() -> void: cycle_bullet_cam_policy())
	gfx_hb.add_child(_btn_bullet_cam)

	# --- TAB 3: ACCESSIBILITY ---
	var acc_tab := VBoxContainer.new()
	acc_tab.name = "Accessibility"
	acc_tab.add_theme_constant_override("separation", 10)
	tabs.add_child(acc_tab)

	_btn_palette = Button.new()
	_btn_palette.custom_minimum_size = Vector2(360.0, 34.0)
	_btn_palette.pressed.connect(func() -> void:
		if accessibility_profile != null:
			var idx: int = AccessibilityProfile.PALETTE_ORDER.find(accessibility_profile.palette_id)
			accessibility_profile.set_palette_id(AccessibilityProfile.PALETTE_ORDER[(idx + 1) % AccessibilityProfile.PALETTE_ORDER.size()])
			_apply_accessibility_profile()
			save_all_settings()
			_sync_ui()
	)
	acc_tab.add_child(_btn_palette)

	_btn_ui_scale = Button.new()
	_btn_ui_scale.custom_minimum_size = Vector2(360.0, 34.0)
	_btn_ui_scale.pressed.connect(func() -> void:
		if accessibility_profile != null:
			var ns: float = accessibility_profile.ui_scale + 0.15
			if ns > 1.35:
				ns = 0.90
			accessibility_profile.set_ui_scale(snappedf(ns, 0.05))
			_apply_accessibility_profile()
			save_all_settings()
			_sync_ui()
	)
	acc_tab.add_child(_btn_ui_scale)

	_btn_assist = Button.new()
	_btn_assist.custom_minimum_size = Vector2(360.0, 34.0)
	_btn_assist.pressed.connect(func() -> void:
		if accessibility_profile != null:
			var np: int = (int(accessibility_profile.assist_preset) + 1) % AccessibilityProfile.PRESET_NAMES.size()
			accessibility_profile.set_assist_preset(np as AccessibilityProfile.AssistPreset)
			_apply_accessibility_profile()
			save_all_settings()
			_sync_ui()
	)
	acc_tab.add_child(_btn_assist)

	_btn_shake = Button.new()
	_btn_shake.custom_minimum_size = Vector2(360.0, 34.0)
	_btn_shake.pressed.connect(func() -> void:
		if accessibility_profile != null:
			accessibility_profile.reduced_camera_shake = not accessibility_profile.reduced_camera_shake
			_apply_accessibility_profile()
			save_all_settings()
			_sync_ui()
	)
	acc_tab.add_child(_btn_shake)

	_btn_subtitles = Button.new()
	_btn_subtitles.custom_minimum_size = Vector2(360.0, 34.0)
	_btn_subtitles.pressed.connect(func() -> void:
		if accessibility_profile != null:
			accessibility_profile.subtitles_enabled = not accessibility_profile.subtitles_enabled
			_apply_accessibility_profile()
			save_all_settings()
			_sync_ui()
	)
	acc_tab.add_child(_btn_subtitles)

	# --- FOOTER ---
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(foot)

	var btn_defaults := Button.new()
	btn_defaults.text = "Restore All Defaults"
	btn_defaults.custom_minimum_size = Vector2(200.0, 34.0)
	btn_defaults.pressed.connect(func() -> void: restore_all_defaults())
	foot.add_child(btn_defaults)

	var btn_save := Button.new()
	btn_save.text = "Save & Close"
	btn_save.custom_minimum_size = Vector2(200.0, 34.0)
	btn_save.pressed.connect(func() -> void:
		save_all_settings()
		toggle_overlay(false)
		overlay_closed.emit()
	)
	foot.add_child(btn_save)
	_sync_ui()


var _last_slider_value_label: Label = null


func _add_slider_row(grid: GridContainer, title: String, min_v: float, max_v: float, step_v: float, init_v: float, cb: Callable) -> HSlider:
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size = Vector2(220.0, 26.0)
	grid.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.custom_minimum_size = Vector2(360.0, 26.0)
	sl.value_changed.connect(cb)
	grid.add_child(sl)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(90.0, 26.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(val_lbl)
	_last_slider_value_label = val_lbl
	return sl


func _sync_ui() -> void:
	if not _ui_built:
		return
	_syncing_ui = true
	if platform != null and platform.input != null:
		_sl_mouse_sens.value = platform.input.mouse_sensitivity
		_lbl_mouse_sens.text = "%.4f" % platform.input.mouse_sensitivity
		_sl_ads_sens.value = platform.input.ads_sensitivity_multiplier
		_lbl_ads_sens.text = "%.2fx" % platform.input.ads_sensitivity_multiplier
		_sl_gp_sens.value = platform.input.gamepad_look_sensitivity
		_lbl_gp_sens.text = "%.1f" % platform.input.gamepad_look_sensitivity
		_chk_invert_y.button_pressed = platform.input.invert_y
		_chk_gyro_ads.button_pressed = platform.input.gyro_enabled
		_chk_ads_toggle.button_pressed = bool(platform.input.toggle_modes.get(&"ads", false))

	_sl_fov.value = base_fov_deg
	_lbl_fov.text = "%.0f deg" % base_fov_deg
	_sl_vol_master.value = master_volume_db
	_lbl_vol_master.text = "%.0f dB" % master_volume_db
	_sl_vol_sfx.value = sfx_volume_db
	_lbl_vol_sfx.text = "%.0f dB" % sfx_volume_db
	_sl_vol_music.value = music_volume_db
	_lbl_vol_music.text = "%.0f dB" % music_volume_db
	_sl_vol_amb.value = ambience_volume_db
	_lbl_vol_amb.text = "%.0f dB" % ambience_volume_db

	var q_name: String = QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)] if platform != null else "Medium"
	_btn_quality.text = "Quality Tier: %s" % q_name
	_btn_vsync.text = "VSync: %s" % ("ON" if vsync_enabled else "OFF")
	var bc_names := ["OFF", "CRITICAL ONLY", "CINEMATIC"]
	_btn_bullet_cam.text = "Bullet Cam: %s" % bc_names[clampi(bullet_cam_policy, 0, 2)]

	if accessibility_profile != null:
		_btn_palette.text = "Color Palette: %s" % accessibility_profile.palette_id
		_btn_ui_scale.text = "UI Text & Control Scale: %.2fx" % accessibility_profile.ui_scale
		_btn_assist.text = "Ballistic Assist Preset: %s" % AccessibilityProfile.PRESET_NAMES[int(accessibility_profile.assist_preset)]
		_btn_shake.text = "Reduced Motion / Camera Shake: %s" % ("ON" if accessibility_profile.reduced_camera_shake else "OFF")
		_btn_subtitles.text = "Subtitles: %s" % ("ON" if accessibility_profile.subtitles_enabled else "OFF")

	_syncing_ui = false
	_sync_action_buttons()


func _sync_action_buttons() -> void:
	for act: String in _action_buttons.keys():
		var btn: Button = _action_buttons[act] as Button
		if btn != null:
			btn.text = "PRESS KEY..." if listening_action == act else "[%s]" % get_action_binding_text(act)


func _label_for_action(act: String) -> String:
	for spec: Dictionary in REBINDABLE_ACTIONS:
		if str(spec["action"]) == act:
			return str(spec["label"])
	return act


func _mouse_button_label(btn: MouseButton) -> String:
	match btn:
		MOUSE_BUTTON_LEFT: return "LMB"
		MOUSE_BUTTON_RIGHT: return "RMB"
		MOUSE_BUTTON_MIDDLE: return "MMB"
		MOUSE_BUTTON_XBUTTON1: return "MB4"
		MOUSE_BUTTON_XBUTTON2: return "MB5"
		_: return "MOUSE%d" % int(btn)
