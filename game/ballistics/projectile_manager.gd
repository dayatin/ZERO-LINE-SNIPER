class_name ProjectileManager
extends Node3D

## Manages live pooled 6-DOF projectiles, 4x RK4 substeps per frame, swept raycast
## collision detection (prevents tunneling), and kinetic impact telemetry (Stage 2.3).

const MAX_FLIGHT_TIME_S := 5.5
const SUBSTEPS := 4

class ProjectileState extends RefCounted:
	var active: bool = false
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3.ZERO
	var origin: Vector3 = Vector3.ZERO
	var age_s: float = 0.0
	var ricochet_count: int = 0
	var penetration_count: int = 0
	var had_any_impact: bool = false
	var had_target_hit: bool = false
	var weapon_id: String = ""
	var ammo: AmmoSpec = null
	var tracer_mesh: MeshInstance3D = null

var solver: BallisticsSolver = BallisticsSolver.new()
var terminal: TerminalBallistics = TerminalBallistics.new()
var pool_manager: PoolManager = PoolManager.new()
var active_projectiles: Array[ProjectileState] = []
var exclude_rids: Array[RID] = []
var last_impact: Dictionary = {}
var total_impacts: int = 0

var _tracer_mesh_res: ArrayMesh
var _tracer_mat: StandardMaterial3D
var _all_tracers: Array[MeshInstance3D] = []


func _ready() -> void:
	_ensure_pool()


func _exit_tree() -> void:
	for mi: MeshInstance3D in _all_tracers:
		if is_instance_valid(mi) and mi.get_parent() == null:
			mi.free()
	_all_tracers.clear()


func _ensure_pool() -> void:
	if _tracer_mesh_res != null:
		return
	_tracer_mesh_res = ProceduralMeshLibrary.create_icosphere_mesh(0.045, 5, 8)

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.albedo_color = Color(1.0, 0.85, 0.35)
	_tracer_mat.emission_enabled = true
	_tracer_mat.emission = Color(1.0, 0.72, 0.22)
	_tracer_mat.emission_energy_multiplier = 2.8

	pool_manager.register_pool(&"projectiles", func() -> ProjectileState:
		var st := ProjectileState.new()
		var mi := MeshInstance3D.new()
		mi.mesh = _tracer_mesh_res
		mi.material_override = _tracer_mat
		mi.visible = false
		st.tracer_mesh = mi
		_all_tracers.append(mi)
		return st
	, 16, 64)


func spawn_projectile(
	muzzle_pos: Vector3,
	launch_dir: Vector3,
	ammo: AmmoSpec,
	weapon_id: String = "",
	shooter_rids: Array[RID] = []
) -> ProjectileState:
	_ensure_pool()
	var st: ProjectileState = pool_manager.acquire(&"projectiles") as ProjectileState
	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	st.active = true
	st.origin = muzzle_pos
	st.pos = muzzle_pos
	st.vel = launch_dir.normalized() * v0
	st.age_s = 0.0
	st.ricochet_count = 0
	st.penetration_count = 0
	st.had_any_impact = false
	st.had_target_hit = false
	st.weapon_id = weapon_id
	st.ammo = ammo
	if st.tracer_mesh != null:
		if st.tracer_mesh.get_parent() == null and is_inside_tree():
			add_child(st.tracer_mesh)
		st.tracer_mesh.position = muzzle_pos
		st.tracer_mesh.visible = true
	active_projectiles.append(st)
	for r: RID in shooter_rids:
		if not (r in exclude_rids):
			exclude_rids.append(r)
	if EventBus != null:
		EventBus.projectile_launched.emit(weapon_id, ammo.id if ammo != null else "", muzzle_pos, st.vel)
	return st


func step_projectiles(delta: float, space_state_override: PhysicsDirectSpaceState3D = null) -> void:
	solver.wind_field.advance_time(delta)
	if active_projectiles.is_empty():
		return

	var space_state: PhysicsDirectSpaceState3D = space_state_override
	if space_state == null and is_inside_tree() and get_world_3d() != null:
		space_state = get_world_3d().direct_space_state

	var clamped_dt: float = clampf(delta, 0.0005, 0.05)
	var sub_dt: float = clamped_dt / float(SUBSTEPS)

	var i: int = active_projectiles.size() - 1
	while i >= 0:
		var p: ProjectileState = active_projectiles[i]
		var hit_found: bool = false

		for _s: int in range(SUBSTEPS):
			var prev_pos: Vector3 = p.pos
			var res: Dictionary = solver.step_rk4(p.pos, p.vel, sub_dt, p.ammo, null, p.age_s)
			p.pos = res["pos"]
			p.vel = res["vel"]
			p.age_s += sub_dt

			if space_state != null:
				var q := PhysicsRayQueryParameters3D.create(prev_pos, p.pos)
				q.exclude = exclude_rids
				var hit: Dictionary = space_state.intersect_ray(q)
				if not hit.is_empty():
					var term_res: Dictionary = terminal.evaluate_hit(
						space_state,
						hit["position"],
						hit.get("normal", Vector3.UP),
						hit.get("collider", null),
						p.vel,
						p.ammo,
						p.ricochet_count,
						p.penetration_count
					)
					_record_impact(p, hit, term_res)
					var outcome: int = int(term_res.get("outcome", TerminalBallistics.Outcome.STOP))
					if outcome == TerminalBallistics.Outcome.RICOCHET:
						p.ricochet_count += 1
						p.pos = term_res["exit_pos"]
						p.vel = term_res["exit_vel"]
						if EventBus != null:
							EventBus.projectile_ricocheted.emit(last_impact)
					elif outcome == TerminalBallistics.Outcome.PENETRATE:
						p.penetration_count += 1
						p.pos = term_res["exit_pos"]
						p.vel = term_res["exit_vel"]
						if EventBus != null:
							EventBus.projectile_penetrated.emit(last_impact)
					else:
						hit_found = true
						break

		if hit_found or p.age_s >= MAX_FLIGHT_TIME_S:
			if p.age_s >= MAX_FLIGHT_TIME_S and not p.had_any_impact and EventBus != null:
				EventBus.projectile_missed.emit({
					"weapon_id": p.weapon_id,
					"ammo_id": p.ammo.id if p.ammo != null else "",
					"distance_m": snappedf(p.origin.distance_to(p.pos), 0.1),
					"reason": "NO_IMPACT_MAX_FLIGHT",
				})
			_recycle_projectile(i)
		elif p.tracer_mesh != null:
			p.tracer_mesh.position = p.pos
		i -= 1


func _record_impact(p: ProjectileState, hit: Dictionary, term_res: Dictionary = {}) -> void:
	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
	var collider: Object = hit.get("collider", null)
	var collider_name: String = "World"
	if collider is Node:
		var n: Node = collider as Node
		collider_name = n.name
		var cur: Node = n
		while cur != null:
			if "SteelTarget_" in cur.name or "Barrier" in cur.name or "Watchtower" in cur.name or "Bench" in cur.name or "Enemy" in cur.name or "HVT" in cur.name or "Radar" in cur.name or "Truck" in cur.name:
				collider_name = cur.name
				break
			if cur.get_parent() != null and (collider_name == "StaticBody3D" or collider_name == "CollisionBody" or collider_name.ends_with("_COL")):
				collider_name = cur.get_parent().name
			cur = cur.get_parent()

	var mass: float = p.ammo.bullet_mass_kg if p.ammo != null else 0.01134
	var speed: float = p.vel.length()
	var energy_j: float = 0.5 * mass * speed * speed
	var dist_m: float = p.origin.distance_to(hit_pos)
	var outcome_idx: int = int(term_res.get("outcome", TerminalBallistics.Outcome.STOP))
	var hz: Dictionary = term_res.get("hit_zone", {}) as Dictionary
	var is_target_hit: bool = (not hz.is_empty()) or ("SteelTarget" in collider_name) or ("Enemy" in collider_name) or ("HVT" in collider_name) or ("Radar" in collider_name)
	var points: int = 0
	if is_target_hit:
		points = 100 + roundi(dist_m * 0.5)
		var z_name: String = str(hz.get("zone", ""))
		if z_name == "HEAD":
			points += 200
		elif z_name == "VITAL_TORSO":
			points += 100
		elif z_name == "ARMOR_PLATE" and not bool(hz.get("armor_defeated", true)):
			points = 25
		if outcome_idx == TerminalBallistics.Outcome.RICOCHET:
			points += 25

	p.had_any_impact = true
	p.had_target_hit = p.had_target_hit or is_target_hit

	last_impact = {
		"weapon_id": p.weapon_id,
		"ammo_id": p.ammo.id if p.ammo != null else "",
		"collider_name": collider_name,
		"target_name": collider_name,
		"surface_material": term_res.get("surface_material", "concrete"),
		"outcome": TerminalBallistics.OUTCOME_NAMES[outcome_idx],
		"hit_zone": hz,
		"is_target_hit": is_target_hit,
		"points": points,
		"wind_at_impact": solver.wind_field.sample_wind_at(hit_pos, true),
		"hit_pos": hit_pos,
		"hit_normal": hit_normal,
		"distance_m": snappedf(dist_m, 0.1),
		"time_of_flight_s": snappedf(p.age_s, 0.001),
		"impact_speed_mps": snappedf(speed, 0.1),
		"kinetic_energy_j": snappedf(energy_j, 1.0),
	}
	total_impacts += 1
	if EventBus != null:
		EventBus.projectile_impacted.emit(last_impact)


func _recycle_projectile(idx: int) -> void:
	var p: ProjectileState = active_projectiles[idx]
	p.active = false
	if p.tracer_mesh != null:
		p.tracer_mesh.visible = false
	active_projectiles.remove_at(idx)
	pool_manager.release(&"projectiles", p)


func _physics_process(delta: float) -> void:
	step_projectiles(delta)
