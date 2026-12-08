class_name AccessibilityPanel
extends PanelContainer

## Interactive Accessibility Settings UI (Stage 8.4).
## Drives real live updates across Colorblind/High-Contrast palettes, UI Scale, Subtitles,
## Hold-vs-Toggle inputs, Ballistic/Breath Assist presets, Reduced Motion, and Key Remapping.

signal panel_closed

var profile: AccessibilityProfile = AccessibilityProfile.new()
var platform: PlatformAdapterBase = null
var input_profiles: InputProfileManager = null
var ui_breakpoints: UIBreakpointManager = null
var player_ref: PlayerController = null
var scope_overlay: ScopeOverlay = null
var hud_controller: TacticalHudController = null

var panel_open: bool = false

var _btn_palette: Button
var _btn_scale: Button
var _btn_subtitles: Button
var _btn_assist: Button
var _btn_ads_toggle: Button
var _btn_reduce_shake: Button
var _btn_rebind_interact: Button
var _btn_reset: Button
var _btn_close: Button
var _header: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -240.0
	offset_right = 240.0
	offset_top = -230.0
	offset_bottom = 230.0
	visible = false
	_build_ui()


func bind_systems(
	p_profile: AccessibilityProfile,
	p_platform: PlatformAdapterBase,
	p_input_profiles: InputProfileManager,
	p_bp: UIBreakpointManager,
	p_player: PlayerController,
	p_scope: ScopeOverlay,
	p_hud: TacticalHudController
) -> void:
	if p_profile != null:
		profile = p_profile
	platform = p_platform
	input_profiles = p_input_profiles
	ui_breakpoints = p_bp
	player_ref = p_player
	scope_overlay = p_scope
	hud_controller = p_hud
	_apply_and_sync(false)


func toggle_panel(force_open: Variant = null) -> bool:
	_build_ui()
	panel_open = not panel_open if force_open == null else bool(force_open)
	visible = panel_open
	if panel_open:
		_sync_labels()
	return panel_open


func cycle_palette() -> String:
	var idx: int = AccessibilityProfile.PALETTE_ORDER.find(profile.palette_id)
	var next_id: String = AccessibilityProfile.PALETTE_ORDER[(idx + 1) % AccessibilityProfile.PALETTE_ORDER.size()]
	profile.set_palette_id(next_id)
	_apply_and_sync(true)
	return next_id


func step_ui_scale() -> float:
	var next_s: float = profile.ui_scale + 0.15
	if next_s > 1.35:
		next_s = 0.90
	profile.set_ui_scale(snappedf(next_s, 0.05))
	_apply_and_sync(true)
	return profile.ui_scale


func cycle_subtitle_mode() -> void:
	if not profile.subtitles_enabled:
		profile.subtitles_enabled = true
		profile.subtitle_font_size = 14
	elif profile.subtitle_font_size < 18:
		profile.subtitle_font_size = 18
	elif profile.subtitle_font_size < 22:
		profile.subtitle_font_size = 24
	else:
		profile.subtitles_enabled = false
		profile.subtitle_font_size = 16
	_apply_and_sync(true)


func cycle_assist_preset() -> int:
	var next_p: int = (int(profile.assist_preset) + 1) % AccessibilityProfile.PRESET_NAMES.size()
	profile.set_assist_preset(next_p as AccessibilityProfile.AssistPreset)
	_apply_and_sync(true)
	return next_p


func toggle_ads_mode() -> bool:
	profile.ads_toggle = not profile.ads_toggle
	_apply_and_sync(true)
	if input_profiles != null and platform != null:
		input_profiles.save_profile(platform.storage, platform.input)
	return profile.ads_toggle


func toggle_reduced_shake() -> bool:
	profile.reduced_camera_shake = not profile.reduced_camera_shake
	_apply_and_sync(true)
	return profile.reduced_camera_shake


func cycle_interact_rebind() -> Key:
	if input_profiles == null:
		return KEY_F
	var cur_key: Key = KEY_F
	for ev: InputEvent in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			cur_key = (ev as InputEventKey).keycode
			break
	var next_key: Key = KEY_H if cur_key == KEY_F else (KEY_U if cur_key == KEY_H else KEY_F)
	input_profiles.rebind_action_key("interact", next_key)
	if platform != null:
		input_profiles.save_profile(platform.storage, platform.input)
	_sync_labels()
	return next_key


func restore_all_defaults() -> void:
	profile.reset_defaults()
	if input_profiles != null:
		input_profiles.apply_defaults()
		if platform != null:
			input_profiles.save_profile(platform.storage, platform.input)
	_apply_and_sync(true)


func _apply_and_sync(persist: bool) -> void:
	var toks: UiDesignTokens = ui_breakpoints.tokens if ui_breakpoints != null else null
	var i_adp: InputAdapter = platform.input if platform != null else null
	profile.apply_to_systems(toks, ui_breakpoints, i_adp, player_ref, scope_overlay, hud_controller)
	if toks != null:
		theme = toks.build_godot_theme(profile.palette_id)
	if persist and platform != null:
		profile.save_to_storage(platform.storage)
	_sync_labels()


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "ACCESSIBILITY SUITE"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_header)

	_btn_palette = _make_btn(vb, "Color Palette", func() -> void: cycle_palette())
	_btn_scale = _make_btn(vb, "UI Scale", func() -> void: step_ui_scale())
	_btn_subtitles = _make_btn(vb, "Subtitles", func() -> void: cycle_subtitle_mode())
	_btn_assist = _make_btn(vb, "Ballistic Assist", func() -> void: cycle_assist_preset())
	_btn_ads_toggle = _make_btn(vb, "ADS Hold/Toggle", func() -> void: toggle_ads_mode())
	_btn_reduce_shake = _make_btn(vb, "Reduced Shake", func() -> void: toggle_reduced_shake())
	_btn_rebind_interact = _make_btn(vb, "Rebind Interact", func() -> void: cycle_interact_rebind())
	_btn_reset = _make_btn(vb, "Restore Defaults", func() -> void: restore_all_defaults())
	_btn_close = _make_btn(vb, "Done / Back", func() -> void:
		toggle_panel(false)
		panel_closed.emit()
	)
	_sync_labels()


func _make_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(400.0, 38.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _sync_labels() -> void:
	if _header == null:
		return
	_btn_palette.text = "Color Palette: %s" % profile.palette_id
	_btn_scale.text = "UI Text & Control Scale: %.2fx" % profile.ui_scale
	_btn_subtitles.text = "Subtitles: %s (%d sp)" % ["ON" if profile.subtitles_enabled else "OFF", profile.subtitle_font_size]
	_btn_assist.text = "Assist Preset: %s" % AccessibilityProfile.PRESET_NAMES[int(profile.assist_preset)]
	_btn_ads_toggle.text = "ADS Aim Mode: %s" % ("TOGGLE" if profile.ads_toggle else "HOLD")
	_btn_reduce_shake.text = "Reduced Motion / Shake: %s" % ("ON" if profile.reduced_camera_shake else "OFF")
	var k_txt: String = "F"
	for ev: InputEvent in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			k_txt = OS.get_keycode_string((ev as InputEventKey).keycode)
			break
	_btn_rebind_interact.text = "Interact Binding: [%s] (Click to Cycle)" % k_txt
