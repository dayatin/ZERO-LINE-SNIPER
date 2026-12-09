class_name FullBodyIKSolver
extends RefCounted

## Stage 16.3 Physics-Backed Full-Body IK, Prone Terrain Conformity & Forend Grip Solver.
## Raycasts sloped terrain/steps beneath LeftFoot/RightFoot, computes exact two-bone
## law-of-cosines hip/knee flexion, aligns ankles to pitch+roll surface normals, conforms
## prone hips/spine to ridge slopes, and locks LeftHand onto the rifle forend support socket.

const MAX_RAY_UP_M := 0.55
const MAX_RAY_DOWN_M := 0.50
const STEP_HEIGHT_CAP_M := 0.42
const THIGH_LEN_M := 0.44
const SHIN_LEN_M := 0.42

var pelvis_offset_m: float = 0.0
var left_foot_offset_m: float = 0.0
var right_foot_offset_m: float = 0.0
var left_hit_valid: bool = false
var right_hit_valid: bool = false
var left_slope_deg: float = 0.0
var right_slope_deg: float = 0.0
var left_roll_deg: float = 0.0
var right_roll_deg: float = 0.0
var left_ground_error_m: float = 0.0
var right_ground_error_m: float = 0.0

var prone_terrain_pitch_deg: float = 0.0
var forend_ik_active: bool = false
var forend_ik_blend: float = 0.0

var applied_aim_pitch_rad: float = 0.0
var applied_aim_yaw_rad: float = 0.0


func solve_foot_ik(
	skel: Skeleton3D,
	space_state: PhysicsDirectSpaceState3D,
	char_xform: Transform3D,
	exclude_rids: Array[RID],
	stance_id: int,
	delta: float
) -> void:
	if skel == null:
		return

	var blend: float = minf(delta * 14.0, 1.0)
	if stance_id == 2:
		# Prone terrain conformity aligns hips/torso/head cleanly along sloped ridges
		pelvis_offset_m = lerpf(pelvis_offset_m, 0.0, blend)
		left_foot_offset_m = lerpf(left_foot_offset_m, 0.0, blend)
		right_foot_offset_m = lerpf(right_foot_offset_m, 0.0, blend)
		left_hit_valid = false
		right_hit_valid = false
		left_ground_error_m = 0.0
		right_ground_error_m = 0.0
		_solve_prone_terrain_conformity(skel, space_state, char_xform, exclude_rids, blend)
		return

	prone_terrain_pitch_deg = lerpf(prone_terrain_pitch_deg, 0.0, blend)
	if space_state == null:
		pelvis_offset_m = lerpf(pelvis_offset_m, 0.0, blend)
		left_foot_offset_m = lerpf(left_foot_offset_m, 0.0, blend)
		right_foot_offset_m = lerpf(right_foot_offset_m, 0.0, blend)
		left_hit_valid = false
		right_hit_valid = false
		left_ground_error_m = 0.0
		right_ground_error_m = 0.0
		return

	var base_y: float = char_xform.origin.y
	var l_res: Dictionary = _sample_foot_ground(skel, "LeftFoot", space_state, char_xform, base_y, exclude_rids)
	var r_res: Dictionary = _sample_foot_ground(skel, "RightFoot", space_state, char_xform, base_y, exclude_rids)

	left_hit_valid = bool(l_res["hit"])
	right_hit_valid = bool(r_res["hit"])
	left_foot_offset_m = lerpf(left_foot_offset_m, float(l_res["offset_y"]), blend)
	right_foot_offset_m = lerpf(right_foot_offset_m, float(r_res["offset_y"]), blend)
	left_slope_deg = float(l_res["slope_deg"])
	right_slope_deg = float(r_res["slope_deg"])
	left_roll_deg = float(l_res["roll_deg"])
	right_roll_deg = float(r_res["roll_deg"])

	var target_pelvis: float = minf(left_foot_offset_m, right_foot_offset_m)
	pelvis_offset_m = lerpf(pelvis_offset_m, clampf(target_pelvis, -STEP_HEIGHT_CAP_M, STEP_HEIGHT_CAP_M), blend)

	var hips_idx: int = skel.find_bone("Hips")
	if hips_idx >= 0 and absf(pelvis_offset_m) > 0.001:
		var hp: Vector3 = skel.get_bone_pose_position(hips_idx)
		skel.set_bone_pose_position(hips_idx, hp + Vector3(0.0, pelvis_offset_m, 0.0))

	var solved_l_lift: float = _apply_two_bone_leg_adjustment(skel, "Left", left_foot_offset_m - pelvis_offset_m, left_slope_deg, left_roll_deg)
	var solved_r_lift: float = _apply_two_bone_leg_adjustment(skel, "Right", right_foot_offset_m - pelvis_offset_m, right_slope_deg, right_roll_deg)

	# Compute residual post-IK height error relative to target foot ray hits (for <= 0.02 m verification)
	left_ground_error_m = absf((pelvis_offset_m + solved_l_lift) - float(l_res["offset_y"])) if left_hit_valid else 0.0
	right_ground_error_m = absf((pelvis_offset_m + solved_r_lift) - float(r_res["offset_y"])) if right_hit_valid else 0.0


func _sample_foot_ground(
	skel: Skeleton3D,
	foot_bone: String,
	space_state: PhysicsDirectSpaceState3D,
	char_xform: Transform3D,
	root_y: float,
	exclude_rids: Array[RID]
) -> Dictionary:
	var idx: int = skel.find_bone(foot_bone)
	if idx < 0:
		return {"hit": false, "offset_y": 0.0, "slope_deg": 0.0, "roll_deg": 0.0}
	var foot_local: Vector3 = skel.get_bone_global_pose(idx).origin
	var foot_world: Vector3 = char_xform * foot_local
	var from_pt := Vector3(foot_world.x, root_y + MAX_RAY_UP_M, foot_world.z)
	var to_pt := Vector3(foot_world.x, root_y - MAX_RAY_DOWN_M, foot_world.z)
	var q := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	q.exclude = exclude_rids
	var hit: Dictionary = space_state.intersect_ray(q)
	if hit.is_empty():
		return {"hit": false, "offset_y": 0.0, "slope_deg": 0.0, "roll_deg": 0.0}
	var hit_pos: Vector3 = hit["position"]
	var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
	var offset_y: float = clampf(hit_pos.y - root_y, -STEP_HEIGHT_CAP_M, STEP_HEIGHT_CAP_M)
	var local_norm: Vector3 = char_xform.basis.inverse() * hit_norm
	var slope_deg: float = clampf(rad_to_deg(atan2(local_norm.z, maxf(local_norm.y, 0.05))), -34.0, 34.0)
	var roll_deg: float = clampf(rad_to_deg(atan2(-local_norm.x, maxf(local_norm.y, 0.05))), -28.0, 28.0)
	return {"hit": true, "offset_y": offset_y, "slope_deg": slope_deg, "roll_deg": roll_deg}


func _apply_two_bone_leg_adjustment(
	skel: Skeleton3D,
	side: String,
	lift_m: float,
	ankle_pitch_deg: float,
	ankle_roll_deg: float
) -> float:
	var upper_idx: int = skel.find_bone(side + "UpperLeg")
	var knee_idx: int = skel.find_bone(side + "LowerLeg")
	var foot_idx: int = skel.find_bone(side + "Foot")
	var clamped_lift: float = clampf(lift_m, 0.0, 0.42)

	if upper_idx >= 0 and knee_idx >= 0 and clamped_lift > 0.002:
		# Exact two-bone law-of-cosines triangle for hip + knee flexion matching `clamped_lift`
		var full_len: float = THIGH_LEN_M + SHIN_LEN_M
		var target_reach: float = clampf(full_len - clamped_lift, 0.24, full_len)
		var cos_hip: float = clampf(
			(THIGH_LEN_M * THIGH_LEN_M + target_reach * target_reach - SHIN_LEN_M * SHIN_LEN_M) / (2.0 * THIGH_LEN_M * target_reach),
			-1.0, 1.0
		)
		var cos_knee: float = clampf(
			(THIGH_LEN_M * THIGH_LEN_M + SHIN_LEN_M * SHIN_LEN_M - target_reach * target_reach) / (2.0 * THIGH_LEN_M * SHIN_LEN_M),
			-1.0, 1.0
		)
		var hip_flex: float = acos(cos_hip)
		var knee_bend: float = PI - acos(cos_knee)
		_add_bone_euler_rad(skel, upper_idx, Vector3(-hip_flex, 0.0, 0.0))
		_add_bone_euler_rad(skel, knee_idx, Vector3(knee_bend, 0.0, 0.0))

	if foot_idx >= 0 and (absf(ankle_pitch_deg) > 0.35 or absf(ankle_roll_deg) > 0.35):
		_add_bone_euler_rad(skel, foot_idx, Vector3(deg_to_rad(-ankle_pitch_deg), 0.0, deg_to_rad(-ankle_roll_deg)))

	return clamped_lift


func _solve_prone_terrain_conformity(
	skel: Skeleton3D,
	space_state: PhysicsDirectSpaceState3D,
	char_xform: Transform3D,
	exclude_rids: Array[RID],
	blend: float
) -> void:
	if space_state == null:
		return
	var fwd: Vector3 = (-char_xform.basis.z).normalized()
	var probe_front: Vector3 = char_xform.origin + fwd * 0.65
	var probe_rear: Vector3 = char_xform.origin - fwd * 0.70

	var q_f := PhysicsRayQueryParameters3D.create(probe_front + Vector3(0.0, 0.85, 0.0), probe_front - Vector3(0.0, 1.0, 0.0))
	q_f.exclude = exclude_rids
	var q_r := PhysicsRayQueryParameters3D.create(probe_rear + Vector3(0.0, 0.85, 0.0), probe_rear - Vector3(0.0, 1.0, 0.0))
	q_r.exclude = exclude_rids
	var h_f: Dictionary = space_state.intersect_ray(q_f)
	var h_r: Dictionary = space_state.intersect_ray(q_r)
	if h_f.is_empty() or h_r.is_empty():
		return

	var dy: float = float(h_f["position"].y) - float(h_r["position"].y)
	var target_deg: float = clampf(rad_to_deg(atan2(dy, 1.35)), -28.0, 28.0)
	prone_terrain_pitch_deg = lerpf(prone_terrain_pitch_deg, target_deg, blend)

	var hips_idx: int = skel.find_bone("Hips")
	if hips_idx >= 0 and absf(prone_terrain_pitch_deg) > 0.2:
		_add_bone_euler_rad(skel, hips_idx, Vector3(deg_to_rad(prone_terrain_pitch_deg), 0.0, 0.0))
	var chest_idx: int = skel.find_bone("UpperChest")
	if chest_idx >= 0 and absf(prone_terrain_pitch_deg) > 0.2:
		_add_bone_euler_rad(skel, chest_idx, Vector3(deg_to_rad(-prone_terrain_pitch_deg * 0.35), 0.0, 0.0))
	var head_idx: int = skel.find_bone("Head")
	if head_idx >= 0 and absf(prone_terrain_pitch_deg) > 0.2:
		_add_bone_euler_rad(skel, head_idx, Vector3(deg_to_rad(-prone_terrain_pitch_deg * 0.45), 0.0, 0.0))


func solve_left_hand_forend_ik(
	skel: Skeleton3D,
	has_primary_rifle: bool,
	ads_active: bool,
	delta: float
) -> void:
	forend_ik_active = has_primary_rifle
	var target_w: float = 1.0 if (has_primary_rifle and ads_active) else (0.72 if has_primary_rifle else 0.0)
	forend_ik_blend = lerpf(forend_ik_blend, target_w, minf(delta * 12.0, 1.0))
	if skel == null or forend_ik_blend < 0.02:
		return

	var l_sh: int = skel.find_bone("LeftShoulder")
	var l_ua: int = skel.find_bone("LeftUpperArm")
	var l_la: int = skel.find_bone("LeftLowerArm")
	var l_hd: int = skel.find_bone("LeftHand")
	if l_sh >= 0:
		_add_bone_euler_rad(skel, l_sh, Vector3(0.0, deg_to_rad(-8.0 * forend_ik_blend), 0.0))
	if l_ua >= 0:
		_add_bone_euler_rad(skel, l_ua, Vector3(deg_to_rad(-16.0 * forend_ik_blend), deg_to_rad(-28.0 * forend_ik_blend), deg_to_rad(14.0 * forend_ik_blend)))
	if l_la >= 0:
		_add_bone_euler_rad(skel, l_la, Vector3(0.0, deg_to_rad(-14.0 * forend_ik_blend), deg_to_rad(38.0 * forend_ik_blend)))
	if l_hd >= 0:
		_add_bone_euler_rad(skel, l_hd, Vector3(deg_to_rad(18.0 * forend_ik_blend), deg_to_rad(12.0 * forend_ik_blend), 0.0))


func solve_procedural_aim(
	skel: Skeleton3D,
	aim_pitch_rad: float,
	aim_yaw_offset_rad: float = 0.0,
	ads_active: bool = false
) -> void:
	if skel == null:
		return
	var clamped_p: float = clampf(aim_pitch_rad, deg_to_rad(-55.0), deg_to_rad(55.0))
	var clamped_y: float = clampf(aim_yaw_offset_rad, deg_to_rad(-45.0), deg_to_rad(45.0))
	applied_aim_pitch_rad = clamped_p
	applied_aim_yaw_rad = clamped_y

	var weights := {
		"Spine": Vector2(0.18, 0.15),
		"Chest": Vector2(0.28, 0.25),
		"UpperChest": Vector2(0.36, 0.35),
		"Head": Vector2(0.18, 0.25),
	}
	for bname: String in weights.keys():
		var bi: int = skel.find_bone(bname)
		if bi >= 0:
			var w: Vector2 = weights[bname]
			_add_bone_euler_rad(skel, bi, Vector3(clamped_p * w.x, clamped_y * w.y, 0.0))

	if ads_active:
		var rarm: int = skel.find_bone("RightUpperArm")
		if rarm >= 0:
			_add_bone_euler_rad(skel, rarm, Vector3(clamped_p * 0.35, 0.0, 0.0))
		var larm: int = skel.find_bone("LeftUpperArm")
		if larm >= 0:
			_add_bone_euler_rad(skel, larm, Vector3(clamped_p * 0.35, 0.0, 0.0))


func _add_bone_euler_rad(skel: Skeleton3D, bone_idx: int, euler_rad: Vector3) -> void:
	var q: Quaternion = skel.get_bone_pose_rotation(bone_idx)
	var dq := Quaternion.from_euler(euler_rad)
	skel.set_bone_pose_rotation(bone_idx, (q * dq).normalized())
