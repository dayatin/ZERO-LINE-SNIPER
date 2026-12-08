extends RefCounted

## Integration tests for Stage 4.3 PBR Terrain Splatting & Biome Texture Binding:
## 1. TerrainChunkBuilder binds all 9 PBR textures (ground/rock/peak x albedo/orm/normal)
##    for boreal_alpine, arid_canyon, and subarctic_snow biomes with use_pbr_textures=1.0.
## 2. StandardMaterial3D MeshInstance3D props using PbrMaterialLibrary render cleanly
##    in a live SceneTree without leaks or null uniforms.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for PBR terrain integration test"]}

	var arena := Node3D.new()
	host.add_child(arena)
	var tree: SceneTree = host.get_tree()

	var all_biomes_ok: bool = true
	for b_id: String in ["boreal_alpine", "arid_canyon", "subarctic_snow"]:
		var chunk := TerrainChunkBuilder.new()
		chunk.biome_id = b_id
		chunk.chunk_size_m = 48.0
		chunk.grid_resolution = 17
		arena.add_child(chunk)
		var sm: ShaderMaterial = chunk.shader_material
		if sm == null or float(sm.get_shader_parameter("use_pbr_textures")) < 0.99:
			all_biomes_ok = false
			errors.append("Biome %s failed to bind PBR textures" % b_id)
			continue
		for slot: String in ["ground", "rock", "peak"]:
			for kind: String in ["albedo", "orm", "normal"]:
				if sm.get_shader_parameter("tex_%s_%s" % [slot, kind]) == null:
					all_biomes_ok = false
					errors.append("Null shader parameter tex_%s_%s on biome %s" % [slot, kind, b_id])
	if all_biomes_ok:
		passed += 1
	else:
		failed += 1

	# Verify StandardMaterial3D mesh rendering binding
	var lib := PbrMaterialLibrary.new()
	var cube := MeshInstance3D.new()
	cube.mesh = BoxMesh.new()
	cube.material_override = lib.get_standard_material("mat_cast_concrete")
	arena.add_child(cube)
	await tree.process_frame
	if cube.material_override != null and (cube.material_override as StandardMaterial3D).albedo_texture != null:
		passed += 1
	else:
		failed += 1
		errors.append("StandardMaterial3D mesh binding failed")

	arena.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
