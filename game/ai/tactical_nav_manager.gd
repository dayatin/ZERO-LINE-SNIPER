class_name TacticalNavManager
extends Node3D

## Godot 4 NavigationServer3D NavMesh Baker, Path Query & Dynamic Obstacle Manager (Stage 5.1).
## Bakes directly from active StaticBody3D colliders (leaving 1.4m bunker doorways open
## for NPC infiltration/interior navigation) and manages NavigationObstacle3D blockers.

var nav_region: NavigationRegion3D = null
var nav_mesh: NavigationMesh = null
var dynamic_obstacles: Array[NavigationObstacle3D] = []
var last_bake_ms: float = 0.0
var is_baked: bool = false


func _ready() -> void:
	_ensure_region()


func _ensure_region() -> void:
	if nav_region != null:
		return
	nav_region = NavigationRegion3D.new()
	nav_region.name = "TacticalNavRegion"
	nav_mesh = NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav_mesh.agent_radius = 0.35
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_climb = 0.50
	nav_mesh.agent_max_slope = 42.0
	nav_mesh.cell_size = 0.35
	nav_mesh.cell_height = 0.25
	nav_mesh.region_min_size = 4.0
	nav_mesh.edge_max_error = 1.6
	add_child(nav_region)


func bake_from_world_root(world_root: Node3D, bake_aabb: AABB = AABB()) -> bool:
	_ensure_region()
	if world_root == null:
		return false

	var t0: int = Time.get_ticks_usec()
	if bake_aabb.has_volume():
		nav_mesh.filter_baking_aabb = bake_aabb
	else:
		nav_mesh.filter_baking_aabb = AABB()

	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	var src_data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, src_data, world_root)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, src_data)
	nav_region.navigation_mesh = nav_mesh

	is_baked = nav_mesh.get_polygon_count() > 0
	last_bake_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return is_baked


func register_dynamic_obstacle(target_node: Node3D, radius_m: float = 1.2, height_m: float = 1.8) -> NavigationObstacle3D:
	var obs := NavigationObstacle3D.new()
	obs.name = "DynObstacle_%d" % dynamic_obstacles.size()
	obs.radius = maxf(radius_m, 0.3)
	obs.height = maxf(height_m, 0.5)
	obs.avoidance_enabled = true
	if target_node != null:
		target_node.add_child(obs)
	else:
		add_child(obs)
	dynamic_obstacles.append(obs)
	return obs


func find_path(from_pos: Vector3, to_pos: Vector3, optimize: bool = true) -> PackedVector3Array:
	if not is_inside_tree() or get_world_3d() == null:
		return PackedVector3Array()
	var map_rid: RID = get_world_3d().get_navigation_map()
	if not map_rid.is_valid():
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(map_rid, from_pos, to_pos, optimize)


func ensure_map_synced(tree: SceneTree, sample_world_pos: Vector3, max_frames: int = 8) -> bool:
	if not is_inside_tree() or get_world_3d() == null or tree == null:
		return false
	var rr: RID = nav_region.get_rid()
	for _i: int in range(max_frames):
		await tree.process_frame
		await tree.physics_frame
		if NavigationServer3D.region_get_bounds(rr).has_volume() and is_point_navigable(sample_world_pos, 3.0):
			return true
	return is_point_navigable(sample_world_pos, 3.0)


func get_closest_nav_point(world_pos: Vector3) -> Vector3:
	if not is_inside_tree() or get_world_3d() == null:
		return world_pos
	var map_rid: RID = get_world_3d().get_navigation_map()
	if not map_rid.is_valid() or NavigationServer3D.map_get_iteration_id(map_rid) == 0:
		return world_pos
	return NavigationServer3D.map_get_closest_point(map_rid, world_pos)


func is_point_navigable(world_pos: Vector3, max_offset_m: float = 1.2) -> bool:
	var closest: Vector3 = get_closest_nav_point(world_pos)
	return Vector2(closest.x, closest.z).distance_to(Vector2(world_pos.x, world_pos.z)) <= max_offset_m


func steer_avoidance_check(agent_pos: Vector3, desired_next: Vector3) -> Vector3:
	# Applies local obstacle repulsion against active NavigationObstacle3D blockers in addition to RVO
	var to_target: Vector3 = desired_next - agent_pos
	var dist_t: float = to_target.length()
	if dist_t < 0.001:
		return desired_next
	var move_dir: Vector3 = to_target / dist_t
	for obs: NavigationObstacle3D in dynamic_obstacles:
		if not is_instance_valid(obs) or not obs.avoidance_enabled:
			continue
		var obs_pos: Vector3 = obs.global_position if obs.is_inside_tree() else obs.position
		var offset: Vector3 = Vector3(obs_pos.x - agent_pos.x, 0.0, obs_pos.z - agent_pos.z)
		var d: float = offset.length()
		var min_clear: float = obs.radius + 0.55
		if d < min_clear and offset.normalized().dot(Vector3(move_dir.x, 0.0, move_dir.z).normalized()) > 0.15:
			var perp := Vector3(-offset.z, 0.0, offset.x).normalized()
			return agent_pos + (move_dir + perp * 1.15).normalized() * dist_t
	return desired_next


func clear_dynamic_obstacles() -> int:
	var removed: int = 0
	for obs: NavigationObstacle3D in dynamic_obstacles:
		if is_instance_valid(obs):
			if obs.get_parent() != null:
				obs.get_parent().remove_child(obs)
			obs.free()
			removed += 1
	dynamic_obstacles.clear()
	return removed
