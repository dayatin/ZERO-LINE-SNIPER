class_name TacticalHudController
extends Control

## Zero Line Tactical Gameplay HUD (Stage 8.2).
## Renders military-minimalist corner clusters (Weapon/Ammo, Optic/Wind/Mission, Vitals/Stealth,
## Radio Subtitles, and toggleable RK4 BallisticDopeCard) cleanly inside ResponsiveSafeContainer.

var tokens: UiDesignTokens = null
var dope_card: BallisticDopeCard
var subtitle_active: bool = false
var is_cutscene_hidden: bool = false
var dope_visible: bool = false
var subtitles_enabled: bool = true
var show_speaker_tags: bool = true
var show_wind_hint: bool = false
var auto_listen_events: bool = true

var _top_bar: HBoxContainer
var _weapon_panel: PanelContainer
var _weapon_label: Label
var _top_center_panel: PanelContainer
var _top_center_label: Label
var _vitals_panel: PanelContainer
var _vitals_label: Label
var _subtitle_panel: PanelContainer
var _subtitle_label: Label

var _cached_sig: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_clusters()
	if auto_listen_events and EventBus != null:
		if not EventBus.dialogue_line_started.is_connected(_on_dialogue_line_started):
			EventBus.dialogue_line_started.connect(_on_dialogue_line_started)
		if not EventBus.dialogue_line_finished.is_connected(_on_dialogue_line_finished):
			EventBus.dialogue_line_finished.connect(_on_dialogue_line_finished)
		if not EventBus.cinematic_started.is_connected(_on_cinematic_started):
			EventBus.cinematic_started.connect(_on_cinematic_started)
		if not EventBus.cinematic_finished.is_connected(_on_cinematic_finished):
			EventBus.cinematic_finished.connect(_on_cinematic_finished)
		if not EventBus.bullet_cam_started.is_connected(_on_bullet_cam_started):
			EventBus.bullet_cam_started.connect(_on_bullet_cam_started)
		if not EventBus.bullet_cam_finished.is_connected(_on_bullet_cam_finished):
			EventBus.bullet_cam_finished.connect(_on_bullet_cam_finished)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.dialogue_line_started.is_connected(_on_dialogue_line_started):
			EventBus.dialogue_line_started.disconnect(_on_dialogue_line_started)
		if EventBus.dialogue_line_finished.is_connected(_on_dialogue_line_finished):
			EventBus.dialogue_line_finished.disconnect(_on_dialogue_line_finished)
		if EventBus.cinematic_started.is_connected(_on_cinematic_started):
			EventBus.cinematic_started.disconnect(_on_cinematic_started)
		if EventBus.cinematic_finished.is_connected(_on_cinematic_finished):
			EventBus.cinematic_finished.disconnect(_on_cinematic_finished)
		if EventBus.bullet_cam_started.is_connected(_on_bullet_cam_started):
			EventBus.bullet_cam_started.disconnect(_on_bullet_cam_started)
		if EventBus.bullet_cam_finished.is_connected(_on_bullet_cam_finished):
			EventBus.bullet_cam_finished.disconnect(_on_bullet_cam_finished)


func _build_clusters() -> void:
	if _weapon_panel != null:
		return

	_top_bar = HBoxContainer.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_left = 12.0
	_top_bar.offset_top = 8.0
	_top_bar.offset_right = -12.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_theme_constant_override("separation", 16)
	add_child(_top_bar)

	_weapon_panel = PanelContainer.new()
	_weapon_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_weapon_panel)
	_weapon_label = Label.new()
	_weapon_label.text = "WEAPON READY"
	_weapon_panel.add_child(_weapon_label)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(left_spacer)

	_top_center_panel = PanelContainer.new()
	_top_center_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_top_center_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_top_center_panel)
	_top_center_label = Label.new()
	_top_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_center_label.text = "OPTIC / WIND / MISSION"
	_top_center_panel.add_child(_top_center_label)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(right_spacer)

	_vitals_panel = PanelContainer.new()
	_vitals_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_vitals_panel)
	_vitals_label = Label.new()
	_vitals_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vitals_label.text = "STAND | STAM 100% | 62 BPM"
	_vitals_panel.add_child(_vitals_label)

	dope_card = BallisticDopeCard.new()
	dope_card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	dope_card.offset_top = -140.0
	dope_card.offset_bottom = 140.0
	dope_card.visible = dope_visible
	add_child(dope_card)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_panel.offset_left = -280.0
	_subtitle_panel.offset_right = 280.0
	_subtitle_panel.offset_top = -156.0
	_subtitle_panel.offset_bottom = -104.0
	_subtitle_panel.visible = false
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_subtitle_panel)
	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_panel.add_child(_subtitle_label)


func toggle_dope_card(force_visible: Variant = null) -> bool:
	_build_clusters()
	dope_visible = not dope_visible if force_visible == null else bool(force_visible)
	dope_card.visible = dope_visible and not is_cutscene_hidden
	return dope_visible


func apply_responsive_layout(layout_snap: Dictionary, p_tokens: UiDesignTokens = null) -> void:
	_build_clusters()
	tokens = p_tokens
	if tokens != null:
		theme = tokens.build_godot_theme()
	var is_compact: bool = bool(layout_snap.get("is_touch_layout", false)) or int(layout_snap.get("hud_columns", 3)) == 1
	dope_card.set_compact_mode(is_compact)


func update_state(
	player: PlayerController,
	solver: BallisticsSolver,
	wind_field: WindField3D,
	snap: Dictionary,
	tier_name: String,
	mission_line: String = "FREE RECON"
) -> void:
	_build_clusters()
	var stance_str: String = PlayerController.STANCE_NAMES[int(player.stance)] if player != null else "Stand"
	var stam: float = player.stamina if player != null else 100.0
	var bpm: float = player.heart_rate_bpm if player != null else 62.0

	var w_title: String = "UNARMED"
	var ammo_spec: AmmoSpec = null
	var mag_str: String = "0/0"
	var state_str: String = "READY"
	var optic_str: String = "1.0x | ZERO 300m"
	var zero_m: float = 300.0

	if player != null and player.weapon_controller != null:
		var slot: WeaponController.WeaponSlotInstance = player.weapon_controller.get_active_slot()
		if slot != null:
			w_title = "%s [%s]" % [slot.spec.display_name, slot.ammo_id.to_upper()]
			mag_str = "%s%d / %d" % ["1+" if slot.chambered else "0+", slot.mag_rounds, slot.reserve_rounds]
			state_str = WeaponController.STATE_NAMES[int(player.weapon_controller.state)]
			if player.weapon_controller.is_braced:
				state_str += " BRACED"
			ammo_spec = player.weapon_controller.database.get_ammo(slot.ammo_id) if player.weapon_controller.database != null else null
		if player.weapon_controller.optic_controller != null:
			var oc: OpticController = player.weapon_controller.optic_controller
			zero_m = oc.get_zero_distance_m()
			optic_str = "%.1fx | ZERO %.0fm | W %+d" % [oc.get_magnification(), zero_m, oc.windage_clicks]

	var wind_vec := Vector3.ZERO
	if wind_field != null and player != null:
		wind_vec = wind_field.sample_wind_at(player.global_position, true)
	elif wind_field != null:
		wind_vec = wind_field.sample_wind_at(Vector3.ZERO, true)

	_weapon_label.text = "%s\nAMMO: %s | %s" % [w_title, mag_str, state_str]
	_top_center_label.text = "%s | WIND (%.1f, %.1f) m/s\nOBJ: %s" % [optic_str, wind_vec.x, wind_vec.z, mission_line]
	_vitals_label.text = "%s | STAM %.0f%% | %.0f BPM\n%.1f FPS (%s)" % [
		stance_str.to_upper(), stam, bpm, float(snap.get("avg_fps", 0.0)), tier_name
	]

	# Recompute DOPE table strictly when weapon/ammo/zero or wind changes (> 0.25 m/s delta)
	var wind_bucket: int = roundi(wind_vec.x * 4.0)
	var sig: String = "%s|%.0f|%d" % [ammo_spec.id if ammo_spec != null else "", zero_m, wind_bucket]
	if sig != _cached_sig and solver != null and ammo_spec != null:
		_cached_sig = sig
		dope_card.recompute_table(solver, ammo_spec, zero_m, wind_vec.x)


func apply_accessibility_settings(prof: AccessibilityProfile) -> void:
	_build_clusters()
	if prof == null:
		return
	subtitles_enabled = prof.subtitles_enabled
	show_speaker_tags = prof.show_speaker_tags
	show_wind_hint = prof.show_wind_hint
	_subtitle_label.add_theme_font_size_override("font_size", prof.subtitle_font_size)
	_subtitle_panel.modulate = Color(1.0, 1.0, 1.0, prof.subtitle_bg_opacity)
	if not subtitles_enabled:
		_subtitle_panel.visible = false
		subtitle_active = false


func set_cutscene_hidden(hidden: bool) -> void:
	_build_clusters()
	is_cutscene_hidden = hidden
	_weapon_panel.visible = not hidden
	_top_center_panel.visible = not hidden
	_vitals_panel.visible = not hidden
	dope_card.visible = dope_visible and not hidden


func _on_dialogue_line_started(_cue_id: String, speaker: String, text: String, _dur: float) -> void:
	_build_clusters()
	if not subtitles_enabled:
		subtitle_active = false
		_subtitle_panel.visible = false
		return
	subtitle_active = true
	_subtitle_label.text = ("[%s] %s" % [speaker, text]) if show_speaker_tags else text
	_subtitle_panel.visible = true


func _on_dialogue_line_finished(_cue_id: String) -> void:
	subtitle_active = false
	if _subtitle_panel != null:
		_subtitle_panel.visible = false


func _on_cinematic_started(_id: String, _count: int) -> void:
	set_cutscene_hidden(true)


func _on_cinematic_finished(_id: String, _skipped: bool) -> void:
	set_cutscene_hidden(false)


func _on_bullet_cam_started(_impact: Vector3, _dist: float) -> void:
	set_cutscene_hidden(true)


func _on_bullet_cam_finished(_cancelled: bool) -> void:
	set_cutscene_hidden(false)
