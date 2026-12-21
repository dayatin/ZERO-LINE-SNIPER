class_name MissionPlanningOverlay
extends PanelContainer

## Pre-Operation Recon Planning, Insertion Timing, POI Pinboard & Deployment Board (Stage 8.3).
## Wraps ReconPlanner, BriefingSpec, LoadoutCustomizationPanel, and RegionalPersistence
## to configure live weather/TOD, pinned POIs, and validated rifles/optics onto active operations.

signal deployment_confirmed(result: Dictionary)
signal planning_closed

var mission_db: MissionDatabase = MissionDatabase.new()
var recon_planner: ReconPlanner = ReconPlanner.new()
var progression: ProgressionManager = ProgressionManager.new()
var regional: RegionalPersistence = RegionalPersistence.new()
var weapon_db: WeaponDatabase = WeaponDatabase.new()

var mission_manager: MissionManager = null
var level_ref: BorealOutpostLevel = null
var player_ref: PlayerController = null

var loadout_panel: LoadoutCustomizationPanel
var planning_open: bool = false
var _window_ids: Array[String] = []

var _title_label: Label
var _brief_label: Label
var _btn_operation: Button
var _btn_window: Button
var _btn_difficulty: Button
var _btn_pin_primary_poi: Button
var _intel_label: Label
var _advisory_label: Label
var _btn_deploy: Button
var _btn_close: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -390.0
	offset_right = 390.0
	offset_top = -260.0
	offset_bottom = 260.0
	visible = false
	_build_ui()


func initialize_board(
	mission_id: String,
	p_mgr: MissionManager = null,
	p_level: BorealOutpostLevel = null,
	p_player: PlayerController = null,
	p_prog: ProgressionManager = null,
	p_reg: RegionalPersistence = null
) -> bool:
	_build_ui()
	mission_manager = p_mgr
	level_ref = p_level
	player_ref = p_player
	if p_prog != null:
		progression = p_prog
	if p_reg != null:
		regional = p_reg

	if mission_db.missions.is_empty():
		mission_db.load_all()
	if weapon_db.weapons.is_empty():
		weapon_db.load_all()

	var m_spec: MissionSpec = mission_db.get_mission(mission_id)
	var b_spec: BriefingSpec = BriefingSpec.load_for_mission(mission_id)
	if m_spec == null or b_spec == null:
		return false

	recon_planner.set_progression_gate(progression)
	var r_flags: PackedStringArray = regional.get_region_flags(m_spec.region_id) if regional != null else PackedStringArray()
	recon_planner.regional_heat = regional.get_alert_heat(m_spec.region_id) if regional != null else 0.0
	var ok: bool = recon_planner.initialize(m_spec, b_spec, weapon_db, r_flags)
	_window_ids.clear()
	for w: Dictionary in b_spec.insertion_windows:
		_window_ids.append(str(w.get("id", "")))

	loadout_panel.bind_inventory(weapon_db, progression, recon_planner)
	_refresh_board()
	return ok


func toggle_board(force_open: Variant = null) -> bool:
	_build_ui()
	planning_open = not planning_open if force_open == null else bool(force_open)
	visible = planning_open
	if planning_open:
		_refresh_board()
	return planning_open


func cycle_operation() -> String:
	if mission_db.missions.is_empty():
		mission_db.load_all()
	var ids: Array[String] = []
	for k: Variant in mission_db.missions.keys():
		ids.append(str(k))
	ids.sort()
	if ids.is_empty():
		return ""
	var cur_id: String = recon_planner.mission_spec.id if recon_planner.mission_spec != null else ""
	var idx: int = ids.find(cur_id)
	var next_id: String = ids[(idx + 1) % ids.size()]
	initialize_board(next_id, mission_manager, level_ref, player_ref, progression, regional)
	return next_id


func cycle_insertion_window() -> String:
	if _window_ids.is_empty():
		return ""
	var idx: int = _window_ids.find(recon_planner.selected_window_id)
	var next_w: String = _window_ids[(idx + 1) % _window_ids.size()]
	recon_planner.select_insertion_window(next_w)
	_refresh_board()
	return next_w


func toggle_primary_poi() -> bool:
	if recon_planner.briefing_spec == null or recon_planner.briefing_spec.recon_pois.is_empty():
		return false
	var first_poi_id: String = str(recon_planner.briefing_spec.recon_pois[0].get("id", ""))
	var pinned: bool = recon_planner.toggle_pin_poi(first_poi_id)
	_refresh_board()
	return pinned


func cycle_difficulty() -> int:
	var tier: int = recon_planner.cycle_difficulty()
	_refresh_board()
	return tier


func confirm_deployment() -> Dictionary:
	var res: Dictionary = recon_planner.confirm_and_apply(mission_manager, level_ref, player_ref)
	if bool(res.get("ok", false)):
		planning_open = false
		visible = false
		deployment_confirmed.emit(res)
	_refresh_board()
	return res


func _build_ui() -> void:
	if _title_label != null:
		return
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	add_child(hb)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	hb.add_child(left_col)

	_title_label = Label.new()
	_title_label.text = "RECON BRIEFING & MISSION PLANNING (L)"
	left_col.add_child(_title_label)

	_btn_operation = _make_btn(left_col, "Select Operation", func() -> void: cycle_operation())

	_brief_label = Label.new()
	_brief_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief_label.custom_minimum_size = Vector2(340.0, 72.0)
	left_col.add_child(_brief_label)

	_btn_window = _make_btn(left_col, "Insertion Window", func() -> void: cycle_insertion_window())
	_btn_difficulty = _make_btn(left_col, "Difficulty: Veteran", func() -> void: cycle_difficulty())
	_btn_pin_primary_poi = _make_btn(left_col, "Pin Primary Recon POI", func() -> void: toggle_primary_poi())

	_intel_label = Label.new()
	_intel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intel_label.custom_minimum_size = Vector2(340.0, 56.0)
	left_col.add_child(_intel_label)

	_advisory_label = Label.new()
	_advisory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_advisory_label.custom_minimum_size = Vector2(340.0, 56.0)
	left_col.add_child(_advisory_label)

	var actions := HBoxContainer.new()
	left_col.add_child(actions)
	_btn_deploy = _make_btn(actions, "CONFIRM & DEPLOY", func() -> void: confirm_deployment())
	_btn_deploy.custom_minimum_size = Vector2(180.0, 42.0)
	_btn_close = _make_btn(actions, "Close", func() -> void:
		toggle_board(false)
		planning_closed.emit()
	)
	_btn_close.custom_minimum_size = Vector2(120.0, 42.0)

	loadout_panel = LoadoutCustomizationPanel.new()
	loadout_panel.selection_changed.connect(func(_r: Dictionary) -> void: _refresh_board())
	hb.add_child(loadout_panel)


func _make_btn(parent: Container, label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(340.0, 38.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_board() -> void:
	_build_ui()
	var m: MissionSpec = recon_planner.mission_spec
	var b: BriefingSpec = recon_planner.briefing_spec
	if m == null or b == null:
		return
	_title_label.text = "OP: %s (%s)" % [m.title.to_upper(), m.region_id]
	if _btn_operation != null:
		_btn_operation.text = "Operation: %s" % m.title
	_brief_label.text = "%s\nObjectives: %d | POIs: %d" % [b.briefing_summary, m.objectives.size(), b.recon_pois.size()]

	var rd: Dictionary = recon_planner.evaluate_readiness()
	var w_info: Dictionary = b.get_insertion_window(recon_planner.selected_window_id)
	_btn_window.text = "Window: %s (%s @ %.1fh)" % [
		str(w_info.get("label", recon_planner.selected_window_id)),
		str(rd.get("weather_id", "clear_day")),
		float(rd.get("time_of_day_hours", 12.0)),
	]
	if _btn_difficulty != null:
		var d_spec: Dictionary = rd.get("difficulty_spec", DifficultyProfile.get_spec(recon_planner.difficulty_tier))
		_btn_difficulty.text = "Difficulty: %s (Heat %.0f%%)" % [
			str(d_spec.get("label", "Veteran")),
			float(rd.get("regional_heat", 0.0)) * 100.0,
		]
	if not b.recon_pois.is_empty():
		var first_id: String = str(b.recon_pois[0].get("id", ""))
		var first_name: String = str(b.recon_pois[0].get("label", first_id))
		var is_pinned: bool = first_id in recon_planner.pinned_poi_ids
		_btn_pin_primary_poi.text = "Recon Pin [%s]: %s" % ["PINNED" if is_pinned else "UNPINNED", first_name]

	var notes: Array = rd.get("dynamic_intel", [])
	_intel_label.text = "INTEL: " + (" | ".join(notes) if not notes.is_empty() else "Standard Garrison Alertness")
	if m.phases.size() > 0 or m.branches.size() > 0 or m.vantage_points.size() > 0:
		_intel_label.text += "\nPhases: %d | Branches: %d | Vantage Nests: %d" % [m.phases.size(), m.branches.size(), m.vantage_points.size()]
	var advs: Array = rd.get("advisories", [])
	_advisory_label.text = "ADVISORY: " + (" ".join(advs) if not advs.is_empty() else "Balanced Stealth / Ballistic Profile")


func set_tactical_intel_summary(phases_count: int, branches_count: int, vantage_names: Array[String]) -> void:
	_build_ui()
	var v_txt: String = ", ".join(vantage_names) if not vantage_names.is_empty() else "Standard Insertion"
	_intel_label.text = "Phases: %d | Branches: %d | Vantages: %s" % [maxi(phases_count, 0), maxi(branches_count, 0), v_txt]


func get_tactical_intel_text() -> String:
	return _intel_label.text if _intel_label != null else ""
