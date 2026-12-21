class_name MissionVariationGenerator
extends RefCounted

## Controlled Seed-Based Mission Variation & Replay Modifier System (Subphase P35.2).
## Generates deterministic, quality-bounded mission variants (weather, TOD, wind, patrol jitter)
## and computes replay modifier XP/credit multipliers without mutating the base MissionSpec.

const MAX_GENERATED_SQUAD := 16
const MAX_PATROL_JITTER_M := 6.0

const BIOME_WEATHER_POOLS := {
	"boreal_alpine": ["clear_day", "overcast_mist", "heavy_rain"],
	"arid_canyon": ["clear_day", "desert_haze"],
	"subarctic_snow": ["overcast_mist", "alpine_blizzard", "clear_day"],
	"coastal_harbor": ["clear_day", "overcast_mist", "heavy_rain"],
}

const REPLAY_MODIFIERS := {
	"IRON_OPTICS": {
		"title": "Iron Optics (Max 6x)",
		"description": "Caps scope magnification at 6x for precision holdovers.",
		"xp_mult": 1.25,
		"credit_mult": 1.20,
		"flags": {"max_optic_mag": 6.0},
	},
	"NO_HUD_WIND": {
		"title": "No Wind HUD",
		"description": "Disables wind HUD readout; rely on Kestrel, flags, and mirage.",
		"xp_mult": 1.20,
		"credit_mult": 1.15,
		"flags": {"disable_wind_hud": true},
	},
	"HIGH_GUSTS": {
		"title": "High Gusts",
		"description": "Amplifies atmospheric wind and gust variance by 1.85x.",
		"xp_mult": 1.30,
		"credit_mult": 1.25,
		"flags": {"wind_multiplier": 1.85},
	},
	"STRICT_STEALTH": {
		"title": "Strict Stealth",
		"description": "Mission fails immediately if hostiles enter open Combat.",
		"xp_mult": 1.40,
		"credit_mult": 1.35,
		"flags": {"fail_on_combat": true},
	},
	"SINGLE_LIFE": {
		"title": "Single Life",
		"description": "One operator life per attempt; trauma and exfil planning are critical.",
		"xp_mult": 1.50,
		"credit_mult": 1.40,
		"flags": {"lives_override": 1},
	},
}


static func list_modifiers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mod_id: String in REPLAY_MODIFIERS.keys():
		var meta: Dictionary = (REPLAY_MODIFIERS[mod_id] as Dictionary).duplicate(true)
		meta["id"] = mod_id
		out.append(meta)
	return out


static func is_valid_modifier(mod_id: String) -> bool:
	return REPLAY_MODIFIERS.has(mod_id.to_upper().strip_edges())


static func compute_modifier_rewards(
	modifier_ids: Array[String],
	base_xp: int,
	base_credits: int
) -> Dictionary:
	var applied: Array[String] = []
	var unknown: Array[String] = []
	var xp_mult: float = 1.0
	var credit_mult: float = 1.0
	var flags: Dictionary = {}

	for raw_id: String in modifier_ids:
		var mid: String = raw_id.to_upper().strip_edges()
		if mid.is_empty():
			continue
		if not REPLAY_MODIFIERS.has(mid):
			unknown.append(mid)
			continue
		if mid in applied:
			continue
		applied.append(mid)
		var def: Dictionary = REPLAY_MODIFIERS[mid] as Dictionary
		xp_mult *= float(def.get("xp_mult", 1.0))
		credit_mult *= float(def.get("credit_mult", 1.0))
		var m_flags: Dictionary = def.get("flags", {}) as Dictionary
		for fk: Variant in m_flags.keys():
			flags[str(fk)] = m_flags[fk]

	# Soft safety cap to avoid runaway exponential stacking
	xp_mult = snappedf(minf(xp_mult, 4.0), 0.01)
	credit_mult = snappedf(minf(credit_mult, 3.5), 0.01)
	return {
		"ok": unknown.is_empty(),
		"applied_ids": applied,
		"unknown_ids": unknown,
		"xp_multiplier": xp_mult,
		"credit_multiplier": credit_mult,
		"adjusted_xp": int(round(float(maxi(base_xp, 0)) * xp_mult)),
		"adjusted_credits": int(round(float(maxi(base_credits, 0)) * credit_mult)),
		"flags": flags,
	}


static func generate_variation(
	base_spec: MissionSpec,
	variation_seed: int,
	modifier_ids: Array[String] = []
) -> Dictionary:
	if base_spec == null:
		return {"ok": false, "error": "null_base_spec", "spec": null}
	var mod_res: Dictionary = compute_modifier_rewards(modifier_ids, 200, 150)
	if not bool(mod_res.get("ok", false)):
		return {"ok": false, "error": "unknown_modifier", "unknown_ids": mod_res.get("unknown_ids", []), "spec": null}

	var rng := RandomNumberGenerator.new()
	rng.seed = int(variation_seed)

	var v := MissionSpec.new()
	v.schema_version = 2
	v.id = "%s_var_%d" % [base_spec.id, abs(variation_seed % 100000)]
	v.title = "%s [Seed %d]" % [base_spec.title, variation_seed]
	v.mission_kind = base_spec.mission_kind
	v.region_id = base_spec.region_id
	v.biome_id = base_spec.biome_id
	v.scene_path = base_spec.scene_path
	v.insertion_pos = base_spec.insertion_pos
	v.exfil_pos = base_spec.exfil_pos
	v.exfil_radius_m = base_spec.exfil_radius_m
	v.time_limit_s = base_spec.time_limit_s
	v.recommended_weapons = base_spec.recommended_weapons.duplicate()
	v.phases = base_spec.phases.duplicate(true)
	v.branches = base_spec.branches.duplicate(true)
	v.vantage_points = base_spec.vantage_points.duplicate(true)
	v.checkpoints = base_spec.checkpoints.duplicate(true)

	# 1. Biome-safe weather selection
	var w_pool: Array = BIOME_WEATHER_POOLS.get(base_spec.biome_id, ["clear_day", "overcast_mist"]) as Array
	v.weather_id = str(w_pool[rng.randi_range(0, w_pool.size() - 1)])

	# 2. Controlled daylight/dusk window (5.5h - 20.5h)
	v.time_of_day_hours = snappedf(rng.randf_range(5.5, 20.5), 0.25)

	# 3. Wind override scaled by HIGH_GUSTS modifier if active
	var base_wind: float = rng.randf_range(2.5, 9.5)
	var wind_mult: float = float((mod_res["flags"] as Dictionary).get("wind_multiplier", 1.0))
	v.wind_speed_override_mps = snappedf(base_wind * wind_mult, 0.1)

	# 4. Patrol spawn jitter bounded cleanly to avoid geometry overlap
	v.squad_spawns = []
	for sp: Dictionary in base_spec.squad_spawns:
		var sp_copy: Dictionary = sp.duplicate(true)
		var pos_arr: Variant = sp_copy.get("pos", null)
		if pos_arr is Array and (pos_arr as Array).size() == 3:
			var arr := pos_arr as Array
			var jx: float = snappedf(rng.randf_range(-MAX_PATROL_JITTER_M, MAX_PATROL_JITTER_M), 0.1)
			var jz: float = snappedf(rng.randf_range(-MAX_PATROL_JITTER_M, MAX_PATROL_JITTER_M), 0.1)
			sp_copy["pos"] = [float(arr[0]) + jx, float(arr[1]), float(arr[2]) + jz]
		v.squad_spawns.append(sp_copy)

	# Clone objectives without mutating base_spec
	v.objectives = []
	for o: ObjectiveSpec in base_spec.objectives:
		var oc := ObjectiveSpec.new()
		oc.id = o.id
		oc.title = o.title
		oc.kind = o.kind
		oc.priority = o.priority
		oc.target_key = o.target_key
		oc.required_count = o.required_count
		oc.require_headshot = o.require_headshot
		oc.zone_radius_m = o.zone_radius_m
		oc.world_pos = o.world_pos
		oc.unlocks_on_objectives = o.unlocks_on_objectives.duplicate()
		oc.consequence_flag = o.consequence_flag
		oc.phase_id = o.phase_id
		oc.branch_id = o.branch_id
		oc.hold_duration_s = o.hold_duration_s
		oc._raw_kind_valid = o._raw_kind_valid
		oc._raw_priority_valid = o._raw_priority_valid
		v.objectives.append(oc)

	# Optionally add a secondary recon objective on even seeds if none duplicates ID
	var bonus_added: bool = false
	if (variation_seed & 1) == 0 and v.objectives.size() < 10:
		var recon_id: String = "var_recon_sweep"
		var has_dup: bool = false
		for eo: ObjectiveSpec in v.objectives:
			if eo.id == recon_id:
				has_dup = true
				break
		if not has_dup:
			var rec: ObjectiveSpec = ObjectiveSpec.from_dict({
				"id": recon_id,
				"title": "Spot Secondary Target Element (Variation)",
				"kind": "recon_surveil",
				"priority": "secondary",
				"target_key": str((v.squad_spawns[0] as Dictionary).get("npc_id", "outpost_patrol_1")) if not v.squad_spawns.is_empty() else "patrol_lead",
				"required_count": 1,
				"consequence_flag": "variation_recon_complete",
			})
			v.objectives.append(rec)
			bonus_added = true

	var errs: Array[String] = v.validate()
	return {
		"ok": errs.is_empty(),
		"errors": errs,
		"seed": variation_seed,
		"spec": v,
		"modifiers": mod_res,
		"summary": {
			"weather_id": v.weather_id,
			"time_of_day_hours": v.time_of_day_hours,
			"wind_speed_override_mps": v.wind_speed_override_mps,
			"squad_count": v.squad_spawns.size(),
			"secondary_recon_added": bonus_added,
		},
	}
