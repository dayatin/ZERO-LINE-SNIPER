class_name PlayerCameraRig
extends Node3D

## Grounded First-Person & Tactical Third-Person Camera Rig (Stage 1.3).
## Implements Art Bible stance eye heights (1.68 / 1.10 / 0.38 m), organic
## breathing/heart-rate sway, ADS FOV scaling, and spring-arm anti-clipping.

const PITCH_MIN_RAD := deg_to_rad(-82.0)
const PITCH_MAX_RAD := deg_to_rad(85.0)
const TP_LOCAL_OFFSET := Vector3(0.45, 0.18, 2.35)
const MAX_LEAN_OFFSET_M := 0.38
const MAX_LEAN_ROLL_RAD := deg_to_rad(10.0)

@export var base_fov: float = 70.0
@export var ads_fov: float = 42.0
@export var binoculars_fov: float = 12.9
@export var camera_shake_enabled: bool = true

var yaw: float = 0.0
var pitch: float = 0.0
var third_person_requested: bool = false
var is_first_person_active: bool = true
var pip_scope_active: bool = false
var binoculars_active: bool = false
var current_lean_amount: float = 0.0

var fp_pivot: Node3D
var camera: Camera3D
var _bob_time: float = 0.0
var _sway_time: float = 0.0
var _tp_blend: float = 0.0
var _lean_smooth: float = 0.0


func _ready() -> void:
	_ensure_nodes()


func _ensure_nodes() -> void:
	if fp_pivot == null:
		fp_pivot = get_node_or_null("FPPivot") as Node3D
		if fp_pivot == null:
			fp_pivot = Node3D.new()
			fp_pivot.name = "FPPivot"
			add_child(fp_pivot)
		fp_pivot.position = Vector3(0.0, 1.68, 0.0)
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
		if camera == null:
			camera = Camera3D.new()
			camera.name = "Camera3D"
			add_child(camera)
		camera.fov = base_fov
		camera.near = 0.06
		camera.far = 7500.0
		camera.current = true


func apply_aim_delta(aim_delta: Vector2) -> void:
	yaw -= aim_delta.x
	pitch = clampf(pitch - aim_delta.y, PITCH_MIN_RAD, PITCH_MAX_RAD)


func reset_camera(target_yaw: Variant = null) -> void:
	pitch = 0.0
	if target_yaw != null:
		yaw = float(target_yaw)
	_lean_smooth = 0.0
	current_lean_amount = 0.0
	_bob_time = 0.0
	_sway_time = 0.0
	if camera != null:
		var target_rot := Vector3(0.0, yaw, 0.0)
		if is_inside_tree():
			camera.global_rotation = target_rot
		else:
			camera.rotation = target_rot
		if not ads_or_bino_active_check():
			camera.fov = base_fov


func ads_or_bino_active_check() -> bool:
	return binoculars_active


func compute_tp_desired_position(eye_world_pos: Vector3) -> Vector3:
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	return eye_world_pos + rot_basis * TP_LOCAL_OFFSET


func resolve_anti_clip_position(eye_world_pos: Vector3, desired_world_pos: Vector3, exclude_rids: Array[RID] = []) -> Vector3:
	if not is_inside_tree():
		return desired_world_pos
	var world_3d := get_world_3d()
	if world_3d == null:
		return desired_world_pos
	var space_state := world_3d.direct_space_state
	if space_state == null:
		return desired_world_pos
	var query := PhysicsRayQueryParameters3D.create(eye_world_pos, desired_world_pos)
	query.exclude = exclude_rids
	var hit: Dictionary = space_state.intersect_ray(query)
	if hit.is_empty():
		return desired_world_pos
	var hit_pos: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var back_dir: Vector3 = (eye_world_pos - desired_world_pos).normalized()
	return hit_pos + normal * 0.14 + back_dir * 0.10


func compute_safe_lean_offset(center_eye_world: Vector3, desired_lean: float, exclude_rids: Array[RID] = []) -> Vector3:
	if absf(desired_lean) < 0.001:
		return Vector3.ZERO
	var right_dir: Vector3 = Basis(Vector3.UP, yaw).x.normalized()
	var full_offset: Vector3 = right_dir * (desired_lean * MAX_LEAN_OFFSET_M)
	if not is_inside_tree():
		return full_offset
	var world_3d := get_world_3d()
	if world_3d == null or world_3d.direct_space_state == null:
		return full_offset
	var query := PhysicsRayQueryParameters3D.create(
		center_eye_world,
		center_eye_world + full_offset + right_dir * signf(desired_lean) * 0.18
	)
	query.exclude = exclude_rids
	var hit: Dictionary = world_3d.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return full_offset
	var hit_dist: float = center_eye_world.distance_to(hit["position"])
	var safe_mag: float = clampf(hit_dist - 0.18, 0.0, MAX_LEAN_OFFSET_M)
	return right_dir * (signf(desired_lean) * safe_mag)


func update_camera(
	delta: float,
	eye_height: float,
	speed_mps: float,
	sway_amplitude: float,
	holding_breath: bool,
	ads_active: bool,
	lean_input: float = 0.0,
	recoil_offset_rad: Vector2 = Vector2.ZERO
) -> void:
	_ensure_nodes()
	fp_pivot.position.y = lerpf(fp_pivot.position.y, eye_height, clampf(delta * 10.0, 0.0, 1.0))
	_lean_smooth = move_toward(_lean_smooth, clampf(lean_input, -1.0, 1.0), delta * 7.5)

	_sway_time += delta
	var sway_scale: float = 0.0 if not camera_shake_enabled else (0.25 if holding_breath else 1.0)
	var sway_x: float = sin(_sway_time * 1.15) * sway_amplitude * sway_scale
	var sway_y: float = cos(_sway_time * 1.75) * sway_amplitude * 0.85 * sway_scale

	var bob_y: float = 0.0
	if speed_mps > 0.25 and camera_shake_enabled:
		_bob_time += delta * (4.5 + speed_mps * 1.1)
		bob_y = sin(_bob_time) * clampf(speed_mps * 0.004, 0.0, 0.024)

	# Auto-return to First-Person when aiming down sights or looking through binoculars
	var want_tp: bool = third_person_requested and not ads_active and not binoculars_active
	is_first_person_active = not want_tp
	_tp_blend = move_toward(_tp_blend, 1.0 if want_tp else 0.0, delta * 7.0)

	var exclude: Array[RID] = []
	if get_parent() is CollisionObject3D:
		exclude.append((get_parent() as CollisionObject3D).get_rid())

	var base_eye_world: Vector3 = (fp_pivot.global_position if is_inside_tree() else fp_pivot.position) + Vector3(0.0, bob_y, 0.0)
	var lean_vec: Vector3 = compute_safe_lean_offset(base_eye_world, _lean_smooth, exclude)
	current_lean_amount = clampf(lean_vec.length() / MAX_LEAN_OFFSET_M, 0.0, 1.0) * signf(_lean_smooth)
	var eye_world: Vector3 = base_eye_world + lean_vec

	var final_world: Vector3 = eye_world
	if _tp_blend > 0.001:
		var desired_tp: Vector3 = compute_tp_desired_position(eye_world)
		var safe_tp: Vector3 = resolve_anti_clip_position(eye_world, desired_tp, exclude)
		final_world = eye_world.lerp(safe_tp, _tp_blend)

	var target_rot := Vector3(
		clampf(pitch + sway_y + recoil_offset_rad.y, PITCH_MIN_RAD, PITCH_MAX_RAD),
		yaw + sway_x + recoil_offset_rad.x,
		-current_lean_amount * MAX_LEAN_ROLL_RAD
	)
	if is_inside_tree():
		camera.global_position = final_world
		camera.global_rotation = target_rot
	else:
		camera.position = final_world
		camera.rotation = target_rot
	var target_fov: float = base_fov
	if ads_active and not pip_scope_active:
		target_fov = ads_fov
	elif binoculars_active and not ads_active:
		target_fov = binoculars_fov
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 12.0, 0.0, 1.0))
