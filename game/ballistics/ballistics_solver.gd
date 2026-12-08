class_name BallisticsSolver
extends RefCounted

## Production 6-DOF-Ready Numerical RK4 Ballistics Solver (Stage 2.3).
## Models gravity, altitude/temperature/humidity air density, G7-calibrated drag,
## spatially-varying WindField3D sampling, plus optional Spin Drift & Coriolis deflection.

const GRAVITY := 9.80665
const SEA_LEVEL_AIR_DENSITY := 1.225 # kg/m^3 at 15 C, 1013.25 hPa, 0% RH
const EARTH_ROTATION_RAD_S := 0.00007292115

var altitude_m: float = 350.0
var temperature_c: float = 15.0
var humidity_pct: float = 45.0 # 0..100% RH (humid air is slightly less dense)
var latitude_deg: float = 45.0

var enable_spin_drift: bool = true
var enable_coriolis: bool = false
var barrel_twist_right_hand: bool = true
var wind_field: WindField3D = WindField3D.new()


func get_air_density() -> float:
	var temp_k: float = maxf(temperature_c + 273.15, 200.0)
	var pressure_ratio: float = exp(-altitude_m / 8434.5)
	# Virtual temperature humidity correction (~0.38% lighter at 100% RH, 15C)
	var rh: float = clampf(humidity_pct / 100.0, 0.0, 1.0)
	var humidity_factor: float = 1.0 - (0.0045 * rh * clampf(temp_k / 288.15, 0.5, 2.0))
	return SEA_LEVEL_AIR_DENSITY * pressure_ratio * (288.15 / temp_k) * humidity_factor


func compute_acceleration(
	world_pos: Vector3,
	velocity: Vector3,
	ammo: AmmoSpec,
	wind_override: Variant = null,
	flight_time_s: float = 0.0
) -> Vector3:
	var wind: Vector3 = wind_override if wind_override is Vector3 else wind_field.sample_wind_at(world_pos, true)
	var rel_vel: Vector3 = velocity - wind
	var speed: float = rel_vel.length()

	var mass: float = ammo.bullet_mass_kg if ammo != null else 0.01134
	var cd: float = ammo.ballistic_coefficient_g7 if ammo != null else 0.245
	var area: float = ammo.cross_section_m2 if ammo != null else 0.000048

	var accel := Vector3(0.0, -GRAVITY, 0.0)
	if speed > 0.001:
		var rho: float = get_air_density()
		var drag_force: float = 0.5 * rho * cd * area * speed * speed
		accel -= rel_vel.normalized() * (drag_force / maxf(mass, 0.001))

	# Spin drift (yaw of repose lateral acceleration perpendicular to velocity & UP)
	if enable_spin_drift and speed > 10.0 and flight_time_s > 0.02:
		var horiz_fwd := Vector3(velocity.x, 0.0, velocity.z)
		if horiz_fwd.length_squared() > 0.01:
			var right_vec: Vector3 = horiz_fwd.normalized().cross(Vector3.UP).normalized()
			var spin_sign: float = 1.0 if barrel_twist_right_hand else -1.0
			# Calibrated so 7.62 match drifts ~0.14m right at 800m and ~0.24m at 1000m
			accel += right_vec * (spin_sign * 0.55 * flight_time_s)

	# Optional Coriolis deflection (-2 * Omega x v)
	if enable_coriolis:
		var lat_rad: float = deg_to_rad(latitude_deg)
		var omega := Vector3(0.0, sin(lat_rad), -cos(lat_rad)) * EARTH_ROTATION_RAD_S
		accel += -2.0 * omega.cross(velocity)

	return accel


func step_rk4(
	pos: Vector3,
	vel: Vector3,
	dt: float,
	ammo: AmmoSpec,
	wind_override: Variant = null,
	flight_time_s: float = 0.0
) -> Dictionary:
	var k1_v: Vector3 = compute_acceleration(pos, vel, ammo, wind_override, flight_time_s)
	var k1_p: Vector3 = vel

	var k2_v: Vector3 = compute_acceleration(pos + k1_p * (0.5 * dt), vel + k1_v * (0.5 * dt), ammo, wind_override, flight_time_s + 0.5 * dt)
	var k2_p: Vector3 = vel + k1_v * (0.5 * dt)

	var k3_v: Vector3 = compute_acceleration(pos + k2_p * (0.5 * dt), vel + k2_v * (0.5 * dt), ammo, wind_override, flight_time_s + 0.5 * dt)
	var k3_p: Vector3 = vel + k2_v * (0.5 * dt)

	var k4_v: Vector3 = compute_acceleration(pos + k3_p * dt, vel + k3_v * dt, ammo, wind_override, flight_time_s + dt)
	var k4_p: Vector3 = vel + k3_v * dt

	return {
		"pos": pos + (k1_p + 2.0 * k2_p + 2.0 * k3_p + k4_p) * (dt / 6.0),
		"vel": vel + (k1_v + 2.0 * k2_v + 2.0 * k3_v + k4_v) * (dt / 6.0),
	}


func simulate_to_distance(
	origin: Vector3,
	direction: Vector3,
	target_distance_m: float,
	ammo: AmmoSpec,
	wind_override: Variant = Vector3.ZERO,
	dt: float = 0.005,
	max_time_s: float = 6.0
) -> Dictionary:
	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	var pos: Vector3 = origin
	var vel: Vector3 = direction.normalized() * v0
	var t: float = 0.0
	var prev_pos: Vector3 = pos
	var prev_t: float = 0.0

	while t < max_time_s:
		var res: Dictionary = step_rk4(pos, vel, dt, ammo, wind_override, t)
		prev_pos = pos
		prev_t = t
		pos = res["pos"]
		vel = res["vel"]
		t += dt
		var dist_z: float = -(pos.z - origin.z)
		if dist_z >= target_distance_m:
			var prev_z: float = -(prev_pos.z - origin.z)
			var frac: float = clampf((target_distance_m - prev_z) / maxf(dist_z - prev_z, 0.0001), 0.0, 1.0)
			var hit_pos: Vector3 = prev_pos.lerp(pos, frac)
			var hit_t: float = lerpf(prev_t, t, frac)
			return {
				"reached": true,
				"pos": hit_pos,
				"vel": vel,
				"time_s": hit_t,
				"speed_mps": vel.length(),
				"drop_m": hit_pos.y - origin.y,
				"drift_m": hit_pos.x - origin.x,
			}

	return {
		"reached": false,
		"pos": pos,
		"vel": vel,
		"time_s": t,
		"speed_mps": vel.length(),
		"drop_m": pos.y - origin.y,
		"drift_m": pos.x - origin.x,
	}


func solve_zero_pitch_rad(zero_distance_m: float, ammo: AmmoSpec, dt: float = 0.005) -> float:
	# Exact RK4 binary search zeroing in calm wind (matching live projectile solver)
	var low: float = 0.0
	var high: float = deg_to_rad(8.0)
	for _i: int in range(26):
		var mid: float = 0.5 * (low + high)
		var dir := Vector3(0.0, sin(mid), -cos(mid))
		var sim: Dictionary = simulate_to_distance(Vector3.ZERO, dir, zero_distance_m, ammo, Vector3.ZERO, dt)
		if not sim.get("reached", false) or float(sim.get("drop_m", -1.0)) < 0.0:
			low = mid
		else:
			high = mid
	return 0.5 * (low + high)
