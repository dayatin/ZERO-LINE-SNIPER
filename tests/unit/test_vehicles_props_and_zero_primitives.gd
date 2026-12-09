extends RefCounted


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var tree: SceneTree = host_node.get_tree()

	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	# 1. Automated Zero-Primitive Audit across ALL runtime scripts under res://
	var forbidden := ["BoxMesh", "CylinderMesh", "PlaneMesh", "QuadMesh", "SphereMesh", "PrismMesh", "CapsuleMesh"]
	var gd_files: Array[String] = []
	_collect_gd_files("res://", gd_files)
	if gd_files.is_empty():
		for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if arg.begins_with("--tests-root="):
				_collect_gd_files(arg.substr("--tests-root=".length()).path_join("game"), gd_files)
	check.call(gd_files.size() >= 50, "Zero-primitive audit scanned >= 50 runtime GDScript files")
	var offenders: Array[String] = []
	for path: String in gd_files:
		var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
		if fa == null:
			continue
		var txt: String = fa.get_as_text()
		fa.close()
		# Strip single-line doc comments cleanly so comments documenting removal don't false-positive
		var lines: PackedStringArray = txt.split("\n")
		for line_idx: int in range(lines.size()):
			var line: String = lines[line_idx].strip_edges()
			if line.begins_with("#"):
				continue
			for prim: String in forbidden:
				if line.contains(prim):
					offenders.append("%s:%d (%s)" % [path, line_idx + 1, prim])
	check.call(offenders.is_empty(), "Zero runtime placeholder primitives in game/ scripts (found=%s)" % str(offenders))

	# 2. Verify utility truck GLB + separate wheel pivots + LOD0-LOD2 + _COL
	var truck_ps: PackedScene = load("res://assets/props/prop_utility_truck_v1.glb") as PackedScene
	check.call(truck_ps != null, "prop_utility_truck_v1.glb loads cleanly")
	if truck_ps != null:
		var t_inst: Node3D = truck_ps.instantiate() as Node3D
		host_node.add_child(t_inst)
		GlbColliderHelper.prepare_asset_instance(t_inst)
		var info: Dictionary = _inspect_tree(t_inst)
		check.call(int(info["wheel_count"]) == 4, "Utility truck exports 4 independent wheel objects for Stage 17 traffic")
		check.call(int(info["lod1"]) >= 1 and int(info["lod2"]) >= 1, "Utility truck exports LOD1 & LOD2 hierarchy")
		check.call(int(info["col"]) >= 1, "Utility truck generates StaticBody3D compound collision")
		t_inst.queue_free()

	# 3. Verify storytelling & upgraded props GLBs
	var prop_paths := [
		"res://assets/props/prop_supply_crates_v1.glb",
		"res://assets/props/prop_fuel_drum_v1.glb",
		"res://assets/props/prop_sandbag_wall_v1.glb",
		"res://assets/props/prop_ammo_case_v1.glb",
		"res://assets/props/prop_concrete_barrier_v1.glb",
		"res://assets/props/prop_range_bench_v1.glb",
	]
	for pp: String in prop_paths:
		var ps: PackedScene = load(pp) as PackedScene
		check.call(ps != null, "Storytelling prop loads: %s" % pp.get_file())
		if ps != null:
			var p_inst: Node3D = ps.instantiate() as Node3D
			host_node.add_child(p_inst)
			GlbColliderHelper.prepare_asset_instance(p_inst)
			var pi: Dictionary = _inspect_tree(p_inst)
			check.call(int(pi["lod0"]) >= 1 and int(pi["lod1"]) >= 1 and int(pi["col"]) >= 1, "Prop %s has LOD0/LOD1 + _COL" % pp.get_file())
			p_inst.queue_free()

	# 4. Verify ForensicTraceManager builds ArrayMesh traces without BoxMesh/CylinderMesh
	var ftm := ForensicTraceManager.new()
	host_node.add_child(ftm)
	ftm.record_footprint(Vector3(0.0, 0.0, 0.0), 0.0, "soil", true)
	ftm.record_brass_casing(Vector3(0.2, 0.0, 0.0), 0.0)
	ftm.record_impact_scar(Vector3(0.4, 0.5, 0.0), Vector3.FORWARD, "concrete")
	var traces_ok: bool = ftm.active_traces.size() == 3
	for ts: ForensicTraceManager.TraceSlot in ftm.active_traces:
		if ts.mesh_node == null or not (ts.mesh_node.mesh is ArrayMesh):
			traces_ok = false
	check.call(traces_ok, "ForensicTraceManager builds procedural ArrayMesh footprint, brass casing & scar traces")
	ftm.queue_free()

	# 5. Verify ProvingGroundLevel uses ArrayMesh terrain & spawns utility truck + props
	var pg := ProvingGroundLevel.new()
	pg.name = "ProvingGroundZeroPrimCheck"
	host_node.add_child(pg)
	await tree.process_frame
	check.call(pg.placed_vehicles.size() >= 1, "ProvingGroundLevel places RangeUtilityTruck")
	check.call(pg.placed_story_props.size() >= 4, "ProvingGroundLevel places all 4 storytelling props")
	var rt: Node = pg.get_node_or_null("RangeTerrain")
	var pg_non_prim: bool = rt != null
	if rt != null:
		for ch: Node in rt.get_children():
			if ch is MeshInstance3D:
				var m: Mesh = (ch as MeshInstance3D).mesh
				if m is PlaneMesh or m is BoxMesh or m is CylinderMesh:
					pg_non_prim = false
	check.call(pg_non_prim, "ProvingGroundLevel RangeTerrain uses ArrayMesh geometry instead of PlaneMesh/BoxMesh")
	pg.queue_free()

	# 6. Verify BorealOutpostLevel window uses ArrayMesh & spawns outpost/substation trucks + props
	var boreal := BorealOutpostLevel.new()
	boreal.name = "BorealZeroPrimCheck"
	host_node.add_child(boreal)
	await tree.process_frame
	check.call(boreal.placed_vehicles.size() >= 2, "BorealOutpostLevel places 2 utility trucks at outpost & substation")
	check.call(boreal.placed_story_props.size() >= 7, "BorealOutpostLevel places >= 7 environmental storytelling props")
	check.call(boreal.outpost_window_mesh != null and boreal.outpost_window_mesh.mesh is ArrayMesh and not (boreal.outpost_window_mesh.mesh is BoxMesh), "BorealOutpost window pane uses ArrayMesh geometry")
	boreal.queue_free()
	await tree.process_frame

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


func _collect_gd_files(dir_path: String, out_files: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var name_str: String = da.get_next()
	while name_str != "":
		if not name_str.begins_with("."):
			var full: String = dir_path.path_join(name_str) if dir_path != "res://" else "res://" + name_str
			if da.current_is_dir():
				if name_str != "assets":
					_collect_gd_files(full, out_files)
			elif name_str.ends_with(".gd"):
				out_files.append(full)
		name_str = da.get_next()
	da.list_dir_end()


func _inspect_tree(root: Node) -> Dictionary:
	var info := {"lod0": 0, "lod1": 0, "lod2": 0, "col": 0, "wheel_count": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is StaticBody3D:
			info["col"] = int(info["col"]) + 1
		elif n is MeshInstance3D:
			var u: String = n.name.to_upper()
			if "WHEEL_" in u and "LOD0" in u:
				info["wheel_count"] = int(info["wheel_count"]) + 1
			if "LOD1" in u:
				info["lod1"] = int(info["lod1"]) + 1
			elif "LOD2" in u:
				info["lod2"] = int(info["lod2"]) + 1
			elif not ("COL" in u or "LOD3" in u):
				info["lod0"] = int(info["lod0"]) + 1
	return info
