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
			"min_surfaces": 5,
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
		var surfs: int = lod0.mesh.get_surface_count() if (lod0 != null and lod0.mesh != null) else 0

		if skel_res.get("ok", false) and lod0 != null and lod1 != null and lod2 != null and surfs >= int(spec["min_surfaces"]):
			passed += 1
		else:
			failed += 1
			errors.append("Character %s validation failed (skel=%s surfs=%d lods=%s/%s/%s)" % [
				prefix, str(skel_res), surfs, str(lod0 != null), str(lod1 != null), str(lod2 != null)
			])

		inst.queue_free()
		await tree.process_frame

	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
