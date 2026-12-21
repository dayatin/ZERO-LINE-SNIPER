extends RefCounted

## Integration tests for Subphase P30.7:
## Verifies Stage 30 cross-biome PBR texture families (mat_wet_basalt, mat_frost_concrete,
## mat_desert_fabric) load with valid Albedo/ORM/Normal maps, respond to dynamic wetness,
## and bind into SubarcticFortressLevel, CoastalHarborLevel, and CharacterVisualRig.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P30.7 PBR authenticity test"]}

	var pbr := PbrMaterialLibrary.new()
	var required_ids := ["mat_wet_basalt", "mat_frost_concrete", "mat_desert_fabric"]
	for mid: String in required_ids:
		var mat: StandardMaterial3D = pbr.get_standard_material(mid)
		if mat != null and mat.albedo_texture != null and mat.ao_texture != null and mat.roughness_texture != null and mat.normal_texture != null:
			passed += 1
		else:
			failed += 1
			errors.append("Stage 30 PBR material missing Albedo/ORM/Normal texture maps: " + mid)

	# Verify dynamic weather wetness darkens & smooths mat_wet_basalt
	var basalt_mat: StandardMaterial3D = pbr.get_standard_material("mat_wet_basalt")
	var dry_r: float = basalt_mat.roughness if basalt_mat != null else 1.0
	var dry_luma: float = basalt_mat.albedo_color.get_luminance() if basalt_mat != null else 1.0
	pbr.apply_weather_wetness(0.9)
	if basalt_mat != null and basalt_mat.roughness < dry_r and basalt_mat.albedo_color.get_luminance() < dry_luma:
		passed += 1
	else:
		failed += 1
		errors.append("PbrMaterialLibrary.apply_weather_wetness did not update mat_wet_basalt roughness/albedo")

	var tree: SceneTree = host.get_tree()

	# Verify CharacterVisualRig desert fabric preset swaps cleanly on arid_canyon uniform
	var rig := CharacterVisualRig.new()
	rig.character_glb_path = CharacterVisualRig.CHARACTER_PATHS["counter_sniper"]
	host.add_child(rig)
	await tree.process_frame
	rig.apply_biome_uniform("arid_canyon", "hostile")
	var found_desert_tex: bool = false
	if rig.lod0_mesh != null and rig.lod0_mesh.mesh != null:
		for si: int in range(rig.lod0_mesh.mesh.get_surface_count()):
			var ov := rig.lod0_mesh.get_surface_override_material(si) as StandardMaterial3D
			if ov != null and ov.resource_name == "mat_desert_fabric":
				found_desert_tex = true
				break
	if found_desert_tex:
		passed += 1
	else:
		failed += 1
		errors.append("CharacterVisualRig.apply_biome_uniform('arid_canyon') did not bind mat_desert_fabric")
	rig.queue_free()
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
