class_name AcousticPerceptionSensor
extends RefCounted

## Physical 343 m/s Acoustic Perception & Repeat-Shot Sniper Triangulation (Stage 5.2).
## Separates supersonic crack vs. attenuated muzzle report, dampens hearing under rain/blizzard
## masking, hears sprint footsteps & wildlife alarms, and narrows shooter bearing cone when
## repeat unsuppressed shots are fired from the same nest (GDD Pillar 2).

const SPEED_OF_SOUND_MPS := 343.0

var elapsed_s: float = 0.0
var pending_sounds: Array[Dictionary] = []
var heard_events: Array[Dictionary] = []
var last_estimated_origin: Vector3 = Vector3.ZERO
var current_bearing_cone_deg: float = 90.0

var _nest_shot_count: int = 0
var _last_nest_origin: Vector3 = Vector3(99999.0, 0.0, 99999.0)


func reset() -> void:
	pending_sounds.clear()
	heard_events.clear()
	elapsed_s = 0.0
	last_estimated_origin = Vector3.ZERO
	current_bearing_cone_deg = 90.0
	_nest_shot_count = 0
	_last_nest_origin = Vector3(99999.0, 0.0, 99999.0)


func queue_gunshot(
	origin: Vector3,
	weapon_id: String,
	ammo: AmmoSpec,
	listener_pos: Vector3,
	weather_masking: float = 1.0,
	npc_id: String = "npc_0",
	suppressed_override: int = -1,
	acuity_scale: float = 1.0
) -> void:
	var dist_m: float = origin.distance_to(listener_pos)
	var is_subsonic: bool = ammo != null and ammo.is_subsonic
	var is_suppressed: bool = (suppressed_override == 1) if suppressed_override >= 0 else (is_subsonic or ("whisper" in weapon_id) or ("kestrel" in weapon_id))
	var mask: float = maxf(weather_masking, 1.0)

	# 1. Supersonic N-wave ballistic crack arrives before sound report, but gives wide directional ambiguity
	if not is_subsonic and dist_m <= ((165.0 * acuity_scale) / mask):
		var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
		var crack_delay: float = maxf(dist_m / maxf(v0 * 1.05, 350.0), 0.02)
		pending_sounds.append({
			"deliver_at_s": elapsed_s + crack_delay,
			"delay_s": snappedf(crack_delay, 0.001),
			"kind": "supersonic_crack",
			"origin": origin,
			"suppressed": is_suppressed,
			"npc_id": npc_id,
		})

	# 2. Muzzle report arrives at 343 m/s and triggers progressive sniper triangulation if unsuppressed
	var base_report_range_m: float = (28.0 if is_suppressed else 220.0) * acuity_scale
	var max_hear_m: float = base_report_range_m / mask
	if dist_m <= max_hear_m:
		var report_delay: float = dist_m / SPEED_OF_SOUND_MPS
		pending_sounds.append({
			"deliver_at_s": elapsed_s + report_delay,
			"delay_s": snappedf(report_delay, 0.001),
			"kind": "muzzle_report",
			"origin": origin,
			"suppressed": is_suppressed,
			"npc_id": npc_id,
		})


func queue_footstep(origin: Vector3, noise_radius_m: float, listener_pos: Vector3, weather_masking: float = 1.0, npc_id: String = "npc_0") -> bool:
	var max_hear_m: float = noise_radius_m / maxf(weather_masking, 1.0)
	if origin.distance_to(listener_pos) > max_hear_m:
		return false
	var delay_s: float = origin.distance_to(listener_pos) / SPEED_OF_SOUND_MPS
	pending_sounds.append({
		"deliver_at_s": elapsed_s + delay_s,
		"delay_s": snappedf(delay_s, 0.001),
		"kind": "footstep",
		"origin": origin,
		"suppressed": true,
		"npc_id": npc_id,
	})
	return true


func queue_wildlife_alarm(origin: Vector3, listener_pos: Vector3, weather_masking: float = 1.0, npc_id: String = "npc_0") -> bool:
	var max_hear_m: float = 115.0 / maxf(weather_masking, 1.0)
	var d: float = origin.distance_to(listener_pos)
	if d > max_hear_m:
		return false
	var delay_s: float = d / SPEED_OF_SOUND_MPS
	pending_sounds.append({
		"deliver_at_s": elapsed_s + delay_s,
		"delay_s": snappedf(delay_s, 0.001),
		"kind": "wildlife_alarm",
		"origin": origin,
		"suppressed": false,
		"npc_id": npc_id,
	})
	return true


func queue_decoy_lure(origin: Vector3, listener_pos: Vector3, weather_masking: float = 1.0, npc_id: String = "npc_0", lure_radius_m: float = 120.0) -> bool:
	var max_hear_m: float = lure_radius_m / maxf(weather_masking, 1.0)
	var d: float = origin.distance_to(listener_pos)
	if d > max_hear_m:
		return false
	var delay_s: float = d / SPEED_OF_SOUND_MPS
	pending_sounds.append({
		"deliver_at_s": elapsed_s + delay_s,
		"delay_s": snappedf(delay_s, 0.001),
		"kind": "decoy_lure",
		"origin": origin,
		"suppressed": false,
		"npc_id": npc_id,
	})
	return true


func queue_tripwire_blast(origin: Vector3, listener_pos: Vector3, weather_masking: float = 1.0, npc_id: String = "npc_0", alert_radius_m: float = 42.0) -> bool:
	var max_hear_m: float = alert_radius_m / maxf(weather_masking, 1.0)
	var d: float = origin.distance_to(listener_pos)
	if d > max_hear_m:
		return false
	var delay_s: float = d / SPEED_OF_SOUND_MPS
	pending_sounds.append({
		"deliver_at_s": elapsed_s + delay_s,
		"delay_s": snappedf(delay_s, 0.001),
		"kind": "tripwire_blast",
		"origin": origin,
		"suppressed": false,
		"npc_id": npc_id,
	})
	return true


func step_acoustics(delta_s: float) -> Array[Dictionary]:
	elapsed_s += delta_s
	pending_sounds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["deliver_at_s"]) < float(b["deliver_at_s"])
	)
	var dispatched_now: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for ev: Dictionary in pending_sounds:
		if elapsed_s >= float(ev["deliver_at_s"]):
			_process_arrival(ev)
			heard_events.append(ev)
			dispatched_now.append(ev)
		else:
			remaining.append(ev)
	pending_sounds = remaining
	return dispatched_now


func _process_arrival(ev: Dictionary) -> void:
	var kind: String = str(ev["kind"])
	var origin: Vector3 = ev["origin"]
	var suppressed: bool = bool(ev.get("suppressed", false))
	var cone_deg: float = 65.0

	if kind == "muzzle_report" and not suppressed:
		if _last_nest_origin.x < 50000.0 and _last_nest_origin.distance_to(origin) <= 12.0:
			_nest_shot_count += 1
		else:
			_nest_shot_count = 1
			_last_nest_origin = origin
		cone_deg = maxf(42.0 - float(_nest_shot_count - 1) * 16.0, 8.0)
	elif kind == "supersonic_crack":
		# Only reset/widen cone if sniper actually moved >18m from previous nest or no nest lock exists
		if _nest_shot_count > 0 and _last_nest_origin.distance_to(origin) <= 18.0:
			cone_deg = current_bearing_cone_deg
		else:
			cone_deg = 55.0
	elif kind == "footstep":
		cone_deg = 16.0
	elif kind == "wildlife_alarm":
		cone_deg = 28.0
	elif kind == "decoy_lure":
		cone_deg = 18.0
	elif kind == "tripwire_blast":
		cone_deg = 20.0
	elif kind == "drone_noise":
		cone_deg = 24.0
	elif suppressed:
		cone_deg = 48.0

	current_bearing_cone_deg = cone_deg
	last_estimated_origin = origin
	ev["bearing_cone_deg"] = cone_deg
	if EventBus != null:
		EventBus.ai_perception_event.emit(str(ev.get("npc_id", "npc_0")), "acoustic_" + kind, 1.0, origin, cone_deg)


func queue_drone_noise(
	origin: Vector3,
	drone_noise_radius_m: float,
	listener_pos: Vector3,
	weather_masking: float = 1.0,
	npc_id: String = "npc_0"
) -> bool:
	if drone_noise_radius_m <= 0.0:
		return false
	var dist: float = origin.distance_to(listener_pos)
	var eff_radius: float = drone_noise_radius_m * clampf(weather_masking, 0.35, 1.2)
	if dist > eff_radius:
		return false
	pending_sounds.append({
		"kind": "drone_noise",
		"origin": origin,
		"distance_m": dist,
		"suppressed": false,
		"deliver_at_s": elapsed_s + dist / 343.0,
		"npc_id": npc_id,
	})
	return true
