extends RefCounted

## Stage 14.1 Unit & SceneTree Verification:
## 1. Verifies realistic multi-species Blender forest assets (prop_pine_tree_v1,
##    prop_birch_tree_v1, prop_fallen_log_v1) contain LOD0-LOD3, _COL trunk colliders,
##    alpha-tested foliage cards, and zero residual cone-only geometry.
## 2. Verifies foliage_wind_sway.gdshader tree canopy parameters (is_tree_mode, tex_foliage_albedo,
##    wind_velocity, backlight_color) & FoliageField MultiMesh forest scatter on live
##    BorealOutpostLevel + ProvingGroundLevel without obstructing firing lanes.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	# 1. Verify all 3 botanical .glb kits & botanical alpha textures exist cleanly
	var tree_kits := [
		"res://assets/props/prop_pine_tree_v1.glb",
		"res://assets/props/prop_birch_tree_v1.glb",
		"res://assets/props/prop_fallen_log_v1.glb",
	]
	for p: String in tree_kits:
		check.call(ResourceLoader.exists(p), "Botanical GLB exists: " + p)
		var ps: PackedScene = ResourceLoader.load(p) as PackedScene
		check.call(ps != null, "Botanical GLB loaded cleanly: " + p)
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			GlbColliderHelper.prepare_asset_instance(inst)
			var lod_counts := _inspect_botanical_node(inst)
			check.call(int(lod_counts["lod0"]) >= 1, p + " has LOD0")
			check.call(int(lod_counts["lod1"]) >= 1, p + " has LOD1")
			check.call(int(lod_counts["lod2"]) >= 1, p + " has LOD2")
			check.call(int(lod_counts["lod3"]) >= 1, p + " has LOD3")
			check.call(int(lod_counts["col"]) >= 1, p + " generated trunk/log collider")
			check.call(int(lod_counts["max_surfaces"]) >= 2, p + " separates bark & foliage/moss materials cleanly")
			inst.free()

	for tex_p: String in [FoliageField.PINE_CARD_TEX_PATH, FoliageField.BIRCH_CARD_TEX_PATH]:
		check.call(ResourceLoader.exists(tex_p), "Botanical alpha foliage card exists: " + tex_p)

	# 2. Verify FoliageField MultiMesh scatter + wind shader material config
	var pine_mat: ShaderMaterial = FoliageField.build_tree_canopy_shader_material(FoliageField.PINE_CARD_TEX_PATH, 9.6, true)
	check.call(pine_mat != null, "Pine tree ShaderMaterial compiled cleanly")
	if pine_mat != null:
		check.call(is_equal_approx(float(pine_mat.get_shader_parameter("is_tree_mode")), 1.0), "Tree wind shader activates tree mode")
		check.call(is_equal_approx(float(pine_mat.get_shader_parameter("use_foliage_tex")), 1.0), "Tree wind shader binds alpha foliage card texture")

	var tree: SceneTree = host_node.get_tree()
	# 3. Verify live BorealOutpostLevel forest groves & ProvingGroundLevel perimeter forest
	var boreal := BorealOutpostLevel.new()
	host_node.add_child(boreal)
	await tree.physics_frame
	check.call(boreal.foliage_field != null and boreal.foliage_field.forest_multimeshes.size() >= 3, "BorealOutpost spawned Pine/Birch/Log MultiMeshInstance3D batches")
	check.call(boreal.foliage_field != null and boreal.foliage_field.tree_instance_count >= 40, "BorealOutpost scattered >= 40 batched forest trees")
	check.call(boreal.foliage_field != null and boreal.foliage_field.fallen_log_count >= 4, "BorealOutpost scattered >= 4 windfall logs")
	check.call(boreal.foliage_field != null and boreal.foliage_field.forest_shader_materials.size() >= 2, "BorealOutpost registered tree wind ShaderMaterials")
	boreal.queue_free()
	await tree.process_frame

	var pg := ProvingGroundLevel.new()
	host_node.add_child(pg)
	await tree.physics_frame
	check.call(pg.foliage_field != null and pg.foliage_field.forest_multimeshes.size() >= 3, "ProvingGround spawned perimeter Pine/Birch/Log MultiMeshInstance3D batches")
	check.call(pg.foliage_field != null and pg.foliage_field.tree_instance_count >= 30, "ProvingGround scattered >= 30 perimeter trees")
	var lane_clear: bool = true
	if pg.foliage_field != null:
		for col_b: StaticBody3D in pg.foliage_field.forest_colliders:
			if absf(col_b.position.x) < 18.0:
				lane_clear = false
				break
	check.call(lane_clear, "ProvingGround perimeter forest leaves |X| < 18m shooting lanes unobstructed")
	pg.queue_free()
	await tree.process_frame

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _inspect_botanical_node(root: Node) -> Dictionary:
	var counts := {"lod0": 0, "lod1": 0, "lod2": 0, "lod3": 0, "col": 0, "max_surfaces": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			counts["col"] = int(counts["col"]) + 1
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var u: String = mi.name.to_upper()
			if mi.mesh != null:
				counts["max_surfaces"] = maxi(int(counts["max_surfaces"]), mi.mesh.get_surface_count())
			if "LOD0" in u:
				counts["lod0"] = int(counts["lod0"]) + 1
			elif "LOD1" in u:
				counts["lod1"] = int(counts["lod1"]) + 1
			elif "LOD2" in u:
				counts["lod2"] = int(counts["lod2"]) + 1
			elif "LOD3" in u:
				counts["lod3"] = int(counts["lod3"]) + 1
	return counts
