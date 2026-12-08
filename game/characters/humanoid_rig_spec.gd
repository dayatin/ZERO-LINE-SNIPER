class_name HumanoidRigSpec
extends RefCounted

## Canonical Godot Skeleton3D Humanoid Rig & Anatomical Proportions Spec (Stage 3.1).
## Validates imported character .glb assets against Zero Line bone hierarchy,
## weapon mount sockets, and 1.80 m / 1.68 m eye-level metric calibration.

const EXPECTED_STATURE_M := 1.80
const EXPECTED_EYE_HEIGHT_M := 1.68

const REQUIRED_HUMANOID_BONES := [
	"Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftEye", "RightEye", "Jaw",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes",
	"WeaponMount_R", "BackSlingMount",
]


static func find_skeleton(root: Node) -> Skeleton3D:
	if root == null:
		return null
	if root is Skeleton3D:
		return root as Skeleton3D
	for child: Node in root.get_children():
		var found: Skeleton3D = find_skeleton(child)
		if found != null:
			return found
	return null


static func verify_skeleton(skel: Skeleton3D) -> Dictionary:
	var errors: Array[String] = []
	if skel == null:
		return {"ok": false, "errors": ["Skeleton3D is null"], "bone_count": 0}

	var missing: Array[String] = []
	for bname: String in REQUIRED_HUMANOID_BONES:
		if skel.find_bone(bname) < 0:
			missing.append(bname)
	if not missing.is_empty():
		errors.append("Missing required humanoid bones: %s" % ", ".join(missing))

	# Verify metric anatomical proportions in model rest pose
	var eye_y: float = -1.0
	var foot_y: float = 0.0
	var eye_idx: int = skel.find_bone("LeftEye")
	var foot_idx: int = skel.find_bone("LeftFoot")
	if eye_idx >= 0:
		eye_y = skel.get_bone_global_pose(eye_idx).origin.y
	if foot_idx >= 0:
		foot_y = skel.get_bone_global_pose(foot_idx).origin.y
	var eye_rel_m: float = eye_y - foot_y
	if eye_idx >= 0 and (eye_rel_m < 1.50 or eye_rel_m > 1.78):
		errors.append("Out-of-spec eye height relative to LeftFoot: %.3f m (expected ~1.60–1.68 m)" % eye_rel_m)

	# Verify parent chain integrity for weapon socket and upper body
	var weapon_idx: int = skel.find_bone("WeaponMount_R")
	var rhand_idx: int = skel.find_bone("RightHand")
	if weapon_idx >= 0 and rhand_idx >= 0 and skel.get_bone_parent(weapon_idx) != rhand_idx:
		errors.append("WeaponMount_R must be parented directly to RightHand")

	var head_idx: int = skel.find_bone("Head")
	var neck_idx: int = skel.find_bone("Neck")
	if head_idx >= 0 and neck_idx >= 0 and skel.get_bone_parent(head_idx) != neck_idx:
		errors.append("Head must be parented directly to Neck")

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"bone_count": skel.get_bone_count(),
		"missing_bones": missing,
		"eye_y_m": snappedf(eye_y, 0.001),
		"eye_rel_foot_m": snappedf(eye_rel_m, 0.001),
	}
