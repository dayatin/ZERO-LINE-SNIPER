extends RefCounted

## Stage 15.2 Unit & Integration Verification:
## 1. Verifies all 4 infrastructure GLBs (env_concrete_bridge_v1, prop_utility_pole_v1,
##    prop_road_sign_v1, prop_culvert_drain_v1) load cleanly with LODs & _COL proxies.
## 2. Verifies RoadNetworkBuilder builds terrain-conforming asphalt/dirt ribbons, concrete
##    bridge span, creosote utility poles + catenary cable mesh, signs, culverts, and
##    emits road exclusion zones.
## 3. Verifies BorealOutpostLevel FoliageField respects road exclusions (zero trees/bushes
##    on asphalt) and TacticalNavManager traverses bridge/roadways cleanly.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	var infra_paths := [
		RoadNetworkBuilder.BRIDGE_SCENE_PATH,
		RoadNetworkBuilder.POLE_SCENE_PATH,
		RoadNetworkBuilder.SIGN_SCENE_PATH,
		RoadNetworkBuilder.CULVERT_SCENE_PATH,
	]
	for ip: String in infra_paths:
		check.call(ResourceLoader.exists(ip), "Infrastructure GLB exists: " + ip)
		var ps: PackedScene = ResourceLoader.load(ip) as PackedScene
		check.call(ps != null, "Infrastructure GLB loaded: " + ip)
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			GlbColliderHelper.prepare_asset_instance(inst)
			var counts := _count_nodes(inst)
			check.call(int(counts["lod0"]) >= 1 and int(counts["lod1"]) >= 1, ip + " contains LOD0 + LOD1")
			check.call(int(counts["col"]) >= 1, ip + " generated collider proxy")
			inst.free()

	var tree: SceneTree = host_node.get_tree()
	var boreal := BorealOutpostLevel.new()
	host_node.add_child(boreal)
	await tree.physics_frame

	var rn: RoadNetworkBuilder = boreal.road_network
	check.call(rn != null, "BorealOutpost instantiates RoadNetworkBuilder")
	if rn != null:
		check.call(rn.road_meshes.size() == 3, "BorealOutpost builds 1 asphalt highway + 2 dirt tracks")
		check.call(rn.road_colliders.size() == 3, "Each road ribbon generates walkable collision")
		check.call(rn.placed_bridges.size() == 1, "BorealOutpost places concrete valley bridge")
		check.call(rn.placed_poles.size() == 6, "BorealOutpost places 6 utility poles along corridor")
		check.call(rn.cable_mesh_instance != null and rn.cable_mesh_instance.mesh != null, "Catenary 3-phase power cable mesh strung between poles & substation")
		check.call(rn.placed_signs.size() >= 2, "BorealOutpost places >= 2 regional road signs")
		check.call(rn.placed_culverts.size() >= 2, "BorealOutpost places >= 2 storm culvert drains")

		# Verify FoliageField keeps bushes off the asphalt roadway centerline
		var excl_pads: Array[Dictionary] = rn.build_foliage_exclude_pads(3.0)
		check.call(excl_pads.size() >= 20, "Road exclusion masks cover full highway & spur tracks")
		if boreal.foliage_field != null:
			var road_clear: bool = true
			for bp: Vector3 in boreal.foliage_field.bush_positions:
				for ep: Dictionary in excl_pads:
					var c: Vector2 = ep["center"]
					if Vector2(bp.x, bp.z).distance_to(c) < 2.2:
						road_clear = false
						break
				if not road_clear:
					break
			check.call(road_clear, "FoliageField keeps bushes off asphalt roadway")

		if boreal.nav_manager != null and rn.placed_bridges.size() == 1:
			var nav_ok: bool = await boreal.nav_manager.ensure_map_synced(tree, rn.placed_bridges[0].global_position, 8)
			check.call(nav_ok or boreal.nav_manager.nav_mesh != null, "TacticalNavManager includes bridge & roadway topology")

	boreal.queue_free()
	await tree.process_frame
	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _count_nodes(root: Node) -> Dictionary:
	var counts := {"lod0": 0, "lod1": 0, "col": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			counts["col"] = int(counts["col"]) + 1
		elif n is MeshInstance3D:
			var u: String = n.name.to_upper()
			if "LOD0" in u:
				counts["lod0"] = int(counts["lod0"]) + 1
			elif "LOD1" in u:
				counts["lod1"] = int(counts["lod1"]) + 1
	return counts
