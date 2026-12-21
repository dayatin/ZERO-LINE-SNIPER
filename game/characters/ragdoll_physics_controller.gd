class_name RagdollPhysicsController
extends RefCounted

## PhysicalBone3D Ragdoll Transition, Impulse Transfer & LOD Settle Controller (Subphase P28.6).
## Constructs lean 8-bone PhysicalBoneSimulator3D rigs over canonical 27-bone Skeleton3D
## characters, applies clamped ballistic directional impulses by hit zone, and auto-settles
## ragdolls after settle_timeout_s to protect iGPU and mobile physics budgets.

const CORE_RAGDOLL_BONES := [
	{"bone": "Hips", "radius": 0.14, "height": 0.28, "mass": 14.0},
	{"bone": "Spine", "radius": 0.13, "height": 0.26, "mass": 12.0},
	{"bone": "Chest", "radius": 0.15, "height": 0.30, "mass": 15.0},
	{"bone": "Head", "radius": 0.10, "height": 0.22, "mass": 5.0},
	{"bone": "LeftUpperArm", "radius": 0.06, "height": 0.30, "mass": 3.5},
	{"bone": "RightUpperArm", "radius": 0.06, "height": 0.30, "mass": 3.5},
	{"bone": "LeftUpperLeg", "radius": 0.08, "height": 0.42, "mass": 7.5},
	{"bone": "RightUpperLeg", "radius": 0.08, "height": 0.42, "mass": 7.5},
]

const MAX_BALLISTIC_IMPULSE := 28.0

var skeleton_ref: Skeleton3D = null
var simulator: PhysicalBoneSimulator3D = null
var physical_bones: Dictionary = {} # bone_name -> PhysicalBone3D
var is_active: bool = false
var is_settled: bool = false
var settle_timeout_s: float = 3.2
var settle_elapsed_s: float = 0.0
var last_impulse_bone: String = ""
var last_impulse_applied: Vector3 = Vector3.ZERO


func setup_for_skeleton(skel: Skeleton3D) -> int:
	cleanup()
	if skel == null:
		return 0
	skeleton_ref = skel
	simulator = PhysicalBoneSimulator3D.new()
	simulator.name = "RagdollBoneSimulator"
	skel.add_child(simulator)

	for spec: Dictionary in CORE_RAGDOLL_BONES:
		var bname: String = str(spec["bone"])
		var bidx: int = skel.find_bone(bname)
		if bidx < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.name = "PhysBone_" + bname
		pb.bone_name = bname
		pb.mass = float(spec["mass"])
		pb.linear_damp = 1.4
		pb.angular_damp = 2.2
		pb.collision_layer = 0
		pb.collision_mask = 1

		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(spec["radius"])
		cap.height = float(spec["height"])
		col.shape = cap
		pb.add_child(col)
		simulator.add_child(pb)
		physical_bones[bname] = pb

	return physical_bones.size()


func activate_ragdoll(zone_name: String, impulse_world: Vector3) -> bool:
	if simulator == null or physical_bones.is_empty():
		return false
	is_active = true
	is_settled = false
	settle_elapsed_s = 0.0
	simulator.active = true
	simulator.physical_bones_start_simulation()

	var target_bone: String = _resolve_zone_bone(zone_name)
	var clamped_imp: Vector3 = impulse_world
	if clamped_imp.length() > MAX_BALLISTIC_IMPULSE:
		clamped_imp = clamped_imp.normalized() * MAX_BALLISTIC_IMPULSE
	last_impulse_bone = target_bone
	last_impulse_applied = clamped_imp

	var pb: PhysicalBone3D = physical_bones.get(target_bone, null) as PhysicalBone3D
	if pb != null and pb.is_inside_tree():
		pb.apply_central_impulse(clamped_imp)
	return true


func step_ragdoll(delta_s: float) -> bool:
	if not is_active or is_settled:
		return is_settled
	settle_elapsed_s += maxf(delta_s, 0.0)
	if settle_elapsed_s >= settle_timeout_s:
		settle_now()
		return true
	return false


func settle_now() -> void:
	if simulator != null and is_instance_valid(simulator):
		simulator.physical_bones_stop_simulation()
		simulator.active = false
	is_settled = true
	is_active = false


func cleanup() -> void:
	if simulator != null and is_instance_valid(simulator):
		simulator.physical_bones_stop_simulation()
		if simulator.get_parent() != null:
			simulator.get_parent().remove_child(simulator)
		simulator.free()
	simulator = null
	physical_bones.clear()
	skeleton_ref = null
	is_active = false
	is_settled = false
	settle_elapsed_s = 0.0


func _resolve_zone_bone(zone_name: String) -> String:
	var u: String = zone_name.strip_edges().to_upper()
	if "HEAD" in u and physical_bones.has("Head"):
		return "Head"
	if "ARM" in u and physical_bones.has("RightUpperArm"):
		return "RightUpperArm"
	if ("LEG" in u or "LIMB" in u) and physical_bones.has("LeftUpperLeg"):
		return "LeftUpperLeg"
	if physical_bones.has("Chest"):
		return "Chest"
	return str(physical_bones.keys()[0]) if not physical_bones.is_empty() else ""
