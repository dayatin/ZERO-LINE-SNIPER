class_name VisionPerceptionSensor
extends RefCounted

## NPC Directional FOV Cone + Physics Line-of-Sight & Glint Sensor (Stage 5.2).
## Distinguishes narrow long-range central fovea vs. wide peripheral awareness,
## lets sight pass cleanly through transparent glass panes, and models awareness gain/decay.

var central_half_fov_deg: float = 28.0
var peripheral_half_fov_deg: float = 62.0
var awareness: float = 0.0
var has_line_of_sight: bool = false
var glint_spotted: bool = false
var last_seen_pos: Vector3 = Vector3.ZERO
var last_seen_age_s: float = 999.0


func reset() -> void:
	awareness = 0.0
	has_line_of_sight = false
	glint_spotted = false
	last_seen_pos = Vector3.ZERO
	last_seen_age_s = 999.0


func step_vision(
	observer_eye: Vector3,
	observer_forward: Vector3,
	target_eye: Vector3,
	visibility_info: Dictionary,
	delta_s: float,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = [],
	npc_id: String = "npc_0",
	smoke_volumes: Array[Dictionary] = []
) -> Dictionary:
	has_line_of_sight = false
	glint_spotted = false
	last_seen_age_s += delta_s

	var to_target: Vector3 = target_eye - observer_eye
	var dist_m: float = to_target.length()
	if dist_m < 0.01:
		return _snapshot("zero_dist")

	var dir_to_target: Vector3 = to_target / dist_m
	var fwd_norm: Vector3 = observer_forward.normalized()
	var ang_deg: float = rad_to_deg(acos(clampf(fwd_norm.dot(dir_to_target), -1.0, 1.0)))

	var cone_mult: float = 0.0
	if ang_deg <= central_half_fov_deg:
		cone_mult = 1.0
	elif ang_deg <= peripheral_half_fov_deg:
		cone_mult = 0.48
	else:
		awareness = maxf(awareness - delta_s * 0.28, 0.0)
		return _snapshot("out_of_fov")

	var therm_supp: float = clampf(float(visibility_info.get("thermal_suppression", 0.0)), 0.0, 0.5)
	var max_range: float = float(visibility_info.get("effective_detect_range_m", 95.0)) * (1.0 if cone_mult >= 0.99 else 0.62) * (1.0 - therm_supp * 0.25)
	if dist_m > max_range:
		awareness = maxf(awareness - delta_s * 0.25, 0.0)
		return _snapshot("out_of_range")

	if not smoke_volumes.is_empty() and _is_blocked_by_smoke(observer_eye, target_eye, smoke_volumes):
		awareness = maxf(awareness - delta_s * 0.25, 0.0)
		return _snapshot("smoke_occluded")

	if space_state != null and _is_los_blocked(observer_eye, target_eye, space_state, exclude_rids):
		awareness = maxf(awareness - delta_s * 0.22, 0.0)
		return _snapshot("occluded")

	# Clear physical LOS inside detection cone & range
	has_line_of_sight = true
	var vis_score: float = float(visibility_info.get("visibility_score", 0.5))
	var dist_factor: float = clampf(1.25 - (dist_m / maxf(max_range, 1.0)) * 0.85, 0.25, 1.25)
	var gain_rate: float = (0.55 + vis_score * 1.35) * cone_mult * dist_factor
	if bool(visibility_info.get("glint_detected", false)):
		glint_spotted = true
		gain_rate *= 1.65

	awareness = clampf(awareness + gain_rate * delta_s, 0.0, 1.0)
	if awareness >= 0.30:
		last_seen_pos = target_eye
		last_seen_age_s = 0.0
		if EventBus != null:
			EventBus.ai_perception_event.emit(npc_id, "vision_glint" if glint_spotted else "vision", awareness, target_eye, 2.0)

	return _snapshot("visible")


func _is_blocked_by_smoke(start_pos: Vector3, end_pos: Vector3, smoke_volumes: Array[Dictionary]) -> bool:
	var seg: Vector3 = end_pos - start_pos
	var seg_len_sq: float = seg.length_squared()
	if seg_len_sq < 0.001:
		return false
	for sv: Dictionary in smoke_volumes:
		var center: Vector3 = sv.get("origin", Vector3.ZERO) + Vector3(0.0, 1.5, 0.0)
		var r: float = float(sv.get("radius_m", 6.5))
		var t: float = clampf((center - start_pos).dot(seg) / seg_len_sq, 0.0, 1.0)
		var closest: Vector3 = start_pos + seg * t
		if closest.distance_to(center) <= r:
			return true
	return false


func _is_los_blocked(start_pos: Vector3, end_pos: Vector3, space_state: PhysicsDirectSpaceState3D, exclude_rids: Array[RID]) -> bool:
	var cur_start: Vector3 = start_pos
	var cur_excl: Array[RID] = exclude_rids.duplicate()
	for _hop: int in range(3):
		var q := PhysicsRayQueryParameters3D.create(cur_start, end_pos)
		q.exclude = cur_excl
		var hit: Dictionary = space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		var collider: Object = hit.get("collider", null)
		# Hitting the target PlayerController directly counts as unobstructed visual contact
		if collider is PlayerController or (hit["position"] as Vector3).distance_to(end_pos) < 0.08:
			return false
		var mat_id: String = SurfaceMaterialTable.resolve_surface_id(collider)
		if mat_id == "glass" or mat_id == "foliage":
			if hit.has("rid"):
				cur_excl.append(hit["rid"])
			cur_start = (hit["position"] as Vector3) + (end_pos - start_pos).normalized() * 0.05
			continue
		return true
	return true


func _snapshot(status: String) -> Dictionary:
	return {
		"status": status,
		"awareness": snappedf(awareness, 0.001),
		"has_los": has_line_of_sight,
		"glint_spotted": glint_spotted,
		"last_seen_pos": last_seen_pos,
	}


func evaluate_gadget_beam_detection(
	eye_pos: Vector3,
	forward_dir: Vector3,
	beam_origin: Vector3,
	beam_visible_range_m: float = 22.0,
	weather_visibility: float = 1.0,
	fov_half_deg: float = 55.0
) -> Dictionary:
	var to_beam: Vector3 = beam_origin - eye_pos
	var dist: float = to_beam.length()
	var eff_range: float = beam_visible_range_m * clampf(weather_visibility, 0.25, 1.0)
	if dist > eff_range or dist < 0.05:
		return {"detected": false, "distance_m": snappedf(dist, 0.1), "reason": "out_of_range"}
	var fwd: Vector3 = forward_dir.normalized() if forward_dir.length_squared() > 0.001 else Vector3.FORWARD
	var cos_ang: float = clampf(fwd.dot(to_beam / dist), -1.0, 1.0)
	var ang_deg: float = rad_to_deg(acos(cos_ang))
	if ang_deg > fov_half_deg:
		return {"detected": false, "distance_m": snappedf(dist, 0.1), "reason": "outside_fov"}
	return {
		"detected": true,
		"distance_m": snappedf(dist, 0.1),
		"angle_deg": snappedf(ang_deg, 0.1),
		"beam_origin": beam_origin,
	}
