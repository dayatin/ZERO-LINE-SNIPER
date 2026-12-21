class_name StealthCamouflageEvaluator
extends RefCounted

## Continuous Sniper Visibility & Camouflage Evaluator (Stage 5.2 / GDD §3.3).
## Couples stance silhouette, movement speed, biome camo matching, foliage proximity,
## weather/time visibility attenuation, and sunlit ADS optic glint into detection range.

const CAMO_BIOME_RATINGS := {
	"boreal_ghillie": {"boreal_alpine": 0.40, "arid_canyon": 0.88, "subarctic_snow": 0.72, "coastal_harbor": 0.56},
	"winter_white": {"subarctic_snow": 0.35, "boreal_alpine": 0.68, "arid_canyon": 0.96, "coastal_harbor": 0.78},
	"arid_multicam": {"arid_canyon": 0.40, "boreal_alpine": 0.78, "subarctic_snow": 0.92, "coastal_harbor": 0.72},
	"coastal_reeds_ghillie": {"coastal_harbor": 0.34, "boreal_alpine": 0.52, "arid_canyon": 0.76, "subarctic_snow": 0.70},
	"default_tactical": {"boreal_alpine": 0.85, "arid_canyon": 0.85, "subarctic_snow": 0.85, "coastal_harbor": 0.85},
}


static func get_camo_multiplier(camo_id: String, biome_id: String) -> float:
	if CAMO_BIOME_RATINGS.has(camo_id):
		var map_dict: Dictionary = CAMO_BIOME_RATINGS[camo_id]
		return float(map_dict.get(biome_id, 0.85))
	return 0.85


static func measure_foliage_concealment(target_pos: Vector3, foliage: FoliageField, stance: int) -> float:
	if foliage == null:
		return 0.0

	# Subphase 14.2: Waist-high alpine heather/juniper bushes conceal even standing/crouching snipers
	var bush_cover: float = 0.0
	for bp: Vector3 in foliage.bush_positions:
		var bdx: float = bp.x - target_pos.x
		var bdz: float = bp.z - target_pos.z
		if (bdx * bdx + bdz * bdz) <= (1.75 * 1.75) and absf(bp.y - target_pos.y) < 1.6:
			if stance == PlayerController.Stance.PRONE:
				bush_cover = 0.74
			elif stance == PlayerController.Stance.CROUCHING:
				bush_cover = 0.58
			else:
				bush_cover = 0.24
			break

	if stance == PlayerController.Stance.STANDING:
		return maxf(bush_cover, 0.08 if (foliage.multimesh_instance != null and foliage.multimesh_instance.multimesh != null and foliage.multimesh_instance.multimesh.instance_count > 0) else 0.0)

	var nearby_clumps: int = 0
	var r2: float = 2.4 * 2.4
	if not foliage.grass_positions.is_empty():
		for p: Vector3 in foliage.grass_positions:
			var dx: float = p.x - target_pos.x
			var dz: float = p.z - target_pos.z
			if (dx * dx + dz * dz) <= r2 and absf(p.y - target_pos.y) < 1.5:
				nearby_clumps += 1
				if nearby_clumps >= 3:
					break
	elif foliage.multimesh_instance != null and foliage.multimesh_instance.multimesh != null:
		var mm: MultiMesh = foliage.multimesh_instance.multimesh
		for i: int in range(mm.instance_count):
			var p: Vector3 = mm.get_instance_transform(i).origin
			var dx: float = p.x - target_pos.x
			var dz: float = p.z - target_pos.z
			if (dx * dx + dz * dz) <= r2 and absf(p.y - target_pos.y) < 1.5:
				nearby_clumps += 1
				if nearby_clumps >= 3:
					break
	for fp: Vector3 in foliage.fern_positions:
		if nearby_clumps >= 3:
			break
		var fdx: float = fp.x - target_pos.x
		var fdz: float = fp.z - target_pos.z
		if (fdx * fdx + fdz * fdz) <= (1.8 * 1.8) and absf(fp.y - target_pos.y) < 1.4:
			nearby_clumps += 1

	if nearby_clumps == 0 and bush_cover <= 0.0:
		return 0.0
	var stance_bonus: float = 0.65 if stance == PlayerController.Stance.PRONE else 0.42
	var grass_fern_cover: float = clampf(float(nearby_clumps) / 3.0 * stance_bonus, 0.0, 0.65)
	return maxf(bush_cover, grass_fern_cover)


static func evaluate_visibility(
	stance: int,
	speed_mps: float,
	camo_id: String,
	biome_id: String,
	foliage_cover: float,
	weather_visibility: float,
	glint_intensity: float,
	solar_glint_multiplier: float,
	thermal_suppression: float = 0.0,
	vantage_stealth_multiplier: float = 1.0
) -> Dictionary:
	var stance_profile: float = float(PlayerController.SILHOUETTE_PROFILE.get(stance, 1.0))
	var motion_factor: float = 0.78 if speed_mps < 0.15 else (1.0 + clampf(speed_mps * 0.12, 0.0, 0.65))
	var camo_mult: float = get_camo_multiplier(camo_id, biome_id)
	var cover_attenuation: float = 1.0 - clampf(foliage_cover, 0.0, 0.72)
	var vantage_mult: float = clampf(vantage_stealth_multiplier, 0.45, 1.65)

	var raw_vis: float = stance_profile * motion_factor * camo_mult * cover_attenuation * clampf(weather_visibility, 0.15, 1.0) * vantage_mult
	var effective_glint: float = clampf(glint_intensity * maxf(solar_glint_multiplier, 0.0), 0.0, 1.2)
	var total_vis: float = clampf(raw_vis + effective_glint * 0.80, 0.03, 1.0)
	var detect_range_m: float = lerpf(18.0, 155.0, clampf(raw_vis, 0.0, 1.0)) + effective_glint * 115.0

	return {
		"visibility_score": snappedf(total_vis, 0.001),
		"raw_body_vis": snappedf(raw_vis, 0.001),
		"camo_mult": snappedf(camo_mult, 0.001),
		"vantage_mult": snappedf(vantage_mult, 0.001),
		"thermal_suppression": snappedf(clampf(thermal_suppression, 0.0, 0.5), 0.001),
		"glint_spike": snappedf(effective_glint, 0.001),
		"effective_detect_range_m": snappedf(detect_range_m, 0.1),
		"glint_detected": effective_glint >= 0.25,
	}
