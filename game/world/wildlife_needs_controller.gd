class_name WildlifeNeedsController
extends RefCounted

## Utility-Driven Wildlife Biological Needs & Fleeing Controller (Subphase P29.3).
## Simulates hunger, thirst, fatigue, storm sheltering, and fear override, steering
## wildlife cleanly between grazing clearings, water shorelines, timber shelters, and flee vectors.

enum ActivityState {
	FEEDING = 0,
	DRINKING = 1,
	RESTING = 2,
	SHELTERING = 3,
	FLEEING = 4,
}

const STATE_NAMES := ["FEEDING", "DRINKING", "RESTING", "SHELTERING", "FLEEING"]


class AnimalNeedsState extends RefCounted:
	var species_id: String = "boreal_red_deer"
	var shelters_in_storm: bool = true
	var activity: ActivityState = ActivityState.FEEDING
	var hunger: float = 0.45   # 0 = full, 1 = starving
	var thirst: float = 0.35   # 0 = hydrated, 1 = parched
	var fatigue: float = 0.20  # 0 = rested, 1 = exhausted
	var fear: float = 0.0      # 0 = calm, 1 = panic
	var flee_target: Vector3 = Vector3.ZERO
	var grazing_pos: Vector3 = Vector3.ZERO
	var water_pos: Vector3 = Vector3(20.0, 0.0, 0.0)
	var shelter_pos: Vector3 = Vector3(-18.0, 0.0, -10.0)


static func apply_threat_stimulus(
	needs: AnimalNeedsState,
	animal_pos: Vector3,
	threat_pos: Vector3,
	intensity: float = 0.90,
	escape_dist_m: float = 55.0
) -> Vector3:
	needs.fear = clampf(needs.fear + clampf(intensity, 0.1, 1.0), 0.0, 1.0)
	var away: Vector3 = Vector3(animal_pos.x - threat_pos.x, 0.0, animal_pos.z - threat_pos.z)
	var flee_dir: Vector3 = away.normalized() if away.length_squared() > 0.01 else Vector3(1.0, 0.0, 0.0)
	needs.flee_target = animal_pos + flee_dir * escape_dist_m
	needs.activity = ActivityState.FLEEING
	return needs.flee_target


static func step_needs(
	needs: AnimalNeedsState,
	animal_pos: Vector3,
	delta_s: float,
	weather_id: String = "clear_day"
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	var is_storm: bool = weather_id in ["heavy_rain", "alpine_blizzard"]

	# Passive metabolic drift & fear decay
	needs.hunger = clampf(needs.hunger + 0.008 * dt, 0.0, 1.0)
	needs.thirst = clampf(needs.thirst + 0.011 * dt, 0.0, 1.0)
	needs.fatigue = clampf(needs.fatigue + (0.025 if needs.activity == ActivityState.FLEEING else 0.006) * dt, 0.0, 1.0)
	needs.fear = maxf(needs.fear - 0.08 * dt, 0.0)

	# Priority 1: Fear override -> FLEEING
	if needs.fear >= 0.35:
		needs.activity = ActivityState.FLEEING
		return {
			"state": STATE_NAMES[int(needs.activity)],
			"target_pos": needs.flee_target,
			"urgency": clampf(0.75 + needs.fear * 0.25, 0.75, 1.0),
		}

	# Priority 2: Storm sheltering for species that seek timber cover
	if is_storm and needs.shelters_in_storm:
		needs.activity = ActivityState.SHELTERING
		if Vector2(animal_pos.x - needs.shelter_pos.x, animal_pos.z - needs.shelter_pos.z).length() <= 3.0:
			needs.fatigue = maxf(needs.fatigue - 0.05 * dt, 0.0)
		return {
			"state": STATE_NAMES[int(needs.activity)],
			"target_pos": needs.shelter_pos,
			"urgency": 0.45,
		}

	# Priority 3: Utility selection among DRINKING, FEEDING, RESTING
	if needs.thirst >= needs.hunger and needs.thirst >= needs.fatigue and needs.thirst >= 0.40:
		needs.activity = ActivityState.DRINKING
	elif needs.fatigue >= needs.hunger and needs.fatigue >= 0.55:
		needs.activity = ActivityState.RESTING
	else:
		needs.activity = ActivityState.FEEDING

	var target: Vector3 = needs.grazing_pos
	var urgency: float = 0.20
	if needs.activity == ActivityState.DRINKING:
		target = needs.water_pos
		urgency = 0.35 if needs.thirst > 0.75 else 0.22
		if Vector2(animal_pos.x - needs.water_pos.x, animal_pos.z - needs.water_pos.z).length() <= 3.0:
			needs.thirst = maxf(needs.thirst - 0.18 * dt, 0.0)
	elif needs.activity == ActivityState.FEEDING:
		target = needs.grazing_pos
		urgency = 0.20
		if Vector2(animal_pos.x - needs.grazing_pos.x, animal_pos.z - needs.grazing_pos.z).length() <= 4.0:
			needs.hunger = maxf(needs.hunger - 0.14 * dt, 0.0)
	elif needs.activity == ActivityState.RESTING:
		target = needs.shelter_pos
		urgency = 0.15
		if Vector2(animal_pos.x - needs.shelter_pos.x, animal_pos.z - needs.shelter_pos.z).length() <= 4.0:
			needs.fatigue = maxf(needs.fatigue - 0.20 * dt, 0.0)

	return {
		"state": STATE_NAMES[int(needs.activity)],
		"target_pos": target,
		"urgency": urgency,
	}
