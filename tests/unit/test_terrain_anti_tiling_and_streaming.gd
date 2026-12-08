extends RefCounted

## Stage 13.3 Unit & Streaming Stress Tests:
## 1. Verifies upgraded terrain_biome_splat.gdshader uniforms (water_level_y, wetness_01, snow_cover_01),
##    and AtmosphereController weather wetness / blizzard snow-cover terrain updates.
## 2. Verifies WorldLodAndStreamingController bounded async chunk activation queue,
##    hysteresis stability across 3 open-world sector crossings, colored AABB HLOD proxies,
##    and p99 <= 16.6 ms streaming step execution under stress.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var record := func(ok: bool, msg: String, stats: Dictionary) -> void:
		if ok:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	var stats := {"passed": 0, "failed": 0}

	# 1. Terrain shader parameters & AtmosphereController weather -> terrain coupling
	var chunk := TerrainChunkBuilder.new()
	chunk.biome_id = "boreal_alpine"
	chunk.chunk_size_m = 64.0
	chunk.grid_resolution = 17
	chunk.build_chunk()
	var tmat: ShaderMaterial = chunk.shader_material
	record.call(tmat != null and tmat.shader != null, "TerrainChunkBuilder bound upgraded terrain shader", stats)
	var uv_param: Variant = tmat.get_shader_parameter("uv_world_scale") if tmat != null else null
	record.call(
		uv_param != null and float(uv_param) > 0.05,
		"Terrain shader exposes positive uv_world_scale",
		stats
	)

	var atmo := AtmosphereController.new()
	if tmat != null:
		atmo.register_terrain_material(tmat)
	atmo.transition_weather("heavy_rain", 0.0)
	var rain_param: Variant = tmat.get_shader_parameter("wetness_01") if tmat != null else null
	var rain_wet: float = float(rain_param) if rain_param != null else 0.0
	record.call(rain_wet > 0.5, "Heavy rain pushes terrain wetness_01 > 0.5 (got %.2f)" % rain_wet, stats)
	atmo.transition_weather("alpine_blizzard", 0.0)
	var snow_param: Variant = tmat.get_shader_parameter("snow_cover_01") if tmat != null else null
	var blizz_snow: float = float(snow_param) if snow_param != null else 0.0
	record.call(blizz_snow > 0.5, "Alpine blizzard pushes terrain snow_cover_01 > 0.5 (got %.2f)" % blizz_snow, stats)
	atmo.free()
	chunk.free()

	# 2. Bounded async chunk streaming + colored HLOD impostors + hysteresis
	var wls := WorldLodAndStreamingController.new()
	wls.max_async_activations_per_step = 1
	var chunk_nodes: Array[Node3D] = []
	for i: int in range(3):
		var c := Node3D.new()
		c.name = "PerimeterChunk_%d" % i
		c.position = Vector3(float(i + 1) * 256.0, 0.0, 0.0)
		wls.add_child(c)
		chunk_nodes.append(c)
		wls.register_async_chunk(c.name, c.position, 180.0, 220.0, c, true)

	# Far excursion unloads all 3 async chunks strictly 1 per update_streaming tick
	wls.update_streaming(Vector3(-900.0, 0.0, 0.0))
	record.call(wls.async_queue_depth() == 2, "Async streaming drained 1 of 3 chunk unloads on step 1", stats)
	record.call(not chunk_nodes[0].visible and chunk_nodes[1].visible, "Only first queued chunk toggled on step 1", stats)
	wls.update_streaming(Vector3(-900.0, 0.0, 0.0))
	wls.update_streaming(Vector3(-900.0, 0.0, 0.0))
	record.call(wls.async_queue_depth() == 0, "Async queue drained completely after 3 bounded steps", stats)
	record.call(not chunk_nodes[1].visible and not chunk_nodes[2].visible, "All 3 distant chunks hidden cleanly", stats)

	# Hysteresis band check around Chunk 0 (center 256m, load 180m, unload 220m): cam at 60m => dist 196m (must remain unloaded!)
	wls.update_streaming(Vector3(60.0, 0.0, 0.0))
	record.call(not chunk_nodes[0].visible, "Async chunk stays unloaded inside [load..unload] hysteresis band", stats)
	wls.update_streaming(Vector3(100.0, 0.0, 0.0)) # dist=156 <= 180 -> queues & loads chunk 0
	record.call(chunk_nodes[0].visible, "Async chunk streams back in cleanly below load_radius_m", stats)

	# Colored HLOD impostor check across Pine + Cliff nodes
	var pine_dummy := Node3D.new()
	pine_dummy.name = "BorealPine_HLODTest"
	var cliff_dummy := Node3D.new()
	cliff_dummy.name = "AlpineCliff_HLODTest"
	wls.add_child(pine_dummy)
	wls.add_child(cliff_dummy)
	var hlod_nodes: Array[Node3D] = [pine_dummy, cliff_dummy]
	var sec_entry: WorldLodAndStreamingController.SectorEntry = wls.register_sector("HlodColorTest", Vector3(0.0, 0.0, 0.0), 40.0, 60.0, hlod_nodes, true)
	record.call(sec_entry.hlod_proxy != null and sec_entry.hlod_proxy.mesh != null, "Sector built colored HLOD proxy mesh", stats)
	if sec_entry.hlod_proxy != null:
		var mat_hlod: StandardMaterial3D = sec_entry.hlod_proxy.material_override as StandardMaterial3D
		record.call(mat_hlod != null and mat_hlod.vertex_color_use_as_albedo, "HLOD proxy uses biome vertex colors", stats)

	# 3. Multi-sector traverse stress loop (OpenWorldDirector + WorldLodAndStreamingController p99 <= 16.6ms)
	var ow := OpenWorldDirector.new()
	ow.auto_listen_events = false
	ow.load_world_sectors()
	ow.bind_world_systems(null, wls, null)
	var step_ms: Array[float] = []
	for step_i: int in range(30):
		var px: float = lerpf(-350.0, 650.0, float(step_i) / 29.0)
		var pz: float = lerpf(-200.0, -780.0, float(step_i) / 29.0)
		var t0: int = Time.get_ticks_usec()
		ow.step_director(Vector3(px, 12.0, pz))
		var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		step_ms.append(dt_ms)
	step_ms.sort()
	var p99_ms: float = step_ms[mini(int(float(step_ms.size()) * 0.99), step_ms.size() - 1)]
	record.call(ow.discovered_sectors.size() >= 2, "Traversed multi-sector open world trajectory (>=2 sectors)", stats)
	record.call(p99_ms <= 16.6, "Streaming step p99 frame time <= 16.6 ms (got %.3f ms)" % p99_ms, stats)

	ow.free()
	wls.free()

	passed = int(stats["passed"])
	failed = int(stats["failed"])
	return {"passed": passed, "failed": failed, "errors": errors}
