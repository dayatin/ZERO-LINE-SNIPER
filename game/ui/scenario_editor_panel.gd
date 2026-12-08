class_name ScenarioEditorPanel
extends PanelContainer

## Interactive In-Game Custom Scenario Builder & Sandboxed Playtest Board (Stage 9.3).
## Controls weather/time presets, squad placements, primary objectives, atomic draft save/load,
## and live ModScenarioValidator playtest launches onto MissionManager + BorealOutpostLevel.

var controller: ScenarioEditorController = ScenarioEditorController.new()
var storage: StorageAdapter = null
var mission_mgr: MissionManager = null
var level_ref: BorealOutpostLevel = null

var panel_open: bool = false
var last_status: String = ""

var _header: Label
var _summary_label: Label
var _btn_weather: Button
var _btn_objective: Button
var _btn_add_squad: Button
var _btn_save: Button
var _btn_launch: Button
var _btn_close: Button
var _status_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -250.0
	offset_right = 250.0
	offset_top = -205.0
	offset_bottom = 205.0
	visible = false
	_build_ui()


func bind_systems(
	p_storage: StorageAdapter,
	p_mgr: MissionManager,
	p_level: BorealOutpostLevel
) -> void:
	storage = p_storage
	mission_mgr = p_mgr
	level_ref = p_level
	_refresh_view()


func toggle_panel(force_open: Variant = null) -> bool:
	_build_ui()
	panel_open = not panel_open if force_open == null else bool(force_open)
	visible = panel_open
	if panel_open:
		_refresh_view()
	return panel_open


func cycle_weather_preset() -> String:
	var w_list := ModScenarioValidator.ALLOWED_WEATHERS
	var cur: String = str(controller.draft.get("weather_id", "alpine_blizzard"))
	var idx: int = w_list.find(cur)
	var nxt: String = w_list[(idx + 1) % w_list.size()]
	var hr: float = 22.0 if nxt == "alpine_blizzard" else 14.0
	controller.set_weather_and_time(nxt, hr)
	_refresh_view()
	return nxt


func cycle_objective_preset() -> String:
	var presets := ["sabotage_radar", "eliminate_hvt", "download_telemetry"]
	var idx: int = presets.find(controller.primary_preset)
	var nxt: String = presets[(idx + 1) % presets.size()]
	controller.set_primary_objective_preset(nxt)
	_refresh_view()
	return nxt


func add_patrol_unit() -> Dictionary:
	var count: int = (controller.draft.get("squad_spawns", []) as Array).size()
	var pos := Vector3(float(count % 4 - 2) * 5.0, 0.0, -52.0 - float(count) * 4.5)
	var res: Dictionary = controller.add_squad_spawn("COUNTER_SNIPER" if count % 3 == 0 else "PATROL", pos)
	last_status = "Added Squad #%d" % (count + 1) if bool(res.get("ok", false)) else "Cap/Validation Err"
	_refresh_view()
	return res


func save_draft() -> Dictionary:
	var res: Dictionary = controller.validate_and_save(storage)
	last_status = "Saved validated scenario!" if bool(res.get("ok", false)) else ", ".join(controller.last_errors)
	_refresh_view()
	return res


func launch_playtest() -> Dictionary:
	var res: Dictionary = controller.validate_and_launch(mission_mgr, level_ref)
	if bool(res.get("ok", false)):
		last_status = "Launched '%s' cleanly!" % str(controller.draft.get("id", "mod"))
		toggle_panel(false)
	else:
		last_status = "Blocked: " + ", ".join(res.get("errors", []))
		_refresh_view()
	return res


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "SCENARIO EDITOR & MOD PLAYTEST (F10)"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_header)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_summary_label)

	_btn_weather = _mk_btn(vb, "Cycle Weather & Time", func() -> void: cycle_weather_preset())
	_btn_objective = _mk_btn(vb, "Cycle Objective Mode", func() -> void: cycle_objective_preset())
	_btn_add_squad = _mk_btn(vb, "Add Enemy Squad Unit", func() -> void: add_patrol_unit())
	_btn_save = _mk_btn(vb, "Validate & Save Draft", func() -> void: save_draft())
	_btn_launch = _mk_btn(vb, "Validate & Launch Playtest", func() -> void: launch_playtest())
	_btn_close = _mk_btn(vb, "Close Editor", func() -> void: toggle_panel(false))

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_status_label)


func _mk_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(420.0, 36.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_view() -> void:
	_build_ui()
	var sc_cnt: int = (controller.draft.get("squad_spawns", []) as Array).size()
	var w_id: String = str(controller.draft.get("weather_id", "alpine_blizzard"))
	var tod: float = float(controller.draft.get("time_of_day_hours", 22.0))
	_summary_label.text = "Scenario: %s | Scene: boreal_outpost\nWeather: %s @ %.1fh | Objective: %s | Squads: %d/%d" % [
		str(controller.draft.get("title", "")),
		w_id,
		tod,
		controller.primary_preset,
		sc_cnt,
		ModScenarioValidator.MAX_SQUAD_NPCS,
	]
	_status_label.text = last_status if not last_status.is_empty() else "Sandbox Validator: READY (Declarative JSON Only)"
