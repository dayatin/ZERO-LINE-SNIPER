class_name TerminalBallistics
extends RefCounted

## Evaluates terminal projectile interactions: grazing ricochet, barrier penetration
## with exit speed/energy decay, and armor/hit-zone resolution (Stage 2.4).

enum Outcome {
	STOP = 0,
	RICOCHET = 1,
	PENETRATE = 2,
}

const OUTCOME_NAMES := ["STOP", "RICOCHET", "PENETRATE"]
const MAX_RICOCHETS := 2
const MAX_PENETRATIONS := 3
const MAX_PROBE_DEPTH_M := 0.85

var material_table: SurfaceMaterialTable = SurfaceMaterialTable.new()


func compute_remaining_penetration_mm(ammo: AmmoSpec, current_speed_mps: float) -> float:
	var base_pen: float = ammo.armor_penetration_mm if ammo != null else 6.5
	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	var speed_ratio: float = clampf(current_speed_mps / maxf(v0, 1.0), 0.05, 1.25)
	return base_pen * speed_ratio


func compute_grazing_angle_deg(incoming_dir: Vector3, hit_normal: Vector3) -> float:
	# Grazing angle = angle between projectile trajectory and surface tangent plane (0 = parallel, 90 = perpendicular)
	var cos_n: float = absf(incoming_dir.normalized().dot(hit_normal.normalized()))
	var angle_from_normal_deg: float = rad_to_deg(acos(clampf(cos_n, 0.0, 1.0)))
	return clampf(90.0 - angle_from_normal_deg, 0.0, 90.0)


func evaluate_hit(
	space_state: PhysicsDirectSpaceState3D,
	hit_pos: Vector3,
	hit_normal: Vector3,
	collider: Object,
	velocity: Vector3,
	ammo: AmmoSpec,
	ricochet_count: int,
	penetration_count: int
) -> Dictionary:
	var speed: float = velocity.length()
	var dir: Vector3 = velocity.normalized() if speed > 0.001 else Vector3.FORWARD
	var mat_id: String = SurfaceMaterialTable.resolve_surface_id(collider)
	var mat_props: Dictionary = material_table.get_material_props(mat_id)

	var hit_zone_target: HitZoneTarget = _find_hit_zone_target(collider)
	var zone_result: Dictionary = {}
	if hit_zone_target != null:
		var rem_pen: float = compute_remaining_penetration_mm(ammo, speed)
		var base_dmg: float = ammo.base_damage if ammo != null else 100.0
		var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
		var energy_scale: float = clampf(pow(speed / maxf(v0, 1.0), 1.4), 0.15, 1.2)
		zone_result = hit_zone_target.apply_hit(hit_pos, base_dmg * energy_scale, rem_pen)
		if not hit_zone_target.allow_pass_through:
			return {
				"outcome": Outcome.STOP,
				"surface_material": mat_id,
				"hit_zone": zone_result,
			}

	# 1. Grazing ricochet check
	var grazing_deg: float = compute_grazing_angle_deg(dir, hit_normal)
	var max_ric_deg: float = float(mat_props.get("ricochet_max_grazing_deg", 0.0))
	if ricochet_count < MAX_RICOCHETS and speed > 120.0 and max_ric_deg > 0.0 and grazing_deg <= max_ric_deg:
		var retain: float = float(mat_props.get("ricochet_velocity_retain", 0.50))
		var reflected_dir: Vector3 = dir.bounce(hit_normal.normalized()).normalized()
		return {
			"outcome": Outcome.RICOCHET,
			"surface_material": mat_id,
			"grazing_deg": snappedf(grazing_deg, 0.1),
			"exit_pos": hit_pos + hit_normal.normalized() * 0.03,
			"exit_vel": reflected_dir * (speed * retain),
			"hit_zone": zone_result,
		}

	# 2. Barrier thickness & penetration check
	if penetration_count < MAX_PENETRATIONS and space_state != null and speed > 140.0:
		var pen_budget_mm: float = compute_remaining_penetration_mm(ammo, speed)
		var rha_per_m: float = float(mat_props.get("penetration_rha_per_m", 260.0))
		var max_thickness_m: float = pen_budget_mm / maxf(rha_per_m, 1.0)
		if max_thickness_m >= 0.015:
			var probe_len: float = minf(max_thickness_m * 1.15, MAX_PROBE_DEPTH_M)
			var far_pt: Vector3 = hit_pos + dir * probe_len
			# Cast backward from far_pt to hit_pos to find exit face of the SAME collider
			var back_q := PhysicsRayQueryParameters3D.create(far_pt, hit_pos + dir * 0.005)
			var back_hit: Dictionary = space_state.intersect_ray(back_q)
			if not back_hit.is_empty() and back_hit.get("collider") != collider:
				# Another object sat behind the barrier within probe_len; tighten probe halfway toward hit_pos
				var mid_pt: Vector3 = hit_pos + dir * minf(0.18, probe_len * 0.45)
				back_q = PhysicsRayQueryParameters3D.create(mid_pt, hit_pos + dir * 0.005)
				back_hit = space_state.intersect_ray(back_q)
			if not back_hit.is_empty() and back_hit.get("collider") == collider:
				var exit_face: Vector3 = back_hit["position"]
				var thickness_m: float = hit_pos.distance_to(exit_face)
				var required_rha_mm: float = thickness_m * rha_per_m
				if thickness_m > 0.002 and required_rha_mm <= pen_budget_mm:
					var frac_used: float = clampf(required_rha_mm / maxf(pen_budget_mm, 0.01), 0.05, 0.92)
					var retain_min: float = float(mat_props.get("penetration_velocity_retain_min", 0.35))
					var speed_mult: float = lerpf(0.92, retain_min, frac_used)
					return {
						"outcome": Outcome.PENETRATE,
						"surface_material": mat_id,
						"thickness_m": snappedf(thickness_m, 0.001),
						"exit_pos": exit_face + dir * 0.04,
						"exit_vel": dir * (speed * speed_mult),
						"hit_zone": zone_result,
					}

	return {
		"outcome": Outcome.STOP,
		"surface_material": mat_id,
		"hit_zone": zone_result,
	}


func _find_hit_zone_target(collider: Object) -> HitZoneTarget:
	if collider == null or not (collider is Node):
		return null
	var cur: Node = collider as Node
	while cur != null:
		if cur is HitZoneTarget:
			return cur as HitZoneTarget
		for child: Node in cur.get_children():
			if child is HitZoneTarget:
				return child as HitZoneTarget
		cur = cur.get_parent()
	return null
