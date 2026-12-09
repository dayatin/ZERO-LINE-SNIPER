extends RefCounted

## Integration Tests for Subphase 25.4 — Third Playable Campaign Biome
## (Coastal Fjord Harbor / Op Cold Tide, Blender Maritime GLBs, Sea-Gale Wind,
## Destructible Radar & Fuel Depot Objectives, Exfil Unlock & Teardown).


func _assert(cond: bool, msg: String, fails: Array[String]) -> void:
	if not cond:
		fails.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var fails: Array[String] = []

	var t1 := _test_coastal_data_specs_and_pbr_assets()
	passed += int(t1["passed"])
	fails.append_array(t1["fails"])

	var t2 := await _test_coastal_harbor_level_and_objectives(host)
	passed += int(t2["passed"])
	fails.append_array(t2["fails"])

	return {"passed": passed, "failed": fails.size(), "errors": fails}


func _test_coastal_data_specs_and_pbr_assets() -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var biome := TerrainBiomeSpec.load_biome("coastal_harbor")
	_assert(biome != null and biome.id == "coastal_harbor", "coastal_harbor.json must load cleanly", f)
	if biome != null:
		_assert(is_equal_approx(biome.altitude_m, 18.0) and biome.humidity_pct >= 80.0, "coastal_harbor must have sea-level humid climate", f)

	var mdb := MissionDatabase.new()
	var mres: Dictionary = mdb.load_all()
	_assert(bool(mres.get("ok", false)), "MissionDatabase load_all failed: %s" % str(mres.get("errors", [])), f)
	var op_cold := mdb.get_mission("op_cold_tide")
	_assert(op_cold != null and op_cold.biome_id == "coastal_harbor", "op_cold_tide.json must register with coastal_harbor biome", f)

	var brief := BriefingSpec.load_for_mission("op_cold_tide")
	_assert(brief != null and brief.insertion_windows.size() >= 2 and brief.recon_pois.size() >= 3, "op_cold_tide briefing must load windows and POIs", f)

	_assert(FileAccess.file_exists("res://data/cinematics/establishing_coastal_harbor.json"), "establishing_coastal_harbor.json must exist", f)
	for glb_path: String in [CoastalHarborLevel.PIER_SCENE_PATH, CoastalHarborLevel.LIGHTHOUSE_SCENE_PATH, CoastalHarborLevel.CONTAINER_SCENE_PATH]:
		_assert(ResourceLoader.exists(glb_path), "Synced coastal GLB missing in game/: " + glb_path, f)

	var pbr := PbrMaterialLibrary.new()
	var coastal_layers: Dictionary = pbr.get_biome_layer_ids("coastal_harbor")
	_assert(str(coastal_layers.get("rock", "")) == "mat_coastal_basalt", "coastal_harbor biome layer must reference mat_coastal_basalt", f)

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_coastal_harbor_level_and_objectives(host: Node) -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var player := PlayerController.new()
	host.add_child(player)
	var mgr := MissionManager.new()
	host.add_child(mgr)
	var director := SceneDirector.new()

	var sw_res: Dictionary = director.switch_level(host, "coastal_harbor", player, mgr, "op_cold_tide")
	_assert(bool(sw_res.get("ok", false)), "SceneDirector switch_level to coastal_harbor failed: %s" % str(sw_res), f)
	_assert(bool(sw_res.get("mission_started", false)), "op_cold_tide should start cleanly on coastal_harbor", f)
	_assert(bool(sw_res.get("garrison_spawned", false)), "Coastal garrison should spawn on mission start", f)

	var ch: CoastalHarborLevel = director.coastal_harbor_ref
	_assert(ch != null, "SceneDirector coastal_harbor_ref must be populated", f)
	if ch != null:
		_assert(ch.pier_node != null and ch.lighthouse_node != null, "CoastalHarborLevel must instantiate Pier and Lighthouse GLBs", f)
		_assert(ch.placed_containers.size() >= 4, "CoastalHarborLevel must place shipping container cover", f)
		_assert(ch.water_body_controller != null, "CoastalHarborLevel must build FjordInletWater basin", f)
		_assert(ch.garrison_agents.size() >= 4, "op_cold_tide must spawn 4 harbor garrison agents", f)
		_assert(ch.radar_hit_zone != null and ch.fuel_hit_zone != null, "CoastalHarborLevel must provide destructible Radar & Fuel HitZoneTargets", f)

		# Verify sea-gale wind corridor speed delta
		var bay_wind: Vector3 = ch.projectile_manager.solver.wind_field.sample_wind_at(Vector3(0.0, 6.0, -140.0), false)
		_assert(bay_wind.length() >= 8.0, "HarborChannelGale_140m corridor should boost channel wind >= 8.0 m/s", f)

		# Verify coastal reeds ghillie outperforms arid multicam in coastal_harbor
		var c_vis: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(PlayerController.Stance.CROUCHING, 0.0, "coastal_reeds_ghillie", "coastal_harbor", 0.0, 1.0, 0.0, 1.0)
		var a_vis: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(PlayerController.Stance.CROUCHING, 0.0, "arid_multicam", "coastal_harbor", 0.0, 1.0, 0.0, 1.0)
		_assert(float(c_vis["visibility_score"]) < float(a_vis["visibility_score"]) * 0.65, "coastal_reeds_ghillie should outperform arid_multicam in coastal_harbor", f)

		# Destroy both primary sabotage HitZoneTargets & verify Exfil unlocks + beacons appear
		ch.radar_hit_zone.apply_hit(ch.radar_dish_node.position + Vector3(0.0, 1.5, 0.0), 400.0, 12.0)
		ch.fuel_hit_zone.apply_hit(ch.fuel_depot_node.position + Vector3(0.0, 0.6, 0.0), 260.0, 12.0)
		_assert(mgr.get_objective_status("sabotage_harbor_radar") == MissionManager.ObjectiveStatus.COMPLETED, "Destroying CoastalRadarHitZone must complete sabotage_harbor_radar", f)
		_assert(mgr.get_objective_status("destroy_fuel_depot") == MissionManager.ObjectiveStatus.COMPLETED, "Destroying FuelDepotHitZone must complete destroy_fuel_depot", f)
		_assert(mgr.current_state == MissionManager.MissionState.EXFIL_READY, "Completing both sabotage primaries must unlock EXFIL_READY", f)
		_assert(ch.exfil_beacon != null and ch.exfil_beacon.visible, "CoastalExfilBeacon must become visible at EXFIL_READY", f)

		# Advance into Exfil zone (-14, 4) to finish operation
		var ex_y: float = ch.sample_harbor_height_at(-14.0, 4.0)
		mgr.step_mission(0.1, Vector3(-14.0, ex_y, 4.0), true)
		_assert(mgr.current_state == MissionManager.MissionState.COMPLETED, "Reaching exfil zone must complete Operation Cold Tide", f)

	# Verify MainMenu button wiring
	var menu := MainMenuAndPauseController.new()
	menu._build_menu()
	_assert(menu.btn_launch_coastal != null, "MainMenuAndPauseController must include btn_launch_coastal", f)
	menu.free()

	director.unload_active_level(host)
	mgr.queue_free()
	player.queue_free()
	await host.get_tree().process_frame

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}
