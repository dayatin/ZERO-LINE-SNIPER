extends RefCounted

## Stage 14.2 Unit & SceneTree Verification:
## 1. Verifies all 4 undergrowth Blender GLBs (prop_grass_clump_v1, prop_fern_cluster_v1,
##    prop_alpine_bush_v1, prop_ground_debris_v1) contain LOD0/LOD1/LOD2 + _COL geometry.
## 2. Verifies FoliageField MultiMesh batching with INSTANCE_CUSTOM botanical tinting,
##    slope/moisture placement filtering (zero underwater blades, clear shooting lanes).
## 3. Verifies StealthCamouflageEvaluator grants enhanced bush/fern concealment for crouch/prone.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	var kits := [
		{"path": FoliageField.GRASS_CLUMP_PATH, "min_surf": 1},
		{"path": FoliageField.FERN_CLUSTER_PATH, "min_surf": 2},
		{"path": FoliageField.ALPINE_BUSH_PATH, "min_surf": 2},
		{"path": FoliageField.GROUND_DEBRIS_PATH, "min_surf": 3},
	]
	for k: Dictionary in kits:
		var p: String = str(k["path"])
		check.call(ResourceLoader.exists(p), "Undergrowth GLB exists: " + p)
		var ps: PackedScene = ResourceLoader.load(p) as PackedScene
		check.call(ps != null, "Undergrowth GLB loaded: " + p)
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			GlbColliderHelper.prepare_asset_instance(inst)
			var info := _inspect_kit(inst)
			check.call(int(info["lod0"]) >= 1, p + " has LOD0")
			check.call(int(info["lod1"]) >= 1, p + " has LOD1")
			check.call(int(info["lod2"]) >= 1, p + " has LOD2")
			check.call(int(info["col"]) >= 1, p + " has COL proxy")
			check.call(int(info["max_surf"]) >= int(k["min_surf"]), p + " preserves botanical material slots")
			inst.free()

	var tree: SceneTree = host_node.get_tree()
	var boreal := BorealOutpostLevel.new()
	host_node.add_child(boreal)
	await tree.physics_frame

	var ff: FoliageField = boreal.foliage_field
	check.call(ff != null, "BorealOutpost creates FoliageField")
	if ff != null:
		check.call(ff.clump_count >= 340, "BorealOutpost grass batch populated (>= 340): %d" % ff.clump_count)
		check.call(ff.fern_count >= 55, "BorealOutpost ferns populated (>= 55): %d" % ff.fern_count)
		check.call(ff.bush_count >= 30, "BorealOutpost alpine bushes populated (>= 30): %d" % ff.bush_count)
		check.call(ff.debris_count >= 75, "BorealOutpost ground debris populated (>= 75): %d" % ff.debris_count)
		check.call(ff.undergrowth_multimeshes.size() == 3, "Undergrowth uses 3 MultiMeshInstance3D batches")
		check.call(ff.multimesh_instance.multimesh.use_custom_data, "Grass MultiMesh uses INSTANCE_CUSTOM tint")

		var tarn_c: Vector2 = BorealOutpostLevel.TARN_BASIN_XZ
		var dry_ok: bool = true
		for gp: Vector3 in ff.grass_positions:
			if Vector2(gp.x, gp.z).distance_to(tarn_c) < 8.5:
				dry_ok = false
				break
		for bp: Vector3 in ff.bush_positions:
			if Vector2(bp.x, bp.z).distance_to(tarn_c) < 8.5:
				dry_ok = false
				break
		check.call(dry_ok, "Grass and bushes stay strictly clear of Alpine Tarn basin")

		if not ff.bush_positions.is_empty():
			var sample_bush: Vector3 = ff.bush_positions[0]
			var cov_stand: float = StealthCamouflageEvaluator.measure_foliage_concealment(sample_bush, ff, PlayerController.Stance.STANDING)
			var cov_crouch: float = StealthCamouflageEvaluator.measure_foliage_concealment(sample_bush, ff, PlayerController.Stance.CROUCHING)
			var cov_prone: float = StealthCamouflageEvaluator.measure_foliage_concealment(sample_bush, ff, PlayerController.Stance.PRONE)
			var cov_open: float = StealthCamouflageEvaluator.measure_foliage_concealment(Vector3(0.0, 2.0, -45.0), ff, PlayerController.Stance.PRONE)
			check.call(cov_stand >= 0.20, "Bush offers partial standing silhouette breakup: %.2f" % cov_stand)
			check.call(cov_crouch >= 0.55, "Bush grants heavy crouching concealment: %.2f" % cov_crouch)
			check.call(cov_prone >= 0.70, "Bush grants maximum prone concealment: %.2f" % cov_prone)
			check.call(cov_open < 0.05, "Cleared outpost pad grants zero foliage concealment: %.2f" % cov_open)

	boreal.queue_free()
	await tree.process_frame

	var pg := ProvingGroundLevel.new()
	host_node.add_child(pg)
	await tree.physics_frame
	if pg.foliage_field != null:
		check.call(pg.foliage_field.bush_count >= 18, "ProvingGround perimeter bushes populated (>= 18)")
		var range_lane_clear: bool = true
		var bad_detail := ""
		for bp: Vector3 in pg.foliage_field.bush_positions:
			if absf(bp.x) < 19.5:
				range_lane_clear = false
				bad_detail = "bush=" + str(bp)
				break
		for gp: Vector3 in pg.foliage_field.grass_positions:
			if absf(gp.x) < 19.5:
				range_lane_clear = false
				bad_detail = "grass=" + str(gp)
				break
		check.call(range_lane_clear, "ProvingGround firing lanes |X| < 19.5m stay unobstructed by grass/bushes: " + bad_detail)
	pg.queue_free()
	await tree.process_frame

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _inspect_kit(root: Node) -> Dictionary:
	var counts := {"lod0": 0, "lod1": 0, "lod2": 0, "col": 0, "max_surf": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			counts["col"] = int(counts["col"]) + 1
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var u: String = mi.name.to_upper()
			if mi.mesh != null:
				counts["max_surf"] = maxi(int(counts["max_surf"]), mi.mesh.get_surface_count())
			if "LOD0" in u:
				counts["lod0"] = int(counts["lod0"]) + 1
			elif "LOD1" in u:
				counts["lod1"] = int(counts["lod1"]) + 1
			elif "LOD2" in u:
				counts["lod2"] = int(counts["lod2"]) + 1
	return counts
