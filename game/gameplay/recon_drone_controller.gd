class_name ReconDroneController
extends Node3D

## Tactical Micro-UAV Reconnaissance Drone Controller (Subphase P26.8).
## Models battery- and tether-bounded aerial surveillance with DAYLIGHT/THERMAL optics,
## altitude-dependent acoustic signature, and live target tagging emitting
## EventBus.recon_target_surveilled & EventBus.target_spotted.

enum OpticMode {
	DAYLIGHT = 0,
	THERMAL = 1,
}

const OPTIC_NAMES := ["DAYLIGHT", "THERMAL"]

var max_tether_range_m: float = 180.0
var max_altitude_m: float = 75.0
var min_altitude_m: float = 2.0
var silent_altitude_m: float = 18.0
var cruise_speed_mps: float = 14.0
var battery_drain_per_s: float = 3.5
var battery_recharge_per_s: float = 8.0
var daylight_scan_range_m: float = 95.0
var thermal_scan_range_m: float = 125.0

var is_deployed: bool = false
var battery_pct: float = 100.0
var optic_mode: OpticMode = OpticMode.DAYLIGHT
var current_altitude_agl_m: float = 0.0
var acoustic_noise_radius_m: float = 0.0
var tagged_target_ids: PackedStringArray = PackedStringArray()


func deploy(operator_pos: Vector3, ground_y: float = 0.0) -> bool:
	if is_deployed or battery_pct < 10.0:
		return false
	is_deployed = true
	position = Vector3(operator_pos.x, maxf(operator_pos.y + 3.0, ground_y + min_altitude_m), operator_pos.z)
	current_altitude_agl_m = maxf(position.y - ground_y, min_altitude_m)
	_update_acoustic_signature()
	_emit_state()
	return true


func recall() -> void:
	if not is_deployed:
		return
	is_deployed = false
	current_altitude_agl_m = 0.0
	acoustic_noise_radius_m = 0.0
	_emit_state()


func cycle_optic_mode() -> String:
	optic_mode = OpticMode.THERMAL if optic_mode == OpticMode.DAYLIGHT else OpticMode.DAYLIGHT
	_emit_state()
	return OPTIC_NAMES[int(optic_mode)]


func get_optic_mode_name() -> String:
	return OPTIC_NAMES[int(optic_mode)]


func step_drone(
	delta_s: float,
	move_input: Vector3,
	operator_pos: Vector3,
	ground_y: float = 0.0
) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	if not is_deployed:
		battery_pct = minf(battery_pct + battery_recharge_per_s * dt, 100.0)
		return {
			"deployed": false,
			"battery_pct": snappedf(battery_pct, 0.1),
			"altitude_agl_m": 0.0,
			"tether_dist_m": 0.0,
			"acoustic_noise_radius_m": 0.0,
		}

	battery_pct = maxf(battery_pct - battery_drain_per_s * dt, 0.0)
	if battery_pct <= 0.0:
		recall()
		return {
			"deployed": false,
			"battery_pct": 0.0,
			"altitude_agl_m": 0.0,
			"tether_dist_m": 0.0,
			"acoustic_noise_radius_m": 0.0,
			"auto_recalled": true,
		}

	var dir: Vector3 = move_input.normalized() if move_input.length_squared() > 1.0 else move_input
	position += dir * cruise_speed_mps * dt

	# Clamp altitude above ground
	position.y = clampf(position.y, ground_y + min_altitude_m, ground_y + max_altitude_m)
	current_altitude_agl_m = position.y - ground_y

	# Clamp horizontal tether distance from operator
	var horiz := Vector2(position.x - operator_pos.x, position.z - operator_pos.z)
	if horiz.length() > max_tether_range_m:
		horiz = horiz.normalized() * max_tether_range_m
		position.x = operator_pos.x + horiz.x
		position.z = operator_pos.z + horiz.y

	_update_acoustic_signature()
	return {
		"deployed": true,
		"battery_pct": snappedf(battery_pct, 0.1),
		"altitude_agl_m": snappedf(current_altitude_agl_m, 0.1),
		"tether_dist_m": snappedf(horiz.length(), 0.1),
		"acoustic_noise_radius_m": snappedf(acoustic_noise_radius_m, 0.1),
		"optic_mode": get_optic_mode_name(),
	}


func scan_and_tag_targets(
	targets: Array[Dictionary],
	operator_pos: Vector3,
	intel_db: IntelligenceDatabase = null,
	biome_id: String = ""
) -> Array[Dictionary]:
	var newly_tagged: Array[Dictionary] = []
	if not is_deployed:
		return newly_tagged

	var scan_range: float = thermal_scan_range_m if optic_mode == OpticMode.THERMAL else daylight_scan_range_m
	for t: Dictionary in targets:
		var tid: String = str(t.get("id", "")).strip_edges()
		if tid.is_empty():
			continue
		var tpos: Vector3 = t.get("world_pos", Vector3.ZERO) as Vector3
		var dist_to_drone: float = position.distance_to(tpos)
		if dist_to_drone > scan_range:
			continue
		var is_new: bool = not (tid in tagged_target_ids)
		if is_new:
			tagged_target_ids.append(tid)
			var role_str: String = str(t.get("role", "UNKNOWN"))
			var op_dist: float = operator_pos.distance_to(tpos)
			var entry := {
				"id": tid,
				"role": role_str,
				"world_pos": tpos,
				"distance_m": snappedf(op_dist, 0.1),
				"optic_mode": get_optic_mode_name(),
			}
			newly_tagged.append(entry)
			if intel_db != null:
				intel_db.record_surveillance(tid, "recon_drone_" + get_optic_mode_name().to_lower(), tpos, role_str, biome_id)
			if EventBus != null:
				EventBus.recon_target_surveilled.emit(tid, "recon_drone", tpos)
				EventBus.target_spotted.emit(tid, tpos, op_dist)
	return newly_tagged


func _update_acoustic_signature() -> void:
	if current_altitude_agl_m >= silent_altitude_m:
		acoustic_noise_radius_m = 0.0
	else:
		var low_factor: float = 1.0 - clampf((current_altitude_agl_m - min_altitude_m) / maxf(silent_altitude_m - min_altitude_m, 1.0), 0.0, 1.0)
		acoustic_noise_radius_m = lerpf(4.0, 28.0, low_factor)


func _emit_state() -> void:
	if EventBus != null:
		EventBus.recon_drone_state_changed.emit(is_deployed, snappedf(battery_pct, 0.1), snappedf(current_altitude_agl_m, 0.1), get_optic_mode_name())
