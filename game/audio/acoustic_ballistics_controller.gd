class_name AcousticBallisticsController
extends Node3D

## Physical Acoustic Ballistics & Delay Controller (Stage 2.6).
## Models speed-of-sound propagation delay (343 m/s), supersonic N-wave crack vs.
## subsonic projectile whiz separation, suppressed vs. unsuppressed signatures,
## and delayed downrange surface impact echoes back to the listener.

const SPEED_OF_SOUND_MPS := 343.0
const VOICE_POOL_SIZE := 16

var audio_bank: ProceduralAudioBank = ProceduralAudioBank.new()
var listener_pos_override: Variant = null # Optional Vector3 for deterministic headless tests
var pending_events: Array[Dictionary] = []
var dispatched_events: Array[Dictionary] = []
var last_event: Dictionary = {}
var total_events_queued: int = 0
var total_events_dispatched: int = 0
var last_hit_confirm_clip: String = ""

var _voices_3d: Array[AudioStreamPlayer3D] = []
var _voices_2d: Array[AudioStreamPlayer] = []
var _next_3d_idx: int = 0
var _next_2d_idx: int = 0


func _ready() -> void:
	audio_bank.build_all()
	_ensure_voices()
	if EventBus != null:
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)
		if not EventBus.weapon_state_changed.is_connected(_on_weapon_state_changed):
			EventBus.weapon_state_changed.connect(_on_weapon_state_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_owned_voices()


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
		if EventBus.weapon_state_changed.is_connected(_on_weapon_state_changed):
			EventBus.weapon_state_changed.disconnect(_on_weapon_state_changed)
	_cleanup_owned_voices()


func _cleanup_owned_voices() -> void:
	for v3: AudioStreamPlayer3D in _voices_3d:
		if is_instance_valid(v3) and v3.get_parent() == null:
			v3.free()
	_voices_3d.clear()
	for v2: AudioStreamPlayer in _voices_2d:
		if is_instance_valid(v2) and v2.get_parent() == null:
			v2.free()
	_voices_2d.clear()


func _ensure_voices() -> void:
	if not _voices_3d.is_empty():
		return
	for i: int in range(VOICE_POOL_SIZE):
		var p3 := AudioStreamPlayer3D.new()
		p3.name = "Voice3D_%d" % i
		p3.max_distance = 1200.0
		p3.unit_size = 8.0
		if is_inside_tree():
			add_child(p3)
		_voices_3d.append(p3)
	for j: int in range(6):
		var p2 := AudioStreamPlayer.new()
		p2.name = "Voice2D_%d" % j
		if is_inside_tree():
			add_child(p2)
		_voices_2d.append(p2)


func get_listener_position() -> Vector3:
	if listener_pos_override != null and typeof(listener_pos_override) == TYPE_VECTOR3:
		return listener_pos_override as Vector3
	if is_inside_tree() and get_viewport() != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			return cam.global_position
	return Vector3.ZERO


static func compute_propagation_delay_s(distance_m: float) -> float:
	return maxf(distance_m, 0.0) / SPEED_OF_SOUND_MPS


static func compute_attenuation_db(distance_m: float, suppressed: bool = false) -> float:
	var dist_loss: float = -20.0 * (log(maxf(distance_m, 1.0)) / log(10.0)) - 0.006 * maxf(distance_m, 0.0)
	var supp_offset: float = -14.0 if suppressed else 0.0
	return clampf(dist_loss + supp_offset, -72.0, 0.0)


static func resolve_impact_clip(surface_material: String) -> String:
	var key: String = surface_material.to_lower()
	if key == "ar500_steel" or key == "armor_plate" or key == "metal":
		return "impact_steel"
	if key == "wood":
		return "impact_wood"
	if key == "soil" or key == "dirt" or key == "sand":
		return "impact_soil"
	return "impact_concrete"


func queue_shot_acoustics(
	origin: Vector3,
	velocity: Vector3,
	suppressed: bool = true,
	weapon_id: String = "",
	listener_pos_param: Variant = null
) -> Dictionary:
	audio_bank.build_all()
	var lpos: Vector3 = listener_pos_param if typeof(listener_pos_param) == TYPE_VECTOR3 else get_listener_position()
	var dist_m: float = origin.distance_to(lpos)
	var speed_mps: float = velocity.length()
	var is_local: bool = dist_m <= 4.0
	var is_supersonic: bool = speed_mps > SPEED_OF_SOUND_MPS

	var report_clip: String = "pistol_suppressed" if "kestrel" in weapon_id.to_lower() else ("gunshot_suppressed" if suppressed else "gunshot_unsuppressed")
	var report_delay_s: float = 0.0 if is_local else compute_propagation_delay_s(dist_m)
	var crack_delay_s: float = -1.0

	if not is_local:
		if is_supersonic:
			# Ballistic shock arrives near projectile transit time (faster than sound report)
			crack_delay_s = clampf(dist_m / maxf(speed_mps, SPEED_OF_SOUND_MPS + 1.0), 0.0, maxf(report_delay_s - 0.02, 0.0))
			_enqueue_event("supersonic_crack", "supersonic_crack", lpos + (origin - lpos).normalized() * 6.0, dist_m, crack_delay_s, true, -3.0, false)
		else:
			crack_delay_s = clampf(dist_m / maxf(speed_mps, 1.0), 0.0, 3.0)
			_enqueue_event("subsonic_whiz", "subsonic_whiz", lpos + (origin - lpos).normalized() * 6.0, dist_m, crack_delay_s, false, -14.0, false)

	var report_vol_db: float = (-4.0 if suppressed else 0.0) if is_local else compute_attenuation_db(dist_m, suppressed)
	_enqueue_event("gunshot_report", report_clip, origin, dist_m, report_delay_s, is_supersonic, report_vol_db, is_local)

	return {
		"is_local": is_local,
		"supersonic": is_supersonic,
		"distance_m": snappedf(dist_m, 0.1),
		"crack_delay_s": snappedf(crack_delay_s, 0.001) if crack_delay_s >= 0.0 else -1.0,
		"report_delay_s": snappedf(report_delay_s, 0.001),
		"report_clip": report_clip,
		"suppressed": suppressed,
	}


func queue_impact_acoustics(impact: Dictionary, listener_pos_param: Variant = null) -> Dictionary:
	audio_bank.build_all()
	var lpos: Vector3 = listener_pos_param if typeof(listener_pos_param) == TYPE_VECTOR3 else get_listener_position()
	var hit_pos: Vector3 = impact.get("hit_pos", Vector3.ZERO)
	var surf: String = str(impact.get("surface_material", "concrete"))
	var speed_mps: float = float(impact.get("impact_speed_mps", 600.0))
	var dist_m: float = hit_pos.distance_to(lpos)
	var delay_s: float = 0.0 if dist_m <= 2.0 else compute_propagation_delay_s(dist_m)
	var clip_id: String = resolve_impact_clip(surf)
	var vol_db: float = compute_attenuation_db(dist_m, false) + (3.0 if clip_id == "impact_steel" else -2.0)
	var supersonic: bool = speed_mps > SPEED_OF_SOUND_MPS

	_enqueue_event("impact_" + surf, clip_id, hit_pos, dist_m, delay_s, supersonic, clampf(vol_db, -60.0, 0.0), dist_m <= 4.0)
	return {
		"clip_id": clip_id,
		"surface_material": surf,
		"distance_m": snappedf(dist_m, 0.1),
		"delay_s": snappedf(delay_s, 0.001),
		"supersonic": supersonic,
	}


func _enqueue_event(
	event_type: String,
	clip_id: String,
	origin: Vector3,
	distance_m: float,
	delay_s: float,
	supersonic: bool,
	volume_db: float,
	prefer_2d: bool
) -> void:
	var ev := {
		"event_type": event_type,
		"clip_id": clip_id,
		"origin": origin,
		"distance_m": snappedf(distance_m, 0.1),
		"delay_s": snappedf(delay_s, 0.001),
		"remaining_s": delay_s,
		"supersonic": supersonic,
		"volume_db": volume_db,
		"prefer_2d": prefer_2d,
	}
	total_events_queued += 1
	pending_events.append(ev)


func step_acoustics(delta: float) -> void:
	_ensure_voices()
	if pending_events.is_empty():
		return
	var i: int = 0
	while i < pending_events.size():
		var ev: Dictionary = pending_events[i]
		ev["remaining_s"] = float(ev["remaining_s"]) - delta
		if float(ev["remaining_s"]) <= 0.0:
			pending_events.remove_at(i)
			_dispatch_event(ev)
		else:
			i += 1


func _dispatch_event(ev: Dictionary) -> void:
	var clip_id: String = str(ev["clip_id"])
	var wav: AudioStreamWAV = audio_bank.get_stream(clip_id)
	var vol_db: float = float(ev.get("volume_db", 0.0))
	var prefer_2d: bool = bool(ev.get("prefer_2d", false))

	if wav != null and DisplayServer.get_name() != "headless":
		if prefer_2d and not _voices_2d.is_empty():
			var p2: AudioStreamPlayer = _voices_2d[_next_2d_idx]
			_next_2d_idx = (_next_2d_idx + 1) % _voices_2d.size()
			if p2.get_parent() != null:
				p2.stream = wav
				p2.volume_db = vol_db
				p2.play()
		elif not _voices_3d.is_empty():
			var p3: AudioStreamPlayer3D = _voices_3d[_next_3d_idx]
			_next_3d_idx = (_next_3d_idx + 1) % _voices_3d.size()
			if p3.get_parent() != null:
				p3.stream = wav
				p3.volume_db = vol_db
				p3.global_position = ev["origin"]
				p3.play()

	total_events_dispatched += 1
	last_event = ev.duplicate()
	dispatched_events.append(last_event)
	if dispatched_events.size() > 32:
		dispatched_events.pop_front()
	if EventBus != null:
		EventBus.acoustic_event_triggered.emit(
			str(ev["event_type"]),
			ev["origin"],
			float(ev["distance_m"]),
			float(ev["delay_s"]),
			bool(ev["supersonic"])
		)


func _on_projectile_impacted(impact: Dictionary) -> void:
	queue_impact_acoustics(impact)
	if bool(impact.get("is_target_hit", false)):
		play_hit_confirm_sfx(impact)


func play_hit_confirm_sfx(impact: Dictionary) -> String:
	audio_bank.build_all()
	var hz: Dictionary = impact.get("hit_zone", {}) as Dictionary
	var z_name: String = str(hz.get("zone", ""))
	var dist_m: float = float(impact.get("distance_m", 0.0))
	var is_crit: bool = z_name == "HEAD" or z_name == "VITAL_TORSO" or dist_m >= 250.0
	var clip_id: String = "hit_confirm_crit" if is_crit else "hit_confirm_tick"
	last_hit_confirm_clip = clip_id
	var wav: AudioStreamWAV = audio_bank.get_stream(clip_id)
	if wav != null and DisplayServer.get_name() != "headless" and not _voices_2d.is_empty():
		var p2: AudioStreamPlayer = _voices_2d[_next_2d_idx]
		_next_2d_idx = (_next_2d_idx + 1) % _voices_2d.size()
		if p2.get_parent() != null:
			p2.stream = wav
			p2.volume_db = -8.0 if is_crit else -11.0
			p2.play()
	return clip_id


func _on_weapon_state_changed(state_name: String) -> void:
	if state_name == "BOLT_CYCLING":
		_enqueue_event("bolt_action", "bolt_action", get_listener_position(), 0.2, 0.05, false, -9.0, true)
	elif state_name == "RELOADING_TACTICAL" or state_name == "RELOADING_EMPTY":
		_enqueue_event("reload_click", "reload_click", get_listener_position(), 0.2, 0.15, false, -10.0, true)


func _process(delta: float) -> void:
	step_acoustics(delta)
