class_name CounterSniperController
extends RefCounted

## Counter-Sniper Target Selection & Ballistic Firing Controller (Stage 5.4).
## Prioritizes high-ground glint detections & narrowed acoustic nests, computes gravity-compensated
## elevation lead using BallisticsSolver, and fires live ProjectileManager rounds cleanly.

const BASE_COOLDOWN_S := 1.65
const FLARE_COOLDOWN_S := 18.0
const TRIANGULATION_CLUSTER_RADIUS_M := 15.0

var fire_cooldown_s: float = 0.0
var flare_cooldown_s: float = 0.0
var shots_fired: int = 0
var shots_from_current_nest: int = 0
var relocations_count: int = 0
var flares_deployed: int = 0
var last_aim_pitch_rad: float = 0.0
var last_dispersion_deg: float = 0.0
var thermal_baffled_cloak: bool = false

var triangulated_pos: Vector3 = Vector3.ZERO
var triangulated_cone_deg: float = 45.0
var triangulation_shots: int = 0
var overwatch_nests: Array[Vector3] = []

var _solver: BallisticsSolver = BallisticsSolver.new()


func can_fire() -> bool:
	return fire_cooldown_s <= 0.0


func step(delta_s: float) -> void:
	var dt: float = maxf(delta_s, 0.0)
	fire_cooldown_s = maxf(fire_cooldown_s - dt, 0.0)
	flare_cooldown_s = maxf(flare_cooldown_s - dt, 0.0)


func get_thermal_signature_multiplier() -> float:
	return 0.28 if thermal_baffled_cloak else 1.0


func register_overwatch_nests(nests: Array[Vector3]) -> void:
	overwatch_nests = nests.duplicate()


func record_hostile_shot(estimated_origin: Vector3, initial_cone_deg: float = 36.0) -> Dictionary:
	if triangulation_shots > 0 and triangulated_pos.distance_to(estimated_origin) <= TRIANGULATION_CLUSTER_RADIUS_M:
		triangulation_shots += 1
		var w: float = 1.0 / float(triangulation_shots)
		triangulated_pos = triangulated_pos.lerp(estimated_origin, w)
		triangulated_cone_deg = maxf(triangulated_cone_deg * 0.52, 3.0)
	else:
		triangulation_shots = 1
		triangulated_pos = estimated_origin
		triangulated_cone_deg = clampf(initial_cone_deg, 4.0, 75.0)
	return {
		"triangulation_shots": triangulation_shots,
		"triangulated_pos": triangulated_pos,
		"triangulated_cone_deg": snappedf(triangulated_cone_deg, 0.1),
		"locked": triangulated_cone_deg <= 10.0,
	}


func evaluate_relocation(
	current_pos: Vector3,
	threat_pos: Vector3,
	suppression_level: float = 0.0,
	cover_graph: TacticalCoverGraph = null,
	npc_numeric_id: int = -1
) -> Dictionary:
	var should_move: bool = shots_from_current_nest >= 2 or suppression_level >= 0.45
	if not should_move:
		return {"relocate": false, "target_pos": current_pos, "reason": "nest_secure"}

	var best_pos: Vector3 = Vector3.ZERO
	var found: bool = false
	var best_score: float = -INF
	for n: Vector3 in overwatch_nests:
		var d_cur: float = current_pos.distance_to(n)
		if d_cur < 12.0:
			continue
		var d_threat: float = n.distance_to(threat_pos)
		var sc: float = d_threat * 0.5 + d_cur * 0.2
		if sc > best_score:
			best_score = sc
			best_pos = n
			found = true

	if not found and cover_graph != null:
		var cn: TacticalCoverGraph.CoverNode = cover_graph.find_flank_cover(current_pos, threat_pos, npc_numeric_id, 1.0)
		if cn != null and current_pos.distance_to(cn.world_pos) >= 8.0:
			cover_graph.reserve_cover(cn, npc_numeric_id)
			best_pos = cn.world_pos
			found = true

	if not found:
		return {"relocate": false, "target_pos": current_pos, "reason": "no_alternate_nest"}

	shots_from_current_nest = 0
	relocations_count += 1
	return {
		"relocate": true,
		"target_pos": best_pos,
		"reason": "suppressed" if suppression_level >= 0.45 else "post_shot_reposition",
		"relocations_count": relocations_count,
	}


func deploy_illumination_flare(
	npc_id: String,
	target_pos: Vector3,
	is_dark_or_night: bool = true
) -> Dictionary:
	if not is_dark_or_night:
		return {"deployed": false, "reason": "daylight_unnecessary"}
	if flare_cooldown_s > 0.0:
		return {"deployed": false, "reason": "cooldown"}
	flare_cooldown_s = FLARE_COOLDOWN_S
	flares_deployed += 1
	var flare_origin: Vector3 = target_pos + Vector3(0.0, 18.0, 0.0)
	if EventBus != null:
		EventBus.counter_sniper_flare_deployed.emit(npc_id, flare_origin, 45.0, 10.0)
	return {
		"deployed": true,
		"origin": flare_origin,
		"bloom_radius_m": 45.0,
		"duration_s": 10.0,
		"flares_deployed": flares_deployed,
	}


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
	shots_from_current_nest += 1
	return pm.spawn_projectile(muzzle, launch_dir, ammo, shooter.equipped_weapon_id, exclude_rids)
