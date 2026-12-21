extends RefCounted

## Integration tests for Stage 3.2 Production Character Models:
## Verifies chr_operator_sniper_v1.glb & chr_enemy_rifleman_v1.glb import with
## SkeletonProfileHumanoid (27 bones), LOD0/LOD1/LOD2 skinned MeshInstance3D hierarchy,
## and multiple PBR surfaces (fatigues, rig, helmet, visor/goggles, gear).


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for production character models test"]}

	var specs := [
		{
			"path": "res://assets/characters/chr_operator_sniper_v1.glb",
			"prefix": "OperatorSniper",
			"min_surfaces": 5,
		},
		{
			"path": "res://assets/characters/chr_enemy_rifleman_v1.glb",
			"prefix": "EnemyRifleman",
			"min_surfaces": 6,
		},
		{
			"path": "res://assets/characters/chr_civilian_worker_v1.glb",
			"prefix": "CivilianWorker",
			"min_surfaces": 6,
		},
		{
			"path": "res://assets/characters/chr_counter_sniper_v1.glb",
			"prefix": "CounterSniper",
			"min_surfaces": 6,
		},
	]

	var tree: SceneTree = host.get_tree()
	for spec: Dictionary in specs:
		var path: String = str(spec["path"])
		var prefix: String = str(spec["prefix"])
		if not ResourceLoader.exists(path):
			failed += 1
			errors.append("Missing production character asset: " + path)
			continue

		var packed := ResourceLoader.load(path) as PackedScene
		var inst := packed.instantiate() as Node3D
		host.add_child(inst)
		await tree.process_frame

		var skel: Skeleton3D = HumanoidRigSpec.find_skeleton(inst)
		var skel_res: Dictionary = HumanoidRigSpec.verify_skeleton(skel)
		var lod0 := inst.find_child(prefix + "_LOD0", true, false) as MeshInstance3D
		var lod1 := inst.find_child(prefix + "_LOD1", true, false) as MeshInstance3D
		var lod2 := inst.find_child(prefix + "_LOD2", true, false) as MeshInstance3D
		var lod3 := inst.find_child(prefix + "_LOD3", true, false) as MeshInstance3D
		var surfs: int = lod0.mesh.get_surface_count() if (lod0 != null and lod0.mesh != null) else 0
		var tris: int = 0
		if lod0 != null and lod0.mesh != null:
			for si: int in range(lod0.mesh.get_surface_count()):
				var arrs: Array = lod0.mesh.surface_get_arrays(si)
				if arrs.size() > Mesh.ARRAY_INDEX and arrs[Mesh.ARRAY_INDEX] != null:
					tris += (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var bs_count: int = lod0.get_blend_shape_count() if lod0 != null else 0

		if skel_res.get("ok", false) and lod0 != null and lod1 != null and lod2 != null and lod3 != null and surfs >= int(spec["min_surfaces"]) and tris >= 8000 and bs_count >= 3:
			passed += 1
		else:
			failed += 1
			errors.append("Character %s validation failed (skel=%s surfs=%d tris=%d bs=%d lods=%s/%s/%s/%s)" % [
				prefix, str(skel_res), surfs, tris, bs_count, str(lod0 != null), str(lod1 != null), str(lod2 != null), str(lod3 != null)
			])

		inst.queue_free()
		await tree.process_frame

	# Verify NPC material/skin variation & facial blendshapes on CharacterVisualRig
	var var_a := CharacterVisualRig.new()
	var_a.character_glb_path = "res://assets/characters/chr_civilian_worker_v1.glb"
	var_a.skin_tone_index = 0
	var_a.gear_variant_tint = Color(1.0, 0.96, 0.90)
	host.add_child(var_a)
	var var_b := CharacterVisualRig.new()
	var_b.character_glb_path = "res://assets/characters/chr_civilian_worker_v1.glb"
	var_b.skin_tone_index = 3
	var_b.gear_variant_tint = Color(0.72, 0.86, 0.98)
	host.add_child(var_b)
	await tree.process_frame
	var mat_diff_ok: bool = false
	if var_a.lod0_mesh != null and var_b.lod0_mesh != null:
		for si: int in range(var_a.lod0_mesh.mesh.get_surface_count()):
			var ma := var_a.lod0_mesh.get_surface_override_material(si) as StandardMaterial3D
			var mb := var_b.lod0_mesh.get_surface_override_material(si) as StandardMaterial3D
			if ma != null and mb != null and not ma.albedo_color.is_equal_approx(mb.albedo_color):
				mat_diff_ok = true
				break
	if mat_diff_ok:
		passed += 1
	else:
		failed += 1
		errors.append("CharacterVisualRig NPC skin/fabric variant tinting did not diverge cleanly")
	var_a.queue_free()
	var_b.queue_free()
	await tree.process_frame

	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
