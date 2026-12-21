extends RefCounted

## Integration tests for Subphase P31.2:
## Verifies WorldLodAndStreamingController native visibility_range culling scaled by
## QualityAdapter tier, telemetry reporting, and live registration across all 4 campaign biomes.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P31.2 HLOD visibility tests"]}

	var tree: SceneTree = host.get_tree()

	# 1. Verify tier-scaled visibility_range_end and fade mode
	var ctrl := WorldLodAndStreamingController.new()
	host.add_child(ctrl)
	var geo := MeshInstance3D.new()
	host.add_child(geo)
	ctrl.register_visibility_node(geo, 200.0, 20.0)
	ctrl.apply_quality_tier(int(QualityAdapter.Tier.ULTRA))
	var ultra_end: float = geo.visibility_range_end
	ctrl.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var mobile_end: float = geo.visibility_range_end
	var telem: Dictionary = ctrl.get_visibility_telemetry()
	if (
		is_equal_approx(ultra_end, 270.0)
		and is_equal_approx(mobile_end, 90.0)
		and geo.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		and int(telem.get("visibility_managed", 0)) == 1
	):
		passed += 1
	else:
		failed += 1
		errors.append("Visibility range tier scaling failed (ultra=%.1f mobile=%.1f telem=%s)" % [ultra_end, mobile_end, str(telem)])
	geo.queue_free()
	ctrl.queue_free()
	await tree.process_frame

	# 2. Verify campaign levels register visibility-managed scatter nodes
	var level_specs := [
		{"cls": BorealOutpostLevel, "min_vis": 2, "name": "BorealOutpostLevel"},
		{"cls": CoastalHarborLevel, "min_vis": 1, "name": "CoastalHarborLevel"},
		{"cls": AridCanyonLevel, "min_vis": 1, "name": "AridCanyonLevel"},
		{"cls": SubarcticFortressLevel, "min_vis": 1, "name": "SubarcticFortressLevel"},
	]
	for spec: Dictionary in level_specs:
		var lvl: Node3D = (spec["cls"] as Script).new() as Node3D
		lvl.name = "P312Check_" + str(spec["name"])
		host.add_child(lvl)
		await tree.process_frame
		var sc: WorldLodAndStreamingController = lvl.get("streaming_controller") as WorldLodAndStreamingController
		if sc != null:
			var lt: Dictionary = sc.get_visibility_telemetry()
			if int(lt.get("visibility_managed", 0)) >= int(spec["min_vis"]):
				passed += 1
			else:
				failed += 1
				errors.append("%s registered %d visibility nodes (< %d)" % [spec["name"], int(lt.get("visibility_managed", 0)), int(spec["min_vis"])])
		else:
			failed += 1
			errors.append("%s missing streaming_controller" % str(spec["name"]))
		lvl.queue_free()
		await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
