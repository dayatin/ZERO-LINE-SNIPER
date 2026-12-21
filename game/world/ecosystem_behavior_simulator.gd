class_name EcosystemBehaviorSimulator
extends RefCounted

## 3D Boids Flocking, Time/Weather Herd Migration & Trophic Predator-Prey Simulator (Subphase P29.4).
## Couples WildlifeSpeciesRegistry trophic graphs with WildlifeNeedsController flee responses
## in a deterministic, allocation-light simulation kernel.


class BoidAgent extends RefCounted:
	var position: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3(4.0, 0.0, 0.0)


static func step_boids_flock(
	boids: Array[BoidAgent],
	anchor_pos: Vector3,
	delta_s: float,
	max_speed: float = 10.0,
	neighbor_radius: float = 12.0,
	separation_radius: float = 3.2,
	tether_radius: float = 40.0
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	var count: int = boids.size()
	if count == 0:
		return {"count": 0, "min_pair_dist": 0.0, "max_tether_dist": 0.0}

	var accels: Array[Vector3] = []
	accels.resize(count)

	for i: int in range(count):
		var bi: BoidAgent = boids[i]
		var sep := Vector3.ZERO
		var align := Vector3.ZERO
		var coh := Vector3.ZERO
		var neighbors: int = 0

		for j: int in range(count):
			if i == j:
				continue
			var bj: BoidAgent = boids[j]
			var diff: Vector3 = bi.position - bj.position
			var d: float = diff.length()
			if d > 0.001 and d < neighbor_radius:
				neighbors += 1
				align += bj.velocity
				coh += bj.position
				if d < separation_radius:
					sep += (diff / d) * ((separation_radius - d) / separation_radius) * 14.0

		var force: Vector3 = sep
		if neighbors > 0:
			align = (align / float(neighbors) - bi.velocity) * 1.4
			coh = ((coh / float(neighbors)) - bi.position) * 0.55
			force += align + coh

		var from_anchor: Vector3 = bi.position - anchor_pos
		if from_anchor.length() > tether_radius:
			force -= from_anchor.normalized() * (from_anchor.length() - tether_radius) * 1.8

		accels[i] = force

	var min_pair: float = INF
	var max_tether: float = 0.0
	for i: int in range(count):
		var bi: BoidAgent = boids[i]
		bi.velocity += accels[i] * dt
		var spd: float = bi.velocity.length()
		if spd > max_speed:
			bi.velocity = (bi.velocity / spd) * max_speed
		elif spd < max_speed * 0.35 and spd > 0.001:
			bi.velocity = (bi.velocity / spd) * (max_speed * 0.35)
		bi.position += bi.velocity * dt
		max_tether = maxf(max_tether, bi.position.distance_to(anchor_pos))

	for i: int in range(count):
		for j: int in range(i + 1, count):
			min_pair = minf(min_pair, boids[i].position.distance_to(boids[j].position))

	return {
		"count": count,
		"min_pair_dist": snappedf(min_pair if min_pair < INF else 0.0, 0.01),
		"max_tether_dist": snappedf(max_tether, 0.01),
	}


static func resolve_migration_target(
	corridor: Dictionary,
	hour_of_day: float,
	weather_id: String
) -> Dictionary:
	var is_storm: bool = weather_id in ["heavy_rain", "alpine_blizzard"]
	if is_storm and corridor.has("storm_valley"):
		return {"phase": "STORM_SHELTER", "target_pos": corridor["storm_valley"]}
	var h: float = fposmod(hour_of_day, 24.0)
	if (h >= 5.0 and h < 9.5) or (h >= 16.5 and h < 20.5):
		return {"phase": "DAWN_DUSK_GRAZE", "target_pos": corridor.get("graze_clearing", Vector3.ZERO)}
	if h >= 9.5 and h < 16.5:
		return {"phase": "MIDDAY_WATER", "target_pos": corridor.get("water_shore", Vector3.ZERO)}
	return {"phase": "NIGHT_BEDDING", "target_pos": corridor.get("night_bedding", Vector3.ZERO)}


static func evaluate_predator_prey(
	registry: WildlifeSpeciesRegistry,
	predator_species: String,
	predator_pos: Vector3,
	prey_entries: Array[Dictionary],
	stalk_range_m: float = 55.0,
	chase_range_m: float = 28.0
) -> Dictionary:
	var best_prey_id: String = ""
	var best_prey_pos: Vector3 = Vector3.ZERO
	var best_dist: float = INF
	var best_needs: WildlifeNeedsController.AnimalNeedsState = null

	for p: Dictionary in prey_entries:
		var sp_id: String = str(p.get("species_id", ""))
		if registry == null or not registry.is_predator_of(predator_species, sp_id):
			continue
		var p_pos: Vector3 = p.get("position", Vector3.ZERO) as Vector3
		var d: float = predator_pos.distance_to(p_pos)
		if d < stalk_range_m and d < best_dist:
			best_dist = d
			best_prey_id = str(p.get("id", sp_id))
			best_prey_pos = p_pos
			best_needs = p.get("needs", null) as WildlifeNeedsController.AnimalNeedsState

	if best_prey_id.is_empty():
		return {"mode": "ROAMING", "target_prey_id": "", "distance_m": -1.0, "prey_flee_triggered": false}

	var mode: String = "CHASE" if best_dist <= chase_range_m else "STALK"
	var flee_triggered: bool = false
	if mode == "CHASE" and best_needs != null:
		WildlifeNeedsController.apply_threat_stimulus(best_needs, best_prey_pos, predator_pos, 0.88, 60.0)
		flee_triggered = true

	return {
		"mode": mode,
		"target_prey_id": best_prey_id,
		"target_pos": best_prey_pos,
		"distance_m": snappedf(best_dist, 0.1),
		"prey_flee_triggered": flee_triggered,
	}
