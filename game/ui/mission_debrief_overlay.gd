class_name MissionDebriefOverlay
extends PanelContainer

## Post-Operation Debrief & Grade Evaluation Overlay (Subphase 20.1).
## Displays mission outcome (Accomplished/Failed/Aborted), S-F rank badge,
## stealth/combat telemetry, consequence flags, and Replay / Planning / Main Menu actions.

signal replay_requested(mission_id: String)
signal planning_requested()
signal main_menu_requested()

var debrief_open: bool = false
var last_outcome: Dictionary = {}
var auto_listen_events: bool = true
var progression: ProgressionManager = null

var _title_label: Label
var _grade_label: Label
var _stats_label: Label
var _career_label: Label
var _flags_label: Label
var _btn_replay: Button
var _btn_planning: Button
var _btn_main_menu: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -320.0
	offset_right = 320.0
	offset_top = -215.0
	offset_bottom = 265.0
	visible = false
	_build_ui()
	if auto_listen_events and EventBus != null:
		if not EventBus.mission_outcome_recorded.is_connected(_on_mission_outcome_recorded):
			EventBus.mission_outcome_recorded.connect(_on_mission_outcome_recorded)


func bind_progression(p_prog: ProgressionManager) -> void:
	progression = p_prog


func _exit_tree() -> void:
	if EventBus != null and EventBus.mission_outcome_recorded.is_connected(_on_mission_outcome_recorded):
		EventBus.mission_outcome_recorded.disconnect(_on_mission_outcome_recorded)


func _build_ui() -> void:
	if _title_label != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.text = "OPERATION DEBRIEF"
	vb.add_child(_title_label)

	_grade_label = Label.new()
	_grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grade_label.add_theme_font_size_override("font_size", 32)
	_grade_label.text = "GRADE: S"
	vb.add_child(_grade_label)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.custom_minimum_size = Vector2(580.0, 108.0)
	vb.add_child(_stats_label)

	_career_label = Label.new()
	_career_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_career_label.add_theme_font_size_override("font_size", 13)
	_career_label.add_theme_color_override("font_color", Color(0.84, 0.92, 0.72))
	_career_label.custom_minimum_size = Vector2(580.0, 74.0)
	vb.add_child(_career_label)

	_flags_label = Label.new()
	_flags_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flags_label.custom_minimum_size = Vector2(580.0, 38.0)
	vb.add_child(_flags_label)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	_btn_replay = _mk_btn(btns, "Replay Op", func() -> void:
		var mid: String = str(last_outcome.get("mission_id", "op_frostline_relay"))
		toggle_debrief(false)
		replay_requested.emit(mid)
	)
	_btn_planning = _mk_btn(btns, "Recon Board", func() -> void:
		toggle_debrief(false)
		planning_requested.emit()
	)
	_btn_main_menu = _mk_btn(btns, "Main Menu", func() -> void:
		toggle_debrief(false)
		main_menu_requested.emit()
	)


func _mk_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(160.0, 40.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func show_outcome(outcome: Dictionary) -> void:
	_build_ui()
	last_outcome = outcome.duplicate(true)
	var st: String = str(outcome.get("status", "COMPLETED"))
	var m_id: String = str(outcome.get("mission_id", "op_frostline_relay"))
	var grade: String = str(outcome.get("grade", "B"))
	var t_s: float = float(outcome.get("elapsed_s", 0.0))
	var shots: int = int(outcome.get("shots_fired", 0))
	var hs: int = int(outcome.get("headshots", 0))
	var alerts: int = int(outcome.get("combat_alerts", 0))
	var sec_done: int = int(outcome.get("secondary_completed", 0))
	var sec_tot: int = int(outcome.get("secondary_total", 0))
	var ghost: bool = bool(outcome.get("stealth_ghost", false))

	if st == "COMPLETED":
		_title_label.text = "OPERATION ACCOMPLISHED — %s" % m_id.to_upper()
		_grade_label.add_theme_color_override("font_color", Color(0.95, 0.80, 0.25) if grade == "S" else Color(0.35, 0.88, 0.52))
	elif st == "ABORTED":
		_title_label.text = "OPERATION ABORTED — %s" % m_id.to_upper()
		_grade_label.add_theme_color_override("font_color", Color(0.92, 0.62, 0.25))
	else:
		_title_label.text = "OPERATION FAILED — %s" % m_id.to_upper()
		_grade_label.add_theme_color_override("font_color", Color(0.94, 0.28, 0.26))

	var diff_lbl: String = str(outcome.get("difficulty_label", ""))
	var mode_str: String = str(outcome.get("operational_mode", "campaign")).to_upper()
	if not diff_lbl.is_empty():
		mode_str += " [" + diff_lbl + "]"
	_grade_label.text = "RANK  %s" % grade
	_stats_label.text = (
		"Elapsed Time: %.1f s   |   Mode: %s\n"
		+ "Shots Fired: %d   |   Headshots: %d   |   Combat Alerts: %d\n"
		+ "Optional Objectives: %d / %d   |   Ghost Bonus: %s\n"
		+ "Status Reason: %s"
	) % [
		t_s,
		mode_str,
		shots,
		hs,
		alerts,
		sec_done,
		sec_tot,
		"YES" if ghost else "NO",
		str(outcome.get("reason", "complete")),
	]
	var xp_gain: int = int(outcome.get("xp_earned", 0))
	var c_xp: int = int(outcome.get("career_xp", progression.xp if progression != null else 0))
	var c_rank: int = int(outcome.get("rank", outcome.get("new_rank", progression.rank if progression != null else 1)))
	var r_title: String = str(outcome.get("rank_title", progression.get_rank_title(c_rank) if progression != null else "Recruit"))
	var prev_r: int = int(outcome.get("prev_rank", c_rank))
	var promo_tag: String = "  [PROMOTED!]" if c_rank > prev_r else ""
	var ach_list: PackedStringArray = outcome.get("new_achievements", PackedStringArray())
	var gear_list: PackedStringArray = outcome.get("newly_unlocked", PackedStringArray())
	_career_label.text = (
		"Career Progress: +%d XP  (Total: %d XP)   |   Rank %d — %s%s\n"
		+ "Achievements Unlocked: %s\n"
		+ "New Gear Unlocks: %s"
	) % [
		xp_gain,
		c_xp,
		c_rank,
		r_title,
		promo_tag,
		(", ".join(ach_list) if not ach_list.is_empty() else "None"),
		(", ".join(gear_list) if not gear_list.is_empty() else "None"),
	]
	var flags: PackedStringArray = outcome.get("consequence_flags", PackedStringArray())
	_flags_label.text = "World Flags: " + (", ".join(flags) if not flags.is_empty() else "None recorded")
	if outcome.has("medals_earned") or outcome.has("credits_earned") or outcome.has("career_kpis"):
		set_career_and_medals_summary(
			outcome.get("medals_earned", []),
			int(outcome.get("credits_earned", 0)),
			outcome.get("career_kpis", {}) as Dictionary
		)
	toggle_debrief(true)


func set_career_and_medals_summary(medals: Array, credits_earned: int, kpis: Dictionary) -> void:
	_build_ui()
	var m_strs: Array[String] = []
	for mv: Variant in medals:
		m_strs.append(str(mv))
	var medal_txt: String = ", ".join(m_strs) if not m_strs.is_empty() else "None"
	var acc_pct: float = float(kpis.get("accuracy_pct", 0.0))
	var long_m: float = float(kpis.get("longest_kill_m", 0.0))
	_career_label.text += "\nMedals: %s | Credits: +%d | Accuracy: %.1f%% | Longest: %.0f m" % [medal_txt, credits_earned, acc_pct, long_m]


func get_career_text() -> String:
	return _career_label.text if _career_label != null else ""


func get_stats_text() -> String:
	return _stats_label.text if _stats_label != null else ""


func toggle_debrief(force_open: Variant = null) -> bool:
	_build_ui()
	debrief_open = not debrief_open if force_open == null else bool(force_open)
	visible = debrief_open
	return debrief_open


func _on_mission_outcome_recorded(_mission_id: String, outcome: Dictionary) -> void:
	# Only auto-open debrief when player actually ran or completed/failed an active mission
	if str(outcome.get("reason", "")) == "switched_to_range":
		return
	show_outcome(outcome)
