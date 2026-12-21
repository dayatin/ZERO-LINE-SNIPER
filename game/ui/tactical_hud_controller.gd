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
var difficulty_assists_enabled: bool = true

var _top_bar: HBoxContainer
var _weapon_panel: PanelContainer
var _weapon_label: Label
var _top_center_panel: PanelContainer
var _top_center_label: Label
var _vitals_panel: PanelContainer
var _vitals_label: Label
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _hotbar_wrap: CenterContainer
var _hotbar_panel: PanelContainer
var _hotbar_label: Label
var _crosshair_layer: Control
var _hitmarker_layer: Control
var _feedback_wrap: CenterContainer
var _feedback_panel: PanelContainer
var _feedback_label: Label
var _injury_status_label: Label = null
var _active_injuries: Dictionary = {}
var _bleeding_dps: float = 0.0
var _lives_remaining: int = 3
var weapon_feedback: WeaponHandlingFeedback = WeaponHandlingFeedback.new()
var _objectives_panel: PanelContainer
var _objectives_label: Label
var _compass_wrap: CenterContainer
var _compass_panel: PanelContainer
var _compass_draw: Control
var _stealth_label: Label
var _damage_vignette: ColorRect
var _toast_wrap: MarginContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _drone_status_panel: PanelContainer
var _drone_status_label: Label
var _breath_pulse_ring: Control
var ping_wheel: PingWheelOverlay = null

var _drone_active: bool = false
var _drone_battery_pct: float = 100.0
var _drone_altitude_m: float = 0.0
var _drone_marked_count: int = 0
var _drone_optic_mode: String = "DAYLIGHT"
var _breath_holding: bool = false
var _breath_stamina_pct: float = 100.0
var _breath_heart_rate_bpm: float = 62.0
var _breath_phase_rad: float = 0.0
var _reduced_motion: bool = false

var _cached_sig: String = ""
var _crosshair_spread_px: float = 10.0
var _crosshair_visible: bool = true
var _crosshair_warning: bool = false
var _is_touch_compact: bool = false
var _hitmarker_timer_s: float = 0.0
var _hitmarker_duration_s: float = 0.45
var _hitmarker_color: Color = Color(0.98, 0.98, 0.98, 1.0)
var _hitmarker_kind: String = ""
var _feedback_timer_s: float = 0.0
var _last_feedback_text: String = ""
var _range_stats_cache: Dictionary = {}
var _damage_flash_s: float = 0.0
var _compass_yaw_rad: float = 0.0
var _compass_player_pos: Vector3 = Vector3.ZERO
var _compass_markers: Array[Dictionary] = []
var _ai_max_suspicion: float = 0.0
var _ai_highest_state: String = "Unaware"
var _ai_alert_count: int = 0
var _optic_or_bino_active: bool = false
var _toast_timer_s: float = 0.0
var _toast_text: String = ""
var _coop_status_badge: String = ""
var _coop_pins: Array[Dictionary] = []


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
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)
		if not EventBus.projectile_missed.is_connected(_on_projectile_missed):
			EventBus.projectile_missed.connect(_on_projectile_missed)
		if not EventBus.range_stats_updated.is_connected(_on_range_stats_updated):
			EventBus.range_stats_updated.connect(_on_range_stats_updated)
		if not EventBus.ai_awareness_summary.is_connected(_on_ai_awareness_summary):
			EventBus.ai_awareness_summary.connect(_on_ai_awareness_summary)
		if not EventBus.player_damaged.is_connected(_on_player_damaged):
			EventBus.player_damaged.connect(_on_player_damaged)
		if not EventBus.achievement_unlocked.is_connected(_on_achievement_unlocked):
			EventBus.achievement_unlocked.connect(_on_achievement_unlocked)
		if not EventBus.player_injury_updated.is_connected(_on_player_injury_updated):
			EventBus.player_injury_updated.connect(_on_player_injury_updated)
		if not EventBus.recon_drone_state_changed.is_connected(_on_recon_drone_state_changed):
			EventBus.recon_drone_state_changed.connect(_on_recon_drone_state_changed)
		if not EventBus.recon_target_surveilled.is_connected(_on_recon_target_surveilled):
			EventBus.recon_target_surveilled.connect(_on_recon_target_surveilled)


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
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
		if EventBus.projectile_missed.is_connected(_on_projectile_missed):
			EventBus.projectile_missed.disconnect(_on_projectile_missed)
		if EventBus.range_stats_updated.is_connected(_on_range_stats_updated):
			EventBus.range_stats_updated.disconnect(_on_range_stats_updated)
		if EventBus.ai_awareness_summary.is_connected(_on_ai_awareness_summary):
			EventBus.ai_awareness_summary.disconnect(_on_ai_awareness_summary)
		if EventBus.player_injury_updated.is_connected(_on_player_injury_updated):
			EventBus.player_injury_updated.disconnect(_on_player_injury_updated)
		if EventBus.recon_drone_state_changed.is_connected(_on_recon_drone_state_changed):
			EventBus.recon_drone_state_changed.disconnect(_on_recon_drone_state_changed)
		if EventBus.recon_target_surveilled.is_connected(_on_recon_target_surveilled):
			EventBus.recon_target_surveilled.disconnect(_on_recon_target_surveilled)
		if EventBus.player_damaged.is_connected(_on_player_damaged):
			EventBus.player_damaged.disconnect(_on_player_damaged)
		if EventBus.achievement_unlocked.is_connected(_on_achievement_unlocked):
			EventBus.achievement_unlocked.disconnect(_on_achievement_unlocked)


func _build_clusters() -> void:
	if _weapon_panel != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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
	_subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle_panel.offset_left = 180.0
	_subtitle_panel.offset_right = -180.0
	_subtitle_panel.offset_top = -156.0
	_subtitle_panel.offset_bottom = -104.0
	_subtitle_panel.visible = false
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_subtitle_panel)
	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_panel.add_child(_subtitle_label)

	_hotbar_wrap = CenterContainer.new()
	_hotbar_wrap.name = "EquipmentHotbarWrap"
	_hotbar_wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hotbar_wrap.offset_top = -46.0
	_hotbar_wrap.offset_bottom = -8.0
	_hotbar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hotbar_wrap)

	_hotbar_panel = PanelContainer.new()
	_hotbar_panel.name = "EquipmentHotbarPanel"
	_hotbar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotbar_wrap.add_child(_hotbar_panel)
	_hotbar_label = Label.new()
	_hotbar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hotbar_label.add_theme_font_size_override("font_size", 12)
	_hotbar_label.text = "[1*] MR-762  [2] P-9C  |  [B] BINO  [R] RELOAD  [HOME] RESET  [K] DOPE"
	_hotbar_panel.add_child(_hotbar_label)

	_crosshair_layer = Control.new()
	_crosshair_layer.name = "HipfireCrosshairLayer"
	_crosshair_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crosshair_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair_layer.draw.connect(_draw_crosshair)
	add_child(_crosshair_layer)

	_hitmarker_layer = Control.new()
	_hitmarker_layer.name = "HitmarkerLayer"
	_hitmarker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hitmarker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hitmarker_layer.visible = false
	_hitmarker_layer.draw.connect(_draw_hitmarker)
	add_child(_hitmarker_layer)

	_feedback_wrap = CenterContainer.new()
	_feedback_wrap.name = "ShotFeedbackWrap"
	_feedback_wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_feedback_wrap.offset_top = -86.0
	_feedback_wrap.offset_bottom = -52.0
	_feedback_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_wrap.visible = false
	add_child(_feedback_wrap)

	_feedback_panel = PanelContainer.new()
	_feedback_panel.name = "ShotFeedbackPanel"
	_feedback_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_wrap.add_child(_feedback_panel)
	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 13)
	_feedback_panel.add_child(_feedback_label)

	_injury_status_label = Label.new()
	_injury_status_label.name = "PlayerInjuryStatusLabel"
	_injury_status_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_injury_status_label.offset_left = 14.0
	_injury_status_label.offset_top = -126.0
	_injury_status_label.offset_right = 310.0
	_injury_status_label.offset_bottom = -96.0
	_injury_status_label.add_theme_font_size_override("font_size", 13)
	_injury_status_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_injury_status_label.add_theme_constant_override("outline_size", 2)
	_injury_status_label.visible = false
	add_child(_injury_status_label)

	_objectives_panel = PanelContainer.new()
	_objectives_panel.name = "ObjectivesTrackerPanel"
	_objectives_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_objectives_panel.offset_left = 12.0
	_objectives_panel.offset_top = 96.0
	_objectives_panel.offset_right = 336.0
	_objectives_panel.offset_bottom = 228.0
	_objectives_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objectives_panel.visible = false
	add_child(_objectives_panel)
	_objectives_label = Label.new()
	_objectives_label.add_theme_font_size_override("font_size", 12)
	_objectives_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objectives_panel.add_child(_objectives_label)

	_compass_wrap = CenterContainer.new()
	_compass_wrap.name = "CompassWrap"
	_compass_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_compass_wrap.offset_top = 66.0
	_compass_wrap.offset_bottom = 104.0
	_compass_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_compass_wrap)

	_compass_panel = PanelContainer.new()
	_compass_panel.name = "CompassPanel"
	_compass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_wrap.add_child(_compass_panel)

	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override("separation", 2)
	c_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_panel.add_child(c_vb)

	_compass_draw = Control.new()
	_compass_draw.custom_minimum_size = Vector2(360.0, 20.0)
	_compass_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_draw.draw.connect(_draw_compass_strip)
	c_vb.add_child(_compass_draw)

	_stealth_label = Label.new()
	_stealth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stealth_label.add_theme_font_size_override("font_size", 11)
	_stealth_label.text = "BRG 000°  |  UNDETECTED"
	c_vb.add_child(_stealth_label)

	_damage_vignette = ColorRect.new()
	_damage_vignette.name = "DamageVignette"
	_damage_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_damage_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_vignette.color = Color(0.75, 0.08, 0.08, 0.0)
	_damage_vignette.visible = false
	add_child(_damage_vignette)

	_toast_wrap = MarginContainer.new()
	_toast_wrap.name = "ProgressionToastWrap"
	_toast_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toast_wrap.offset_left = -380.0
	_toast_wrap.offset_top = 74.0
	_toast_wrap.offset_right = -12.0
	_toast_wrap.offset_bottom = 138.0
	_toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.visible = false
	add_child(_toast_wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "ProgressionToastPanel"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.34, 1.0))
	_toast_panel.add_child(_toast_label)

	_drone_status_panel = PanelContainer.new()
	_drone_status_panel.name = "ReconDroneStatusPanel"
	_drone_status_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_drone_status_panel.offset_left = -330.0
	_drone_status_panel.offset_top = 148.0
	_drone_status_panel.offset_right = -12.0
	_drone_status_panel.offset_bottom = 186.0
	_drone_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drone_status_panel.visible = false
	add_child(_drone_status_panel)

	_drone_status_label = Label.new()
	_drone_status_label.name = "ReconDroneStatusLabel"
	_drone_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_drone_status_label.add_theme_font_size_override("font_size", 12)
	_drone_status_label.add_theme_color_override("font_color", Color(0.42, 0.90, 0.98, 1.0))
	_drone_status_panel.add_child(_drone_status_label)

	_breath_pulse_ring = Control.new()
	_breath_pulse_ring.name = "BreathHoldPulseRing"
	_breath_pulse_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_breath_pulse_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_breath_pulse_ring.visible = false
	_breath_pulse_ring.draw.connect(_draw_breath_hold_ring)
	add_child(_breath_pulse_ring)

	ping_wheel = PingWheelOverlay.new()
	ping_wheel.name = "PingWheelOverlay"
	add_child(ping_wheel)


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
	_is_touch_compact = bool(layout_snap.get("is_touch_layout", false))
	dope_card.set_compact_mode(is_compact)
	if _hotbar_wrap != null:
		_hotbar_wrap.visible = not is_cutscene_hidden and not _is_touch_compact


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
	var mag_str: String = "0+0 / 0 | RES: 0 | REM: 0"
	var fired_str: String = "FIRED: 0"
	var state_str: String = "READY"
	var optic_str: String = "1.0x | ZERO 300m"
	var zero_m: float = 300.0
	var hotbar_parts: Array[String] = []
	var empty_or_blocked: bool = false

	if player != null and player.weapon_controller != null:
		var wc: WeaponController = player.weapon_controller
		var slot: WeaponController.WeaponSlotInstance = wc.get_active_slot()
		if slot != null and slot.spec != null:
			var mode_str: String = "BOLT" if slot.spec.action_type == "bolt_action" else "SEMI"
			var gear_badges: String = ""
			if slot.muzzle_id == "muzzle_brake":
				gear_badges += " | BRAKE"
			elif slot.spec.suppressed:
				gear_badges += " | SUPP" if slot.suppressor_attached else " | UNSUPP"
			if wc.bipod_deployed or wc.is_braced:
				gear_badges += " | BIPOD"
			w_title = "%s [%s] — %s%s" % [slot.spec.display_name, slot.ammo_id.to_upper(), mode_str, gear_badges]
			var rem_total: int = (1 if slot.chambered else 0) + slot.mag_rounds + slot.reserve_rounds
			mag_str = "MAG: %s%d/%d  RES: %d  REM: %d" % [
				"1+" if slot.chambered else "0+",
				slot.mag_rounds,
				slot.spec.magazine_capacity,
				slot.reserve_rounds,
				rem_total,
			]
			fired_str = "FIRED: %d" % wc.shots_fired_total
			state_str = WeaponController.STATE_NAMES[int(wc.state)]
			if wc.is_braced:
				state_str += " [BRACED]"
			empty_or_blocked = wc.is_barrel_obstructed or (not slot.chambered and slot.mag_rounds == 0)
			ammo_spec = wc.database.get_ammo(slot.ammo_id) if wc.database != null else null

		for idx: int in range(wc.slots.size()):
			var s_item: WeaponController.WeaponSlotInstance = wc.slots[idx]
			if s_item == null or s_item.spec == null:
				continue
			var active_mark: String = "*" if idx == wc.active_slot_idx else ""
			var short_name: String = s_item.spec.display_name.split(" ")[0]
			hotbar_parts.append("[%d%s] %s" % [idx + 1, active_mark, short_name])

		if player.binoculars_active:
			optic_str = "BINOCULARS %.0fx" % player.get_binocular_magnification()
		elif wc.optic_controller != null:
			var oc: OpticController = wc.optic_controller
			zero_m = oc.get_zero_distance_m()
			optic_str = "%.1fx | ZERO %.0fm | W %+d" % [oc.get_magnification(), zero_m, oc.windage_clicks]

	var tg: TacticalGearController = player.tactical_gear if player != null else null
	var optic_mode_name: String = tg.get_optic_mode_name() if tg != null else "DAYLIGHT"
	var sel_gadget_id: String = tg.selected_gadget_id if tg != null else "acoustic_decoy"
	var gadget_tag: String = "DECOY" if sel_gadget_id == "acoustic_decoy" else "TRIP"
	var gadget_cnt: int = tg.get_gadget_charges(sel_gadget_id) if tg != null else 0
	var bino_tag: String = "[B*] BINO" if (player != null and player.binoculars_active) else "[B] BINO"
	hotbar_parts.append("|  %s  [J] %s  [H] KESTREL  [4] %s(%d)  [5] SWAP  [T] AMMO  [K] DOPE" % [bino_tag, optic_mode_name, gadget_tag, gadget_cnt])

	var wind_vec := Vector3.ZERO
	if wind_field != null and player != null:
		wind_vec = wind_field.sample_wind_at(player.global_position, true)
	elif wind_field != null:
		wind_vec = wind_field.sample_wind_at(Vector3.ZERO, true)

	var kestrel_line: String = ""
	if tg != null and tg.kestrel_active:
		var yaw_r: float = player._camera_rig.yaw if (player != null and player._camera_rig != null) else 0.0
		var k_read: Dictionary = tg.sample_kestrel(player.global_position if player != null else Vector3.ZERO, yaw_r, wind_field, solver)
		dope_card.set_kestrel_telemetry(k_read, true)
		kestrel_line = " | KESTREL: %d O'CLK %.1fm/s DA %.0fm RHO %.3f" % [
			int(k_read["wind_clock"]),
			float(k_read["wind_speed_mps"]),
			float(k_read["density_altitude_m"]),
			float(k_read["air_density_kg_m3"]),
		]
	elif dope_card != null and dope_card.kestrel_active:
		dope_card.set_kestrel_telemetry({}, false)

	var obj_text: String = mission_line
	if mission_line == "PROVING GROUND" and int(_range_stats_cache.get("shots_fired", 0)) > 0:
		obj_text = "RANGE %d/%d HITS (%.0f%%) | BEST %.0fm | %d PTS" % [
			int(_range_stats_cache.get("target_hits", 0)),
			int(_range_stats_cache.get("shots_fired", 0)),
			float(_range_stats_cache.get("accuracy_pct", 0.0)),
			float(_range_stats_cache.get("best_distance_m", 0.0)),
			int(_range_stats_cache.get("total_score", 0)),
		]

	_weapon_label.text = "%s\n%s\n%s | %s" % [w_title, mag_str, fired_str, state_str]
	if difficulty_assists_enabled:
		_top_center_label.text = "%s | WIND (%.1f, %.1f) m/s%s\nOBJ: %s" % [optic_str, wind_vec.x, wind_vec.z, kestrel_line, obj_text]
	else:
		_top_center_label.text = "%s | REALISM (NO WIND HUD)%s\nOBJ: %s" % [optic_str, kestrel_line, obj_text]
	var hp_val: float = player.health if player != null else 100.0
	_vitals_label.text = "HP %.0f | %s | STAM %.0f%% | %.0f BPM\n%.1f FPS (%s)" % [
		hp_val, stance_str.to_upper(), stam, bpm, float(snap.get("avg_fps", 0.0)), tier_name
	]
	if player != null:
		if hp_val <= 30.0:
			_vitals_label.add_theme_color_override("font_color", Color(0.98, 0.30, 0.28))
		elif hp_val <= 60.0:
			_vitals_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.24))
		else:
			_vitals_label.remove_theme_color_override("font_color")
	if _hotbar_label != null:
		_hotbar_label.text = "  ".join(hotbar_parts)

	_compass_yaw_rad = player._camera_rig.yaw if (player != null and player._camera_rig != null) else 0.0
	_compass_player_pos = player.global_position if player != null else Vector3.ZERO
	_rebuild_compass_markers(player)
	_refresh_compass_and_stealth()

	if player != null:
		update_breath_hold_pulse(player.is_holding_breath, stam, bpm)
	update_crosshair_state(player, empty_or_blocked)

	# Recompute DOPE table strictly when weapon/ammo/zero or wind changes (> 0.25 m/s delta)
	var wind_bucket: int = roundi(wind_vec.x * 4.0)
	var sig: String = "%s|%.0f|%d" % [ammo_spec.id if ammo_spec != null else "", zero_m, wind_bucket]
	if sig != _cached_sig and solver != null and ammo_spec != null:
		_cached_sig = sig
		dope_card.recompute_table(solver, ammo_spec, zero_m, wind_vec.x)


func update_crosshair_state(player: PlayerController, empty_or_blocked: bool = false, modal_open: bool = false) -> void:
	_build_clusters()
	_optic_or_bino_active = player != null and (player.optic_overlay_active or player.binoculars_active)
	var hide_x: bool = is_cutscene_hidden or modal_open or player == null or _optic_or_bino_active
	if _compass_wrap != null:
		_compass_wrap.visible = not is_cutscene_hidden and not _optic_or_bino_active
	if player != null and player._camera_rig != null and not _optic_or_bino_active and not is_cutscene_hidden:
		_compass_yaw_rad = player._camera_rig.yaw
		_compass_player_pos = player.global_position
		if _compass_draw != null:
			_compass_draw.queue_redraw()
	_crosshair_visible = not hide_x
	_crosshair_warning = empty_or_blocked
	if player != null:
		var stance_base: float = 11.0 if player.stance == PlayerController.Stance.STANDING else (8.0 if player.stance == PlayerController.Stance.CROUCHING else 5.5)
		var spd_add: float = clampf(player.current_speed_mps * 3.8, 0.0, 24.0)
		var rec_add: float = 0.0
		if player.weapon_controller != null:
			rec_add = clampf(player.weapon_controller.recoil_offset_rad.length() * 480.0, 0.0, 22.0)
		_crosshair_spread_px = stance_base + spd_add + rec_add
	if _crosshair_layer != null:
		_crosshair_layer.visible = _crosshair_visible
		if _crosshair_visible:
			_crosshair_layer.queue_redraw()


func _draw_crosshair() -> void:
	if not _crosshair_visible or _crosshair_layer == null:
		return
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else _crosshair_layer.get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var c: Vector2 = vp_size * 0.5
	var g: float = _crosshair_spread_px
	var tick_len: float = 8.0
	var fg := Color(0.96, 0.62, 0.20, 0.90) if _crosshair_warning else Color(0.86, 0.94, 0.88, 0.86)
	var bg := Color(0.04, 0.05, 0.05, 0.65)
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var p0: Vector2 = c + dir * g
		var p1: Vector2 = c + dir * (g + tick_len)
		_crosshair_layer.draw_line(p0, p1, bg, 3.0)
		_crosshair_layer.draw_line(p0, p1, fg, 1.4)
	_crosshair_layer.draw_circle(c, 2.2, bg)
	_crosshair_layer.draw_circle(c, 1.3, fg)


func get_weapon_text() -> String:
	_build_clusters()
	return _weapon_label.text if _weapon_label != null else ""


func get_hotbar_text() -> String:
	_build_clusters()
	return _hotbar_label.text if _hotbar_label != null else ""


func is_crosshair_visible() -> bool:
	return _crosshair_visible


func get_crosshair_spread_px() -> float:
	return _crosshair_spread_px


func _process(delta: float) -> void:
	if _damage_flash_s > 0.0:
		_damage_flash_s = maxf(0.0, _damage_flash_s - delta)
		if _damage_vignette != null:
			_damage_vignette.visible = _damage_flash_s > 0.0
			_damage_vignette.color = Color(0.75, 0.08, 0.08, clampf(_damage_flash_s / 0.65, 0.0, 1.0) * 0.30)
	if _hitmarker_timer_s > 0.0:
		_hitmarker_timer_s = maxf(0.0, _hitmarker_timer_s - delta)
		if _hitmarker_layer != null:
			_hitmarker_layer.visible = _hitmarker_timer_s > 0.0 and not is_cutscene_hidden
			if _hitmarker_layer.visible:
				_hitmarker_layer.queue_redraw()
	if _feedback_timer_s > 0.0:
		_feedback_timer_s = maxf(0.0, _feedback_timer_s - delta)
		if _feedback_wrap != null:
			_feedback_wrap.visible = _feedback_timer_s > 0.0 and not is_cutscene_hidden
	if _toast_timer_s > 0.0:
		_toast_timer_s = maxf(0.0, _toast_timer_s - delta)
		if _toast_wrap != null:
			_toast_wrap.visible = _toast_timer_s > 0.0 and not is_cutscene_hidden
			_toast_wrap.modulate.a = clampf(_toast_timer_s / 0.6, 0.0, 1.0)
	if _breath_holding:
		if not _reduced_motion:
			var beats_per_s: float = clampf(_breath_heart_rate_bpm / 60.0, 0.6, 3.0)
			_breath_phase_rad = fposmod(_breath_phase_rad + delta * TAU * beats_per_s, TAU)
		if _breath_pulse_ring != null:
			_breath_pulse_ring.visible = not is_cutscene_hidden
			_breath_pulse_ring.queue_redraw()
	elif _breath_pulse_ring != null and _breath_pulse_ring.visible:
		_breath_pulse_ring.visible = false


func _draw_hitmarker() -> void:
	if _hitmarker_timer_s <= 0.0 or _hitmarker_layer == null:
		return
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else _hitmarker_layer.get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var c: Vector2 = vp_size * 0.5
	var frac: float = clampf(_hitmarker_timer_s / _hitmarker_duration_s, 0.0, 1.0)
	var col := Color(_hitmarker_color.r, _hitmarker_color.g, _hitmarker_color.b, frac)
	var outline := Color(0.02, 0.02, 0.02, frac * 0.85)
	var inner_r: float = lerpf(8.0, 15.0, frac)
	var outer_r: float = inner_r + 10.0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var d := Vector2(sx, sy).normalized()
			_hitmarker_layer.draw_line(c + d * inner_r, c + d * outer_r, outline, 4.0)
			_hitmarker_layer.draw_line(c + d * inner_r, c + d * outer_r, col, 2.2)


func _on_projectile_impacted(impact: Dictionary) -> void:
	_build_clusters()
	var is_hit: bool = bool(impact.get("is_target_hit", false))
	var dist_m: float = float(impact.get("distance_m", 0.0))
	var energy_j: float = float(impact.get("kinetic_energy_j", 0.0))
	var outcome_str: String = str(impact.get("outcome", "STOP"))
	var target_name: String = str(impact.get("target_name", impact.get("collider_name", "Target")))
	var hz: Dictionary = impact.get("hit_zone", {}) as Dictionary
	var z_name: String = str(hz.get("zone", "PLATE" if is_hit else str(impact.get("surface_material", "surface")).to_upper()))
	var pts: int = int(impact.get("points", 0))

	if is_hit:
		_hitmarker_timer_s = _hitmarker_duration_s
		if outcome_str == "RICOCHET" or (z_name == "ARMOR_PLATE" and not bool(hz.get("armor_defeated", true))):
			_hitmarker_kind = "DEFLECT"
			_hitmarker_color = Color(0.25, 0.86, 0.98, 1.0)
		elif z_name == "HEAD":
			_hitmarker_kind = "CRITICAL"
			_hitmarker_color = Color(0.98, 0.20, 0.18, 1.0)
		elif z_name == "VITAL_TORSO" or dist_m >= 250.0:
			_hitmarker_kind = "VITAL"
			_hitmarker_color = Color(0.98, 0.78, 0.18, 1.0)
		else:
			_hitmarker_kind = "HIT"
			_hitmarker_color = Color(0.98, 0.98, 0.98, 1.0)
		if _hitmarker_layer != null:
			_hitmarker_layer.visible = not is_cutscene_hidden
			_hitmarker_layer.queue_redraw()
		_last_feedback_text = "HIT [%s — %s]  |  %.1f m  |  %.0f J  |  +%d PTS" % [target_name, z_name, dist_m, energy_j, pts]
		if _feedback_label != null:
			_feedback_label.add_theme_color_override("font_color", _hitmarker_color)
	else:
		_last_feedback_text = "MISS [%s — %s]  |  %.1f m  |  +0 PTS" % [target_name, z_name, dist_m]
		if _feedback_label != null:
			_feedback_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88, 0.92))

	_feedback_timer_s = 3.2
	if _feedback_label != null:
		_feedback_label.text = _last_feedback_text
	if _feedback_wrap != null:
		_feedback_wrap.visible = not is_cutscene_hidden


func _on_projectile_missed(miss_info: Dictionary) -> void:
	_build_clusters()
	var d: float = float(miss_info.get("distance_m", 0.0))
	_last_feedback_text = "MISS [NO IMPACT]  |  %.0f m FLIGHT  |  OFF RANGE" % d
	_feedback_timer_s = 3.2
	if _feedback_label != null:
		_feedback_label.text = _last_feedback_text
		_feedback_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35, 0.95))
	if _feedback_wrap != null:
		_feedback_wrap.visible = not is_cutscene_hidden


func _on_range_stats_updated(stats: Dictionary) -> void:
	_range_stats_cache = stats.duplicate()


func get_hitmarker_state() -> Dictionary:
	return {
		"active": _hitmarker_timer_s > 0.0,
		"kind": _hitmarker_kind,
		"color": _hitmarker_color,
	}


func get_shot_feedback_text() -> String:
	return _last_feedback_text


func set_coop_state(status_badge: String, pins: Array[Dictionary] = []) -> void:
	_coop_status_badge = status_badge
	_coop_pins = pins.duplicate(true)
	_refresh_compass_and_stealth()


func _rebuild_compass_markers(player: PlayerController) -> void:
	_compass_markers.clear()
	if player != null:
		for st: Dictionary in player.spotted_targets:
			if st.has("world_pos"):
				_compass_markers.append({
					"kind": "ENEMY",
					"pos": st["world_pos"],
					"label": str(st.get("target_name", "TAG")),
				})
	var pin_source: Array[Dictionary] = _coop_pins
	if ServiceRegistry != null and ServiceRegistry.has_service(&"coop_session"):
		var cs := ServiceRegistry.get_service(&"coop_session") as SpotterCoopSession
		if cs != null and not cs.active_peer_pins.is_empty():
			pin_source = cs.active_peer_pins
	for sp_pin: Dictionary in pin_source:
		if sp_pin.has("world_pos"):
			_compass_markers.append({
				"kind": "SPOTTER_PIN",
				"pos": sp_pin["world_pos"],
				"label": str(sp_pin.get("target_name", "SPOTTER")),
			})


func _refresh_compass_and_stealth() -> void:
	if _compass_draw != null:
		_compass_draw.queue_redraw()
	if _stealth_label == null:
		return
	var bearing: int = posmod(roundi(-rad_to_deg(_compass_yaw_rad)), 360)
	var st_label: String = "○ UNDETECTED"
	var st_col := Color(0.68, 0.90, 0.74)
	if _ai_highest_state == "Combat" or _ai_alert_count > 0 and _ai_highest_state in ["Combat", "Suppressed"]:
		st_label = "▲ COMBAT (%d ENGAGED)" % maxi(_ai_alert_count, 1)
		st_col = Color(0.98, 0.28, 0.24)
	elif _ai_highest_state in ["AlertedSearching", "Investigating"]:
		st_label = "! ALERT SEARCHING"
		st_col = Color(0.98, 0.58, 0.22)
	elif _ai_highest_state == "Curious" or _ai_max_suspicion >= 0.15:
		st_label = "? SUSPICIOUS (%.0f%%)" % clampf(_ai_max_suspicion * 100.0, 0.0, 100.0)
		st_col = Color(0.98, 0.82, 0.28)
	var ghillie_badge: String = ""
	if ServiceRegistry != null and ServiceRegistry.has_service(&"tactical_gear"):
		var tg := ServiceRegistry.get_service(&"tactical_gear") as TacticalGearController
		if tg != null:
			ghillie_badge = " | %s (%.0f%%)" % [tg.equipped_ghillie_id.to_upper().replace("_GHILLIE", ""), tg.get_effective_camo_multiplier() * 100.0]
	var coop_suffix: String = (" | " + _coop_status_badge) if (not _coop_status_badge.is_empty() and _coop_status_badge != "CO-OP: OFFLINE") else ""
	_stealth_label.text = "BRG %03d°  |  %s%s%s" % [bearing, st_label, ghillie_badge, coop_suffix]
	_stealth_label.add_theme_color_override("font_color", st_col)


func _draw_compass_strip() -> void:
	if _compass_draw == null:
		return
	var w: float = _compass_draw.size.x
	var h: float = _compass_draw.size.y
	if w <= 10.0:
		return
	var mid_x: float = w * 0.5
	var center_bearing: float = fposmod(-rad_to_deg(_compass_yaw_rad), 360.0)
	var px_per_deg: float = w / 120.0

	# Center lubber triangle
	_compass_draw.draw_line(Vector2(mid_x, 0.0), Vector2(mid_x, 5.0), Color(0.95, 0.92, 0.75, 0.95), 2.0)

	var cardinals := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	for deg: int in range(0, 360, 15):
		var diff: float = wrapf(float(deg) - center_bearing, -180.0, 180.0)
		if absf(diff) > 58.0:
			continue
		var x: float = mid_x + diff * px_per_deg
		var is_card: bool = cardinals.has(deg)
		var tick_top: float = 5.0 if is_card else 10.0
		var col := Color(0.90, 0.94, 0.92, 0.90) if is_card else Color(0.65, 0.72, 0.70, 0.55)
		_compass_draw.draw_line(Vector2(x, tick_top), Vector2(x, h - 2.0), col, 1.8 if is_card else 1.0)

	# Draw tagged enemy blips (hidden in Zero Line Realism difficulty)
	if not difficulty_assists_enabled:
		return
	for mk: Dictionary in _compass_markers:
		var m_pos: Vector3 = mk.get("pos", Vector3.ZERO)
		var d_xz := Vector2(m_pos.x - _compass_player_pos.x, m_pos.z - _compass_player_pos.z)
		if d_xz.length_squared() < 0.25:
			continue
		var target_brg: float = fposmod(rad_to_deg(atan2(d_xz.x, -d_xz.y)), 360.0)
		var diff: float = clampf(wrapf(target_brg - center_bearing, -180.0, 180.0), -58.0, 58.0)
		var bx: float = mid_x + diff * px_per_deg
		var is_coop: bool = str(mk.get("kind", "ENEMY")) == "SPOTTER_PIN"
		var blip_col := Color(0.22, 0.92, 0.98, 0.98) if is_coop else Color(0.98, 0.30, 0.22, 0.96)
		_compass_draw.draw_circle(Vector2(bx, 7.0), 5.0 if is_coop else 4.0, blip_col)


func _on_ai_awareness_summary(max_susp: float, highest_st: String, alert_cnt: int) -> void:
	_ai_max_suspicion = max_susp
	_ai_highest_state = highest_st
	_ai_alert_count = alert_cnt
	_refresh_compass_and_stealth()


func _on_player_damaged(_hp: float, _max_hp: float, _dmg: float, _zone: String) -> void:
	_damage_flash_s = 0.65
	if _damage_vignette != null:
		_damage_vignette.visible = true
		_damage_vignette.color = Color(0.75, 0.08, 0.08, 0.30)


func show_progression_toast(headline: String, subtitle: String = "") -> void:
	_build_clusters()
	_toast_text = headline if subtitle.is_empty() else "%s\n%s" % [headline, subtitle]
	_toast_timer_s = 3.5
	if _toast_label != null:
		_toast_label.text = _toast_text
	if _toast_wrap != null:
		_toast_wrap.modulate.a = 1.0
		_toast_wrap.visible = not is_cutscene_hidden


func _on_achievement_unlocked(_ach_id: String, title: String, description: String) -> void:
	show_progression_toast("ACHIEVEMENT UNLOCKED: " + title.to_upper(), description)


func get_toast_text() -> String:
	return _toast_text


func is_toast_visible() -> bool:
	return _toast_timer_s > 0.0 and _toast_wrap != null and _toast_wrap.visible


func get_stealth_status_text() -> String:
	return _stealth_label.text if _stealth_label != null else ""


func apply_accessibility_settings(prof: AccessibilityProfile) -> void:
	_build_clusters()
	if prof == null:
		return
	subtitles_enabled = prof.subtitles_enabled
	show_speaker_tags = prof.show_speaker_tags
	show_wind_hint = prof.show_wind_hint
	_reduced_motion = prof.reduced_motion
	if ping_wheel != null:
		ping_wheel.apply_accessibility_settings(prof)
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
	if _compass_wrap != null:
		_compass_wrap.visible = not hidden and not _optic_or_bino_active
	if _objectives_panel != null and hidden:
		_objectives_panel.visible = false
	if _hotbar_wrap != null:
		_hotbar_wrap.visible = not hidden and not _is_touch_compact
	if _crosshair_layer != null:
		_crosshair_layer.visible = _crosshair_visible and not hidden
	if _toast_wrap != null and hidden:
		_toast_wrap.visible = false
	if _drone_status_panel != null:
		_drone_status_panel.visible = _drone_active and not hidden
	if _breath_pulse_ring != null:
		_breath_pulse_ring.visible = _breath_holding and not hidden
	if ping_wheel != null and hidden:
		ping_wheel.close_wheel()
	dope_card.visible = dope_visible and not hidden


func update_mission_tracker(mgr: MissionManager, player_pos: Vector3 = Vector3.ZERO) -> void:
	_build_clusters()
	if _objectives_panel == null or _objectives_label == null:
		return
	if mgr == null or mgr.active_mission == null or not (mgr.current_state in [MissionManager.MissionState.ACTIVE, MissionManager.MissionState.EXFIL_READY]):
		_objectives_panel.visible = false
		return
	var lines: Array[String] = ["OP: " + mgr.active_mission.title.to_upper()]
	var rem_t: float = mgr.get_remaining_time_s()
	if rem_t >= 0.0:
		var mins: int = int(rem_t) / 60
		var secs: int = int(rem_t) % 60
		lines.append("TIME REMAINING: %02d:%02d" % [mins, secs])
	for rt: MissionManager.ObjectiveRuntime in mgr.objective_states:
		if rt.spec == null:
			continue
		var icon: String = "[•]"
		if rt.status == MissionManager.ObjectiveStatus.COMPLETED:
			icon = "[OK]"
		elif rt.status == MissionManager.ObjectiveStatus.FAILED:
			icon = "[X]"
		elif rt.status == MissionManager.ObjectiveStatus.LOCKED:
			icon = "[--]"
		var extra: String = ""
		if rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL and rt.status == MissionManager.ObjectiveStatus.ACTIVE:
			var ex_tgt: Vector3 = rt.spec.world_pos if rt.spec.world_pos != Vector3.ZERO else mgr.active_mission.exfil_pos
			var dist_m: float = Vector2(player_pos.x - ex_tgt.x, player_pos.z - ex_tgt.z).length()
			extra = " (%.0fm)" % dist_m
		lines.append("%s %s%s" % [icon, rt.spec.title, extra])
	_objectives_label.text = "\n".join(lines)
	_objectives_panel.visible = not is_cutscene_hidden


func get_objectives_text() -> String:
	return _objectives_label.text if (_objectives_label != null and _objectives_panel != null and _objectives_panel.visible) else ""


func _on_player_injury_updated(zone: String, severity: float, bleeding_dps: float, lives_remaining: int) -> void:
	_bleeding_dps = maxf(bleeding_dps, 0.0)
	_lives_remaining = maxi(lives_remaining, 0)
	if severity > 0.01:
		_active_injuries[zone.to_upper()] = clampf(severity, 0.0, 1.0)
	else:
		_active_injuries.erase(zone.to_upper())
	if _injury_status_label == null:
		return
	if _active_injuries.is_empty() and _bleeding_dps <= 0.01:
		_injury_status_label.visible = false
		return
	var parts: Array[String] = []
	for z: Variant in _active_injuries.keys():
		parts.append("%s %d%%" % [str(z), int(round(float(_active_injuries[z]) * 100.0))])
	var bleed_txt: String = " | BLEED %.1f/s" % _bleeding_dps if _bleeding_dps > 0.01 else ""
	_injury_status_label.text = "TRAUMA: %s%s | LIVES %d" % [", ".join(parts), bleed_txt, _lives_remaining]
	_injury_status_label.add_theme_color_override("font_color", Color(0.98, 0.30, 0.24) if _bleeding_dps > 0.01 else Color(0.98, 0.72, 0.26))
	_injury_status_label.visible = true


func get_injury_status_text() -> String:
	return _injury_status_label.text if (_injury_status_label != null and _injury_status_label.visible) else ""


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


func update_drone_hud_status(
	active: bool,
	battery_pct: float,
	altitude_m: float,
	marked_count: int = 0,
	optic_mode: String = "DAYLIGHT"
) -> void:
	_build_clusters()
	_drone_active = active
	_drone_battery_pct = clampf(battery_pct, 0.0, 100.0)
	_drone_altitude_m = maxf(altitude_m, 0.0)
	_drone_marked_count = maxi(marked_count, 0)
	_drone_optic_mode = optic_mode.to_upper() if not optic_mode.strip_edges().is_empty() else "DAYLIGHT"
	if _drone_status_panel == null or _drone_status_label == null:
		return
	if not _drone_active:
		_drone_status_panel.visible = false
		_drone_status_label.text = ""
		return
	var bat_col := Color(0.42, 0.90, 0.98, 1.0)
	if _drone_battery_pct <= 15.0:
		bat_col = Color(0.98, 0.28, 0.24, 1.0)
	elif _drone_battery_pct <= 35.0:
		bat_col = Color(0.98, 0.78, 0.24, 1.0)
	_drone_status_label.text = "UAV [%s] | BAT %d%% | ALT %.0fm | TAGGED %d" % [
		_drone_optic_mode,
		int(round(_drone_battery_pct)),
		_drone_altitude_m,
		_drone_marked_count,
	]
	_drone_status_label.add_theme_color_override("font_color", bat_col)
	_drone_status_panel.visible = not is_cutscene_hidden


func get_drone_hud_text() -> String:
	return _drone_status_label.text if (_drone_status_label != null and _drone_status_panel != null and _drone_status_panel.visible) else ""


func is_drone_hud_visible() -> bool:
	return _drone_status_panel != null and _drone_status_panel.visible


func update_breath_hold_pulse(holding: bool, stamina_pct: float, heart_rate_bpm: float) -> void:
	_build_clusters()
	_breath_holding = holding
	_breath_stamina_pct = clampf(stamina_pct, 0.0, 100.0)
	_breath_heart_rate_bpm = clampf(heart_rate_bpm, 40.0, 200.0)
	if not _breath_holding:
		_breath_phase_rad = 0.0
	if _breath_pulse_ring != null:
		_breath_pulse_ring.visible = _breath_holding and not is_cutscene_hidden
		if _breath_pulse_ring.visible:
			_breath_pulse_ring.queue_redraw()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	if enabled:
		_breath_phase_rad = 0.0
	if ping_wheel != null:
		ping_wheel.set_reduced_motion(enabled)


func toggle_ping_wheel(force_open: Variant = null, center_pos: Vector2 = Vector2.ZERO) -> bool:
	_build_clusters()
	if ping_wheel == null:
		return false
	var target_open: bool = (not ping_wheel.is_wheel_open()) if force_open == null else bool(force_open)
	if target_open and not is_cutscene_hidden:
		ping_wheel.open_wheel(center_pos)
	else:
		ping_wheel.close_wheel()
	return ping_wheel.is_wheel_open()


func get_ping_wheel() -> PingWheelOverlay:
	_build_clusters()
	return ping_wheel


func get_breath_hold_state() -> Dictionary:
	var pulse_wave: float = 0.0 if _reduced_motion else (0.5 + 0.5 * sin(_breath_phase_rad))
	var stam_frac: float = clampf(_breath_stamina_pct / 100.0, 0.0, 1.0)
	var base_alpha: float = 0.0 if not _breath_holding else lerpf(0.28, 0.72, 1.0 - stam_frac)
	var pulse_alpha: float = clampf(base_alpha + (0.0 if not _breath_holding else pulse_wave * 0.16), 0.0, 0.90)
	var radius_px: float = lerpf(42.0, 62.0, stam_frac) + (0.0 if not _breath_holding else pulse_wave * 4.0)
	return {
		"holding": _breath_holding,
		"stamina_pct": _breath_stamina_pct,
		"heart_rate_bpm": _breath_heart_rate_bpm,
		"pulse_alpha": snappedf(pulse_alpha, 0.001),
		"ring_radius_px": snappedf(radius_px, 0.1),
		"reduced_motion": _reduced_motion,
	}


func _draw_breath_hold_ring() -> void:
	if not _breath_holding or _breath_pulse_ring == null:
		return
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else _breath_pulse_ring.get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var st: Dictionary = get_breath_hold_state()
	var c: Vector2 = vp_size * 0.5
	var r: float = float(st["ring_radius_px"])
	var stam_frac: float = clampf(_breath_stamina_pct / 100.0, 0.0, 1.0)
	var ring_col := Color(0.55, 0.92, 0.78, float(st["pulse_alpha"])) if stam_frac > 0.35 else Color(0.98, 0.42, 0.28, float(st["pulse_alpha"]))
	_breath_pulse_ring.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * stam_frac, 40, ring_col, 2.2)


func _on_recon_drone_state_changed(active: bool, battery_pct: float, altitude_m: float, optic_mode: String) -> void:
	if not active:
		_drone_marked_count = 0
	update_drone_hud_status(active, battery_pct, altitude_m, _drone_marked_count, optic_mode)


func _on_recon_target_surveilled(_target_key: String, source: String, _world_pos: Vector3) -> void:
	if _drone_active and source.begins_with("recon_drone"):
		update_drone_hud_status(_drone_active, _drone_battery_pct, _drone_altitude_m, _drone_marked_count + 1, _drone_optic_mode)
