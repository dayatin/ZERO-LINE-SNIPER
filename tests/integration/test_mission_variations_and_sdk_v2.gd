extends RefCounted

## Integration tests for P35.2 — Data-driven mission variations, replay modifiers,
## and schema v2 extensible content SDK validation.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s (%s)" % [label, detail])


func run_tests() -> Dictionary:
	# 1. Load real base mission contract
	var raw_json: String = FileAccess.get_file_as_string("res://data/missions/op_frostline_relay.json")
	var parsed: Variant = JSON.parse_string(raw_json)
	_check(typeof(parsed) == TYPE_DICTIONARY, "load_base_mission_json", "expected dictionary")
	var base_spec: MissionSpec = MissionSpec.from_dict(parsed as Dictionary)

	# 2. Seed determinism vs. divergence + immutability
	var v_a: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 4242)
	var v_b: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 4242)
	var v_c: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 9193)
	_check(bool(v_a.get("ok", false)) and bool(v_b.get("ok", false)) and bool(v_c.get("ok", false)), "variation_generation_valid", str(v_a.get("errors", [])))
	var sa: Dictionary = v_a["summary"] as Dictionary
	var sb: Dictionary = v_b["summary"] as Dictionary
	var sc: Dictionary = v_c["summary"] as Dictionary
	_check(sa == sb, "same_seed_deterministic", "%s != %s" % [str(sa), str(sb)])
	_check(sa != sc or bool(sa["secondary_recon_added"]) != bool(sc["secondary_recon_added"]), "different_seeds_diverge", "%s vs %s" % [str(sa), str(sc)])
	_check(base_spec.schema_version == 1, "base_spec_not_mutated", "schema=%d" % base_spec.schema_version)

	# 3. Replay modifiers multipliers, deduplication, flags & wind scaling
	var mod_res: Dictionary = MissionVariationGenerator.compute_modifier_rewards(["HIGH_GUSTS", "SINGLE_LIFE", "high_gusts"], 200, 100)
	_check(bool(mod_res["ok"]) and (mod_res["applied_ids"] as Array).size() == 2, "modifiers_deduped", str(mod_res))
	_check(is_equal_approx(float(mod_res["xp_multiplier"]), 1.95) and int(mod_res["adjusted_xp"]) == 390, "modifier_xp_math", str(mod_res))
	_check(int((mod_res["flags"] as Dictionary).get("lives_override", 0)) == 1, "single_life_flag_set", str(mod_res))
	var v_gust: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 4242, ["HIGH_GUSTS"])
	_check(float((v_gust["summary"] as Dictionary)["wind_speed_override_mps"]) > float(sa["wind_speed_override_mps"]) * 1.7, "high_gusts_scales_wind", "%s vs %s" % [str(v_gust["summary"]), str(sa)])

	var bad_mod: Dictionary = MissionVariationGenerator.generate_variation(base_spec, 4242, ["GOD_MODE"])
	_check(not bool(bad_mod["ok"]), "unknown_modifier_rejected", str(bad_mod))

	# 4. Schema v2 extensible content packs (mission, weapon, biome)
	var m_pack: Dictionary = (parsed as Dictionary).duplicate(true)
	m_pack["schema_version"] = 2
	m_pack["content_type"] = "mission"
	m_pack["scene_path"] = "res://scenes/subarctic_fortress.tscn"
	m_pack["biome_id"] = "subarctic_snow"
	m_pack["replay_modifiers"] = ["IRON_OPTICS", "NO_HUD_WIND"]
	var m_val: Dictionary = ModScenarioValidator.validate_content_pack(m_pack)
	_check(bool(m_val["ok"]), "schema_v2_mission_subarctic_accepted", str(m_val.get("errors", [])))

	var w_ok: Dictionary = ModScenarioValidator.validate_content_pack({
		"schema_version": 2,
		"content_type": "weapon",
		"id": "mod_tundra_338",
		"display_name": "Tundra .338 LM",
		"muzzle_velocity_mps": 905.0,
		"magazine_capacity": 5,
	})
	_check(bool(w_ok["ok"]), "schema_v2_weapon_accepted", str(w_ok.get("errors", [])))

	var b_ok: Dictionary = ModScenarioValidator.validate_content_pack({
		"schema_version": 2,
		"content_type": "biome",
		"id": "volcanic_highlands",
		"base_temperature_c": 4.0,
		"weather_pool": ["clear_day", "overcast_mist"],
	})
	_check(bool(b_ok["ok"]), "schema_v2_biome_accepted", str(b_ok.get("errors", [])))

	# 5. Security & bounds rejections
	var bad_sec: Dictionary = ModScenarioValidator.validate_content_pack({
		"schema_version": 2,
		"content_type": "weapon",
		"id": "../evil.gd",
		"display_name": "OS.execute",
		"muzzle_velocity_mps": 9999.0,
		"magazine_capacity": 500,
	})
	_check(not bool(bad_sec["ok"]) and (bad_sec["errors"] as Array).size() >= 3, "schema_v2_security_and_bounds_rejected", str(bad_sec))

	var bad_mod_pack: Dictionary = m_pack.duplicate(true)
	bad_mod_pack["replay_modifiers"] = ["UNKNOWN_MOD"]
	_check(not bool(ModScenarioValidator.validate_content_pack(bad_mod_pack)["ok"]), "schema_v2_unknown_modifier_rejected", "expected failure")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
