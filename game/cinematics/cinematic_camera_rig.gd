class_name CinematicCameraRig
extends Node3D

## Multi-Axis Real-Time Cinematic Camera Rig with Rule-of-Thirds Framing & DOF (Stage 7.1).
## Evaluates DOLLY_TRACK, ORBIT_ANCHOR, LOOK_AT_TARGET, and HANDHELD_OVERWATCH poses,
## performs PhysicsServer3D anti-clipping ray checks, gates bokeh DOF by quality tier,
## and safely transfers / restores Camera3D ownership with PlayerCameraRig.

var camera: Camera3D = null
var cam_attributes: CameraAttributesPractical = null
var player_rig: PlayerCameraRig = null
var dof_active: bool = false


func _ready() -> void:
	_ensure_camera()


func _ensure_camera() -> void:
	if camera == null:
		camera = get_node_or_null("CinCamera3D") as Camera3D
		if camera == null:
			camera = Camera3D.new()
			camera.name = "CinCamera3D"
			add_child(camera)
		camera.near = 0.05
		camera.far = 2000.0
	if cam_attributes == null:
		cam_attributes = CameraAttributesPractical.new()
		camera.attributes = cam_attributes


func activate_rig(p_player_rig: PlayerCameraRig = null) -> void:
	_ensure_camera()
	player_rig = p_player_rig
	if is_instance_valid(player_rig) and is_instance_valid(player_rig.camera):
		player_rig.camera.current = false
	camera.current = true


func restore_player_camera() -> void:
	_ensure_camera()
	camera.current = false
	if is_instance_valid(player_rig) and is_instance_valid(player_rig.camera):
		player_rig.camera.current = true


func evaluate_shot_pose(
	shot: CameraRigShot,
	raw_t: float,
	elapsed_total_s: float,
	quality_tier: int = QualityAdapter.Tier.MEDIUM
) -> Dictionary:
	_ensure_camera()
	var u: float = shot.evaluate_ease(raw_t)
	var tgt: Vector3 = shot.look_target.lerp(shot.end_look_target, u)

	var desired_pos: Vector3 = shot.start_pos
	match shot.rig_mode:
		CameraRigShot.RigMode.DOLLY_TRACK:
			desired_pos = shot.start_pos.lerp(shot.end_pos, u)
		CameraRigShot.RigMode.ORBIT_ANCHOR:
			var offset: Vector3 = shot.start_pos - tgt
			desired_pos = tgt + offset.rotated(Vector3.UP, deg_to_rad(shot.orbit_arc_deg) * u)
		CameraRigShot.RigMode.LOOK_AT_TARGET:
			desired_pos = shot.start_pos
		CameraRigShot.RigMode.HANDHELD_OVERWATCH:
			desired_pos = shot.start_pos.lerp(shot.end_pos, u)
			desired_pos += Vector3(
				sin(elapsed_total_s * 2.1) * 0.025,
				cos(elapsed_total_s * 1.7) * 0.018,
				0.0
			)

	# Physics anti-clipping sightline guard against solid scene geometry
	if is_inside_tree() and get_world_3d() != null and get_world_3d().direct_space_state != null:
		var q := PhysicsRayQueryParameters3D.create(tgt, desired_pos)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit.get("position", desired_pos)
			var hn: Vector3 = hit.get("normal", Vector3.UP)
			if hp.distance_to(desired_pos) > 0.35:
				desired_pos = hp + hn * 0.16

	# Look transform + Dutch roll + Rule-of-Thirds optical composition framing offset
	var look_dir: Vector3 = (tgt - desired_pos)
	var fov: float = lerpf(shot.start_fov_deg, shot.end_fov_deg, u)
	camera.fov = fov

	var rot_basis := Basis.IDENTITY
	if look_dir.length_squared() > 0.0001:
		var z_axis: Vector3 = -look_dir.normalized()
		var up_ref: Vector3 = Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
		var x_axis: Vector3 = up_ref.cross(z_axis).normalized()
		var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
		rot_basis = Basis(x_axis, y_axis, z_axis)

	if absf(shot.dutch_roll_deg) > 0.001:
		rot_basis = rot_basis.rotated(rot_basis.z, deg_to_rad(shot.dutch_roll_deg))
	if shot.rule_of_thirds_bias.length_squared() > 0.0001:
		var yaw_off: float = deg_to_rad(fov * 0.25 * shot.rule_of_thirds_bias.x)
		var pitch_off: float = deg_to_rad(fov * 0.25 * shot.rule_of_thirds_bias.y)
		rot_basis = rot_basis.rotated(rot_basis.y, yaw_off)
		rot_basis = rot_basis.rotated(rot_basis.x, pitch_off)

	var xform := Transform3D(rot_basis.orthonormalized(), desired_pos)
	if is_inside_tree():
		global_transform = xform
	else:
		transform = xform

	dof_active = (shot.dof_amount > 0.01 and quality_tier <= QualityAdapter.Tier.MEDIUM)
	cam_attributes.dof_blur_far_enabled = dof_active
	if dof_active:
		cam_attributes.dof_blur_far_distance = shot.dof_blur_distance_m
		cam_attributes.dof_blur_amount = shot.dof_amount

	return {"position": desired_pos, "fov": fov, "dof_active": dof_active}
