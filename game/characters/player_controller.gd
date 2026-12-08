class_name PlayerController
extends CharacterBody3D

## Grounded physical CharacterBody3D controller for Zero Line (Stage 1.3).
## Couples stances, overhead clearance, walk/jog/sprint/crawl speeds, stamina,
## heart rate (BPM), breath-hold stability, noise emission, and silhouette profile.

enum Stance {
	STANDING = 0,
	CROUCHING = 1,
	PRONE = 2,
}

const STANCE_NAMES := ["Standing", "Crouching", "Prone"]
const CAPSULE_RADIUS := 0.34
const STANCE_HEIGHTS := {
	Stance.STANDING: 1.80,
	Stance.CROUCHING: 1.22,
	Stance.PRONE: 0.50,
}
const EYE_HEIGHTS := {
	Stance.STANDING: 1.68,
	Stance.CROUCHING: 1.10,
	Stance.PRONE: 0.38,
}
const STANCE_STABILITY := {
	Stance.STANDING: 1.0,
	Stance.CROUCHING: 0.65,
	Stance.PRONE: 0.35,
}
const SILHOUETTE_PROFILE := {
	Stance.STANDING: 1.0,
	Stance.CROUCHING: 0.55,
	Stance.PRONE: 0.15,
}

const SPEED_WALK := 1.8
const SPEED_JOG := 3.6
const SPEED_SPRINT := 6.2
const SPEED_CROUCH := 2.1
const SPEED_CROUCH_SPRINT := 3.2
const SPEED_PRONE := 0.95
const JUMP_VELOCITY := 4.4
const GRAVITY := 9.80665

@export var camera_rig_path: NodePath = NodePath("PlayerCameraRig")
@export var collider_path: NodePath = NodePath("CollisionShape3D")

var stance: Stance = Stance.STANDING
var stamina: float = 100.0
var heart_rate_bpm: float = 62.0
var noise_radius_m: float = 0.4
var current_speed_mps: float = 0.0
var is_sprinting: bool = false
var is_holding_breath: bool = false
var is_walking_slow: bool = false
var breath_exhausted: bool = false

var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _camera_rig: PlayerCameraRig
var _input_adapter: InputAdapter


func _ready() -> void:
	floor_max_angle = deg_to_rad(45.0)
	_ensure_collider()
	if has_node(camera_rig_path):
		_camera_rig = get_node(camera_rig_path) as PlayerCameraRig
	if ServiceRegistry != null and ServiceRegistry.has_service(&"input_adapter"):
		_input_adapter = ServiceRegistry.get_service(&"input_adapter") as InputAdapter


func _ensure_collider() -> void:
	if _collider == null and has_node(collider_path):
		_collider = get_node(collider_path) as CollisionShape3D
	if _collider == null:
		_collider = CollisionShape3D.new()
		_collider.name = "CollisionShape3D"
		add_child(_collider)
	if _collider.shape is CapsuleShape3D:
		_capsule = _collider.shape as CapsuleShape3D
	else:
		_capsule = CapsuleShape3D.new()
		_collider.shape = _capsule
	_apply_stance_collider(stance)


func _apply_stance_collider(target: Stance) -> void:
	if _capsule == null or _collider == null:
		return
	var h: float = float(STANCE_HEIGHTS[target])
	_capsule.radius = CAPSULE_RADIUS
	_capsule.height = h
	_collider.position = Vector3(0.0, h * 0.5, 0.0)


func can_adopt_stance(target: Stance) -> bool:
	if int(target) >= int(stance):
		return true
	if not is_inside_tree():
		return true
	var world_3d := get_world_3d()
	if world_3d == null:
		return true
	var space_state := world_3d.direct_space_state
	if space_state == null:
		return true

	var target_h: float = float(STANCE_HEIGHTS[target])
	var current_h: float = float(STANCE_HEIGHTS[stance])
	var check_start_y: float = current_h * 0.5
	var check_end_y: float = target_h + 0.05
	var offsets := [
		Vector3.ZERO,
		Vector3(0.22, 0.0, 0.0),
		Vector3(-0.22, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.22),
		Vector3(0.0, 0.0, -0.22),
	]
	for off: Vector3 in offsets:
		var from_pt: Vector3 = global_position + Vector3(off.x, check_start_y, off.z)
		var to_pt: Vector3 = global_position + Vector3(off.x, check_end_y, off.z)
		var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
		query.exclude = [get_rid()]
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			return false
	return true


func request_stance(target: Stance) -> bool:
	if target == stance:
		return true
	if not can_adopt_stance(target):
		return false
	stance = target
	_apply_stance_collider(stance)
	if EventBus != null:
		EventBus.player_stance_changed.emit(int(stance), STANCE_NAMES[int(stance)])
	return true


func get_eye_height() -> float:
	return float(EYE_HEIGHTS[stance])


func get_sway_amplitude() -> float:
	var stance_mult: float = float(STANCE_STABILITY[stance])
	var exertion_mult: float = 1.0 + clampf((heart_rate_bpm - 62.0) / 70.0, 0.0, 1.5)
	return 0.0022 * stance_mult * exertion_mult


func get_silhouette_factor() -> float:
	return float(SILHOUETTE_PROFILE[stance])


func _resolve_desired_stance(input: InputAdapter) -> void:
	var want_prone: bool = input.is_action_active(&"prone")
	var want_crouch: bool = input.is_action_active(&"crouch")
	if want_prone:
		request_stance(Stance.PRONE)
	elif want_crouch:
		request_stance(Stance.CROUCHING)
	else:
		if not request_stance(Stance.STANDING) and stance == Stance.PRONE:
			request_stance(Stance.CROUCHING)


func step_simulation(delta: float, input: InputAdapter) -> void:
	if input == null:
		return

	if input.consume_just_pressed(&"toggle_camera_view") and _camera_rig != null:
		_camera_rig.third_person_requested = not _camera_rig.third_person_requested

	var aim_delta: Vector2 = input.consume_aim_delta(delta)
	if _camera_rig != null:
		_camera_rig.apply_aim_delta(aim_delta)

	_resolve_desired_stance(input)

	var move_2d: Vector2 = input.get_move_vector()
	var is_moving: bool = move_2d.length() > 0.05
	var ads_active: bool = input.is_action_active(&"ads")
	var sprint_pressed: bool = input.is_action_active(&"sprint")

	is_sprinting = sprint_pressed and is_moving and not ads_active and stance != Stance.PRONE and stamina > 4.0
	if is_sprinting and stamina <= 0.5:
		is_sprinting = false

	var breath_req: bool = input.is_action_active(&"hold_breath") and ads_active
	if breath_req and not breath_exhausted and stamina > 5.0:
		is_holding_breath = true
	else:
		is_holding_breath = false
		if breath_req and stamina <= 5.0:
			breath_exhausted = true
	if stamina >= 25.0:
		breath_exhausted = false

	# Stamina & Heart-Rate physical coupling
	if is_sprinting:
		stamina = maxf(stamina - 18.0 * delta, 0.0)
	elif is_holding_breath:
		stamina = maxf(stamina - 14.0 * delta, 0.0)
	else:
		var regen: float = 18.0 if (not is_moving and stance != Stance.STANDING) else 12.0
		stamina = minf(stamina + regen * delta, 100.0)

	var target_hr: float = 62.0
	if is_sprinting:
		target_hr = 152.0
	elif is_moving:
		target_hr = 88.0 if stance == Stance.STANDING else 76.0
	elif is_holding_breath:
		target_hr = 74.0
	target_hr += (100.0 - stamina) * 0.25
	var hr_rate: float = 18.0 if target_hr > heart_rate_bpm else 8.0
	heart_rate_bpm = move_toward(heart_rate_bpm, target_hr, hr_rate * delta)

	# Determine target movement speed
	var max_speed: float = SPEED_JOG
	match stance:
		Stance.STANDING:
			if is_sprinting:
				max_speed = SPEED_SPRINT
			elif ads_active or is_walking_slow:
				max_speed = SPEED_WALK
			else:
				max_speed = SPEED_JOG
		Stance.CROUCHING:
			max_speed = SPEED_CROUCH_SPRINT if is_sprinting else SPEED_CROUCH
		Stance.PRONE:
			max_speed = SPEED_PRONE

	var yaw_rad: float = _camera_rig.yaw if _camera_rig != null else rotation.y
	var basis_yaw := Basis(Vector3.UP, yaw_rad)
	var wish_dir: Vector3 = (basis_yaw * Vector3(move_2d.x, 0.0, move_2d.y))
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()

	var target_vel_xz := wish_dir * max_speed
	var accel: float = 12.0 if is_on_floor() else 3.5
	velocity.x = move_toward(velocity.x, target_vel_xz.x, accel * maxf(max_speed, 2.0) * delta)
	velocity.z = move_toward(velocity.z, target_vel_xz.z, accel * maxf(max_speed, 2.0) * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif input.consume_just_pressed(&"jump_vault") and stance == Stance.STANDING:
		velocity.y = JUMP_VELOCITY

	move_and_slide()
	current_speed_mps = Vector2(velocity.x, velocity.z).length()

	# Acoustic noise radius coupling (meters)
	if current_speed_mps < 0.2:
		noise_radius_m = 0.4
	elif stance == Stance.PRONE:
		noise_radius_m = 2.5
	elif stance == Stance.CROUCHING:
		noise_radius_m = 8.0 if is_sprinting else 5.0
	elif is_sprinting:
		noise_radius_m = 26.0
	elif current_speed_mps <= SPEED_WALK + 0.3:
		noise_radius_m = 7.5
	else:
		noise_radius_m = 14.0

	if _camera_rig != null:
		_camera_rig.update_camera(delta, get_eye_height(), current_speed_mps, get_sway_amplitude(), is_holding_breath, ads_active)


func _physics_process(delta: float) -> void:
	if _input_adapter == null and ServiceRegistry != null and ServiceRegistry.has_service(&"input_adapter"):
		_input_adapter = ServiceRegistry.get_service(&"input_adapter") as InputAdapter
	step_simulation(delta, _input_adapter)
