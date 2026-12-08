class_name ContractGenerator
extends RefCounted

## Deterministic Seeded Tactical Contract Generator (Stage 6.3 / GDD §6).
## Generates replayable HVT Elimination, Hardware Sabotage, and Ghost Recon contracts with
## weather/time variations and regional persistence modifiers strictly passing MissionSpec.validate().

enum Archetype {
	HVT_ELIMINATION = 0,
	HARDWARE_SABOTAGE = 1,
	GHOST_RECON = 2,
}

const WEATHER_POOL := ["clear_day", "overcast_mist", "heavy_rain", "alpine_blizzard"]


func generate_contract(
	seed_val: int,
	archetype: Archetype = Archetype.HVT_ELIMINATION,
	known_flags: PackedStringArray = PackedStringArray()
) -> MissionSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed_val) + 1

	var d: Dictionary = {
		"schema_version": 1,
		"id": "contract_%d_%d" % [int(archetype), absi(seed_val)],
		"region_id": "meridian_north_01",
		"biome_id": "boreal_alpine",
		"scene_path": "res://scenes/boreal_outpost.tscn",
		"weather_id": WEATHER_POOL[rng.randi() % WEATHER_POOL.size()],
		"time_of_day_hours": snappedf(rng.randf_range(5.5, 22.0), 0.5),
		"insertion_pos": [0.0, 0.0, 0.0],
		"exfil_pos": [-18.0, 0.0, -8.0],
		"exfil_radius_m": 6.5,
		"recommended_weapons": ["mr762_talon", "s90_whisper", "p9c_kestrel"],
	}

	var patrol_count: int = 3 if not ("radar_destroyed" in known_flags) else 2
	var spawns: Array[Dictionary] = [
		{"npc_id": "contract_hvt", "role": "COUNTER_SNIPER" if ("vanguard_officer_down" in known_flags) else "PATROL", "pos": [0.0, 0.0, -82.0]},
	]
	if patrol_count >= 2:
		spawns.append({"npc_id": "contract_radio", "role": "RADIO_OPERATOR", "pos": [6.0, 0.0, -56.0]})
	if patrol_count >= 3:
		spawns.append({"npc_id": "contract_flanker", "role": "PATROL", "pos": [-6.0, 0.0, -54.0]})
	d["squad_spawns"] = spawns

	var objs: Array[Dictionary] = []
	var exfil_deps: Array[String] = []
	if archetype == Archetype.HVT_ELIMINATION:
		d["title"] = "Contract: High-Value Target Sweep #%d" % absi(seed_val)
		objs.append({
			"id": "contract_elim_hvt",
			"title": "Eliminate Contract HVT Officer",
			"kind": "eliminate_target",
			"priority": "primary",
			"target_key": "contract_hvt",
			"required_count": 1,
			"require_headshot": false,
			"consequence_flag": "contract_hvt_cleared",
		})
		exfil_deps.append("contract_elim_hvt")
	elif archetype == Archetype.HARDWARE_SABOTAGE:
		d["title"] = "Contract: Vanguard Radar Disruption #%d" % absi(seed_val)
		objs.append({
			"id": "contract_destroy_radar",
			"title": "Destroy Vanguard Telemetry Dish",
			"kind": "destroy_hitzone",
			"priority": "primary",
			"target_key": "ObjectiveRadarDish_HitZone",
			"required_count": 1,
			"consequence_flag": "radar_destroyed",
		})
		exfil_deps.append("contract_destroy_radar")
	else:
		d["title"] = "Contract: Ghost Comms Intrusion #%d" % absi(seed_val)
		objs.append({
			"id": "contract_steal_comms",
			"title": "Extract Cipher Terminal Without Detection",
			"kind": "interact_object",
			"priority": "primary",
			"target_key": "OutpostCommsInteractable",
			"required_count": 1,
			"consequence_flag": "comms_compromised",
		})
		exfil_deps.append("contract_steal_comms")

	objs.append({
		"id": "contract_ghost_bonus",
		"title": "Complete Without Triggering Open Combat (Bonus)",
		"kind": "stealth_ghost",
		"priority": "bonus",
		"target_key": "Combat",
		"required_count": 1,
		"consequence_flag": "ghost_extract",
	})
	objs.append({
		"id": "contract_exfil",
		"title": "Extract to West Ridge Extraction Point",
		"kind": "reach_exfil",
		"priority": "primary",
		"target_key": "exfil_zone",
		"required_count": 1,
		"zone_radius_m": 6.5,
		"world_pos": [-18.0, 0.0, -8.0],
		"unlocks_on_objectives": exfil_deps,
		"consequence_flag": "exfil_clean",
	})
	d["objectives"] = objs
	return MissionSpec.from_dict(d)
