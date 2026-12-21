class_name TacticalCoverGraph
extends Node3D

## Spatial Tactical Cover Graph & Threat Evaluation System (Stage 5.1).
## Generates crouch/standing cover nodes around tactical props & structures with
## wall normals, left/right peek clearances, squad reservation locking, and
## physics raycast LOS verification against sniper threat positions.

enum CoverHeight {
	HALF_CROUCH = 0,
	FULL_WALL = 1,
}

class CoverNode extends RefCounted:
	var id: int = -1
	var world_pos: Vector3 = Vector3.ZERO
	var cover_normal: Vector3 = Vector3.FORWARD # Points from cover slot TOWARD cover wall (facing incoming fire)
	var height_class: CoverHeight = CoverHeight.HALF_CROUCH
	var owner_tag: String = ""
	var reserved_by: int = -1 # -1 = unreserved
	var peek_left_ok: bool = true
	var peek_right_ok: bool = true

var cover_nodes: Array[CoverNode] = []
var _next_id: int = 1


func clear_nodes() -> void:
	cover_nodes.clear()
	_next_id = 1


func add_cover_node(
	world_pos: Vector3,
	cover_normal: Vector3,
	height_class: CoverHeight = CoverHeight.HALF_CROUCH,
	owner_tag: String = "",
	peek_l: bool = true,
	peek_r: bool = true
) -> CoverNode:
	var cn := CoverNode.new()
	cn.id = _next_id
	_next_id += 1
	cn.world_pos = world_pos
	var n_flat := Vector3(cover_normal.x, 0.0, cover_normal.z)
	cn.cover_normal = n_flat.normalized() if n_flat.length_squared() > 0.001 else Vector3.FORWARD
	cn.height_class = height_class
	cn.owner_tag = owner_tag
	cn.peek_left_ok = peek_l
	cn.peek_right_ok = peek_r
	cover_nodes.append(cn)
	return cn


func add_perimeter_cover_for_object(
	center_pos: Vector3,
	half_extent_xz: float,
	height_class: CoverHeight,
	owner_tag: String,
	standoff_m: float = 0.85
) -> Array[CoverNode]:
	# Creates 4 directional tactical cover faces around a solid obstacle (N/S/E/W)
	var added: Array[CoverNode] = []
	var d: float = half_extent_xz + standoff_m
	var faces := [
		[Vector3(0.0, 0.0, -d), Vector3(0.0, 0.0, 1.0)],
		[Vector3(0.0, 0.0, d), Vector3(0.0, 0.0, -1.0)],
		[Vector3(-d, 0.0, 0.0), Vector3(1.0, 0.0, 0.0)],
		[Vector3(d, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)],
	]
	for f: Array in faces:
		added.append(add_cover_node(center_pos + (f[0] as Vector3), f[1] as Vector3, height_class, owner_tag))
	return added


func evaluate_cover_for_threat(
	cn: CoverNode,
	agent_pos: Vector3,
	threat_pos: Vector3,
	searcher_id: int = -1,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = []
) -> float:
	# Returns negative score if invalid/flanked/reserved; higher score = better tactical shelter
	if cn.reserved_by != -1 and cn.reserved_by != searcher_id:
		return -1000.0

	var to_threat: Vector3 = Vector3(threat_pos.x - cn.world_pos.x, 0.0, threat_pos.z - cn.world_pos.z)
	if to_threat.length_squared() < 0.01:
		return -1000.0
	var dir_to_threat: Vector3 = to_threat.normalized()

	# Cover must face incoming threat direction cleanly (>= 0.42 dot product -> inside ~65 deg cone)
	var shelter_dot: float = cn.cover_normal.dot(dir_to_threat)
	if shelter_dot < 0.42:
		return -500.0

	# Optional live PhysicsServer3D occlusion test confirming obstacle blocks sniper LOS at crouch chest height
	if space_state != null:
		var crouch_eye: Vector3 = cn.world_pos + Vector3(0.0, 0.92, 0.0)
		var q := PhysicsRayQueryParameters3D.create(crouch_eye, threat_pos + Vector3(0.0, 1.4, 0.0))
		q.exclude = exclude_rids
		var hit: Dictionary = space_state.intersect_ray(q)
		if hit.is_empty():
			return -250.0 # Threat sees straight into this node -> unsafe
		var hit_dist: float = crouch_eye.distance_to(hit["position"])
		if hit_dist > 4.5:
			return -200.0 # Hit occurred too far downrange, not actual immediate cover wall

	var dist_agent: float = agent_pos.distance_to(cn.world_pos)
	var height_bonus: float = 18.0 if cn.height_class == CoverHeight.FULL_WALL else 8.0
	return shelter_dot * 60.0 + height_bonus - dist_agent * 0.65


func find_best_cover(
	agent_pos: Vector3,
	threat_pos: Vector3,
	searcher_id: int = -1,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = []
) -> CoverNode:
	var best_node: CoverNode = null
	var best_score: float = -1.0
	for cn: CoverNode in cover_nodes:
		var score: float = evaluate_cover_for_threat(cn, agent_pos, threat_pos, searcher_id, space_state, exclude_rids)
		if score > best_score:
			best_score = score
			best_node = cn
	return best_node


func reserve_cover(cn: CoverNode, npc_id: int) -> bool:
	if cn == null or (cn.reserved_by != -1 and cn.reserved_by != npc_id):
		return false
	release_npc_reservations(npc_id)
	cn.reserved_by = npc_id
	return true


func release_npc_reservations(npc_id: int) -> void:
	for cn: CoverNode in cover_nodes:
		if cn.reserved_by == npc_id:
			cn.reserved_by = -1


func find_flank_cover(
	agent_pos: Vector3,
	threat_pos: Vector3,
	searcher_id: int = -1,
	side_sign: float = 1.0,
	max_dist_m: float = 48.0,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = []
) -> CoverNode:
	var to_threat: Vector3 = Vector3(threat_pos.x - agent_pos.x, 0.0, threat_pos.z - agent_pos.z)
	var fwd: Vector3 = to_threat.normalized() if to_threat.length_squared() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0.0, fwd.x) * (1.0 if side_sign >= 0.0 else -1.0)

	var best_node: CoverNode = null
	var best_score: float = -1.0
	for cn: CoverNode in cover_nodes:
		var base_score: float = evaluate_cover_for_threat(cn, agent_pos, threat_pos, searcher_id, space_state, exclude_rids)
		if base_score < 0.0:
			continue
		var d_agent: float = agent_pos.distance_to(cn.world_pos)
		if d_agent > max_dist_m:
			continue
		var offset: Vector3 = Vector3(cn.world_pos.x - agent_pos.x, 0.0, cn.world_pos.z - agent_pos.z)
		var lateral_proj: float = offset.dot(right)
		var forward_proj: float = offset.dot(fwd)
		# Prefer shielded cover that moves laterally toward the assigned flank side and advances slightly
		var flank_bonus: float = clampf(lateral_proj * 1.4, -15.0, 32.0) + clampf(forward_proj * 0.6, -10.0, 18.0)
		var total_score: float = base_score + flank_bonus
		if total_score > best_score:
			best_score = total_score
			best_node = cn
	return best_node
