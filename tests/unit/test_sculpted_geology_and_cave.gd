extends RefCounted

## Stage 13.2 Unit & Live SceneTree Verification:
## Verifies sculpted cliffs, boulders, walkable cave overhang, and riverbank scree
## (LOD0-LOD3, _COL StaticBody3D proxies, cave interior walkability/headroom,
## and live BorealOutpostLevel + WorldLodAndStreamingController integration).


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []

	var assert_ok := func(cond: bool, label: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(label)

	# 1. Verify all 4 geological .glb kits expose LOD0-LOD3 & _COL colliders cleanly
	var kits := [
		"res://assets/environments/env_cliff_modular_v1.glb",
		"res://assets/environments/env_boulder_cluster_v1.glb",
		"res://assets/environments/env_cave_overhang_v1.glb",
		"res://assets/environments/env_riverbank_scree_v1.glb",
	]
	for kit_path: String in kits:
		assert_ok.call(ResourceLoader.exists(kit_path), "Geological GLB exists: " + kit_path)
		var packed: PackedScene = ResourceLoader.load(kit_path) as PackedScene
		assert_ok.call(packed != null, "Loaded PackedScene: " + kit_path)
		if packed == null:
			continue
		var inst: Node3D = packed.instantiate() as Node3D
		GlbColliderHelper.prepare_asset_instance(inst)
		var counts: Dictionary = _count_lod_and_col(inst)
		assert_ok.call(int(counts.get("lod0", 0)) >= 1, kit_path + " has LOD0")
		assert_ok.call(int(counts.get("lod1", 0)) >= 1, kit_path + " has LOD1")
		assert_ok.call(int(counts.get("lod2", 0)) >= 1, kit_path + " has LOD2")
		assert_ok.call(int(counts.get("lod3", 0)) >= 1, kit_path + " has LOD3")
		assert_ok.call(int(counts.get("col_bodies", 0)) >= 1, kit_path + " generated StaticBody3D _COL")
		assert_ok.call(bool(counts.get("lod0_visible", false)), kit_path + " LOD0 visible by default")
		assert_ok.call(bool(counts.get("higher_lods_hidden", false)), kit_path + " LOD1-3 & _COL hidden")
		inst.free()

	# 2. Verify WorldLodAndStreamingController switches smoothly across LOD0 -> LOD1 -> LOD2 -> LOD3
	var stream := WorldLodAndStreamingController.new()
	var cliff_scene: PackedScene = ResourceLoader.load("res://assets/environments/env_cliff_modular_v1.glb") as PackedScene
	var cliff_inst: Node3D = cliff_scene.instantiate() as Node3D
	GlbColliderHelper.prepare_asset_instance(cliff_inst)
	stream.add_child(cliff_inst)
	stream.register_lod_instance(cliff_inst, 30.0, 70.0, 120.0)
	stream.update_streaming(Vector3(0.0, 0.0, 15.0))
	assert_ok.call(stream.lod_entries[0].active_lod == 0, "Cliff LOD0 at 15m")
	stream.update_streaming(Vector3(0.0, 0.0, 45.0))
	assert_ok.call(stream.lod_entries[0].active_lod == 1, "Cliff LOD1 at 45m")
	stream.update_streaming(Vector3(0.0, 0.0, 85.0))
	assert_ok.call(stream.lod_entries[0].active_lod == 2, "Cliff LOD2 at 85m")
	stream.update_streaming(Vector3(0.0, 0.0, 145.0))
	assert_ok.call(stream.lod_entries[0].active_lod == 3, "Cliff LOD3 at 145m")
	stream.free()

	# 3. Verify live BorealOutpostLevel integration, PBR slot binding, and walkable cave headroom
	var tree: SceneTree = host_node.get_tree()
	var level := BorealOutpostLevel.new()
	host_node.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	assert_ok.call(level.placed_cliffs.size() >= 6, "BorealOutpost placed >= 6 sculpted cliffs")
	assert_ok.call(level.placed_boulders.size() >= 7, "BorealOutpost placed >= 7 sculpted boulder clusters")
	assert_ok.call(level.placed_caves.size() >= 1, "BorealOutpost placed walkable cave overhang")
	assert_ok.call(level.placed_scree.size() >= 4, "BorealOutpost placed riverbank scree clusters")
	assert_ok.call(level.cave_interior_zone != null and level.cave_interior_zone.zone_id == "boreal_rock_cave", "Cave InteriorExposureZone registered")

	var cave_pos: Vector3 = level.get_cave_overhang_interior_pos()
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var down_q := PhysicsRayQueryParameters3D.create(cave_pos + Vector3(0.0, 1.0, 0.0), cave_pos + Vector3(0.0, -3.0, 0.0))
	var down_hit: Dictionary = space.intersect_ray(down_q)
	assert_ok.call(not down_hit.is_empty(), "Cave interior has solid terrain floor collider")
	var up_q := PhysicsRayQueryParameters3D.create(cave_pos + Vector3(0.0, 0.4, 0.0), cave_pos + Vector3(0.0, 2.2, 0.0))
	var up_hit: Dictionary = space.intersect_ray(up_q)
	assert_ok.call(up_hit.is_empty(), "Cave interior has unobstructed >= 2.2m standing headroom")
	var roof_q := PhysicsRayQueryParameters3D.create(cave_pos + Vector3(0.0, 0.4, 0.0), cave_pos + Vector3(0.0, 6.0, 0.0))
	var roof_hit: Dictionary = space.intersect_ray(roof_q)
	assert_ok.call(not roof_hit.is_empty(), "Cave interior has overhead rock roof collider above standing height")

	level.queue_free()
	await tree.process_frame
	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _count_lod_and_col(root: Node) -> Dictionary:
	var out := {"lod0": 0, "lod1": 0, "lod2": 0, "lod3": 0, "col_bodies": 0, "lod0_visible": true, "higher_lods_hidden": true}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			out["col_bodies"] = int(out["col_bodies"]) + 1
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var u: String = mi.name.to_upper()
			if "COL" in u or "LOD1" in u or "LOD2" in u or "LOD3" in u:
				if mi.visible:
					out["higher_lods_hidden"] = false
			if "LOD0" in u:
				out["lod0"] = int(out["lod0"]) + 1
				if not mi.visible:
					out["lod0_visible"] = false
			elif "LOD1" in u:
				out["lod1"] = int(out["lod1"]) + 1
			elif "LOD2" in u:
				out["lod2"] = int(out["lod2"]) + 1
			elif "LOD3" in u:
				out["lod3"] = int(out["lod3"]) + 1
	return out
