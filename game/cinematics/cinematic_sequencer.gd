class_name CinematicSequencer
extends Node

## Deterministic Data-Driven Cinematic Shot Sequencer & Transition Envelope Controller (Stage 7.1).
## Plays schema_version: 1 camera tracks from res://data/cinematics/, triggers DialogueController
## cues, computes CUT / CROSSFADE / DIP_TO_BLACK blend envelopes, and supports safe skip-to-player.

const CINEMATICS_DIR := "res://data/cinematics"

var cin_rig: CinematicCameraRig = null
var player_rig: PlayerCameraRig = null
var dialogue_ctrl: DialogueController = null

var is_playing: bool = false
var is_paused: bool = false
var active_sequence_id: String = ""
var shots: Array[CameraRigShot] = []
var current_shot_idx: int = -1
var shot_elapsed_s: float = 0.0
var total_elapsed_s: float = 0.0
var fade_alpha: float = 0.0
var quality_tier: int = QualityAdapter.Tier.MEDIUM
var completed_sequences_count: int = 0


func bind_rigs(p_cin: CinematicCameraRig, p_player_rig: PlayerCameraRig = null, p_dlg: DialogueController = null) -> void:
	cin_rig = p_cin
	player_rig = p_player_rig
	dialogue_ctrl = p_dlg


func load_sequence(seq_id_or_path: String) -> Dictionary:
	var path: String = seq_id_or_path
	if not seq_id_or_path.begins_with("res://") and not seq_id_or_path.ends_with(".json"):
		path = CINEMATICS_DIR.path_join(seq_id_or_path + ".json")
	if not FileAccess.file_exists(path):
		return {"ok": false, "shots": [], "errors": ["Missing cinematic JSON: " + path]}

	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "shots": [], "errors": ["Malformed cinematic JSON: " + path]}
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return {"ok": false, "shots": [], "errors": ["Invalid schema_version in: " + path]}

	var parsed_shots: Array[CameraRigShot] = []
	var errs: Array[String] = []
	for item: Variant in d.get("shots", []):
		if item is Dictionary:
			var s := CameraRigShot.from_dict(item as Dictionary)
			var v_errs: Array[String] = s.validate()
			if not v_errs.is_empty():
				errs.append_array(v_errs)
			else:
				parsed_shots.append(s)
	if parsed_shots.is_empty():
		errs.append("Cinematic sequence '%s' contains zero valid shots" % str(d.get("id", path)))
	return {"ok": errs.is_empty(), "id": str(d.get("id", "")), "shots": parsed_shots, "errors": errs}


func play_sequence(seq_id_or_path: String, p_quality_tier: int = QualityAdapter.Tier.MEDIUM) -> bool:
	var loaded: Dictionary = load_sequence(seq_id_or_path)
	if not bool(loaded.get("ok", false)):
		return false
	shots = loaded["shots"]
	active_sequence_id = str(loaded["id"])
	quality_tier = p_quality_tier
	current_shot_idx = -1
	shot_elapsed_s = 0.0
	total_elapsed_s = 0.0
	fade_alpha = 0.0
	is_playing = true
	is_paused = false

	if cin_rig != null:
		cin_rig.activate_rig(player_rig)
	if EventBus != null:
		EventBus.cinematic_started.emit(active_sequence_id, shots.size())
	_enter_shot(0)
	return true


func skip_sequence() -> void:
	if not is_playing:
		return
	_finish_sequence(true)


func step_sequence(delta_s: float) -> void:
	if not is_playing or is_paused or shots.is_empty():
		return
	total_elapsed_s += delta_s
	shot_elapsed_s += delta_s

	var shot: CameraRigShot = shots[clampi(current_shot_idx, 0, shots.size() - 1)]
	if shot_elapsed_s >= shot.duration_s:
		var leftover: float = shot_elapsed_s - shot.duration_s
		var next_idx: int = current_shot_idx + 1
		if next_idx >= shots.size():
			_finish_sequence(false)
			return
		_enter_shot(next_idx)
		shot_elapsed_s = leftover
		shot = shots[current_shot_idx]

	var raw_t: float = clampf(shot_elapsed_s / maxf(shot.duration_s, 0.01), 0.0, 1.0)
	fade_alpha = _compute_transition_alpha(shot, shot_elapsed_s)
	if cin_rig != null:
		cin_rig.evaluate_shot_pose(shot, raw_t, total_elapsed_s, quality_tier)


func _enter_shot(idx: int) -> void:
	current_shot_idx = idx
	shot_elapsed_s = 0.0
	var shot: CameraRigShot = shots[idx]
	fade_alpha = _compute_transition_alpha(shot, 0.0)
	if cin_rig != null:
		cin_rig.evaluate_shot_pose(shot, 0.0, total_elapsed_s, quality_tier)
	if dialogue_ctrl != null and not shot.dialogue_trigger.is_empty():
		dialogue_ctrl.queue_trigger(shot.dialogue_trigger)
	if EventBus != null:
		EventBus.cinematic_shot_changed.emit(active_sequence_id, idx, shot.id)


func _compute_transition_alpha(shot: CameraRigShot, s_elapsed: float) -> float:
	if shot.transition_mode == CameraRigShot.TransitionMode.CUT or shot.transition_duration_s <= 0.001:
		return 0.0
	if s_elapsed < shot.transition_duration_s:
		var p: float = 1.0 - (s_elapsed / shot.transition_duration_s)
		return p if shot.transition_mode == CameraRigShot.TransitionMode.DIP_TO_BLACK else p * 0.65
	var tail_rem: float = shot.duration_s - s_elapsed
	if shot.transition_mode == CameraRigShot.TransitionMode.DIP_TO_BLACK and tail_rem < shot.transition_duration_s:
		return clampf(1.0 - (tail_rem / shot.transition_duration_s), 0.0, 1.0)
	return 0.0


func _finish_sequence(was_skipped: bool) -> void:
	var seq_done: String = active_sequence_id
	is_playing = false
	is_paused = false
	fade_alpha = 0.0
	completed_sequences_count += 1
	if cin_rig != null:
		cin_rig.restore_player_camera()
	if EventBus != null:
		EventBus.cinematic_finished.emit(seq_done, was_skipped)
