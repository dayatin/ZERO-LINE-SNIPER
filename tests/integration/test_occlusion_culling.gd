extends RefCounted

## Integration tests for Subphase P31.3:
## Verifies native occlusion culling is enabled in ProjectSettings,
## OcclusionCullerBuilder generates conservative BoxOccluder3D proxies,
## and BorealOutpostLevel / SubarcticFortressLevel / CoastalHarborLevel deploy occluders.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P31.3 occlusion culling test"]}

	var occ_enabled: bool = bool(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false))
	if occ_enabled:
		passed += 1
	else:
		failed += 1
		errors.append("rendering/occlusion_culling/use_occlusion_culling is not enabled in project.godot")

	var tree: SceneTree = host.get_tree()
	var specs := [
		{"cls": BorealOutpostLevel, "min_occ": 4, "name": "BorealOutpostLevel"},
		{"cls": SubarcticFortressLevel, "min_occ": 1, "name": "SubarcticFortressLevel"},
		{"cls": CoastalHarborLevel, "min_occ": 4, "name": "CoastalHarborLevel"},
	]
	for spec: Dictionary in specs:
		var lvl: Node3D = (spec["cls"] as Script).new() as Node3D
		lvl.name = "P313OccCheck_" + str(spec["name"])
		host.add_child(lvl)
		await tree.process_frame
		var culler: OcclusionCullerBuilder = lvl.get("occlusion_culler") as OcclusionCullerBuilder
		if culler != null and culler.get_occluder_count() >= int(spec["min_occ"]):
			passed += 1
		else:
			failed += 1
			errors.append("%s occlusion_culler count %d < %d" % [spec["name"], culler.get_occluder_count() if culler != null else -1, int(spec["min_occ"])])
		lvl.queue_free()
		await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
