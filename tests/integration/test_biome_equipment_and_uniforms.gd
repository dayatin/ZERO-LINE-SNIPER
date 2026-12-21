extends RefCounted

## Integration tests for Subphase P30.3:
## Verifies prop_maritime_fuel_tank_v1, prop_recon_drone_v1, prop_field_gadget_kit_v1
## GLB imports (LOD0-LOD2 + _COL), CoastalHarborLevel fuel tank objective replacement,
## and CharacterVisualRig biome/faction uniform preset differentiation.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P30.3 equipment/uniform tests"]}

	var tree: SceneTree = host.get_tree()
	var prop_specs := [
		{"path": "res://assets/props/prop_maritime_fuel_tank_v1.glb", "prefix": "MaritimeFuelTank"},
		{"path": "res://assets/props/prop_recon_drone_v1.glb", "prefix": "ReconDrone"},
		{"path": "res://assets/props/prop_field_gadget_kit_v1.glb", "prefix": "FieldGadgetKit"},
	]

	for spec: Dictionary in prop_specs:
		var path: String = str(spec["path"])
		var prefix: String = str(spec["prefix"])
		if not ResourceLoader.exists(path):
			failed += 1
			errors.append("Missing P30.3 asset: " + path)
			continue
		var packed := ResourceLoader.load(path) as PackedScene
		var inst := packed.instantiate() as Node3D
		host.add_child(inst)
		GlbColliderHelper.prepare_asset_instance(inst)
		await tree.process_frame
		var lod0_ok: bool = false
		var lod1_ok: bool = false
		var lod2_ok: bool = false
		var col_ok: bool = false
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for ch: Node in n.get_children():
				stack.append(ch)
			if n is StaticBody3D:
				col_ok = true
			elif n is MeshInstance3D:
				var u: String = n.name.to_upper()
				if "LOD0" in u:
					lod0_ok = true
				elif "LOD1" in u:
					lod1_ok = true
				elif "LOD2" in u:
					lod2_ok = true
				elif "COL" in u:
					col_ok = true
		if lod0_ok and lod1_ok and lod2_ok and col_ok:
			passed += 1
		else:
			failed += 1
			errors.append("P30.3 asset %s missing LOD0/LOD1/LOD2/COL nodes (lod0=%s lod1=%s lod2=%s col=%s)" % [prefix, str(lod0_ok), str(lod1_ok), str(lod2_ok), str(col_ok)])
		inst.queue_free()
		await tree.process_frame

	# Verify CoastalHarborLevel references the dedicated maritime fuel tank asset (no crate proxy)
	if CoastalHarborLevel.FUEL_TANK_SCENE_PATH == "res://assets/props/prop_maritime_fuel_tank_v1.glb":
		passed += 1
	else:
		failed += 1
		errors.append("CoastalHarborLevel.FUEL_TANK_SCENE_PATH does not point to prop_maritime_fuel_tank_v1.glb")

	# Verify CharacterVisualRig biome/faction uniform presets diverge cleanly across biomes
	var rig_arctic := CharacterVisualRig.new()
	rig_arctic.character_glb_path = CharacterVisualRig.CHARACTER_PATHS["counter_sniper"]
	host.add_child(rig_arctic)
	var rig_arid := CharacterVisualRig.new()
	rig_arid.character_glb_path = CharacterVisualRig.CHARACTER_PATHS["counter_sniper"]
	host.add_child(rig_arid)
	await tree.process_frame

	var tint_arctic: Color = rig_arctic.apply_biome_uniform("subarctic_snow", "hostile")
	var tint_arid: Color = rig_arid.apply_biome_uniform("arid_canyon", "hostile")
	var tint_coastal: Color = rig_arid.apply_biome_uniform("coastal_harbor", "operator")
	if not tint_arctic.is_equal_approx(tint_arid) and not tint_arid.is_equal_approx(tint_coastal) and rig_arctic.gear_variant_tint.is_equal_approx(tint_arctic):
		passed += 1
	else:
		failed += 1
		errors.append("Biome uniform presets failed to diverge cleanly across subarctic/arid/coastal")

	rig_arctic.queue_free()
	rig_arid.queue_free()
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
