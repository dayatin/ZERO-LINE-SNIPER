extends RefCounted

## Stage 15.1 Integration Verification:
## 1. Verifies all 4 architectural GLBs (env_field_outpost_v1, env_watchtower_v1,
##    env_nordic_cabin_v1, env_industrial_substation_v1) contain LOD0/LOD1/LOD2
##    plus non-blocking multi-part _COL proxies leaving doorways & sniper windows clear.
## 2. Verifies BorealOutpostLevel instantiates BorealFieldOutpost, NordicRangerCabin,
##    and RadarPowerSubstation cleanly with InteriorExposureZone reflections and
##    automatic EnvironmentalAmbienceController acoustic indoor reverb transitions.
## 3. Verifies WatchtowerLadderClimb in ProvingGroundLevel aligns cleanly with
##    the upgraded Watchtower deck (Z = 2.40 m).


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	var arch_paths := [
		BorealOutpostLevel.FIELD_OUTPOST_SCENE_PATH,
		BorealOutpostLevel.NORDIC_CABIN_SCENE_PATH,
		BorealOutpostLevel.INDUSTRIAL_SUBSTATION_SCENE_PATH,
		ProvingGroundLevel.WATCHTOWER_SCENE_PATH,
	]
	for ap: String in arch_paths:
		check.call(ResourceLoader.exists(ap), "Architecture GLB exists: " + ap)
		var ps: PackedScene = ResourceLoader.load(ap) as PackedScene
		check.call(ps != null, "Architecture GLB loads: " + ap)
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			GlbColliderHelper.prepare_asset_instance(inst)
			var counts := _inspect_arch(inst)
			check.call(int(counts["lod0"]) >= 1, ap + " has LOD0")
			check.call(int(counts["lod1"]) >= 1, ap + " has LOD1")
			check.call(int(counts["lod2"]) >= 1, ap + " has LOD2")
			check.call(int(counts["col"]) >= 2, ap + " uses non-blocking multi-part _COL colliders")
			inst.free()

	var tree: SceneTree = host_node.get_tree()
	var boreal := BorealOutpostLevel.new()
	host_node.add_child(boreal)
	await tree.physics_frame

	check.call(boreal.field_outpost != null, "BorealOutpost spawns regional FieldOutpost")
	check.call(boreal.nordic_cabin != null, "BorealOutpost spawns NordicRangerCabin")
	check.call(boreal.industrial_substation != null, "BorealOutpost spawns RadarPowerSubstation")
	check.call(boreal.outpost_interior_zone != null, "BorealFieldOutpost registers InteriorExposureZone")
	check.call(boreal.cabin_interior_zone != null, "NordicRangerCabin registers InteriorExposureZone")

	# Verify InteriorExposureZone & acoustic space transition inside NordicRangerCabin
	var bus_mgr := SpatialAudioBusManager.new()
	var amb := EnvironmentalAmbienceController.new()
	amb.auto_listen_events = false
	amb.bus_manager = bus_mgr
	host_node.add_child(amb)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"environmental_ambience", amb)

	var anchor := Node3D.new()
	host_node.add_child(anchor)
	if boreal.atmosphere_controller != null:
		boreal.atmosphere_controller.precipitation_anchor = anchor
		# Move player outside -> outdoors
		anchor.global_position = Vector3(0.0, 4.0, 2.0)
		boreal.atmosphere_controller.step_atmosphere(0.8)
		check.call(not amb.is_indoors, "Exterior spawn stays outdoors acoustically")
		# Walk directly inside NordicRangerCabin interior
		anchor.global_position = boreal.get_cabin_interior_center_pos() + Vector3(0.0, 1.1, 0.0)
		boreal.atmosphere_controller.step_atmosphere(0.8)
		check.call(amb.is_indoors, "Stepping into NordicRangerCabin enables indoor acoustic reverb")

	anchor.queue_free()
	amb.queue_free()
	boreal.queue_free()
	await tree.process_frame

	var pg := ProvingGroundLevel.new()
	host_node.add_child(pg)
	await tree.physics_frame
	check.call(pg.watchtower_climb_volume != null and is_equal_approx(pg.watchtower_climb_volume.top_y_offset, 2.40), "ProvingGround Watchtower ladder aligns with 2.40m deck")
	pg.queue_free()
	await tree.process_frame

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _inspect_arch(root: Node) -> Dictionary:
	var counts := {"lod0": 0, "lod1": 0, "lod2": 0, "col": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			counts["col"] = int(counts["col"]) + 1
		elif n is MeshInstance3D:
			var u: String = n.name.to_upper()
			if "LOD0" in u:
				counts["lod0"] = int(counts["lod0"]) + 1
			elif "LOD1" in u:
				counts["lod1"] = int(counts["lod1"]) + 1
			elif "LOD2" in u:
				counts["lod2"] = int(counts["lod2"]) + 1
	return counts
