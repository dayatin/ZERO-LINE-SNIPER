class_name TacticalPatrolInvestigator
extends RefCounted

## Adaptive Multi-Point Investigation & Sector Sweep Planner (Subphase P28.3).
## Generates structured search waypoints around acoustic bearings, forensic traces,
## missing allies, or spotted tactical gadgets, tracks waypoint clearance, and
## escalates suspicion without omniscient player tracking.

var active_sweep: bool = false
var sweep_cause: String = ""
var anchor_pos: Vector3 = Vector3.ZERO
var sweep_waypoints: Array[Vector3] = []
var current_index: int = 0
var sweep_radius_m: float = 12.0
var dwell_timer_s: float = 0.0
var dwell_duration_s: float = 1.6
var sweeps_completed: int = 0


func reset() -> void:
	active_sweep = false
	sweep_cause = ""
	anchor_pos = Vector3.ZERO
	sweep_waypoints.clear()
	current_index = 0
	dwell_timer_s = 0.0


func begin_investigation(
	p_anchor: Vector3,
	cause: String,
	approach_from: Vector3 = Vector3.ZERO,
	bearing_cone_deg: float = 45.0
) -> Array[Vector3]:
	reset()
	active_sweep = true
	sweep_cause = cause
	anchor_pos = p_anchor

	# Tighter clues (tripwire/body) use focused 6m-10m search; wide acoustic cones sweep 12m-20m
	var radius: float = 7.5 if cause in ["tripwire_spotted", "downed_ally", "forensic_trace"] else clampf(bearing_cone_deg * 0.30, 9.0, 22.0)
	sweep_radius_m = radius

	var to_anchor: Vector3 = Vector3(p_anchor.x - approach_from.x, 0.0, p_anchor.z - approach_from.z)
	var fwd: Vector3 = to_anchor.normalized() if to_anchor.length_squared() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0.0, fwd.x)

	# 4-point tactical search diamond: primary anchor -> left flank -> far sweep -> right flank
	sweep_waypoints = [
		p_anchor,
		p_anchor + right * radius * 0.85 - fwd * radius * 0.35,
		p_anchor + fwd * radius * 0.90,
		p_anchor - right * radius * 0.85 - fwd * radius * 0.35,
	]
	current_index = 0
	dwell_timer_s = 0.0
	return sweep_waypoints


func get_current_waypoint() -> Vector3:
	if not active_sweep or current_index >= sweep_waypoints.size():
		return anchor_pos
	return sweep_waypoints[current_index]


func step_sweep(agent_pos: Vector3, delta_s: float, arrival_radius_m: float = 2.0) -> Dictionary:
	if not active_sweep or sweep_waypoints.is_empty():
		return {"active": false, "completed": false, "waypoint_index": -1, "target": anchor_pos}

	var wp: Vector3 = sweep_waypoints[current_index]
	var flat_dist: float = Vector2(agent_pos.x - wp.x, agent_pos.z - wp.z).length()
	if flat_dist <= arrival_radius_m:
		dwell_timer_s += maxf(delta_s, 0.0)
		if dwell_timer_s >= dwell_duration_s:
			dwell_timer_s = 0.0
			current_index += 1
			if current_index >= sweep_waypoints.size():
				active_sweep = false
				sweeps_completed += 1
				return {"active": false, "completed": true, "waypoint_index": sweep_waypoints.size(), "target": anchor_pos}

	return {
		"active": true,
		"completed": false,
		"waypoint_index": current_index,
		"total_waypoints": sweep_waypoints.size(),
		"target": get_current_waypoint(),
	}
