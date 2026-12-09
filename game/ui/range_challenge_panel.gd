class_name RangeChallengePanel
extends PanelContainer

## Proving Ground Competitive Ballistic Challenge Board & Scorecard (Stage 9.2).
## Cycles ProvingGround drills, tracks active target cue/countdown, displays Gold/Silver/Bronze
## personal best MOA & time records, and starts timed runs cleanly via RangeChallengeDirector.

var director: RangeChallengeDirector = null
var ghost_sync: AsyncGhostChallengeSync = null
var panel_open: bool = false
var selected_drill_id: String = "drill_cold_bore_300m"
var auto_listen_events: bool = true

var _header: Label
var _desc_label: Label
var _pb_label: Label
var _btn_cycle: Button
var _btn_start: Button
var _btn_close: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -240.0
	offset_right = 240.0
	offset_top = -170.0
	offset_bottom = 170.0
	visible = false
	_build_ui()
	if auto_listen_events and EventBus != null and not EventBus.challenge_updated.is_connected(_on_challenge_updated):
		EventBus.challenge_updated.connect(_on_challenge_updated)


func _exit_tree() -> void:
	if EventBus != null and EventBus.challenge_updated.is_connected(_on_challenge_updated):
		EventBus.challenge_updated.disconnect(_on_challenge_updated)


func bind_director(p_dir: RangeChallengeDirector) -> void:
	director = p_dir
	if director != null:
		var ids: PackedStringArray = director.list_drill_ids()
		if not ids.is_empty() and not (selected_drill_id in ids):
			selected_drill_id = ids[0]
	_refresh_view()


func toggle_panel(force_open: Variant = null) -> bool:
	_build_ui()
	panel_open = not panel_open if force_open == null else bool(force_open)
	visible = panel_open
	if panel_open:
		_refresh_view()
	return panel_open


func cycle_drill() -> String:
	if director == null:
		return ""
	var ids: PackedStringArray = director.list_drill_ids()
	if ids.is_empty():
		return ""
	var idx: int = ids.find(selected_drill_id)
	selected_drill_id = ids[(idx + 1) % ids.size()]
	_refresh_view()
	return selected_drill_id


func start_selected_drill() -> bool:
	if director == null:
		return false
	var ok: bool = director.start_drill(selected_drill_id)
	_refresh_view()
	return ok


func _on_challenge_updated(_drill_id: String, _state_name: String, _score: float, _medal: String) -> void:
	_refresh_view()


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "PROVING GROUND CHALLENGES (F7)"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_header)

	_desc_label = Label.new()
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_desc_label)

	_pb_label = Label.new()
	_pb_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_pb_label)

	_btn_cycle = _mk_btn(vb, "Cycle Challenge Drill", func() -> void: cycle_drill())
	_btn_start = _mk_btn(vb, "Start Challenge Drill", func() -> void: start_selected_drill())
	_btn_close = _mk_btn(vb, "Close Challenge Board", func() -> void: toggle_panel(false))


func _mk_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(400.0, 36.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_view() -> void:
	_build_ui()
	if director == null:
		return
	var spec := director.drills.get(selected_drill_id, null) as ChallengeSpec
	if spec != null:
		_btn_cycle.text = "Drill: %s" % spec.title
		_desc_label.text = "%s\nPar: %.0fs | Max Ammo: %d | Gold <= %.1f MOA" % [
			spec.description, spec.par_time_s, spec.max_ammo, spec.gold_moa
		]
	var pb: Dictionary = director.personal_bests.get(selected_drill_id, {}) as Dictionary
	var pb_txt: String = "Personal Best: %s (%.1f pts | %.2f MOA | %.1fs)" % [
		str(pb.get("medal", "NONE")), float(pb.get("score", 0.0)),
		float(pb.get("spread_moa", 0.0)), float(pb.get("elapsed_s", 0.0))
	] if not pb.is_empty() else "Personal Best: Unranked"

	if director.state == RangeChallengeDirector.DrillState.ACTIVE:
		_pb_label.text = "ACTIVE TARGET: %s | Elapsed %.1fs\n%s" % [
			director.get_expected_target_name(), director.elapsed_s, pb_txt
		]
	elif not director.last_summary.is_empty() and str(director.last_summary.get("drill_id", "")) == selected_drill_id:
		var ls: Dictionary = director.last_summary
		_pb_label.text = "LAST RUN: %s (%.1f pts | %.2f MOA | %.1fs)\n%s" % [
			str(ls["medal"]), float(ls["score"]), float(ls["spread_moa"]), float(ls["elapsed_s"]), pb_txt
		]
	else:
		_pb_label.text = pb_txt
	if ghost_sync != null:
		var rival: Dictionary = ghost_sync.get_top_rival(selected_drill_id)
		if not rival.is_empty():
			_pb_label.text += "\nRival Ghost [%s]: %.1f pts (%.2f MOA)" % [str(rival["callsign"]), float(rival["score"]), float(rival["spread_moa"])]
