class_name CharacterDamageReactor
extends RefCounted

## Stage 3.6 Facial Animation, Directional Hit-Flinch & Skeletal Death Collapse Controller.
## Drives ARKit blink/jaw blendshapes on LOD0 MeshInstance3D, decays non-lethal impact flinch
## springs on Spine/Chest/Head, and animates deterministic lethal skeleton collapse onto floor.

var is_dead: bool = false
var death_progress: float = 0.0
var last_hit_zone: String = ""
var flinch_intensity: float = 0.0
var flinch_dir_local: Vector3 = Vector3.BACK
var ragdoll_controller: RagdollPhysicsController = null

var blink_value: float = 0.0
var squint_value: float = 0.0
var jaw_tension: float = 0.0
var _blink_timer_s: float = 1.8
var _death_forward_sign: float = -1.0 # -1 falls backward, +1 pitches forward


func trigger_hit(zone_name: String, damage: float, health_remaining: float, impulse_dir_local: Vector3 = Vector3.BACK) -> void:
	last_hit_zone = zone_name
	flinch_intensity = clampf(maxf(damage / 60.0, 0.45), 0.35, 1.0)
	if impulse_dir_local.length_squared() > 0.001:
		flinch_dir_local = impulse_dir_local.normalized()
	else:
		flinch_dir_local = Vector3.BACK
	if health_remaining <= 0.05:
		is_dead = true
		_death_forward_sign = -1.0 if flinch_dir_local.z >= 0.0 else 1.0
		if ragdoll_controller != null:
			ragdoll_controller.activate_ragdoll(zone_name, flinch_dir_local * clampf(damage * 0.25, 6.0, 24.0))


func update_facial(
	delta: float,
	lod0_mesh: MeshInstance3D,
	skel: Skeleton3D,
	breath_exerted: bool = false,
	ads_active: bool = false,
	look_yaw_rad: float = 0.0,
	look_pitch_rad: float = 0.0
) -> void:
	if is_dead:
		blink_value = 1.0
		squint_value = 0.0
		jaw_tension = 0.15
	else:
		_blink_timer_s -= delta
		if _blink_timer_s <= 0.0:
			_blink_timer_s = 3.2
		var periodic_blink: float = sin(clampf(_blink_timer_s / 0.16, 0.0, 1.0) * PI) if _blink_timer_s < 0.16 else 0.0
		var target_squint: float = 0.28 if ads_active else (0.45 if flinch_intensity > 0.2 else 0.0)
		squint_value = lerpf(squint_value, target_squint, minf(delta * 10.0, 1.0))
		blink_value = clampf(maxf(periodic_blink, squint_value), 0.0, 1.0)
		var target_jaw: float = 0.42 if (breath_exerted or flinch_intensity > 0.15) else 0.0
		jaw_tension = lerpf(jaw_tension, target_jaw, minf(delta * 12.0, 1.0))

	if lod0_mesh != null:
		_set_shape(lod0_mesh, "eyeBlinkLeft", blink_value)
		_set_shape(lod0_mesh, "eyeBlinkRight", blink_value)
		_set_shape(lod0_mesh, "jawOpen", jaw_tension)

	if skel != null:
		var jaw_idx: int = skel.find_bone("Jaw")
		if jaw_idx >= 0:
			_add_rot_deg(skel, jaw_idx, Vector3(12.0 * jaw_tension, 0.0, 0.0))
		var eyaw: float = clampf(look_yaw_rad, deg_to_rad(-14.0), deg_to_rad(14.0))
		var epitch: float = clampf(look_pitch_rad, deg_to_rad(-10.0), deg_to_rad(10.0))
		for eb: String in ["LeftEye", "RightEye"]:
			var ei: int = skel.find_bone(eb)
			if ei >= 0:
				_add_rot_deg(skel, ei, Vector3(rad_to_deg(epitch), rad_to_deg(eyaw), 0.0))


func _set_shape(mi: MeshInstance3D, shape_name: String, weight: float) -> void:
	var idx: int = mi.find_blend_shape_by_name(shape_name)
	if idx >= 0:
		mi.set_blend_shape_value(idx, clampf(weight, 0.0, 1.0))


func step_reactions(delta: float, skel: Skeleton3D, weapon_hand_attach: Node3D = null) -> void:
	if skel == null:
		return

	if is_dead:
		death_progress = minf(death_progress + delta * 2.1, 1.0)
		var p: float = death_progress * death_progress * (3.0 - 2.0 * death_progress)
		var hips_idx: int = skel.find_bone("Hips")
		if hips_idx >= 0:
			var hp: Vector3 = skel.get_bone_pose_position(hips_idx)
			skel.set_bone_pose_position(hips_idx, hp + Vector3(0.0, -0.82 * p, 0.0))
			_add_rot_deg(skel, hips_idx, Vector3(_death_forward_sign * 88.0 * p, 0.0, 12.0 * p))
		_add_rot_deg_by_name(skel, "Spine", Vector3(-14.0 * p, 0.0, 0.0))
		_add_rot_deg_by_name(skel, "Head", Vector3(-22.0 * p, 14.0 * p, 0.0))
		_add_rot_deg_by_name(skel, "LeftUpperArm", Vector3(25.0 * p, 0.0, 48.0 * p))
		_add_rot_deg_by_name(skel, "RightUpperArm", Vector3(18.0 * p, 0.0, -48.0 * p))
		_add_rot_deg_by_name(skel, "LeftLowerLeg", Vector3(32.0 * p, 0.0, 0.0))
		if weapon_hand_attach != null and death_progress > 0.25:
			weapon_hand_attach.visible = false
		return

	if flinch_intensity > 0.005:
		var head_mult: float = 2.2 if last_hit_zone == "HEAD" else 1.0
		var kick_deg: float = 26.0 * flinch_intensity * (-1.0 if flinch_dir_local.z >= 0.0 else 1.0)
		_add_rot_deg_by_name(skel, "Spine", Vector3(kick_deg * 0.45, 0.0, 8.0 * flinch_intensity * flinch_dir_local.x))
		_add_rot_deg_by_name(skel, "Chest", Vector3(kick_deg * 0.55, 0.0, 0.0))
		_add_rot_deg_by_name(skel, "Head", Vector3(kick_deg * 0.65 * head_mult, 0.0, 0.0))
		flinch_intensity = maxf(flinch_intensity - delta * 2.8, 0.0)


func _add_rot_deg_by_name(skel: Skeleton3D, bone_name: String, euler_deg: Vector3) -> void:
	var bi: int = skel.find_bone(bone_name)
	if bi >= 0:
		_add_rot_deg(skel, bi, euler_deg)


func _add_rot_deg(skel: Skeleton3D, bone_idx: int, euler_deg: Vector3) -> void:
	var q: Quaternion = skel.get_bone_pose_rotation(bone_idx)
	var dq := Quaternion.from_euler(Vector3(deg_to_rad(euler_deg.x), deg_to_rad(euler_deg.y), deg_to_rad(euler_deg.z)))
	skel.set_bone_pose_rotation(bone_idx, (q * dq).normalized())
