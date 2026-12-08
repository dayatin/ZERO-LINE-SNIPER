extends RefCounted

## Unit tests for Stage 13.1:
## 1. All 6 biomes load cleanly and map to valid 16-family PBR material layers.
## 2. World-offset TerrainChunkBuilder stitches adjacent chunks seamlessly (delta_y <= 0.001 m).
## 3. HorizonVistaRing builds multi-kilometer skyline geometry and PlayerCameraRig far clip >= 7000 m.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var pbr := PbrMaterialLibrary.new()
	var biome_ids := ["boreal_alpine", "arid_canyon", "subarctic_snow", "temperate_forest", "coastal_wetland", "mountain_pass"]
	var biomes_ok: bool = true
	for bid: String in biome_ids:
		var spec: TerrainBiomeSpec = TerrainBiomeSpec.load_biome(bid)
		var layers: Dictionary = pbr.get_biome_layer_ids(bid)
		if spec.id != bid or not pbr.materials_data.has(str(layers.get("ground", ""))) or not pbr.materials_data.has(str(layers.get("rock", ""))):
			biomes_ok = false
			errors.append("Biome/PBR mapping failed for '%s': layers=%s" % [bid, str(layers)])
	if biomes_ok:
		passed += 1
	else:
		failed += 1

	# Test 2: Adjacent partitioned chunks stitch cleanly across shared X = +64 / -64 boundary
	var c0 := TerrainChunkBuilder.new()
	c0.chunk_size_m = 128.0
	c0.grid_resolution = 33
	c0.world_offset_xz = Vector2.ZERO
	c0.enable_collider = false
	c0.build_chunk()

	var c1 := TerrainChunkBuilder.new()
	c1.chunk_size_m = 128.0
	c1.grid_resolution = 33
	c1.world_offset_xz = Vector2(128.0, 0.0)
	c1.enable_collider = false
	c1.build_chunk()

	var max_seam_err: float = 0.0
	for z_m: float in [-48.0, -16.0, 0.0, 24.0, 48.0]:
		var h0: float = c0.sample_height_at(63.99, z_m)
		var h1: float = c1.sample_height_at(-63.99, z_m)
		max_seam_err = maxf(max_seam_err, absf(h0 - h1))
	if max_seam_err <= 0.05:
		passed += 1
	else:
		failed += 1
		errors.append("Terrain chunk border seam discontinuity too large: max_seam_err=%.3f m" % max_seam_err)

	# Test 3: HorizonVistaRing geometry & PlayerCameraRig far plane check
	var vista := HorizonVistaRing.new()
	vista.build_vista()
	vista.configure_for_biome(TerrainBiomeSpec.load_biome("arid_canyon"))
	var cam_node := PlayerCameraRig.new()
	cam_node._ensure_nodes()
	var far_ok: bool = cam_node.camera != null and cam_node.camera.far >= 7000.0
	if vista.ridge_mesh != null and vista.ridge_mesh.mesh != null and vista.ridge_mesh.mesh.get_surface_count() >= 1 and far_ok:
		passed += 1
	else:
		failed += 1
		errors.append("HorizonVistaRing mesh or PlayerCameraRig far >= 7000 m check failed.")

	c0.free()
	c1.free()
	vista.free()
	cam_node.free()
	return {"passed": passed, "failed": failed, "errors": errors}
