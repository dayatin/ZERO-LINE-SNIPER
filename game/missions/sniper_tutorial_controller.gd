class_name SniperTutorialController
extends Node

## Playable 6-Stage Guided Sniper Tutorial in ProvingGroundLevel (Stage 23, Subphase 23.2).
## Steps the player sequentially through Stance/Movement, Binocular LRF Recon, Optic Zero/Windage,
## Breath/Bipod Stabilization, Downrange Target Elimination, and Weapon/Ammo Switching,
## dynamically displaying the player's current InputMap keybinds and awarding training XP.

signal tutorial_step_changed(step_index: int, step_id: String, title: String)
signal tutorial_step_completed(step_index: int, step_id: String)
signal tutorial_completed(elapsed_s: float)
signal tutorial_cancelled

enum Step {
	MOVEMENT_STANCE = 0,
	BINOCULAR_RECON = 1,
	OPTIC_ZERO_WIND = 2,
	BREATH_STABILITY = 3,
	PRECISION_ELIMINATION = 4,
	WEAPONS_AND_AMMO = 5,
	COMPLETE = 6,
}

const STEP_DEFS := [
	{
		"id": "movement_stance",
		"title": "Stage 1/6 — Movement & Firing Posture",
		"hint": "Move along the firing pad (%s/%s/%s/%s) and adopt Crouch (%s) or Prone (%s) to lower your silhouette.",
	},
	{
		"id": "binocular_recon",
		"title": "Stage 2/6 — Binocular Recon & Laser Rangefinder",
		"hint": "Raise Binoculars (%s), aim downrange at a steel target, and spot/range it (%s or LMB).",
	},
	{
		"id": "optic_zero_wind",
		"title": "Stage 3/6 — Optic Calibration & Zeroing",
		"hint": "Aim Down Sights (ADS) and dial Scope Zero (%s/%s) or Windage (%s/%s) / Zoom (%s/%s).",
	},
	{
		"id": "breath_stability",
		"title": "Stage 4/6 — Breath Control & Stability",
		"hint": "Hold Breath while aiming (%s) or deploy your Bipod (%s) to arrest reticle sway.",
	},
	{
		"id": "precision_elimination",
		"title": "Stage 5/6 — Precision Ballistic Engagement",
		"hint": "Engage and hit any downrange AR500 steel target (>= 100 m) with a clean ballistic shot.",
	},
	{
		"id": "weapons_and_ammo",
		"title": "Stage 6/6 — Loadout Switching & Ammunition Cycling",
		"hint": "Switch weapons (%s) and cycle specialty ammunition (%s) to adapt to armored or stealth threats.",
	},
]

var tutorial_active: bool = false
var current_step: int = Step.COMPLETE
var total_elapsed_s: float = 0.0
var completed_runs: int = 0

var _player: PlayerController = null
var _hud: TacticalHudController = null
var _start_pos: Vector3 = Vector3.ZERO
var _moved_ok: bool = false
var _stance_ok: bool = false
var _spotted_count_start: int = 0
var _init_zero_m: float = 300.0
var _init_wind_clicks: int = 0
var _init_zoom_idx: int = 0
var _breath_hold_s: float = 0.0
var _shot_hit_verified: bool = false
var _init_slot_idx: int = 0
var _init_ammo_id: String = ""
var _switched_slot: bool = false
var _cycled_ammo: bool = false

var _banner_panel: PanelContainer = null
var _lbl_title: Label = null
var _lbl_hint: Label = null
var _lbl_progress: Label = null


func _ready() -> void:
	if EventBus != null:
		if not EventBus.target_spotted.is_connected(_on_target_spotted):
			EventBus.target_spotted.connect(_on_target_spotted)
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.target_spotted.is_connected(_on_target_spotted):
			EventBus.target_spotted.disconnect(_on_target_spotted)
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)


func attach_ui_parent(ui_parent: Node, hud: TacticalHudController = null) -> void:
	_hud = hud
	if _banner_panel != null:
		return
	if ui_parent == null:
		return
	_banner_panel = PanelContainer.new()
	_banner_panel.name = "SniperTutorialBanner"
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -310.0
	_banner_panel.offset_right = 310.0
	_banner_panel.offset_top = 128.0
	_banner_panel.offset_bottom = 224.0
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_parent.add_child(_banner_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_banner_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)

	var hdr_hb := HBoxContainer.new()
	vb.add_child(hdr_hb)
	_lbl_title = Label.new()
	_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_title.add_theme_font_size_override("font_size", 14)
	_lbl_title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34))
	hdr_hb.add_child(_lbl_title)

	var btn_skip := Button.new()
	btn_skip.text = "End Tutorial"
	btn_skip.custom_minimum_size = Vector2(105.0, 22.0)
	btn_skip.pressed.connect(func() -> void: cancel_tutorial())
	hdr_hb.add_child(btn_skip)

	_lbl_hint = Label.new()
	_lbl_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_hint.add_theme_font_size_override("font_size", 12)
	vb.add_child(_lbl_hint)

	_lbl_progress = Label.new()
	_lbl_progress.add_theme_font_size_override("font_size", 11)
	_lbl_progress.add_theme_color_override("font_color", Color(0.68, 0.90, 0.72))
	vb.add_child(_lbl_progress)


func start_tutorial(player: PlayerController, hud: TacticalHudController = null) -> bool:
	if player == null:
		return false
	_player = player
	if hud != null:
		_hud = hud
	tutorial_active = true
	total_elapsed_s = 0.0
	_enter_step(Step.MOVEMENT_STANCE)
	return true


func cancel_tutorial() -> void:
	if not tutorial_active:
		return
	tutorial_active = false
	current_step = Step.COMPLETE
	if _banner_panel != null:
		_banner_panel.visible = false
	tutorial_cancelled.emit()


func step_tutorial(delta: float, player: PlayerController = null) -> void:
	if not tutorial_active:
		return
	if player != null:
		_player = player
	if _player == null or current_step >= Step.COMPLETE:
		return

	total_elapsed_s += maxf(delta, 0.0)
	match current_step:
		Step.MOVEMENT_STANCE:
			if _player.global_position.distance_to(_start_pos) >= 1.25:
				_moved_ok = true
			if _player.stance != PlayerController.Stance.STANDING:
				_stance_ok = true
			_update_progress_text("Move: %s | Crouch/Prone: %s" % ["DONE" if _moved_ok else "PENDING", "DONE" if _stance_ok else "PENDING"])
			if _moved_ok and _stance_ok:
				_advance_step()
		Step.BINOCULAR_RECON:
			var bino_on: bool = _player.binoculars_active
			var spotted_ok: bool = _player.spotted_targets.size() > _spotted_count_start
			_update_progress_text("Binoculars Raised: %s | Target Tagged: %s" % ["YES" if bino_on else "NO", "DONE" if spotted_ok else "PENDING"])
			if spotted_ok:
				_advance_step()
		Step.OPTIC_ZERO_WIND:
			var wc: WeaponController = _player.weapon_controller
			var opt: OpticController = wc.optic_controller if wc != null else null
			if opt != null:
				var zero_chg: bool = not is_equal_approx(opt.get_zero_distance_m(), _init_zero_m)
				var wind_chg: bool = opt.windage_clicks != _init_wind_clicks
				var zoom_chg: bool = opt.zoom_step_idx != _init_zoom_idx
				var calibrated: bool = zero_chg or wind_chg or zoom_chg
				_update_progress_text("ADS: %s | Optic Adjusted: %s" % ["ACTIVE" if _player.optic_overlay_active else "AIM", "DONE" if calibrated else "PENDING"])
				if calibrated:
					_advance_step()
		Step.BREATH_STABILITY:
			if _player.is_holding_breath:
				_breath_hold_s += maxf(delta, 0.016)
			var wc_b: WeaponController = _player.weapon_controller
			var bipod_ok: bool = (wc_b != null and wc_b.bipod_deployed)
			_update_progress_text("Hold Breath: %.2fs / 0.25s | Bipod: %s" % [_breath_hold_s, "ON" if bipod_ok else "OFF"])
			if _breath_hold_s >= 0.25 or bipod_ok:
				_advance_step()
		Step.PRECISION_ELIMINATION:
			_update_progress_text("Long-Range Hit (>= 100 m): %s" % ("CONFIRMED" if _shot_hit_verified else "AWAITING HIT"))
			if _shot_hit_verified:
				_advance_step()
		Step.WEAPONS_AND_AMMO:
			var wc_w: WeaponController = _player.weapon_controller
			if wc_w != null:
				if wc_w.active_slot_idx != _init_slot_idx:
					_switched_slot = true
				var cur_ammo: AmmoSpec = wc_w.get_active_ammo()
				if cur_ammo != null and cur_ammo.id != _init_ammo_id:
					_cycled_ammo = true
				_update_progress_text("Weapon Switch: %s | Ammo Cycle: %s" % ["DONE" if _switched_slot else "PENDING", "DONE" if _cycled_ammo else "PENDING"])
				if _switched_slot and _cycled_ammo:
					_advance_step()


func _enter_step(step_idx: int) -> void:
	current_step = step_idx
	if step_idx >= Step.COMPLETE:
		_finish_tutorial()
		return

	if _player != null:
		_start_pos = _player.global_position
		_moved_ok = false
		_stance_ok = (_player.stance != PlayerController.Stance.STANDING)
		_spotted_count_start = _player.spotted_targets.size()
		_breath_hold_s = 0.0
		_shot_hit_verified = false
		var wc: WeaponController = _player.weapon_controller
		if wc != null:
			_init_slot_idx = wc.active_slot_idx
			var am: AmmoSpec = wc.get_active_ammo()
			_init_ammo_id = am.id if am != null else ""
			if wc.optic_controller != null:
				_init_zero_m = wc.optic_controller.get_zero_distance_m()
				_init_wind_clicks = wc.optic_controller.windage_clicks
				_init_zoom_idx = wc.optic_controller.zoom_step_idx
		_switched_slot = false
		_cycled_ammo = false

	_refresh_banner()
	var d: Dictionary = STEP_DEFS[step_idx]
	tutorial_step_changed.emit(step_idx, str(d["id"]), str(d["title"]))


func _advance_step() -> void:
	var prev: int = current_step
	var prev_id: String = str(STEP_DEFS[prev]["id"])
	tutorial_step_completed.emit(prev, prev_id)
	_enter_step(prev + 1)


func _finish_tutorial() -> void:
	tutorial_active = false
	current_step = Step.COMPLETE
	completed_runs += 1
	if _banner_panel != null:
		_banner_panel.visible = false
	if ServiceRegistry != null and ServiceRegistry.has_service(&"progression_manager"):
		var pm := ServiceRegistry.get_service(&"progression_manager") as ProgressionManager
		if pm != null and completed_runs == 1:
			pm.record_drill_result("guided_tutorial", 100.0, "GOLD")
	if _hud != null:
		_hud.show_progression_toast("SNIPER QUALIFICATION COMPLETE", "All 6 Range Modules Mastered (+80 XP GOLD)")
	tutorial_completed.emit(total_elapsed_s)


func _on_target_spotted(_t_name: String, _w_pos: Vector3, _dist_m: float) -> void:
	if tutorial_active and current_step == Step.BINOCULAR_RECON:
		_advance_step()


func _on_projectile_impacted(impact: Dictionary) -> void:
	if tutorial_active and current_step == Step.PRECISION_ELIMINATION:
		if bool(impact.get("is_target_hit", false)) and float(impact.get("distance_m", 0.0)) >= 90.0:
			_shot_hit_verified = true


func _refresh_banner() -> void:
	if _banner_panel == null or current_step >= STEP_DEFS.size():
		return
	_banner_panel.visible = tutorial_active
	var spec: Dictionary = STEP_DEFS[current_step]
	_lbl_title.text = str(spec["title"])
	var raw_hint: String = str(spec["hint"])
	match current_step:
		Step.MOVEMENT_STANCE:
			_lbl_hint.text = raw_hint % [_k("move_forward"), _k("move_left"), _k("move_backward"), _k("move_right"), _k("crouch"), _k("prone")]
		Step.BINOCULAR_RECON:
			_lbl_hint.text = raw_hint % [_k("binoculars"), _k("interact")]
		Step.OPTIC_ZERO_WIND:
			_lbl_hint.text = raw_hint % [_k("zero_up"), _k("zero_down"), _k("windage_left"), _k("windage_right"), _k("zoom_in"), _k("zoom_out")]
		Step.BREATH_STABILITY:
			_lbl_hint.text = raw_hint % [_k("hold_breath"), _k("toggle_bipod")]
		Step.WEAPONS_AND_AMMO:
			_lbl_hint.text = raw_hint % [_k("switch_weapon"), _k("cycle_ammo")]
		_:
			_lbl_hint.text = raw_hint
	_update_progress_text("In Progress...")


func _update_progress_text(msg: String) -> void:
	if _lbl_progress != null:
		_lbl_progress.text = msg


func _k(action_name: String) -> String:
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).keycode)
	return action_name.to_upper()
