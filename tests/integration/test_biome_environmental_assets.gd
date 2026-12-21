extends RefCounted

## Integration tests for Subphase P30.5:
## Verifies prop_coastal_basalt_boulder_v1, prop_arid_scrub_v1, and prop_snowdrift_berm_v1
## GLB imports (LOD0-LOD2 + _COL) and batched 1-draw-call MultiMeshInstance3D scatter
## integration inside CoastalHarborLevel, AridCanyonLevel, and SubarcticFortressLevel.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P30.5 biome environmental assets test"]}

	var tree: SceneTree = host.get_tree()
	var specs := [
		{"path": "res://assets/props/prop_coastal_basalt_boulder_v1.glb", "name": "CoastalBasaltBoulder"},
		{"path": "res://assets/props/prop_arid_scrub_v1.glb", "name": "AridScrub"},
		{"path": "res://assets/props/prop_snowdrift_berm_v1.glb", "name": "SnowdriftBerm"},
	]
	for spec: Dictionary in specs:
		var path: String = str(spec["path"])
		if not ResourceLoader.exists(path):
			failed += 1
			errors.append("Missing P30.5 asset: " + path)
			continue
		var packed := ResourceLoader.load(path) as PackedScene
		var inst := packed.instantiate() as Node3D
		host.add_child(inst)
		GlbColliderHelper.prepare_asset_instance(inst)
		await tree.process_frame
		var l0: bool = false
		var l1: bool = false
		var l2: bool = false
		var col: bool = false
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for ch: Node in n.get_children():
				stack.append(ch)
			if n is StaticBody3D:
				col = true
			elif n is MeshInstance3D:
				var up: String = n.name.to_upper()
				if "LOD0" in up:
					l0 = true
				elif "LOD1" in up:
					l1 = true
				elif "LOD2" in up:
					l2 = true
		if l0 and l1 and l2 and col:
			passed += 1
		else:
			failed += 1
			errors.append("Asset %s missing LOD0/LOD1/LOD2/COL (%s/%s/%s/%s)" % [spec["name"], str(l0), str(l1), str(l2), str(col)])
		inst.queue_free()
		await tree.process_frame

	# Verify CoastalHarborLevel basalt boulders MultiMesh
	var harbor := CoastalHarborLevel.new()
	harbor.name = "P305HarborCheck"
	host.add_child(harbor)
	await tree.process_frame
	if harbor.basalt_boulders_mm != null and harbor.basalt_boulders_mm.multimesh != null and harbor.basalt_boulders_mm.multimesh.instance_count == 22:
		passed += 1
	else:
		failed += 1
		errors.append("CoastalHarborLevel missing 22-instance basalt_boulders_mm")
	harbor.queue_free()
	await tree.process_frame

	# Verify AridCanyonLevel arid scrub MultiMesh
	var canyon := AridCanyonLevel.new()
	canyon.name = "P305CanyonCheck"
	host.add_child(canyon)
	await tree.process_frame
	if canyon.arid_scrub_mm != null and canyon.arid_scrub_mm.multimesh != null and canyon.arid_scrub_mm.multimesh.instance_count == 42:
		passed += 1
	else:
		failed += 1
		errors.append("AridCanyonLevel missing 42-instance arid_scrub_mm")
	canyon.queue_free()
	await tree.process_frame

	# Verify SubarcticFortressLevel snowdrift berms MultiMesh
	var fortress := SubarcticFortressLevel.new()
	fortress.name = "P305FortressCheck"
	host.add_child(fortress)
	await tree.process_frame
	if fortress.snowdrift_berms_mm != null and fortress.snowdrift_berms_mm.multimesh != null and fortress.snowdrift_berms_mm.multimesh.instance_count == 18:
		passed += 1
	else:
		failed += 1
		errors.append("SubarcticFortressLevel missing 18-instance snowdrift_berms_mm")
	fortress.queue_free()
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
