class_name WindField3D
extends RefCounted

## Layered Micro-Climate Wind Corridors (REQ-VIS-002, Stage 2.3).
## Combines baseline atmospheric wind, altitude shear gradient, gust oscillation,
## and spatially bounded WindCorridor zones (valley funnels, ridge shear, coastal gusts).

class WindCorridor extends RefCounted:
	var id: String = ""
	var center: Vector3 = Vector3.ZERO
	var half_extents: Vector3 = Vector3(50.0, 25.0, 50.0)
	var wind_delta: Vector3 = Vector3.ZERO
	var falloff_m: float = 12.0

var base_wind_mps: Vector3 = Vector3(3.2, 0.0, -0.6) # X=crosswind, Z=head/tail
var altitude_shear_per_100m: Vector3 = Vector3(0.45, 0.0, 0.0)
var gust_amplitude_mps: float = 0.85
var gust_frequency_hz: float = 0.22
var time_s: float = 0.0
var corridors: Array[WindCorridor] = []


func clear_corridors() -> void:
	corridors.clear()


func add_corridor(id: String, center: Vector3, half_extents: Vector3, wind_delta: Vector3, falloff_m: float = 12.0) -> WindCorridor:
	var c := WindCorridor.new()
	c.id = id
	c.center = center
	c.half_extents = half_extents
	c.wind_delta = wind_delta
	c.falloff_m = maxf(falloff_m, 1.0)
	corridors.append(c)
	return c


func advance_time(delta_s: float) -> void:
	time_s += delta_s


func sample_wind_at(world_pos: Vector3, include_gusts: bool = true) -> Vector3:
	var wind: Vector3 = base_wind_mps + altitude_shear_per_100m * (maxf(world_pos.y, 0.0) / 100.0)

	if include_gusts and gust_amplitude_mps > 0.0:
		var phase: float = time_s * TAU * gust_frequency_hz + world_pos.z * 0.012
		var gust_factor: float = sin(phase) * 0.65 + cos(phase * 1.7) * 0.35
		var base_dir: Vector3 = base_wind_mps.normalized() if base_wind_mps.length_squared() > 0.001 else Vector3.RIGHT
		wind += base_dir * (gust_amplitude_mps * gust_factor)

	for c: WindCorridor in corridors:
		var d: Vector3 = (world_pos - c.center).abs()
		if d.x <= c.half_extents.x and d.y <= c.half_extents.y and d.z <= c.half_extents.z:
			var edge_x: float = clampf((c.half_extents.x - d.x) / c.falloff_m, 0.0, 1.0)
			var edge_y: float = clampf((c.half_extents.y - d.y) / c.falloff_m, 0.0, 1.0)
			var edge_z: float = clampf((c.half_extents.z - d.z) / c.falloff_m, 0.0, 1.0)
			var weight: float = minf(edge_x, minf(edge_y, edge_z))
			wind += c.wind_delta * weight

	return wind
