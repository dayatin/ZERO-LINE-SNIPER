extends RefCounted

## Integration test for Stage 3.1 Character Production Pipeline & Skeleton3D Spec:
## Verifies res://assets/characters/chr_humanoid_ref_v1.glb imports cleanly as a
## Godot Skeleton3D passing HumanoidRigSpec (27 bones, socket hierarchy, 1.68 m eye line).


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for character rig spec test"]}

	var path := "res://assets/characters/chr_humanoid_ref_v1.glb"
	if not ResourceLoader.exists(path):
		return {"passed": 0, "failed": 1, "errors": ["Missing chr_humanoid_ref_v1.glb"]}

	var packed := ResourceLoader.load(path) as PackedScene
	var inst := packed.instantiate() as Node3D
	host.add_child(inst)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	var skel: Skeleton3D = HumanoidRigSpec.find_skeleton(inst)
	var res: Dictionary = HumanoidRigSpec.verify_skeleton(skel)
	if res.get("ok", false) and int(res.get("bone_count", 0)) >= 27:
		passed += 1
	else:
		failed += 1
		errors.append("chr_humanoid_ref_v1 Skeleton3D validation failed: %s" % str(res))

	# Verify LOD0 and LOD1 skinned MeshInstance3D nodes exist under Skeleton3D
	var lod0 := inst.find_child("HumanoidRef_LOD0", true, false) as MeshInstance3D
	var lod1 := inst.find_child("HumanoidRef_LOD1", true, false) as MeshInstance3D
	if lod0 != null and lod1 != null and lod0.mesh != null and lod1.mesh != null:
		passed += 1
	else:
		failed += 1
		errors.append("Missing LOD0 or LOD1 skinned MeshInstance3D on chr_humanoid_ref_v1.glb")

	inst.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
