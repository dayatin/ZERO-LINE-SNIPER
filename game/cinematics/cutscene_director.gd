class_name CutsceneDirector
extends Node

## Synchronized Real-Time Cutscene Timeline, VFX, Atmosphere & Actor Orchestrator (Stage 7.3).
## Couples CinematicSequencer shot timing directly with ImpactVfxManager particle bursts,
## AtmosphereController lighting/weather keyframes, CharacterVisualRig poses, and safe skip restore.

var sequencer: CinematicSequencer = null
var vfx_manager: ImpactVfxManager = null
var atmosphere: AtmosphereController = null
var actor_rig: CharacterVisualRig = null
var restore_atmosphere_on_finish: bool = false

var synced_vfx_fired_count: int = 0
var atmosphere_keyframes_applied: int = 0
var last_actor_pose: String = ""
var letterbox_progress: float = 0.0
var letterbox_bar_ratio: float = 0.0
var establishing_shots_played: int = 0
var active_is_establishing: bool = false

var _fired_vfx_keys: Dictionary = {}
var _last_applied_shot_idx: int = -1
var _saved_weather_id: String = ""
var _saved_time_h: float = 12.0


func bind_systems(
	p_seq: CinematicSequencer,
	p_vfx: ImpactVfxManager = null,
	p_atmo: AtmosphereController = null,
	p_actor: CharacterVisualRig = null
) -> void:
	sequencer = p_seq
	vfx_manager = p_vfx
	atmosphere = p_atmo
	actor_rig = p_actor


func start_cutscene(seq_id_or_path: String, quality_tier: int = QualityAdapter.Tier.MEDIUM) -> bool:
	if sequencer == null:
		return false
	_fired_vfx_keys.clear()
	_last_applied_shot_idx = -1
	if atmosphere != null:
		_saved_weather_id = atmosphere.current_weather_id
		_saved_time_h = atmosphere.time_of_day_hours
	var ok: bool = sequencer.play_sequence(seq_id_or_path, quality_tier)
	if ok:
		active_is_establishing = ("establishing" in seq_id_or_path)
		if active_is_establishing:
			establishing_shots_played += 1
		letterbox_progress = 0.25
		letterbox_bar_ratio = 0.125 * letterbox_progress
		_sync_current_shot_state()
	return ok


func start_establishing_shot(
	weather_id: String = "",
	time_of_day_h: float = -1.0,
	quality_tier: int = QualityAdapter.Tier.MEDIUM,
	seq_id: String = "establishing_boreal_valley"
) -> bool:
	if atmosphere != null:
		if not weather_id.is_empty():
			atmosphere.transition_weather(weather_id, 0.0)
			atmosphere_keyframes_applied += 1
		if time_of_day_h >= 0.0:
			atmosphere.set_time_of_day(time_of_day_h)
			atmosphere_keyframes_applied += 1
	return start_cutscene(seq_id, quality_tier)


func skip_cutscene() -> void:
	if sequencer != null and sequencer.is_playing:
		sequencer.skip_sequence()
	_on_cutscene_ended()


func step_cutscene(delta_s: float) -> void:
	if sequencer == null or not sequencer.is_playing:
		letterbox_progress = move_toward(letterbox_progress, 0.0, delta_s * 3.0)
		letterbox_bar_ratio = 0.125 * letterbox_progress
		return
	letterbox_progress = move_toward(letterbox_progress, 1.0, delta_s * 2.5)
	letterbox_bar_ratio = 0.125 * letterbox_progress
	sequencer.step_sequence(delta_s)
	if not sequencer.is_playing:
		_on_cutscene_ended()
		return
	_sync_current_shot_state()


func _sync_current_shot_state() -> void:
	if sequencer == null or sequencer.shots.is_empty():
		return
	var idx: int = clampi(sequencer.current_shot_idx, 0, sequencer.shots.size() - 1)
	var shot: CameraRigShot = sequencer.shots[idx]

	if idx != _last_applied_shot_idx:
		_last_applied_shot_idx = idx
		if atmosphere != null:
			if not shot.weather_id.is_empty():
				atmosphere.transition_weather(shot.weather_id, 0.0)
				atmosphere_keyframes_applied += 1
			if shot.time_of_day_hours >= 0.0:
				atmosphere.set_time_of_day(shot.time_of_day_hours)
				atmosphere_keyframes_applied += 1
		if not shot.actor_pose.is_empty():
			last_actor_pose = shot.actor_pose
			if is_instance_valid(actor_rig):
				var is_braced_ads: bool = ("ads" in shot.actor_pose or "braced" in shot.actor_pose)
				var stance_val: int = PlayerController.Stance.CROUCHING if "crouch" in shot.actor_pose else PlayerController.Stance.STANDING
				actor_rig.update_locomotion(0.016, stance_val, 0.0, is_braced_ads, false, 0.0, null, [], 0.0, false)

	for ev_idx: int in range(shot.vfx_events.size()):
		var ev_key: String = "%d:%d" % [idx, ev_idx]
		if _fired_vfx_keys.has(ev_key):
			continue
		var ev: Dictionary = shot.vfx_events[ev_idx]
		var trigger_at_s: float = float(ev.get("at_s", 0.0))
		if sequencer.shot_elapsed_s >= trigger_at_s:
			_fired_vfx_keys[ev_key] = true
			var preset: String = str(ev.get("preset", "concrete_dust"))
			var wpos: Vector3 = ev.get("world_pos_vec3", Vector3.ZERO)
			var wdir: Vector3 = ev.get("dir_vec3", Vector3.UP)
			var es: float = float(ev.get("energy_scale", 1.0))
			if vfx_manager != null:
				vfx_manager.spawn_cinematic_vfx(preset, wpos, wdir, es)
			synced_vfx_fired_count += 1
			if EventBus != null:
				EventBus.cutscene_vfx_triggered.emit(sequencer.active_sequence_id, preset, wpos)


func _on_cutscene_ended() -> void:
	active_is_establishing = false
	letterbox_progress = 0.0
	letterbox_bar_ratio = 0.0
	if restore_atmosphere_on_finish and atmosphere != null and not _saved_weather_id.is_empty():
		atmosphere.transition_weather(_saved_weather_id, 0.0)
		atmosphere.set_time_of_day(_saved_time_h)
