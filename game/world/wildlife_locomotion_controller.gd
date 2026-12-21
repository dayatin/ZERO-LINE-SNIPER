class_name WildlifeLocomotionController
extends RefCounted

## Realistic Multi-Class Wildlife Locomotion & Animation Driver (Subphase P29.2).
## Drives QUADRUPED (terrain-aligned gaits & slope pitch/roll), FLYING (turn banking &
## soaring/flapping cadence), and SWIMMING (subsurface depth clamp & tail undulation)
## directly from WildlifeSpeciesRegistry specs.


class LocomotionState extends RefCounted:
	var species_id: String = ""
	var locomotion_class: String = "QUADRUPED"
	var position: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3.ZERO
	var yaw_rad: float = 0.0
	var bank_rad: float = 0.0
	var gait_name: String = "IDLE"
	var anim_clip: String = "Idle_Graze"
	var anim_speed_scale: float = 1.0
	var phase_s: float = 0.0


static func compute_terrain_aligned_basis(yaw_rad: float, terrain_normal: Vector3) -> Basis:
	var up: Vector3 = terrain_normal.normalized() if terrain_normal.length_squared() > 0.001 else Vector3.UP
	var fwd_flat := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	var right: Vector3 = up.cross(fwd_flat)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var fwd_aligned: Vector3 = right.cross(up).normalized()
	return Basis(right, up, fwd_aligned).orthonormalized()


static func step_quadruped(
	st: LocomotionState,
	species_spec: Dictionary,
	target_pos: Vector3,
	urgency: float,
	delta_s: float,
	ground_y: float = 0.0,
	terrain_normal: Vector3 = Vector3.UP
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	st.phase_s += dt
	var walk_s: float = float(species_spec.get("walk_mps", 1.6))
	var trot_s: float = float(species_spec.get("trot_mps", 4.2))
	var sprint_s: float = float(species_spec.get("sprint_mps", 9.5))

	var to_t := Vector3(target_pos.x - st.position.x, 0.0, target_pos.z - st.position.z)
	var dist: float = to_t.length()
	var desired_speed: float = 0.0
	if dist > 0.65:
		if urgency >= 0.75:
			desired_speed = sprint_s
		elif urgency >= 0.35:
			desired_speed = trot_s
		else:
			desired_speed = walk_s

	var cur_speed: float = Vector2(st.velocity.x, st.velocity.z).length()
	var accel: float = 10.0 if desired_speed > cur_speed else 12.0
	var new_speed: float = move_toward(cur_speed, desired_speed, accel * dt)

	if dist > 0.65:
		var target_yaw: float = atan2(to_t.x, to_t.z)
		var max_turn: float = (4.8 if urgency >= 0.75 else 2.8) * dt
		var diff: float = wrapf(target_yaw - st.yaw_rad, -PI, PI)
		st.yaw_rad = wrapf(st.yaw_rad + clampf(diff, -max_turn, max_turn), -PI, PI)

	var fwd := Vector3(sin(st.yaw_rad), 0.0, cos(st.yaw_rad))
	st.velocity = fwd * new_speed
	st.position += st.velocity * dt
	st.position.y = ground_y

	if new_speed < 0.25:
		st.gait_name = "IDLE"
		st.anim_clip = "Idle_Graze"
		st.anim_speed_scale = 1.0
	elif new_speed <= walk_s * 1.25:
		st.gait_name = "WALK"
		st.anim_clip = "Walk_Forage"
		st.anim_speed_scale = clampf(new_speed / maxf(walk_s, 0.5), 0.75, 1.35)
	elif new_speed <= trot_s * 1.25:
		st.gait_name = "TROT"
		st.anim_clip = "Trot_Alert"
		st.anim_speed_scale = clampf(new_speed / maxf(trot_s, 1.0), 0.85, 1.35)
	else:
		st.gait_name = "GALLOP"
		st.anim_clip = "Flee_Gallop"
		st.anim_speed_scale = clampf(new_speed / maxf(sprint_s, 2.0), 0.90, 1.45)

	var aligned_basis: Basis = compute_terrain_aligned_basis(st.yaw_rad, terrain_normal)
	return {
		"position": st.position,
		"basis": aligned_basis,
		"speed_mps": snappedf(new_speed, 0.01),
		"gait": st.gait_name,
		"anim_clip": st.anim_clip,
		"anim_speed_scale": snappedf(st.anim_speed_scale, 0.01),
	}


static func step_avian(
	st: LocomotionState,
	species_spec: Dictionary,
	target_pos: Vector3,
	urgency: float,
	delta_s: float,
	min_alt_y: float = 4.0,
	max_alt_y: float = 65.0
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	st.phase_s += dt
	var cruise_s: float = float(species_spec.get("trot_mps", 9.0))
	var sprint_s: float = float(species_spec.get("sprint_mps", 15.0))
	var speed: float = lerpf(cruise_s, sprint_s, clampf(urgency, 0.0, 1.0))

	var to_t: Vector3 = target_pos - st.position
	var flat_t := Vector3(to_t.x, 0.0, to_t.z)
	var yaw_rate: float = 0.0
	if flat_t.length_squared() > 0.25:
		var target_yaw: float = atan2(flat_t.x, flat_t.z)
		var diff: float = wrapf(target_yaw - st.yaw_rad, -PI, PI)
		var turn_step: float = clampf(diff, -2.4 * dt, 2.4 * dt)
		yaw_rate = turn_step / maxf(dt, 0.001)
		st.yaw_rad = wrapf(st.yaw_rad + turn_step, -PI, PI)

	var target_bank: float = clampf(-yaw_rate * 0.38, -0.68, 0.68)
	st.bank_rad = lerpf(st.bank_rad, target_bank, minf(dt * 6.0, 1.0))

	var climb_vel: float = clampf(to_t.y, -4.5, 5.5)
	var fwd := Vector3(sin(st.yaw_rad), 0.0, cos(st.yaw_rad))
	st.velocity = fwd * speed + Vector3(0.0, climb_vel, 0.0)
	st.position += st.velocity * dt
	st.position.y = clampf(st.position.y, min_alt_y, max_alt_y)

	var is_climbing: bool = climb_vel > 0.45 or urgency >= 0.65
	st.gait_name = "FLAP" if is_climbing else "SOAR"
	st.anim_clip = "Wing_Flap" if is_climbing else "Thermal_Glide"
	st.anim_speed_scale = 1.25 if urgency >= 0.65 else 1.0

	var b := Basis(Vector3.UP, st.yaw_rad) * Basis(Vector3.FORWARD, st.bank_rad)
	return {
		"position": st.position,
		"basis": b.orthonormalized(),
		"speed_mps": snappedf(speed, 0.01),
		"bank_rad": snappedf(st.bank_rad, 0.001),
		"gait": st.gait_name,
		"anim_clip": st.anim_clip,
	}


static func step_aquatic(
	st: LocomotionState,
	species_spec: Dictionary,
	target_pos: Vector3,
	urgency: float,
	delta_s: float,
	water_surface_y: float = 0.0,
	bed_y: float = -8.0
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	st.phase_s += dt
	var cruise_s: float = float(species_spec.get("trot_mps", 1.8))
	var sprint_s: float = float(species_spec.get("sprint_mps", 3.6))
	var speed: float = lerpf(cruise_s, sprint_s, clampf(urgency, 0.0, 1.0))

	var to_t: Vector3 = target_pos - st.position
	var flat_t := Vector3(to_t.x, 0.0, to_t.z)
	if flat_t.length_squared() > 0.1:
		var target_yaw: float = atan2(flat_t.x, flat_t.z)
		var diff: float = wrapf(target_yaw - st.yaw_rad, -PI, PI)
		st.yaw_rad = wrapf(st.yaw_rad + clampf(diff, -3.2 * dt, 3.2 * dt), -PI, PI)

	var tail_sway: float = sin(st.phase_s * (6.5 + urgency * 5.0)) * 0.14
	var eff_yaw: float = st.yaw_rad + tail_sway
	var fwd := Vector3(sin(eff_yaw), 0.0, cos(eff_yaw))
	st.velocity = fwd * speed + Vector3(0.0, clampf(to_t.y, -1.5, 1.5), 0.0)
	st.position += st.velocity * dt
	var max_subsurface_y: float = water_surface_y - 0.35
	st.position.y = clampf(st.position.y, bed_y + 0.3, max_subsurface_y)

	st.gait_name = "DART" if urgency >= 0.65 else "SWIM"
	st.anim_clip = "Swim_Dart" if urgency >= 0.65 else "Swim_Cruise"
	return {
		"position": st.position,
		"yaw_rad": eff_yaw,
		"speed_mps": snappedf(speed, 0.01),
		"gait": st.gait_name,
		"anim_clip": st.anim_clip,
	}


static func sync_animation_player(st: LocomotionState, anim_player: AnimationPlayer) -> bool:
	if st == null or anim_player == null or st.anim_clip.is_empty():
		return false
	if not anim_player.has_animation(StringName(st.anim_clip)):
		return false
	anim_player.speed_scale = clampf(st.anim_speed_scale, 0.4, 2.2)
	if String(anim_player.current_animation) != st.anim_clip:
		anim_player.play(StringName(st.anim_clip), 0.18)
	return true
