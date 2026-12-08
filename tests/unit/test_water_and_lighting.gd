extends RefCounted

## Unit & SceneTree tests for Stage 12.3 WaterBodyController, carved terrain basins,
## realistic_water.gdshader uniform sync, layer-2 ballistic water surface, and splash VFX mapping.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host_node == null:
		return {"passed": 0, "failed": 1, "errors": ["Missing host_node for water test suite."]}

	# Test 1: WaterBodyController creates lake basin + river ribbon with ballistic layer 2 & water metadata
	var wbc := WaterBodyController.new()
	host_node.add_child(wbc)
	var lake: MeshInstance3D = wbc.create_lake_basin("TestTarn", Vector3(0.0, 2.0, -20.0), Vector2(14.0, 14.0))
	var river: MeshInstance3D = wbc.create_river_ribbon("TestStream", [Vector3(-10, 2, -5), Vector3(-4, 2, -12), Vector3(0, 2, -20)], 4.5)
	if (
		lake != null
		and river != null
		and wbc.water_material != null
		and wbc.water_colliders.size() == 1
		and wbc.water_colliders[0].collision_layer == 2
		and str(wbc.water_colliders[0].get_meta("ballistic_material", "")) == "water"
		and wbc.is_point_over_water(Vector3(0.0, 2.0, -20.0))
		and not wbc.is_point_over_water(Vector3(40.0, 2.0, 0.0))
	):
		passed += 1
	else:
		failed += 1
		errors.append("WaterBodyController lake/river generation or layer-2 ballistic metadata check failed.")

	# Test 2: Atmosphere wind/daylight syncs into realistic_water shader uniforms cleanly
	var atmo := AtmosphereController.new()
	atmo.base_wind_mps = Vector3(7.0, 0.0, 0.0)
	atmo.solar_elevation_deg = 42.0
	wbc.sync_with_atmosphere(atmo)
	var wind_u: float = float(wbc.water_material.get_shader_parameter("wind_strength"))
	if wind_u >= 1.8 and wbc.collect_materials().size() == 1:
		passed += 1
	else:
		failed += 1
		errors.append("WaterBodyController atmosphere sync failed: wind_u=%.2f" % wind_u)

	# Test 3: ImpactVfxManager maps 'water' ballistic surface to 'water_splash' preset + terrain basin carve
	var tb := TerrainChunkBuilder.new()
	tb.chunk_size_m = 64.0
	tb.grid_resolution = 33
	tb.add_water_basin(Vector2(0.0, 0.0), 4.0, 8.0, 2.0)
	tb.build_chunk()
	var center_h: float = tb.sample_height_at(0.0, 0.0)
	var bank_h: float = tb.sample_height_at(12.0, 0.0)
	var splash_ok: bool = str(ImpactVfxManager.SURFACE_PRESET_MAP.get("water", "")) == "water_splash" and ImpactVfxManager.PRESET_CONFIGS.has("water_splash")
	if splash_ok and center_h < bank_h:
		passed += 1
	else:
		failed += 1
		errors.append("Water splash preset or basin carve failed: center=%.2f bank=%.2f splash=%s" % [center_h, bank_h, str(splash_ok)])

	atmo.free()
	tb.free()
	wbc.queue_free()
	await host_node.get_tree().process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
