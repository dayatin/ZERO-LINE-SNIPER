class_name BallisticsSolver
extends RefCounted

## Numerical 6-DOF-ready external ballistics solver for Stage 0.2 vertical-slice POC.
## Simulates gravity, altitude/temperature-adjusted air density, quadratic drag,
## and 3D crosswind/headwind vector fields.

const GRAVITY := 9.80665
const SEA_LEVEL_AIR_DENSITY := 1.225 # kg/m^3 at 15 C, 1013.25 hPa

var muzzle_velocity: float = 860.0        # m/s (.308 / 7.62 match baseline)
var bullet_mass_kg: float = 0.01134       # 175 gr = 11.34 g
var drag_coefficient: float = 0.245       # G7-like effective Cd
var cross_section_m2: float = 0.0000480   # 7.82 mm diameter cross-section
var altitude_m: float = 400.0
var temperature_c: float = 15.0
var wind_velocity: Vector3 = Vector3(4.5, 0.0, -1.2) # m/s (X = crosswind, Z = head/tail)


func get_air_density() -> float:
	# Barometric approximation scaled by temperature (Kelvin).
	var temp_k: float = maxf(temperature_c + 273.15, 200.0)
	var pressure_ratio: float = exp(-altitude_m / 8434.5)
	return SEA_LEVEL_AIR_DENSITY * pressure_ratio * (288.15 / temp_k)


func compute_acceleration(velocity: Vector3, wind: Vector3) -> Vector3:
	var rel_vel: Vector3 = velocity - wind
	var speed: float = rel_vel.length()
	var drag_accel := Vector3.ZERO
	if speed > 0.001:
		var rho: float = get_air_density()
		var drag_force_mag: float = 0.5 * rho * drag_coefficient * cross_section_m2 * speed * speed
		drag_accel = -rel_vel.normalized() * (drag_force_mag / bullet_mass_kg)
	return Vector3(0.0, -GRAVITY, 0.0) + drag_accel


func step_rk4(pos: Vector3, vel: Vector3, dt: float, wind: Vector3) -> Dictionary:
	var k1_v: Vector3 = compute_acceleration(vel, wind)
	var k1_p: Vector3 = vel

	var k2_v: Vector3 = compute_acceleration(vel + k1_v * (0.5 * dt), wind)
	var k2_p: Vector3 = vel + k1_v * (0.5 * dt)

	var k3_v: Vector3 = compute_acceleration(vel + k2_v * (0.5 * dt), wind)
	var k3_p: Vector3 = vel + k2_v * (0.5 * dt)

	var k4_v: Vector3 = compute_acceleration(vel + k3_v * dt, wind)
	var k4_p: Vector3 = vel + k3_v * dt

	var next_pos: Vector3 = pos + (k1_p + 2.0 * k2_p + 2.0 * k3_p + k4_p) * (dt / 6.0)
	var next_vel: Vector3 = vel + (k1_v + 2.0 * k2_v + 2.0 * k3_v + k4_v) * (dt / 6.0)
	return {"pos": next_pos, "vel": next_vel}


func compute_zero_pitch_rad(zero_distance_m: float, dt: float = 0.005) -> float:
	# Binary search for elevation pitch angle so bullet crosses Y=0 at Z=-zero_distance_m in calm wind.
	var low: float = 0.0
	var high: float = deg_to_rad(5.0)
	for _i in range(24):
		var mid: float = 0.5 * (low + high)
		var dir := Vector3(0.0, sin(mid), -cos(mid))
		var sim := simulate_to_distance(Vector3.ZERO, dir, zero_distance_m, Vector3.ZERO, dt)
		if sim.pos.y < 0.0:
			low = mid
		else:
			high = mid
	return 0.5 * (low + high)


func simulate_to_distance(
	origin: Vector3,
	direction: Vector3,
	target_distance_m: float,
	wind: Vector3,
	dt: float = 0.005,
	max_time_s: float = 5.0
) -> Dictionary:
	var pos: Vector3 = origin
	var vel: Vector3 = direction.normalized() * muzzle_velocity
	var t: float = 0.0
	var prev_pos: Vector3 = pos
	var prev_t: float = 0.0

	while t < max_time_s:
		var res := step_rk4(pos, vel, dt, wind)
		prev_pos = pos
		prev_t = t
		pos = res.pos
		vel = res.vel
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
				"drift_m": hit_pos.x - origin.x
			}

	return {
		"reached": false,
		"pos": pos,
		"vel": vel,
		"time_s": t,
		"speed_mps": vel.length(),
		"drop_m": pos.y - origin.y,
		"drift_m": pos.x - origin.x
	}
