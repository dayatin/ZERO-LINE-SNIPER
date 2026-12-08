class_name DialogueController
extends Node

## Priority-Queued Tactical Radio & Handler Dialogue Runtime (Stage 6.2).
## Loads schema_version: 1 narrative cues and triggers non-overlapping lines from EventBus
## mission/objective/AI state events with one-shot deduplication and subtitle timing.

const DEFAULT_COMMS_PATH := "res://data/narrative/meridian_comms.json"
const MAX_QUEUE := 8

var auto_listen_events: bool = true
var cues_by_trigger: Dictionary = {}
var queue: Array[Dictionary] = []
var active_line: Dictionary = {}
var remaining_s: float = 0.0
var history_log: Array[Dictionary] = []
var _played_ids: Dictionary = {}


func _ready() -> void:
	load_comms_bank(DEFAULT_COMMS_PATH)
	if auto_listen_events and EventBus != null:
		if not EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.connect(_on_mission_state_changed)
		if not EventBus.mission_objective_updated.is_connected(_on_mission_objective_updated):
			EventBus.mission_objective_updated.connect(_on_mission_objective_updated)
		if not EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.connect(_on_ai_state_changed)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.disconnect(_on_mission_state_changed)
		if EventBus.mission_objective_updated.is_connected(_on_mission_objective_updated):
			EventBus.mission_objective_updated.disconnect(_on_mission_objective_updated)
		if EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.disconnect(_on_ai_state_changed)


func reset_state() -> void:
	queue.clear()
	active_line.clear()
	remaining_s = 0.0
	history_log.clear()
	_played_ids.clear()


func load_comms_bank(path: String = DEFAULT_COMMS_PATH) -> bool:
	cues_by_trigger.clear()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	var cues: Variant = d.get("cues", [])
	if not (cues is Array):
		return false
	for item: Variant in cues as Array:
		if item is Dictionary:
			var cd := (item as Dictionary).duplicate(true)
			var trig: String = str(cd.get("trigger", "")).strip_edges()
			if trig.is_empty():
				continue
			if not cues_by_trigger.has(trig):
				cues_by_trigger[trig] = []
			(cues_by_trigger[trig] as Array).append(cd)
	return not cues_by_trigger.is_empty()


func queue_trigger(trigger_key: String) -> int:
	if not cues_by_trigger.has(trigger_key):
		return 0
	var added: int = 0
	for raw_cue: Variant in cues_by_trigger[trigger_key]:
		var cue := raw_cue as Dictionary
		var cid: String = str(cue.get("id", ""))
		if bool(cue.get("one_shot", true)) and _played_ids.has(cid):
			continue
		if _is_queued_or_active(cid):
			continue
		if queue.size() >= MAX_QUEUE:
			break
		queue.append(cue.duplicate(true))
		added += 1

	queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("priority", 0)) > int(b.get("priority", 0))
	)
	if active_line.is_empty() and not queue.is_empty():
		_start_next_line()
	return added


func step_dialogue(delta_s: float) -> void:
	if active_line.is_empty():
		if not queue.is_empty():
			_start_next_line()
		return
	remaining_s -= delta_s
	if remaining_s <= 0.0:
		var finished_id: String = str(active_line.get("id", ""))
		history_log.append(active_line.duplicate(true))
		active_line.clear()
		remaining_s = 0.0
		if EventBus != null:
			EventBus.dialogue_line_finished.emit(finished_id)
		if not queue.is_empty():
			_start_next_line()


func _is_queued_or_active(cid: String) -> bool:
	if str(active_line.get("id", "")) == cid:
		return true
	for q: Dictionary in queue:
		if str(q.get("id", "")) == cid:
			return true
	return false


func _start_next_line() -> void:
	if queue.is_empty():
		return
	active_line = queue.pop_front() as Dictionary
	var cid: String = str(active_line.get("id", ""))
	if bool(active_line.get("one_shot", true)):
		_played_ids[cid] = true
	remaining_s = maxf(float(active_line.get("duration_s", 3.0)), 0.5)
	if EventBus != null:
		EventBus.dialogue_line_started.emit(
			cid,
			str(active_line.get("speaker", "")),
			str(active_line.get("text", "")),
			remaining_s
		)


func _on_mission_state_changed(_mission_id: String, _prev_st: String, new_st: String) -> void:
	queue_trigger("mission_state:" + new_st)


func _on_mission_objective_updated(_mission_id: String, obj_id: String, status: String, _prog: int, _req: int) -> void:
	if status == "COMPLETED":
		queue_trigger("objective_done:" + obj_id)


func _on_ai_state_changed(_npc_id: String, _prev_st: String, new_st: String, _reason: String) -> void:
	queue_trigger("ai_state:" + new_st)
