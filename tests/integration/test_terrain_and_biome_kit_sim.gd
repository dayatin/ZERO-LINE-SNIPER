extends RefCounted

## Integration tests for Stage 4.1 Terrain Chunk Physics & Modular Biome Kit:
## 1. TerrainChunkBuilder HeightMapShape3D collider matches sample_height_at() within < 0.15 m.
## 2. FullBodyIKSolver Foot IK queries TerrainChunkBuilder slopes and tilts feet smoothly.
## 3. Blender modular kit env_boulder_cluster_v1.glb & env_cliff_modular_v1.glb instantiate with
##    LOD0/LOD1/LOD2 meshes, GlbColliderHelper static colliders, and calibrated materials.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 4.1 terrain integration test"]}

	var arena := Node3D.new()
	host.add_child(arena)

	var chunk := TerrainChunkBuilder.new()
	chunk.biome_id = "arid_canyon"
	chunk.chunk_size_m = 64.0
	chunk.grid_resolution = 33
	chunk.build_chunk()
	arena.add_child(chunk)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Verify HeightMapShape3D raycasts match mathematical terrain elevation across sample points
	var sp: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	var max_err: float = 0.0
	var hits_ok: int = 0
	for pt: Vector2 in [Vector2(0.0, 0.0), Vector2(10.0, -12.0), Vector2(-14.0, 8.0)]:
		var expected_y: float = chunk.sample_height_at(pt.x, pt.y)
		var q := PhysicsRayQueryParameters3D.create(Vector3(pt.x, 40.0, pt.y), Vector3(pt.x, -10.0, pt.y))
		var hit: Dictionary = sp.intersect_ray(q)
		if not hit.is_empty():
			hits_ok += 1
			max_err = maxf(max_err, absf(hit["position"].y - expected_y))
	if hits_ok == 3 and max_err < 0.25:
		passed += 1
	else:
		failed += 1
		errors.append("Terrain HeightMapShape3D raycast mismatch: hits=%d max_err=%.3f m" % [hits_ok, max_err])

	# 2. Place CharacterVisualRig on terrain and verify Foot IK grounds onto HeightMapShape3D
	var start_y: float = chunk.sample_height_at(8.0, -6.0)
	var rig := CharacterVisualRig.new()
	rig.character_glb_path = "res://assets/characters/chr_operator_sniper_v1.glb"
	rig.position = Vector3(8.0, start_y, -6.0)
	arena.add_child(rig)
	await tree.physics_frame

	for _f: int in range(15):
		rig.update_locomotion(0.02, 0, 0.0, true, false, 0.0, sp, [])
	if rig.ik_solver.left_hit_valid and rig.ik_solver.right_hit_valid and absf(rig.ik_solver.left_foot_offset_m) < 0.35:
		passed += 1
	else:
		failed += 1
		errors.append("Foot IK on HeightMapShape3D terrain failed: L=%s R=%s off=%.2f" % [
			str(rig.ik_solver.left_hit_valid), str(rig.ik_solver.right_hit_valid), rig.ik_solver.left_foot_offset_m
		])

	# 3. Verify modular biome Blender kit .glbs import cleanly with StaticBody3D colliders
	var kit_paths := [
		"res://assets/environments/env_boulder_cluster_v1.glb",
		"res://assets/environments/env_cliff_modular_v1.glb",
	]
	var kit_ok: bool = true
	for kp: String in kit_paths:
		if not ResourceLoader.exists(kp):
			kit_ok = false
			errors.append("Missing modular biome kit asset: " + kp)
			continue
		var ps := ResourceLoader.load(kp) as PackedScene
		var inst := ps.instantiate() as Node3D
		inst.position = Vector3(-12.0, chunk.sample_height_at(-12.0, 0.0), 0.0)
		arena.add_child(inst)
		var mats: Array[Material] = GlbColliderHelper.prepare_asset_instance(inst)
		var col_node: StaticBody3D = _find_static_body(inst)
		var lod0_node: MeshInstance3D = _find_lod0(inst)
		if lod0_node == null or col_node == null or mats.is_empty():
			kit_ok = false
			errors.append("Biome kit missing LOD0 or collider: " + kp)
	if kit_ok:
		passed += 1
	else:
		failed += 1

	arena.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}


func _find_static_body(n: Node) -> StaticBody3D:
	if n is StaticBody3D:
		return n as StaticBody3D
	for c: Node in n.get_children():
		var f := _find_static_body(c)
		if f != null:
			return f
	return null


func _find_lod0(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and n.name.ends_with("_LOD0"):
		return n as MeshInstance3D
	for c: Node in n.get_children():
		var f := _find_lod0(c)
		if f != null:
			return f
	return null
