extends RefCounted

## Integration tests for Subphase P30.4:
## Verifies env_subarctic_bunker_v1.glb (LOD0-LOD2 + multi-part non-blocking _COL),
## SubarcticFortressLevel reinforced bunker & InteriorExposureZone blending,
## and CoastalHarborLevel lighthouse observation gallery InteriorExposureZone.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P30.4 bunker/lighthouse interior tests"]}

	var tree: SceneTree = host.get_tree()

	# 1. Verify env_subarctic_bunker_v1.glb loads with LOD0/LOD1/LOD2 and >= 5 non-blocking _COL StaticBody3D hulls
	var bunker_path := "res://assets/environments/env_subarctic_bunker_v1.glb"
	if ResourceLoader.exists(bunker_path):
		var packed := ResourceLoader.load(bunker_path) as PackedScene
		var inst := packed.instantiate() as Node3D
		host.add_child(inst)
		GlbColliderHelper.prepare_asset_instance(inst)
		await tree.process_frame
		var lod0_ok: bool = false
		var lod1_ok: bool = false
		var lod2_ok: bool = false
		var col_bodies: int = 0
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for ch: Node in n.get_children():
				stack.append(ch)
			if n is StaticBody3D:
				col_bodies += 1
			elif n is MeshInstance3D:
				var u: String = n.name.to_upper()
				if "LOD0" in u:
					lod0_ok = true
				elif "LOD1" in u:
					lod1_ok = true
				elif "LOD2" in u:
					lod2_ok = true
		if lod0_ok and lod1_ok and lod2_ok and col_bodies >= 5:
			passed += 1
		else:
			failed += 1
			errors.append("env_subarctic_bunker_v1 missing LODs or multi-part non-blocking colliders (bodies=%d)" % col_bodies)
		inst.queue_free()
		await tree.process_frame
	else:
		failed += 1
		errors.append("Missing env_subarctic_bunker_v1.glb")

	# 2. Verify SubarcticFortressLevel uses env_subarctic_bunker_v1 and exposes SubarcticBunkerInteriorZone
	var fortress := SubarcticFortressLevel.new()
	fortress.name = "P304FortressCheck"
	host.add_child(fortress)
	await tree.process_frame
	if SubarcticFortressLevel.OUTPOST_SCENE_PATH == bunker_path and fortress.outpost_node != null and fortress.bunker_interior_zone != null:
		passed += 1
	else:
		failed += 1
		errors.append("SubarcticFortressLevel missing env_subarctic_bunker_v1 or bunker_interior_zone")

	if fortress.bunker_interior_zone != null:
		var inside_pos: Vector3 = fortress.bunker_interior_zone.position
		var outside_pos: Vector3 = inside_pos + Vector3(0.0, 0.0, 18.0)
		var b_in: float = fortress.bunker_interior_zone.evaluate_blend_at(inside_pos)
		var b_out: float = fortress.bunker_interior_zone.evaluate_blend_at(outside_pos)
		if b_in >= 0.95 and b_out <= 0.05:
			passed += 1
		else:
			failed += 1
			errors.append("SubarcticBunkerInteriorZone blend mismatch (in=%.2f out=%.2f)" % [b_in, b_out])
	fortress.queue_free()
	await tree.process_frame

	# 3. Verify CoastalHarborLevel exposes HarborLighthouseGalleryZone
	var harbor := CoastalHarborLevel.new()
	harbor.name = "P304HarborCheck"
	host.add_child(harbor)
	await tree.process_frame
	if harbor.lighthouse_gallery_zone != null and harbor.lighthouse_gallery_zone.zone_id == "harbor_lighthouse_gallery":
		var g_in: float = harbor.lighthouse_gallery_zone.evaluate_blend_at(harbor.lighthouse_gallery_zone.position)
		if g_in >= 0.95:
			passed += 1
		else:
			failed += 1
			errors.append("HarborLighthouseGalleryZone interior blend failed (%.2f)" % g_in)
	else:
		failed += 1
		errors.append("CoastalHarborLevel missing lighthouse_gallery_zone")
	harbor.queue_free()
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
