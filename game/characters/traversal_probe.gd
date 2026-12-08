class_name TraversalProbe
extends RefCounted

## Two-stage forward/downward physics probe detecting vaultable barriers (0.45-1.35 m)
## and mantleable ledges (0.55-2.15 m) with landing clearance validation (REQ-LOC-001).

enum ActionType {
	NONE = 0,
	VAULT = 1,
	MANTLE = 2,
}

const MIN_OBSTACLE_HEIGHT := 0.45
const MAX_VAULT_HEIGHT := 1.35
const MAX_MANTLE_HEIGHT := 2.15
const FORWARD_REACH := 1.15
const VAULT_LANDING_EXTRA := 0.95
const MANTLE_TOP_OFFSET := 0.18


func detect_traversal(
	space_state: PhysicsDirectSpaceState3D,
	origin_world: Vector3,
	forward_dir: Vector3,
	exclude_rids: Array[RID] = []
) -> Dictionary:
	if space_state == null:
		return {"type": ActionType.NONE}

	var fwd: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z).normalized()
	if fwd.length_squared() < 0.01:
		return {"type": ActionType.NONE}

	# 1. Forward waist/chest ray to confirm obstacle presence directly ahead
	var chest_from: Vector3 = origin_world + Vector3(0.0, 0.72, 0.0)
	var chest_to: Vector3 = chest_from + fwd * FORWARD_REACH
	var chest_q := PhysicsRayQueryParameters3D.create(chest_from, chest_to)
	chest_q.exclude = exclude_rids
	var chest_hit: Dictionary = space_state.intersect_ray(chest_q)
	if chest_hit.is_empty():
		return {"type": ActionType.NONE}

	var hit_pos: Vector3 = chest_hit["position"]
	var wall_normal: Vector3 = chest_hit["normal"]
	# Require reasonably facing the obstacle
	if fwd.dot(-wall_normal) < 0.45:
		return {"type": ActionType.NONE}

	# 2. Downward probe slightly past the front face to find the obstacle top surface
	var top_probe_xz: Vector3 = Vector3(hit_pos.x, origin_world.y, hit_pos.z) + fwd * MANTLE_TOP_OFFSET
	var down_from: Vector3 = top_probe_xz + Vector3(0.0, MAX_MANTLE_HEIGHT + 0.35, 0.0)
	var down_to: Vector3 = top_probe_xz + Vector3(0.0, 0.15, 0.0)
	var top_q := PhysicsRayQueryParameters3D.create(down_from, down_to)
	top_q.exclude = exclude_rids
	var top_hit: Dictionary = space_state.intersect_ray(top_q)
	if top_hit.is_empty():
		return {"type": ActionType.NONE}

	var top_pos: Vector3 = top_hit["position"]
	var obstacle_h: float = top_pos.y - origin_world.y
	if obstacle_h < MIN_OBSTACLE_HEIGHT or obstacle_h > MAX_MANTLE_HEIGHT:
		return {"type": ActionType.NONE}

	# Check headroom above obstacle top (at least 1.35 m for crouch/stand clearance)
	var head_q := PhysicsRayQueryParameters3D.create(top_pos + Vector3(0.0, 0.10, 0.0), top_pos + Vector3(0.0, 1.45, 0.0))
	head_q.exclude = exclude_rids
	if not space_state.intersect_ray(head_q).is_empty():
		return {"type": ActionType.NONE}

	# 3. Check if obstacle is thin enough to VAULT over (height <= 1.35 m and ground drops on far side)
	if obstacle_h <= MAX_VAULT_HEIGHT:
		var far_xz: Vector3 = Vector3(hit_pos.x, origin_world.y, hit_pos.z) + fwd * (MANTLE_TOP_OFFSET + VAULT_LANDING_EXTRA)
		var far_down_from: Vector3 = far_xz + Vector3(0.0, obstacle_h + 0.40, 0.0)
		var far_down_to: Vector3 = far_xz + Vector3(0.0, -1.5, 0.0)
		var far_q := PhysicsRayQueryParameters3D.create(far_down_from, far_down_to)
		far_q.exclude = exclude_rids
		var far_hit: Dictionary = space_state.intersect_ray(far_q)
		if not far_hit.is_empty():
			var far_pos: Vector3 = far_hit["position"]
			if far_pos.y <= top_pos.y - 0.35:
				# Verify landing headroom
				var land_head := PhysicsRayQueryParameters3D.create(far_pos + Vector3(0.0, 0.15, 0.0), far_pos + Vector3(0.0, 1.85, 0.0))
				land_head.exclude = exclude_rids
				if space_state.intersect_ray(land_head).is_empty():
					return {
						"type": ActionType.VAULT,
						"apex": top_pos + Vector3(0.0, 0.15, 0.0),
						"target": far_pos + Vector3(0.0, 0.04, 0.0),
						"duration_s": 0.46,
						"stamina_cost": 12.0,
					}

	# 4. Otherwise MANTLE onto top surface
	return {
		"type": ActionType.MANTLE,
		"apex": top_pos + Vector3(0.0, 0.12, 0.0),
		"target": top_pos + Vector3(0.0, 0.04, 0.0),
		"duration_s": clampf(0.38 + obstacle_h * 0.18, 0.42, 0.72),
		"stamina_cost": 16.0,
	}
