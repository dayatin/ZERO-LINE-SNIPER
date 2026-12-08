class_name CounterSniperController
extends RefCounted

## Counter-Sniper Target Selection & Ballistic Firing Controller (Stage 5.4).
## Prioritizes high-ground glint detections & narrowed acoustic nests, computes gravity-compensated
## elevation lead using BallisticsSolver, and fires live ProjectileManager rounds cleanly.

const BASE_COOLDOWN_S := 1.65

var fire_cooldown_s: float = 0.0
var shots_fired: int = 0
var last_aim_pitch_rad: float = 0.0
var last_dispersion_deg: float = 0.0

var _solver: BallisticsSolver = BallisticsSolver.new()


func can_fire() -> bool:
	return fire_cooldown_s <= 0.0


func step(delta_s: float) -> void:
	fire_cooldown_s = maxf(fire_cooldown_s - delta_s, 0.0)


func compute_compensated_launch_dir(
	muzzle_pos: Vector3,
	target_pos: Vector3,
	ammo: AmmoSpec,
	wind_mps: Vector3 = Vector3.ZERO
) -> Vector3:
	var to_tgt: Vector3 = target_pos - muzzle_pos
	var horiz_dist: float = Vector2(to_tgt.x, to_tgt.z).length()
	if horiz_dist < 1.0:
		return to_tgt.normalized()

	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	var tof_est: float = horiz_dist / maxf(v0 * 0.92, 100.0)
	var drop_comp_m: float = 0.5 * 9.80665 * tof_est * tof_est
	var wind_lead: Vector3 = -wind_mps * tof_est * 0.38
	var aim_point: Vector3 = target_pos + Vector3(wind_lead.x, drop_comp_m, wind_lead.z)
	var aim_vec: Vector3 = aim_point - muzzle_pos
	last_aim_pitch_rad = atan2(aim_vec.y, Vector2(aim_vec.x, aim_vec.z).length())
	return aim_vec.normalized()


func attempt_counter_fire(
	shooter: TacticalNpcAgent,
	target_pos: Vector3,
	bearing_cone_deg: float,
	pm: ProjectileManager,
	ammo: AmmoSpec,
	is_counter_sniper: bool = true
) -> ProjectileManager.ProjectileState:
	if shooter == null or pm == null or not can_fire():
		return null
	if shooter.visual_rig != null and shooter.visual_rig.damage_reactor.is_dead:
		return null

	var muzzle: Vector3 = (shooter.global_position if shooter.is_inside_tree() else shooter.position) + Vector3(0.0, 1.52, 0.0)
	var wind_now: Vector3 = pm.solver.wind_field.sample_wind_at(muzzle, false)
	var base_dir: Vector3 = compute_compensated_launch_dir(muzzle, target_pos, ammo, wind_now)

	# Narrower acoustic lock or direct LOS produces tight accuracy; wide cone suppresses loosely
	var spread_deg: float = clampf(bearing_cone_deg * (0.04 if is_counter_sniper else 0.10), 0.15, 4.5)
	last_dispersion_deg = spread_deg
	var spread_rad: float = deg_to_rad(spread_deg * 0.25)
	var jitter_basis := Basis(Vector3.UP, spread_rad)
	var launch_dir: Vector3 = (jitter_basis * base_dir).normalized()

	var exclude_rids: Array[RID] = []
	if shooter.visual_rig != null:
		if shooter.visual_rig.head_hit_zone != null and shooter.visual_rig.head_hit_zone.get_child_count() > 0:
			var hb: CollisionObject3D = shooter.visual_rig.head_hit_zone.get_child(0) as CollisionObject3D
			if hb != null:
				exclude_rids.append(hb.get_rid())
		if shooter.visual_rig.chest_hit_zone != null and shooter.visual_rig.chest_hit_zone.get_child_count() > 0:
			var cb: CollisionObject3D = shooter.visual_rig.chest_hit_zone.get_child(0) as CollisionObject3D
			if cb != null:
				exclude_rids.append(cb.get_rid())

	fire_cooldown_s = BASE_COOLDOWN_S if is_counter_sniper else 0.95
	shots_fired += 1
	return pm.spawn_projectile(muzzle, launch_dir, ammo, shooter.equipped_weapon_id, exclude_rids)
