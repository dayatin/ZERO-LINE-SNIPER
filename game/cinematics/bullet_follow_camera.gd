class_name BulletFollowCamera
extends Node

## Bullet-Follow Camera, Slow-Motion Time Dilation & Terminal Impact Framing (Stage 7.2).
## Qualifies long-range / critical RK4 trajectories under Policy (OFF / CRITICAL_ONLY / CINEMATIC),
## tracks live ProjectileManager rounds across LAUNCH_CHASE -> TERMINAL_APPROACH -> IMPACT_LINGER,
## and safely restores Engine.time_scale and PlayerCameraRig ownership on finish or skip.

enum Policy {
	OFF = 0,
	CRITICAL_ONLY = 1,
	CINEMATIC = 2,
}

enum Phase {
	INACTIVE = 0,
	LAUNCH_CHASE = 1,
	TERMINAL_APPROACH = 2,
	IMPACT_LINGER = 3,
}

const DEFAULT_LINGER_REAL_S := 0.95
const TERMINAL_RADIUS_M := 18.0
const FLIGHT_TIME_SCALE := 0.24
const IMPACT_TIME_SCALE := 0.14

var policy: Policy = Policy.CINEMATIC
var phase: Phase = Phase.INACTIVE
var apply_engine_time_scale: bool = true
var min_qualify_distance_m: float = 55.0

var cin_rig: CinematicCameraRig = null
var player_rig: PlayerCameraRig = null
var tracked_projectile: ProjectileManager.ProjectileState = null
var predicted_impact_pos: Vector3 = Vector3.ZERO
var actual_impact_pos: Vector3 = Vector3.ZERO
var current_time_scale: float = 1.0
var phase_elapsed_real_s: float = 0.0
var impact_linger_duration_s: float = DEFAULT_LINGER_REAL_S
var impact_received: bool = false
var last_impact_payload: Dictionary = {}
var auto_listen_events: bool = true
var bus_manager: SpatialAudioBusManager = null
var current_dof_focus_m: float = 0.0
var dof_rack_active: bool = false
var shake_trauma: float = 0.0
var last_shake_offset: Vector3 = Vector3.ZERO

var _term_helper: TerminalBallistics = TerminalBallistics.new()
var _smoothed_cam_pos: Vector3 = Vector3.ZERO
var _smoothed_look_tgt: Vector3 = Vector3.ZERO
var _has_smoothed_pose: bool = false
var _last_real_delta_s: float = 0.016


func _ready() -> void:
	if auto_listen_events and EventBus != null and not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
		EventBus.projectile_impacted.connect(_on_projectile_impacted)


func _exit_tree() -> void:
	if EventBus != null and EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
		EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
	_restore_time_scale()
	_restore_dof()
	if phase != Phase.INACTIVE and cin_rig != null:
		cin_rig.restore_player_camera()
	phase = Phase.INACTIVE


func evaluate_shot_qualification(
	muzzle_pos: Vector3,
	launch_dir: Vector3,
	ammo: AmmoSpec,
	solver: BallisticsSolver,
	space_state: PhysicsDirectSpaceState3D,
	exclude_rids: Array[RID] = []
) -> Dictionary:
	if policy == Policy.OFF or space_state == null or solver == null:
		return {"qualifies": false, "reason": "disabled_or_missing_space"}

	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	var pos: Vector3 = muzzle_pos
	var vel: Vector3 = launch_dir.normalized() * v0
	var dt: float = 0.035
	var t: float = 0.0

	while t < 2.6:
		var step_res: Dictionary = solver.step_rk4(pos, vel, dt, ammo, null, t)
		var next_pos: Vector3 = step_res["pos"]
		var q := PhysicsRayQueryParameters3D.create(pos, next_pos)
		q.exclude = exclude_rids
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"]
			var collider: Object = hit.get("collider", null)
			var hz: HitZoneTarget = _term_helper._find_hit_zone_target(collider)
			if hz != null and hz.allow_pass_through:
				pos = next_pos
				vel = step_res["vel"]
				t += dt
				continue
			var dist_m: float = muzzle_pos.distance_to(hp)
			var is_critical: bool = false
			if hz != null:
				var lpos: Vector3 = hz.to_local(hp) if hz.is_inside_tree() else (hp - hz.position)
				var zone_id: HitZoneTarget.Zone = hz.classify_local_hit(lpos)
				is_critical = (zone_id == HitZoneTarget.Zone.HEAD or zone_id == HitZoneTarget.Zone.VITAL_TORSO or hz.armor_rha_mm >= 6.0)
			if dist_m >= min_qualify_distance_m:
				if policy == Policy.CINEMATIC and hz != null:
					return {"qualifies": true, "impact_pos": hp, "distance_m": dist_m, "critical": is_critical}
				if policy == Policy.CRITICAL_ONLY and is_critical:
					return {"qualifies": true, "impact_pos": hp, "distance_m": dist_m, "critical": true}
			return {"qualifies": false, "reason": "below_threshold_or_non_hitzone", "distance_m": dist_m}

		pos = next_pos
		vel = step_res["vel"]
		t += dt

	return {"qualifies": false, "reason": "no_predicted_hit"}


func begin_follow(
	proj: ProjectileManager.ProjectileState,
	pred_impact_pos: Vector3,
	p_cin_rig: CinematicCameraRig,
	p_player_rig: PlayerCameraRig = null
) -> bool:
	if proj == null or p_cin_rig == null:
		return false
	tracked_projectile = proj
	predicted_impact_pos = pred_impact_pos
	actual_impact_pos = pred_impact_pos
	cin_rig = p_cin_rig
	player_rig = p_player_rig
	impact_received = false
	last_impact_payload.clear()
	phase = Phase.LAUNCH_CHASE
	phase_elapsed_real_s = 0.0
	_has_smoothed_pose = false
	shake_trauma = 0.55
	last_shake_offset = Vector3.ZERO
	_set_time_scale(FLIGHT_TIME_SCALE)
	cin_rig.activate_rig(player_rig)
	_pose_camera_for_flight(proj.pos, proj.vel, false)

	if EventBus != null:
		EventBus.bullet_cam_started.emit(pred_impact_pos, proj.origin.distance_to(pred_impact_pos))
	return true


func cancel_follow() -> void:
	if phase == Phase.INACTIVE:
		_restore_time_scale()
		return
	phase = Phase.INACTIVE
	tracked_projectile = null
	_has_smoothed_pose = false
	shake_trauma = 0.0
	_restore_time_scale()
	_restore_dof()
	if cin_rig != null:
		cin_rig.restore_player_camera()
	if EventBus != null:
		EventBus.bullet_cam_finished.emit(true)


func step_bullet_cam(real_delta_s: float, space_state: PhysicsDirectSpaceState3D = null) -> void:
	if phase == Phase.INACTIVE:
		return
	_last_real_delta_s = maxf(real_delta_s, 0.001)
	phase_elapsed_real_s += real_delta_s
	shake_trauma = maxf(shake_trauma - _last_real_delta_s * 1.65, 0.0)

	if phase in [Phase.LAUNCH_CHASE, Phase.TERMINAL_APPROACH]:
		if tracked_projectile == null or not tracked_projectile.active or impact_received:
			_enter_impact_linger()
			return
		var dist_rem: float = tracked_projectile.pos.distance_to(predicted_impact_pos)
		if dist_rem <= TERMINAL_RADIUS_M and phase == Phase.LAUNCH_CHASE:
			phase = Phase.TERMINAL_APPROACH
			shake_trauma = maxf(shake_trauma, 0.44)
			_set_time_scale(IMPACT_TIME_SCALE)
		_pose_camera_for_flight(tracked_projectile.pos, tracked_projectile.vel, phase == Phase.TERMINAL_APPROACH, space_state)
	elif phase == Phase.IMPACT_LINGER:
		var u: float = clampf(phase_elapsed_real_s / maxf(impact_linger_duration_s, 0.1), 0.0, 1.0)
		var ts: float = lerpf(IMPACT_TIME_SCALE, 1.0, u * u)
		_set_time_scale(ts)
		_pose_camera_impact_linger(u, space_state)
		if phase_elapsed_real_s >= impact_linger_duration_s:
			phase = Phase.INACTIVE
			tracked_projectile = null
			_has_smoothed_pose = false
			shake_trauma = 0.0
			_restore_time_scale()
			_restore_dof()
			if cin_rig != null:
				cin_rig.restore_player_camera()
			if EventBus != null:
				EventBus.bullet_cam_finished.emit(false)


func _enter_impact_linger() -> void:
	phase = Phase.IMPACT_LINGER
	phase_elapsed_real_s = 0.0
	shake_trauma = maxf(shake_trauma, 0.68)
	_set_time_scale(IMPACT_TIME_SCALE)
	if EventBus != null:
		EventBus.bullet_cam_impact.emit(actual_impact_pos, last_impact_payload)


func _pose_camera_for_flight(b_pos: Vector3, b_vel: Vector3, is_terminal: bool, space_state: PhysicsDirectSpaceState3D = null) -> void:
	if cin_rig == null:
		return
	cin_rig._ensure_camera()
	var dir: Vector3 = b_vel.normalized() if b_vel.length_squared() > 0.001 else Vector3.FORWARD
	var right: Vector3 = dir.cross(Vector3.UP)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()

	var cam_pos: Vector3
	var look_tgt: Vector3 = b_pos
	var focus_pt: Vector3 = b_pos
	if not is_terminal:
		cam_pos = b_pos - dir * 1.9 + right * 0.65 + Vector3.UP * 0.35
		cin_rig.camera.fov = 44.0
	else:
		# Dramatic three-quarter terminal impact angle ahead/side of impact zone + rack focus toward target
		cam_pos = actual_impact_pos - dir * 3.1 + right * 1.45 + Vector3.UP * 0.65
		look_tgt = b_pos.lerp(actual_impact_pos, 0.6)
		focus_pt = b_pos.lerp(actual_impact_pos, 0.72)
		cin_rig.camera.fov = 34.0

	if space_state != null:
		var q := PhysicsRayQueryParameters3D.create(look_tgt, cam_pos)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit.get("position", cam_pos)
			if hp.distance_to(cam_pos) > 0.25:
				cam_pos = hp + (hit.get("normal", Vector3.UP) as Vector3) * 0.14

	_apply_spring_pose_and_dof(cam_pos, look_tgt, focus_pt)


func _pose_camera_impact_linger(u: float, space_state: PhysicsDirectSpaceState3D = null) -> void:
	if cin_rig == null:
		return
	cin_rig._ensure_camera()
	var ang: float = deg_to_rad(-25.0 + 38.0 * u)
	var offset := Vector3(sin(ang) * 2.4, 0.75, cos(ang) * 2.4)
	var cam_pos: Vector3 = actual_impact_pos + offset
	if space_state != null:
		var q := PhysicsRayQueryParameters3D.create(actual_impact_pos + Vector3(0.0, 0.2, 0.0), cam_pos)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			cam_pos = (hit.get("position", cam_pos) as Vector3) + (hit.get("normal", Vector3.UP) as Vector3) * 0.14
	cin_rig.camera.fov = lerpf(34.0, 42.0, u)
	_apply_spring_pose_and_dof(cam_pos, actual_impact_pos, actual_impact_pos)


func _apply_spring_pose_and_dof(desired_pos: Vector3, desired_tgt: Vector3, focus_point: Vector3) -> void:
	if not _has_smoothed_pose:
		_smoothed_cam_pos = desired_pos
		_smoothed_look_tgt = desired_tgt
		_has_smoothed_pose = true
	else:
		var damp: float = clampf(_last_real_delta_s * 14.0, 0.12, 0.92)
		_smoothed_cam_pos = _smoothed_cam_pos.lerp(desired_pos, damp)
		_smoothed_look_tgt = _smoothed_look_tgt.lerp(desired_tgt, damp)

	var shake_amp: float = shake_trauma * shake_trauma * 0.055
	last_shake_offset = Vector3(
		sin(phase_elapsed_real_s * 54.0) * shake_amp,
		cos(phase_elapsed_real_s * 43.0) * shake_amp * 0.8,
		sin(phase_elapsed_real_s * 31.0) * shake_amp * 0.4
	)
	var final_pos: Vector3 = _smoothed_cam_pos + last_shake_offset
	_orient_rig(final_pos, _smoothed_look_tgt)

	var f_dist: float = maxf(final_pos.distance_to(focus_point), 0.4)
	current_dof_focus_m = f_dist
	if cin_rig != null and cin_rig.cam_attributes != null:
		var attrs: CameraAttributesPractical = cin_rig.cam_attributes
		attrs.dof_blur_far_enabled = true
		attrs.dof_blur_far_distance = f_dist + 1.15
		attrs.dof_blur_near_enabled = true
		attrs.dof_blur_near_distance = maxf(f_dist - 0.85, 0.15)
		attrs.dof_blur_amount = 0.20 if phase != Phase.IMPACT_LINGER else 0.14
		dof_rack_active = true


func _restore_dof() -> void:
	dof_rack_active = false
	current_dof_focus_m = 0.0
	if cin_rig != null and cin_rig.cam_attributes != null:
		cin_rig.cam_attributes.dof_blur_far_enabled = false
		cin_rig.cam_attributes.dof_blur_near_enabled = false


func _orient_rig(cam_pos: Vector3, look_tgt: Vector3) -> void:
	var dir: Vector3 = look_tgt - cam_pos
	var b := Basis.IDENTITY
	if dir.length_squared() > 0.0001:
		var z_axis: Vector3 = -dir.normalized()
		var up_ref: Vector3 = Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
		var x_axis: Vector3 = up_ref.cross(z_axis).normalized()
		var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
		b = Basis(x_axis, y_axis, z_axis).orthonormalized()
	var xf := Transform3D(b, cam_pos)
	if cin_rig.is_inside_tree():
		cin_rig.global_transform = xf
	else:
		cin_rig.transform = xf


func _set_time_scale(ts: float) -> void:
	current_time_scale = clampf(ts, 0.10, 1.0)
	if apply_engine_time_scale:
		Engine.time_scale = current_time_scale
	if bus_manager != null:
		bus_manager.apply_time_dilation_audio(current_time_scale)


func _restore_time_scale() -> void:
	current_time_scale = 1.0
	if apply_engine_time_scale:
		Engine.time_scale = 1.0
	if bus_manager != null:
		bus_manager.apply_time_dilation_audio(1.0)


func _on_projectile_impacted(impact: Dictionary) -> void:
	if phase in [Phase.LAUNCH_CHASE, Phase.TERMINAL_APPROACH]:
		if str(impact.get("outcome", "STOP")) == "PENETRATE" and tracked_projectile != null and tracked_projectile.active:
			return
		last_impact_payload = impact.duplicate(true)
		var hp: Variant = impact.get("hit_pos", null)
		if hp is Vector3:
			actual_impact_pos = hp as Vector3
		impact_received = true
