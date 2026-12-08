extends RefCounted

## Unit tests for Stage 9.3: ModScenarioValidator security sandbox & schema allowlists,
## sample_night_overwatch.json check, and ScenarioEditorController draft persistence.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Valid official sample scenario vs sandbox attack vectors
	var valid_res: Dictionary = ModScenarioValidator.load_and_validate_file("res://data/mods/sample_night_overwatch.json")
	var trav_res: Dictionary = ModScenarioValidator.load_and_validate_file("res://data/mods/../secret.json")
	var script_inj: Dictionary = ModScenarioValidator.validate_json_text('{"schema_version":1,"id":"x","title":"bad","biome_id":"boreal_alpine","scene_path":"res://evil.gd","weather_id":"clear_day","squad_spawns":[{"npc_id":"a","role":"PATROL","pos":[0,0,0]}],"objectives":[{"id":"o1","title":"o","kind":"reach_exfil","priority":"primary","target_key":"e"}]}')
	var over_bounds: Dictionary = ModScenarioValidator.validate_json_text('{"schema_version":1,"id":"x","title":"far","biome_id":"boreal_alpine","scene_path":"res://scenes/boreal_outpost.tscn","weather_id":"clear_day","squad_spawns":[{"npc_id":"a","role":"PATROL","pos":[5000,0,0]}],"objectives":[{"id":"o1","title":"o","kind":"reach_exfil","priority":"primary","target_key":"e"}]}')

	if (
		bool(valid_res.get("ok", false))
		and not bool(trav_res.get("ok", true))
		and not bool(script_inj.get("ok", true))
		and not bool(over_bounds.get("ok", true))
	):
		passed += 1
	else:
		failed += 1
		errors.append("ModScenarioValidator allowlists or sandbox security blocks failed")

	# 2. ScenarioEditorController mutations + SHA-256 StorageAdapter save/reload
	var ed := ScenarioEditorController.new()
	ed.set_weather_and_time("heavy_rain", 18.0)
	ed.set_primary_objective_preset("eliminate_hvt")
	var add_res: Dictionary = ed.add_squad_spawn("COUNTER_SNIPER", Vector3(2.0, 0.0, -76.0))
	var storage := StorageAdapter.new("user://test_9_3_mod")
	var save_res: Dictionary = ed.validate_and_save(storage, "mod_slot_test")

	var ed2 := ScenarioEditorController.new()
	var load_res: Dictionary = ed2.load_from_storage(storage, "mod_slot_test")
	var spec2 := load_res.get("spec", null) as MissionSpec
	if (
		bool(add_res.get("ok", false))
		and bool(save_res.get("ok", false))
		and bool(load_res.get("ok", false))
		and spec2 != null
		and spec2.weather_id == "heavy_rain"
		and spec2.squad_spawns.size() == 3
	):
		passed += 1
	else:
		failed += 1
		errors.append("ScenarioEditorController mutations or StorageAdapter save/reload failed")

	return {"passed": passed, "failed": failed, "errors": errors}
