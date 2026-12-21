class_name SpatialAcousticsController
extends RefCounted

## Biome & Interior Spatial Acoustics Solver (Subphase P32.3).
## Computes physically plausible slapback echo delay/feedback across the 4 campaign biomes,
## interior enclosure reverb parameters, distance air-absorption LPF cutoff Hz, and
## obstacle occlusion attenuation for gunshots, impacts, and environmental cues.

const BIOME_ACOUSTIC_PROFILES := {
	"boreal_alpine": {"echo_delay_ms": 420.0, "echo_feedback": 0.34, "reverb_wet": 0.24, "room_size": 0.72, "lpf_air_hz": 12500.0},
	"arid_canyon": {"echo_delay_ms": 680.0, "echo_feedback": 0.56, "reverb_wet": 0.38, "room_size": 0.88, "lpf_air_hz": 15200.0},
	"subarctic_snow": {"echo_delay_ms": 240.0, "echo_feedback": 0.16, "reverb_wet": 0.14, "room_size": 0.45, "lpf_air_hz": 9200.0},
	"coastal_harbor": {"echo_delay_ms": 510.0, "echo_feedback": 0.40, "reverb_wet": 0.30, "room_size": 0.78, "lpf_air_hz": 11400.0},
}

const INTERIOR_REVERB_PRESETS := {
	"subarctic_command_bunker": {"reverb_wet": 0.62, "room_size": 0.38, "damping": 0.25, "lpf_hz": 6800.0},
	"boreal_ranger_cabin": {"reverb_wet": 0.34, "room_size": 0.28, "damping": 0.65, "lpf_hz": 9400.0},
	"harbor_lighthouse_gallery": {"reverb_wet": 0.54, "room_size": 0.44, "damping": 0.32, "lpf_hz": 7800.0},
	"boreal_rock_cave": {"reverb_wet": 0.72, "room_size": 0.68, "damping": 0.20, "lpf_hz": 5900.0},
}

var active_biome_id: String = "boreal_alpine"
var active_interior_zone_id: String = ""
var interior_blend_01: float = 0.0
var weather_masking_factor: float = 0.0


func configure_environment(biome_id: String, interior_zone_id: String = "", p_interior_blend: float = 0.0, p_weather_mask: float = 0.0) -> void:
	active_biome_id = biome_id if BIOME_ACOUSTIC_PROFILES.has(biome_id) else "boreal_alpine"
	active_interior_zone_id = interior_zone_id
	interior_blend_01 = clampf(p_interior_blend, 0.0, 1.0)
	weather_masking_factor = clampf(p_weather_mask, 0.0, 1.0)


func evaluate_sound_path(source_pos: Vector3, listener_pos: Vector3, listener_fwd: Vector3, occluded: bool = false, occlusion_thickness_m: float = 0.0) -> Dictionary:
	var biome: Dictionary = BIOME_ACOUSTIC_PROFILES.get(active_biome_id, BIOME_ACOUSTIC_PROFILES["boreal_alpine"])
	var interior: Dictionary = INTERIOR_REVERB_PRESETS.get(active_interior_zone_id, {"reverb_wet": float(biome["reverb_wet"]), "room_size": float(biome["room_size"]), "damping": 0.5, "lpf_hz": float(biome["lpf_air_hz"])})

	var delta: Vector3 = source_pos - listener_pos
	var dist_m: float = delta.length()
	var dist_atten_db: float = clampf(-6.0 * log(maxf(dist_m, 1.0)) / log(2.0), -48.0, 0.0)

	# Air-absorption LPF drops smoothly with distance & heavy storm masking
	var base_air_hz: float = lerpf(float(biome["lpf_air_hz"]), float(interior["lpf_hz"]), interior_blend_01)
	var dist_lpf_hz: float = clampf(base_air_hz * exp(-dist_m * 0.0022) * (1.0 - weather_masking_factor * 0.35), 900.0, 18000.0)

	# Solid-cover occlusion attenuation & muffling
	var occ_db: float = 0.0
	var final_lpf_hz: float = dist_lpf_hz
	if occluded:
		occ_db = -clampf(6.5 + occlusion_thickness_m * 4.5, 6.5, 24.0)
		final_lpf_hz = minf(final_lpf_hz, clampf(2200.0 - occlusion_thickness_m * 280.0, 650.0, 2200.0))

	# Blend outdoor biome echo vs interior enclosure reverb
	var reverb_wet: float = lerpf(float(biome["reverb_wet"]), float(interior["reverb_wet"]), interior_blend_01)
	var room_size: float = lerpf(float(biome["room_size"]), float(interior["room_size"]), interior_blend_01)
	var echo_delay_ms: float = float(biome["echo_delay_ms"]) * (1.0 - interior_blend_01 * 0.72)
	var echo_feedback: float = float(biome["echo_feedback"]) * (1.0 - interior_blend_01 * 0.55)

	# Signed horizontal azimuth [-180..180 deg] relative to listener forward
	var fwd_flat := Vector3(listener_fwd.x, 0.0, listener_fwd.z).normalized()
	if fwd_flat.length_squared() < 0.001:
		fwd_flat = Vector3.FORWARD
	var src_flat := Vector3(delta.x, 0.0, delta.z).normalized()
	var az_deg: float = 0.0
	if src_flat.length_squared() > 0.001:
		var cross_y: float = fwd_flat.cross(src_flat).y
		az_deg = rad_to_deg(atan2(-cross_y, fwd_flat.dot(src_flat)))

	return {
		"biome_id": active_biome_id,
		"distance_m": snappedf(dist_m, 0.1),
		"attenuation_db": snappedf(dist_atten_db + occ_db, 0.1),
		"occlusion_db": snappedf(occ_db, 0.1),
		"lpf_cutoff_hz": snappedf(final_lpf_hz, 1.0),
		"reverb_wet": snappedf(reverb_wet, 0.01),
		"room_size": snappedf(room_size, 0.01),
		"echo_delay_ms": snappedf(echo_delay_ms, 0.1),
		"echo_feedback": snappedf(echo_feedback, 0.01),
		"azimuth_deg": snappedf(az_deg, 0.1),
	}


static func get_biome_profile(biome_id: String) -> Dictionary:
	return (BIOME_ACOUSTIC_PROFILES.get(biome_id, BIOME_ACOUSTIC_PROFILES["boreal_alpine"]) as Dictionary).duplicate()
