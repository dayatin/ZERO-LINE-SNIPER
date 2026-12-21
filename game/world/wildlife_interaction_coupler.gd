class_name WildlifeInteractionCoupler
extends RefCounted

## Human-Wildlife-Environment Interaction Coupler (Subphase P29.5).
## Models windborne human scent cones (downwind amplification vs. upwind masking),
## storm scent/sound attenuation, and non-omniscient wildlife alarm propagation
## into enemy AcousticPerceptionSensors & EventBus.wildlife_alarm_triggered.


static func evaluate_scent_detection(
	animal_pos: Vector3,
	human_pos: Vector3,
	species_spec: Dictionary,
	wind_mps: Vector3,
	weather_id: String = "clear_day",
	needs: WildlifeNeedsController.AnimalNeedsState = null
) -> Dictionary:
	var base_scent_m: float = float(species_spec.get("scent_radius_m", 0.0))
	if base_scent_m <= 0.0:
		return {"detected": false, "reason": "no_scent_sense", "effective_range_m": 0.0}

	var to_animal := Vector3(animal_pos.x - human_pos.x, 0.0, animal_pos.z - human_pos.z)
	var dist: float = to_animal.length()
	var wind_flat := Vector3(wind_mps.x, 0.0, wind_mps.z)
	var wind_spd: float = wind_flat.length()

	var downwind_factor: float = 0.65 # calm air baseline
	if wind_spd >= 0.4 and dist > 0.05:
		var alignment: float = wind_flat.normalized().dot(to_animal / dist)
		if alignment >= 0.35:
			# Animal is downwind of human -> scent carries farther
			downwind_factor = 1.0 + clampf(wind_spd * 0.08, 0.0, 0.65) * alignment
		elif alignment <= -0.25:
			# Animal is upwind -> wind blows human scent away
			downwind_factor = 0.28
		else:
			downwind_factor = 0.55

	var weather_mult: float = 0.45 if (weather_id in ["heavy_rain", "alpine_blizzard"]) else 1.0
	var eff_range: float = base_scent_m * downwind_factor * weather_mult
	var detected: bool = dist <= eff_range

	if detected and needs != null:
		WildlifeNeedsController.apply_threat_stimulus(needs, animal_pos, human_pos, 0.80, 50.0)

	return {
		"detected": detected,
		"distance_m": snappedf(dist, 0.1),
		"effective_range_m": snappedf(eff_range, 0.1),
		"downwind_factor": snappedf(downwind_factor, 0.02),
		"weather_mult": weather_mult,
	}


static func propagate_wildlife_alarm(
	flock_id: String,
	alarm_origin: Vector3,
	cause: String,
	listener_entries: Array[Dictionary],
	weather_masking: float = 1.0
) -> int:
	if EventBus != null:
		EventBus.wildlife_alarm_triggered.emit(flock_id, alarm_origin, cause)

	var alerted: int = 0
	for entry: Dictionary in listener_entries:
		var sensor: AcousticPerceptionSensor = entry.get("sensor", null) as AcousticPerceptionSensor
		var pos: Vector3 = entry.get("position", Vector3.ZERO) as Vector3
		var nid: String = str(entry.get("npc_id", "npc_0"))
		if sensor != null and sensor.queue_wildlife_alarm(alarm_origin, pos, weather_masking, nid):
			alerted += 1
	return alerted
