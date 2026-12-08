extends RefCounted

## Integration tests for Stage 5.1 NavigationMesh, Dynamic Obstacles & Live Cover Graph:
## 1. BorealOutpostLevel bakes a real NavigationServer3D navmesh across terrain + .glb colliders.
## 2. Pathfinding routes cleanly from exterior ridge (0, y, -60) through BorealFieldOutpost's
##    1.4 m south doorway into the bunker interior floor (0, y, -45).
## 3. NavigationObstacle3D alters local steering vector & TacticalCoverGraph validates live
##    physics raycast LOS blocking against a sniper on the approach pad.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5.1 nav integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	var approach_pt: Vector3 = level.get_outpost_door_approach_pos()
	await level.nav_manager.ensure_map_synced(tree, approach_pt)

	# 1. Verify NavMesh baked & registered in ServiceRegistry
	var reg_nav: Variant = ServiceRegistry.get_service(&"tactical_nav_manager") if ServiceRegistry != null else null
	var reg_cg: Variant = ServiceRegistry.get_service(&"tactical_cover_graph") if ServiceRegistry != null else null
	if (
		level.nav_manager != null
		and level.nav_manager.is_baked
		and level.nav_manager.nav_mesh.get_polygon_count() >= 20
		and reg_nav == level.nav_manager
		and level.cover_graph != null
		and reg_cg == level.cover_graph
		and level.cover_graph.cover_nodes.size() >= 20
	):
		passed += 1
	else:
		failed += 1
		errors.append("NavMesh/CoverGraph setup incomplete: baked=%s polys=%d covers=%d" % [
			str(level.nav_manager.is_baked if level.nav_manager != null else false),
			level.nav_manager.nav_mesh.get_polygon_count() if (level.nav_manager != null and level.nav_manager.nav_mesh != null) else 0,
			level.cover_graph.cover_nodes.size() if level.cover_graph != null else 0,
		])

	# 2. Pathfind from north/outside of outpost -> inside bunker doorway onto concrete floor!
	var interior_pt: Vector3 = level.get_outpost_interior_center_pos()
	var exterior_north := Vector3(0.0, level.terrain_chunk.sample_height_at(0.0, -56.0), -56.0)
	var path_in: PackedVector3Array = level.nav_manager.find_path(approach_pt, interior_pt)
	var path_around: PackedVector3Array = level.nav_manager.find_path(exterior_north, interior_pt)

	var path_reaches_interior: bool = (
		path_in.size() >= 2
		and path_in[path_in.size() - 1].distance_to(interior_pt) < 1.2
		and path_around.size() >= 3
		and path_around[path_around.size() - 1].distance_to(interior_pt) < 1.2
	)
	if path_reaches_interior:
		passed += 1
	else:
		failed += 1
		var mr := level.get_world_3d().get_navigation_map()
		var rr := level.nav_manager.nav_region.get_rid()
		errors.append("NavMesh doorway infiltration path failed: in=%s around=%s target=%s active=%s iter=%d regs=%d polys=%d verts=%d bounds=%s reg_map=%s mr=%s c_app=%s c_int=%s" % [
			str(path_in), str(path_around), str(interior_pt),
			str(NavigationServer3D.map_is_active(mr)),
			NavigationServer3D.map_get_iteration_id(mr),
			NavigationServer3D.map_get_regions(mr).size(),
			level.nav_manager.nav_mesh.get_polygon_count(),
			level.nav_manager.nav_mesh.get_vertices().size(),
			str(NavigationServer3D.region_get_bounds(rr)),
			str(NavigationServer3D.region_get_map(rr) == mr),
			str(mr),
			str(level.nav_manager.get_closest_nav_point(approach_pt)),
			str(level.nav_manager.get_closest_nav_point(interior_pt)),
		])

	# 3. Dynamic obstacle steering deflection + Live PhysicsServer3D cover occlusion verification
	var blocker := Node3D.new()
	blocker.position = Vector3(0.0, approach_pt.y, -35.0)
	level.add_child(blocker)
	level.nav_manager.register_dynamic_obstacle(blocker, 1.5, 1.8)
	var steered: Vector3 = level.nav_manager.steer_avoidance_check(Vector3(0.0, approach_pt.y, -33.0), Vector3(0.0, approach_pt.y, -38.0))
	var steered_ok: bool = absf(steered.x) > 0.5

	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var sniper_pos: Vector3 = level.get_player_spawn_transform().origin # South spawn pad (0, y, 0)
	var live_cover: TacticalCoverGraph.CoverNode = level.cover_graph.find_best_cover(
		Vector3(-6.5, level.terrain_chunk.sample_height_at(-6.5, -21.0), -21.0),
		sniper_pos,
		501,
		sp
	)
	if steered_ok and live_cover != null and live_cover.cover_normal.z > 0.4:
		passed += 1
	else:
		failed += 1
		errors.append("Dynamic obstacle / live LOS cover check failed: steered=%s cover=%s" % [
			str(steered), str(live_cover.world_pos if live_cover else null)
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
