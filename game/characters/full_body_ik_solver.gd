class_name FullBodyIKSolver
extends RefCounted

## Stage 3.5 Physics-Backed Two-Bone Foot IK & Procedural Upper-Body Aiming Solver.
## Raycasts uneven terrain/steps beneath LeftFoot/RightFoot, drops pelvis height
## smoothly, bends thigh/knee flexion to keep boots grounded without clipping,
## tilts feet to surface normals, and distributes aim pitch/yaw across spine/head.

const MAX_RAY_UP_M := 0.55
const MAX_RAY_DOWN_M := 0.50
const STEP_HEIGHT_CAP_M := 0.40

var pelvis_offset_m: float = 0.0
var left_foot_offset_m: float = 0.0
var right_foot_offset_m: float = 0.0
var left_hit_valid: bool = false
var right_hit_valid: bool = false
var left_slope_deg: float = 0.0
var right_slope_deg: float = 0.0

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

	# Disable foot planting while prone (legs lie flat along terrain)
	if stance_id == 2 or space_state == null:
		var decay: float = minf(delta * 10.0, 1.0)
		pelvis_offset_m = lerpf(pelvis_offset_m, 0.0, decay)
		left_foot_offset_m = lerpf(left_foot_offset_m, 0.0, decay)
		right_foot_offset_m = lerpf(right_foot_offset_m, 0.0, decay)
		left_hit_valid = false
		right_hit_valid = false
		return

	var base_y: float = char_xform.origin.y
	var l_res: Dictionary = _sample_foot_ground(skel, "LeftFoot", space_state, char_xform, base_y, exclude_rids)
	var r_res: Dictionary = _sample_foot_ground(skel, "RightFoot", space_state, char_xform, base_y, exclude_rids)

	left_hit_valid = bool(l_res["hit"])
	right_hit_valid = bool(r_res["hit"])
	var blend: float = minf(delta * 14.0, 1.0)
	left_foot_offset_m = lerpf(left_foot_offset_m, float(l_res["offset_y"]), blend)
	right_foot_offset_m = lerpf(right_foot_offset_m, float(r_res["offset_y"]), blend)
	left_slope_deg = float(l_res["slope_deg"])
	right_slope_deg = float(r_res["slope_deg"])

	var target_pelvis: float = minf(left_foot_offset_m, right_foot_offset_m)
	pelvis_offset_m = lerpf(pelvis_offset_m, clampf(target_pelvis, -0.35, 0.25), blend)

	var hips_idx: int = skel.find_bone("Hips")
	if hips_idx >= 0 and absf(pelvis_offset_m) > 0.001:
		var hp: Vector3 = skel.get_bone_pose_position(hips_idx)
		skel.set_bone_pose_position(hips_idx, hp + Vector3(0.0, pelvis_offset_m, 0.0))

	_apply_two_bone_leg_adjustment(skel, "Left", left_foot_offset_m - pelvis_offset_m, left_slope_deg)
	_apply_two_bone_leg_adjustment(skel, "Right", right_foot_offset_m - pelvis_offset_m, right_slope_deg)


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
		return {"hit": false, "offset_y": 0.0, "slope_deg": 0.0}
	var foot_local: Vector3 = skel.get_bone_global_pose(idx).origin
	var foot_world: Vector3 = char_xform * foot_local
	var from_pt := Vector3(foot_world.x, root_y + MAX_RAY_UP_M, foot_world.z)
	var to_pt := Vector3(foot_world.x, root_y - MAX_RAY_DOWN_M, foot_world.z)
	var q := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	q.exclude = exclude_rids
	var hit: Dictionary = space_state.intersect_ray(q)
	if hit.is_empty():
		return {"hit": false, "offset_y": 0.0, "slope_deg": 0.0}
	var hit_pos: Vector3 = hit["position"]
	var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
	var offset_y: float = clampf(hit_pos.y - root_y, -STEP_HEIGHT_CAP_M, STEP_HEIGHT_CAP_M)
	var local_norm: Vector3 = char_xform.basis.inverse() * hit_norm
	var slope_deg: float = clampf(rad_to_deg(atan2(local_norm.z, maxf(local_norm.y, 0.05))), -32.0, 32.0)
	return {"hit": true, "offset_y": offset_y, "slope_deg": slope_deg}


func _apply_two_bone_leg_adjustment(skel: Skeleton3D, side: String, lift_m: float, ankle_slope_deg: float) -> void:
	var upper_idx: int = skel.find_bone(side + "UpperLeg")
	var knee_idx: int = skel.find_bone(side + "LowerLeg")
	var foot_idx: int = skel.find_bone(side + "Foot")

	if upper_idx >= 0 and knee_idx >= 0 and lift_m > 0.005:
		# Analytic flexion approximation: raise thigh forward (-X) and flex knee (+X) proportional to lift/limb length
		var norm_lift: float = clampf(lift_m / 0.42, 0.0, 0.85)
		var flex_rad: float = asin(norm_lift) * 1.15
		_add_bone_euler_rad(skel, upper_idx, Vector3(-flex_rad * 0.95, 0.0, 0.0))
		_add_bone_euler_rad(skel, knee_idx, Vector3(flex_rad * 1.55, 0.0, 0.0))

	if foot_idx >= 0 and absf(ankle_slope_deg) > 0.5:
		_add_bone_euler_rad(skel, foot_idx, Vector3(deg_to_rad(-ankle_slope_deg), 0.0, 0.0))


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
