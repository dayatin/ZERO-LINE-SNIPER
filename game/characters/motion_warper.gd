class_name MotionWarper
extends RefCounted

## Stage 3.5 Vault, Mantle & Ladder Motion-Warping Align Controller.
## Smoothly warps character world translation (Hermite/Bezier arc) and facing
## yaw onto target ledge/ladder anchors without jarring single-frame snaps.

var active: bool = false
var warp_mode: String = ""
var elapsed_s: float = 0.0
var duration_s: float = 0.45

var start_pos: Vector3 = Vector3.ZERO
var apex_pos: Vector3 = Vector3.ZERO
var target_pos: Vector3 = Vector3.ZERO
var start_yaw_rad: float = 0.0
var target_yaw_rad: float = 0.0

var current_pos: Vector3 = Vector3.ZERO
var current_yaw_rad: float = 0.0
var normalized_progress: float = 0.0


func begin_vault_warp(
	p_start: Vector3,
	p_apex: Vector3,
	p_target: Vector3,
	p_start_yaw: float,
	p_duration: float
) -> void:
	active = true
	warp_mode = "VAULT_MANTLE"
	elapsed_s = 0.0
	duration_s = maxf(p_duration, 0.05)
	start_pos = p_start
	apex_pos = p_apex
	target_pos = p_target
	current_pos = p_start
	start_yaw_rad = p_start_yaw
	var flat_dir := Vector3(p_target.x - p_start.x, 0.0, p_target.z - p_start.z)
	if flat_dir.length_squared() > 0.001:
		target_yaw_rad = atan2(-flat_dir.x, -flat_dir.z)
	else:
		target_yaw_rad = p_start_yaw
	current_yaw_rad = start_yaw_rad
	normalized_progress = 0.0


func step_vault_warp(delta: float) -> Dictionary:
	if not active:
		return {"done": true, "pos": current_pos, "yaw_rad": current_yaw_rad, "progress": 1.0}
	elapsed_s += delta
	normalized_progress = clampf(elapsed_s / duration_s, 0.0, 1.0)
	# Smooth ease-in-out timing parameter so launch and touchdown settle naturally
	var s: float = normalized_progress
	var smooth_t: float = s * s * (3.0 - 2.0 * s)
	var a: Vector3 = start_pos.lerp(apex_pos, smooth_t)
	var b: Vector3 = apex_pos.lerp(target_pos, smooth_t)
	current_pos = a.lerp(b, smooth_t)
	current_yaw_rad = lerp_angle(start_yaw_rad, target_yaw_rad, clampf(s * 2.2, 0.0, 1.0))

	if normalized_progress >= 1.0:
		active = false
		return {"done": true, "pos": target_pos, "yaw_rad": target_yaw_rad, "progress": 1.0}
	return {"done": false, "pos": current_pos, "yaw_rad": current_yaw_rad, "progress": normalized_progress}


static func compute_climb_anchor_blend(cur_pos: Vector3, climb_volume_pos: Vector3, delta: float) -> Vector3:
	var blend: float = minf(delta * 14.0, 1.0)
	return Vector3(
		lerpf(cur_pos.x, climb_volume_pos.x, blend),
		cur_pos.y,
		lerpf(cur_pos.z, climb_volume_pos.z, blend)
	)


static func smooth_stance_height(current_h: float, target_h: float, delta: float) -> float:
	return lerpf(current_h, target_h, minf(delta * 11.0, 1.0))


static func compute_cover_brace_offset(has_wall_ahead: bool, wall_normal: Vector3, delta: float, cur_offset: Vector3) -> Vector3:
	var target: Vector3 = (wall_normal.normalized() * 0.16) if has_wall_ahead else Vector3.ZERO
	return cur_offset.lerp(target, minf(delta * 10.0, 1.0))


func begin_cover_snap_warp(
	p_start: Vector3,
	p_cover_pos: Vector3,
	p_cover_normal: Vector3,
	p_start_yaw: float,
	p_duration: float = 0.28
) -> void:
	active = true
	warp_mode = "COVER_SNAP"
	elapsed_s = 0.0
	duration_s = maxf(p_duration, 0.05)
	start_pos = p_start
	target_pos = p_cover_pos
	apex_pos = p_start.lerp(p_cover_pos, 0.5)
	current_pos = p_start
	start_yaw_rad = p_start_yaw
	var n_flat := Vector3(p_cover_normal.x, 0.0, p_cover_normal.z)
	if n_flat.length_squared() > 0.001:
		var nf: Vector3 = n_flat.normalized()
		target_yaw_rad = atan2(-nf.x, -nf.z)
	else:
		target_yaw_rad = p_start_yaw
	current_yaw_rad = start_yaw_rad
	normalized_progress = 0.0


func step_cover_snap_warp(delta: float) -> Dictionary:
	if not active or warp_mode != "COVER_SNAP":
		return {"done": true, "pos": current_pos, "yaw_rad": current_yaw_rad, "progress": 1.0}
	elapsed_s += maxf(delta, 0.0)
	normalized_progress = clampf(elapsed_s / duration_s, 0.0, 1.0)
	var s: float = normalized_progress
	var ease_t: float = 1.0 - pow(1.0 - s, 3.0)
	current_pos = start_pos.lerp(target_pos, ease_t)
	current_yaw_rad = lerp_angle(start_yaw_rad, target_yaw_rad, ease_t)
	if normalized_progress >= 1.0:
		active = false
		return {"done": true, "pos": target_pos, "yaw_rad": target_yaw_rad, "progress": 1.0}
	return {"done": false, "pos": current_pos, "yaw_rad": current_yaw_rad, "progress": normalized_progress}
