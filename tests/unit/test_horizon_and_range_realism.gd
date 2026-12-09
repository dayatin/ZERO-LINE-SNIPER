extends RefCounted

## Unit & Visual Realism Tests for Subphase 22.1:
## 1. HorizonVistaRing builds high-res indexed massif with smooth normals & horizon_mountain.gdshader.
## 2. ProvingGroundLevel contours valley flanks while keeping central ballistic lane flat at y=0.0,
##    binds PBR terrain_biome_splat shader, places 5 distance markers (100-500m) & perches flank foliage.
## 3. Wind-reactive range flags orient into live WindField3D wind vectors and droop/lift dynamically.


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 22.1 horizon/range test"]}

	var tree: SceneTree = host.get_tree()

	# 1. HorizonVistaRing smooth indexed geometry, custom mountain shader & atmosphere sync
	var vista := HorizonVistaRing.new()
	vista.build_vista()
	var m_arr: ArrayMesh = vista.ridge_mesh.mesh as ArrayMesh
	var surf_idx_cnt: int = m_arr.surface_get_array_index_len(0) if m_arr != null else 0
	vista.sync_atmosphere(Color(0.55, 0.65, 0.78), Vector3(0.3, 0.7, -0.5), 0.52)
	var haze_col_param: Variant = vista.ridge_shader_material.get_shader_parameter("col_haze") if vista.ridge_shader_material != null else Color.BLACK
	vista.configure_for_biome(TerrainBiomeSpec.load_biome("arid_canyon"))
	var arid_val: float = float(vista.ridge_shader_material.get_shader_parameter("is_arid")) if vista.ridge_shader_material != null else -1.0
	var th_segs: int = vista.theta_segments
	var rad_rings: int = vista.radial_rings
	var has_shader_mat: bool = vista.ridge_shader_material != null
	vista.free()

	if (
		th_segs >= 200
		and rad_rings >= 20
		and m_arr != null
		and surf_idx_cnt > 10000
		and has_shader_mat
		and haze_col_param is Color
		and is_equal_approx((haze_col_param as Color).b, 0.78)
		and is_equal_approx(arid_val, 1.0)
	):
		passed += 1
	else:
		failed += 1
		errors.append("HorizonVistaRing smooth shader massif check failed: idx_len=%d arid=%.1f" % [surf_idx_cnt, arid_val])

	# 2. ProvingGroundLevel valley heights, PBR terrain splat, 5 distance markers, 4 wind flags & foliage on slopes
	var pg := ProvingGroundLevel.new()
	pg.auto_listen_events = false
	host.add_child(pg)
	await tree.process_frame

	var lane_h: float = pg.sample_range_height_at(0.0, -300.0)
	var flank_h: float = pg.sample_range_height_at(58.0, -220.0)
	var elevated_trees: int = 0
	if pg.foliage_field != null:
		for g_pos: Vector3 in pg.foliage_field.grass_positions:
			if absf(g_pos.x) > 28.0 and g_pos.y > 0.5:
				elevated_trees += 1

	if (
		is_equal_approx(lane_h, 0.0)
		and flank_h >= 3.0
		and pg.terrain_shader_material != null
		and pg.atmosphere_controller != null
		and pg.atmosphere_controller.horizon_vista == pg.horizon_vista
		and pg.distance_markers.size() == 5
		and pg.wind_flags.size() == 4
		and pg.foliage_field != null
		and pg.foliage_field.tree_instance_count >= 50
		and elevated_trees >= 5
	):
		passed += 1
	else:
		failed += 1
		errors.append("ProvingGround valley/markers/foliage check failed: lane=%.2f flank=%.2f markers=%d flags=%d trees=%d elev_grass=%d" % [
			lane_h, flank_h, pg.distance_markers.size(), pg.wind_flags.size(),
			pg.foliage_field.tree_instance_count if pg.foliage_field != null else -1, elevated_trees
		])

	# 3. Wind-reactive flag response across strong crosswind vs calm conditions
	var wf: WindField3D = pg.projectile_manager.solver.wind_field
	wf.gust_amplitude_mps = 0.0
	wf.base_wind_mps = Vector3(0.4, 0.0, 0.0)
	for _i: int in range(25):
		pg._process(0.05)
	var pivot0 := pg.wind_flags[0]["pivot"] as Node3D
	var cloth0 := pg.wind_flags[0]["cloth"] as Node3D
	var yaw_calm: float = pivot0.rotation.y
	var droop_calm: float = cloth0.rotation.z

	wf.base_wind_mps = Vector3(-9.0, 0.0, 4.0)
	for _j: int in range(25):
		pg._process(0.05)
	var yaw_gale: float = pivot0.rotation.y
	var droop_gale: float = cloth0.rotation.z

	if absf(angle_difference(yaw_calm, yaw_gale)) > 1.5 and droop_gale > droop_calm + 0.35:
		passed += 1
	else:
		failed += 1
		errors.append("Wind-reactive range flag check failed: yaw=%.2f->%.2f droop=%.2f->%.2f" % [yaw_calm, yaw_gale, droop_calm, droop_gale])

	pg.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
