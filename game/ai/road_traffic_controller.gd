class_name RoadTrafficController
extends Node3D

## Stage 17.1 Spline-Following Road Patrol & Civilian Traffic Simulation.
## Drives prop_utility_truck_v1 instances along RoadNetworkBuilder splines with wheel
## rotation matching linear displacement, curvature steering, automated night/fog headlights,
## obstacle/pedestrian braking, and tactical ambush stop-and-dismount vs civilian evasion.

const TRUCK_SCENE_PATH := "res://assets/props/prop_utility_truck_v1.glb"
const WHEEL_RADIUS_M := 0.42
const BRAKE_SCAN_DISTANCE_M := 11.5
const LANE_CLEARANCE_M := 2.6


class TrafficVehicle extends RefCounted:
	var vehicle_id: String = ""
	var kind: String = "patrol" # "patrol" or "civilian"
	var trail_dist_m: float = 0.0
	var root_node: Node3D = null
	var visual_instance: Node3D = null
	var wheels: Array[Node3D] = []
	var front_wheels: Array[Node3D] = []
	var headlights: Array[SpotLight3D] = []
	var headlight_mats: Array[StandardMaterial3D] = []
	var passengers: Array[TacticalNpcAgent] = []

	var waypoints: Array[Vector3] = []
	var segment_lengths: Array[float] = []
	var total_length_m: float = 0.0
	var distance_m: float = 0.0
	var travel_sign: int = 1
	var loop_mode: String = "ping_pong" # "ping_pong" or "loop"

	var cruise_speed_mps: float = 6.5
	var current_speed_mps: float = 0.0
	var target_speed_mps: float = 6.5
	var wheel_spin_rad: float = 0.0
	var front_steer_rad: float = 0.0
	var suspension_pitch_rad: float = 0.0
	var suspension_roll_rad: float = 0.0
	var headlights_on: bool = false
	var dust_wake_intensity: float = 0.0

	var state: String = "CRUISING" # CRUISING, BRAKING, AMBUSH_STOPPED, EVADING
	var brake_reason: String = ""
	var dismounted: bool = false
	var evade_timer_s: float = 0.0
	var forward_dir: Vector3 = Vector3.FORWARD


var vehicles: Array[TrafficVehicle] = []
var dynamic_obstacles: Array[Dictionary] = [] # {"pos": Vector3, "radius": float, "tag": String}
var tracked_actors: Array[Node3D] = []
var terrain_chunk: TerrainChunkBuilder = null
var atmosphere: AtmosphereController = null
var forensic_traces: ForensicTraceManager = null
var disturbance_source: Node3D = null
var auto_listen_events: bool = true
var warmup_materials: Array[Material] = []

var ambush_reactions_count: int = 0
var civilian_evasions_count: int = 0
var brake_events_count: int = 0
var last_step_ms: float = 0.0
var total_step_ms: float = 0.0
var step_calls: int = 0


func _ready() -> void:
	if auto_listen_events and EventBus != null and not EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.connect(_on_weapon_fired)


func _exit_tree() -> void:
	if EventBus != null and EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)
	for tv: TrafficVehicle in vehicles:
		if is_instance_valid(tv.root_node) and tv.root_node.get_parent() == null:
			tv.root_node.free()
	vehicles.clear()
	dynamic_obstacles.clear()
	tracked_actors.clear()
	warmup_materials.clear()


func bind_world(p_terrain: TerrainChunkBuilder, p_atmo: AtmosphereController = null) -> void:
	terrain_chunk = p_terrain
	atmosphere = p_atmo


func get_avg_step_ms() -> float:
	return total_step_ms / maxf(float(step_calls), 1.0)


func register_tracked_actor(actor: Node3D) -> void:
	if actor != null and not tracked_actors.has(actor):
		tracked_actors.append(actor)


func register_dynamic_obstacle(pos: Vector3, radius_m: float = 1.8, tag: String = "obstacle") -> void:
	dynamic_obstacles.append({"pos": pos, "radius": radius_m, "tag": tag})


func clear_dynamic_obstacles() -> void:
	dynamic_obstacles.clear()


static func extract_road_waypoints(road_network: RoadNetworkBuilder, road_name: String) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if road_network == null:
		return pts
	for rd: Dictionary in road_network.road_polylines:
		if str(rd.get("name", "")) == road_name:
			for p: Variant in rd.get("points", []):
				if p is Vector3:
					pts.append(p)
			break
	return pts


func spawn_vehicle(
	vehicle_id: String,
	kind: String,
	waypoints: Array[Vector3],
	cruise_speed_mps: float = 6.2,
	loop_mode: String = "ping_pong",
	start_fraction: float = 0.0,
	attach_headlight_spots: bool = false
) -> TrafficVehicle:
	if waypoints.size() < 2 or not ResourceLoader.exists(TRUCK_SCENE_PATH):
		return null
	var ps: PackedScene = ResourceLoader.load(TRUCK_SCENE_PATH) as PackedScene
	if ps == null:
		return null

	var tv := TrafficVehicle.new()
	tv.vehicle_id = vehicle_id
	tv.kind = kind
	tv.cruise_speed_mps = maxf(cruise_speed_mps, 0.5)
	tv.target_speed_mps = tv.cruise_speed_mps
	tv.current_speed_mps = tv.cruise_speed_mps * 0.5
	tv.loop_mode = loop_mode
	tv.waypoints = waypoints.duplicate()

	var total_len: float = 0.0
	for i: int in range(tv.waypoints.size() - 1):
		var seg_l: float = tv.waypoints[i].distance_to(tv.waypoints[i + 1])
		tv.segment_lengths.append(seg_l)
		total_len += seg_l
	tv.total_length_m = maxf(total_len, 0.1)
	tv.distance_m = clampf(start_fraction, 0.0, 0.99) * tv.total_length_m

	var wrapper := Node3D.new()
	wrapper.name = vehicle_id
	add_child(wrapper)
	tv.root_node = wrapper

	var inst: Node3D = ps.instantiate() as Node3D
	inst.name = "TruckBody"
	wrapper.add_child(inst)
	tv.visual_instance = inst

	var mats: Array[Material] = GlbColliderHelper.prepare_asset_instance(inst)
	for m: Material in mats:
		if not warmup_materials.has(m):
			warmup_materials.append(m)
		if m is StandardMaterial3D:
			var sm: StandardMaterial3D = m as StandardMaterial3D
			if sm.resource_name.contains("Headlight"):
				var dup_mat: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
				dup_mat.emission_enabled = false
				dup_mat.emission = Color(1.0, 0.96, 0.82)
				dup_mat.emission_energy_multiplier = 0.0
				tv.headlight_mats.append(dup_mat)
				_replace_material_recursive(inst, sm, dup_mat)
				warmup_materials.append(dup_mat)

	_collect_wheel_nodes(inst, tv)
	if attach_headlight_spots:
		# Prop utility truck nose faces local +Z
		for sx: float in [-0.72, 0.72]:
			var spot := SpotLight3D.new()
			spot.name = "HeadlightSpot_%s" % ("L" if sx < 0.0 else "R")
			spot.position = Vector3(sx, 1.04, 2.22)
			spot.rotation_degrees = Vector3(-6.0, 180.0, 0.0) # SpotLight3D casts along -Z, flip 180 to project along +Z
			spot.spot_range = 28.0
			spot.spot_angle = 36.0
			spot.light_color = Color(1.0, 0.95, 0.84)
			spot.light_energy = 1.6
			spot.shadow_enabled = false
			spot.visible = false
			wrapper.add_child(spot)
			tv.headlights.append(spot)

	var init_pose: Dictionary = _sample_polyline_pose(tv, tv.distance_m)
	_apply_vehicle_transform(tv, init_pose["pos"], init_pose["fwd"])
	vehicles.append(tv)
	return tv


func assign_dismount_passenger(tv: TrafficVehicle, agent: TacticalNpcAgent) -> void:
	if tv != null and agent != null and not tv.passengers.has(agent):
		tv.passengers.append(agent)


func step_traffic(delta_s: float, hour_override: float = -1.0, vis_override: float = -1.0) -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	var hour_24: float = hour_override if hour_override >= 0.0 else (atmosphere.time_of_day_hours if atmosphere != null else 12.0)
	var vis_fac: float = vis_override if vis_override >= 0.0 else (atmosphere.visibility_factor if atmosphere != null else 1.0)
	var dark_or_fog: bool = (hour_24 < 6.5 or hour_24 >= 18.5 or vis_fac < 0.72)

	var moving_count: int = 0
	var braking_count: int = 0
	var active_headlights: int = 0

	for tv: TrafficVehicle in vehicles:
		if not is_instance_valid(tv.root_node):
			continue
		if tv.headlights_on != dark_or_fog:
			_set_headlights(tv, dark_or_fog)
		if tv.headlights_on:
			active_headlights += 1

		if tv.state == "AMBUSH_STOPPED":
			tv.target_speed_mps = 0.0
			tv.current_speed_mps = move_toward(tv.current_speed_mps, 0.0, 14.0 * delta_s)
			tv.dust_wake_intensity = 0.0
			continue

		if tv.evade_timer_s > 0.0:
			tv.evade_timer_s = maxf(tv.evade_timer_s - delta_s, 0.0)
			if tv.evade_timer_s <= 0.0 and tv.state == "EVADING":
				tv.state = "CRUISING"

		var pose_now: Dictionary = _sample_polyline_pose(tv, tv.distance_m)
		var blk_reason: String = _check_forward_clearance(tv, pose_now["pos"], pose_now["fwd"])
		if not blk_reason.is_empty() and tv.state != "EVADING":
			if tv.state != "BRAKING":
				brake_events_count += 1
			tv.state = "BRAKING"
			tv.brake_reason = blk_reason
			tv.target_speed_mps = 0.0
			braking_count += 1
		else:
			if tv.state == "BRAKING":
				tv.state = "CRUISING"
				tv.brake_reason = ""
			tv.target_speed_mps = tv.cruise_speed_mps * (1.75 if tv.state == "EVADING" else 1.0)

		var prev_speed_mps: float = tv.current_speed_mps
		var accel: float = 12.0 if tv.target_speed_mps < tv.current_speed_mps else 4.5
		tv.current_speed_mps = move_toward(tv.current_speed_mps, tv.target_speed_mps, accel * delta_s)
		var long_accel: float = (tv.current_speed_mps - prev_speed_mps) / maxf(delta_s, 0.001)
		var ds: float = tv.current_speed_mps * delta_s

		if ds > 0.0001:
			moving_count += 1
			_advance_along_polyline(tv, ds)
			var next_pose: Dictionary = _sample_polyline_pose(tv, tv.distance_m)
			var prev_fwd: Vector3 = tv.forward_dir
			_apply_vehicle_transform(tv, next_pose["pos"], next_pose["fwd"])

			var turn_dot: float = prev_fwd.cross(next_pose["fwd"]).y
			tv.front_steer_rad = clampf(turn_dot * 4.5, -0.45, 0.45)
			tv.wheel_spin_rad += ds / WHEEL_RADIUS_M
			for w: Node3D in tv.wheels:
				if is_instance_valid(w):
					w.rotation.x = tv.wheel_spin_rad
			for fw: Node3D in tv.front_wheels:
				if is_instance_valid(fw):
					fw.rotation.y = tv.front_steer_rad

			if forensic_traces != null:
				tv.trail_dist_m += ds
				if tv.trail_dist_m >= 1.25:
					tv.trail_dist_m = 0.0
					var snow_cov: float = atmosphere.current_snow_cover if atmosphere != null else 0.0
					var wet_v: float = atmosphere.current_wetness if atmosphere != null else 0.0
					var track_mat: String = "snow" if snow_cov >= 0.4 else ("mud" if wet_v >= 0.25 else "soil")
					forensic_traces.record_tire_track(tv.root_node.position, tv.root_node.rotation.y, track_mat)

			for p_idx: int in range(tv.passengers.size()):
				var p_ag: TacticalNpcAgent = tv.passengers[p_idx]
				if is_instance_valid(p_ag) and not tv.dismounted:
					p_ag.position = tv.root_node.position

		var target_susp_pitch: float = clampf(-long_accel * 0.0045, -0.045, 0.045)
		var target_susp_roll: float = clampf(-tv.front_steer_rad * tv.current_speed_mps * 0.018, -0.055, 0.055)
		tv.suspension_pitch_rad = lerpf(tv.suspension_pitch_rad, target_susp_pitch, minf(delta_s * 7.0, 1.0))
		tv.suspension_roll_rad = lerpf(tv.suspension_roll_rad, target_susp_roll, minf(delta_s * 7.0, 1.0))
		if is_instance_valid(tv.visual_instance):
			tv.visual_instance.rotation.x = tv.suspension_pitch_rad
			tv.visual_instance.rotation.z = tv.suspension_roll_rad

		var road_dryness: float = 1.0 - (atmosphere.current_wetness if atmosphere != null else 0.0) * 0.7
		tv.dust_wake_intensity = clampf((tv.current_speed_mps / 10.0) * road_dryness, 0.0, 1.0)

	var dt_ms: float = float(Time.get_ticks_usec() - t0) * 0.001
	last_step_ms = dt_ms
	total_step_ms += dt_ms
	step_calls += 1

	return {
		"vehicles": vehicles.size(),
		"moving": moving_count,
		"braking": braking_count,
		"headlights_on": active_headlights,
		"ambush_stops": ambush_reactions_count,
		"step_ms": dt_ms,
	}


func react_to_gunfire(threat_origin: Vector3, alert_radius_m: float = 95.0) -> Dictionary:
	var stopped_patrols: int = 0
	var evading_civs: int = 0
	for tv: TrafficVehicle in vehicles:
		if not is_instance_valid(tv.root_node):
			continue
		if tv.root_node.position.distance_to(threat_origin) > alert_radius_m:
			continue
		if tv.kind == "patrol":
			tv.state = "AMBUSH_STOPPED"
			tv.target_speed_mps = 0.0
			tv.dismounted = true
			stopped_patrols += 1
			ambush_reactions_count += 1
			var side_sign: float = -1.0
			for p_ag: TacticalNpcAgent in tv.passengers:
				if not is_instance_valid(p_ag):
					continue
				var right: Vector3 = tv.forward_dir.cross(Vector3.UP).normalized()
				var dismount_pos: Vector3 = tv.root_node.position + right * (2.4 * side_sign)
				if terrain_chunk != null:
					dismount_pos.y = terrain_chunk.sample_height_at(dismount_pos.x, dismount_pos.z)
				p_ag.position = dismount_pos
				p_ag.visible = true
				p_ag.receive_acoustic_stimulus(threat_origin, "gunshot")
				p_ag.fsm.force_state(AiCognitiveStateMachine.State.ALERTED_SEARCHING, "convoy_ambush_dismount")
				side_sign = -side_sign
		else:
			tv.state = "EVADING"
			tv.evade_timer_s = 12.0
			evading_civs += 1
			civilian_evasions_count += 1
	return {"patrols_stopped": stopped_patrols, "civilians_evading": evading_civs}


func _on_weapon_fired(weapon_id: String, ammo_id: String, _shot_count: int) -> void:
	var suppressed: bool = ("subsonic" in ammo_id or "whisper" in weapon_id or "kestrel" in weapon_id)
	var hear_radius_m: float = 28.0 if suppressed else 105.0
	var src: Node3D = disturbance_source
	if not is_instance_valid(src) and ServiceRegistry != null:
		src = ServiceRegistry.get_service(&"player") as Node3D
	var origin: Vector3 = (
		(src.global_position if src.is_inside_tree() else src.position)
		if is_instance_valid(src)
		else Vector3.ZERO
	)
	react_to_gunfire(origin, hear_radius_m)


func _check_forward_clearance(tv: TrafficVehicle, pos: Vector3, fwd: Vector3) -> String:
	for obs: Dictionary in dynamic_obstacles:
		var o_pos: Vector3 = obs["pos"]
		var o_rad: float = float(obs.get("radius", 1.8))
		var rel: Vector3 = o_pos - pos
		rel.y = 0.0
		var along: float = rel.dot(fwd)
		if along > 0.8 and along <= BRAKE_SCAN_DISTANCE_M:
			var lateral: float = (rel - fwd * along).length()
			if lateral <= (LANE_CLEARANCE_M * 0.5 + o_rad):
				return str(obs.get("tag", "obstacle"))

	for act: Node3D in tracked_actors:
		if not is_instance_valid(act):
			continue
		var a_pos: Vector3 = act.global_position if act.is_inside_tree() else act.position
		var rel_a: Vector3 = a_pos - pos
		rel_a.y = 0.0
		var along_a: float = rel_a.dot(fwd)
		if along_a > 0.8 and along_a <= BRAKE_SCAN_DISTANCE_M:
			var lat_a: float = (rel_a - fwd * along_a).length()
			if lat_a <= (LANE_CLEARANCE_M * 0.65):
				return "pedestrian"

	for other: TrafficVehicle in vehicles:
		if other == tv or not is_instance_valid(other.root_node):
			continue
		var rel_v: Vector3 = other.root_node.position - pos
		rel_v.y = 0.0
		var along_v: float = rel_v.dot(fwd)
		if along_v > 0.8 and along_v <= BRAKE_SCAN_DISTANCE_M + 2.5:
			var lat_v: float = (rel_v - fwd * along_v).length()
			if lat_v <= LANE_CLEARANCE_M:
				return "convoy_spacing"

	return ""


func _advance_along_polyline(tv: TrafficVehicle, ds: float) -> void:
	tv.distance_m += ds * float(tv.travel_sign)
	if tv.loop_mode == "loop":
		tv.distance_m = fposmod(tv.distance_m, tv.total_length_m)
	else:
		if tv.distance_m >= tv.total_length_m:
			tv.distance_m = tv.total_length_m
			tv.travel_sign = -1
		elif tv.distance_m <= 0.0:
			tv.distance_m = 0.0
			tv.travel_sign = 1


func _sample_polyline_pose(tv: TrafficVehicle, dist_m: float) -> Dictionary:
	var rem: float = clampf(dist_m, 0.0, tv.total_length_m)
	for i: int in range(tv.segment_lengths.size()):
		var sl: float = maxf(tv.segment_lengths[i], 0.001)
		if rem <= sl or i == tv.segment_lengths.size() - 1:
			var t: float = clampf(rem / sl, 0.0, 1.0)
			var p: Vector3 = tv.waypoints[i].lerp(tv.waypoints[i + 1], t)
			var raw_dir: Vector3 = (tv.waypoints[i + 1] - tv.waypoints[i]) * float(tv.travel_sign)
			raw_dir.y = 0.0
			var fwd: Vector3 = raw_dir.normalized() if raw_dir.length_squared() > 0.0001 else Vector3.FORWARD
			return {"pos": p, "fwd": fwd}
		rem -= sl
	return {"pos": tv.waypoints[0], "fwd": Vector3.FORWARD}


func _apply_vehicle_transform(tv: TrafficVehicle, pos: Vector3, fwd: Vector3) -> void:
	tv.forward_dir = fwd
	var y_val: float = pos.y
	if terrain_chunk != null:
		y_val = maxf(pos.y, terrain_chunk.sample_height_at(pos.x, pos.z) - 0.02)
	tv.root_node.position = Vector3(pos.x, y_val, pos.z)
	# Utility truck mesh nose points toward local +Z -> yaw aligns local +Z onto fwd
	tv.root_node.rotation = Vector3(0.0, atan2(fwd.x, fwd.z), 0.0)


func _set_headlights(tv: TrafficVehicle, enabled: bool) -> void:
	tv.headlights_on = enabled
	for spot: SpotLight3D in tv.headlights:
		if is_instance_valid(spot):
			spot.visible = enabled
	for hm: StandardMaterial3D in tv.headlight_mats:
		if hm != null:
			hm.emission_enabled = enabled
			hm.emission_energy_multiplier = 2.6 if enabled else 0.0


func _collect_wheel_nodes(node: Node, tv: TrafficVehicle) -> void:
	if node is Node3D and node.name.contains("Wheel_"):
		var n3 := node as Node3D
		tv.wheels.append(n3)
		if node.name.contains("_FL_") or node.name.contains("_FR_"):
			tv.front_wheels.append(n3)
	for c: Node in node.get_children():
		_collect_wheel_nodes(c, tv)


func _replace_material_recursive(node: Node, target: Material, repl: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override == target:
			mi.material_override = repl
		if mi.mesh != null:
			for si: int in range(mi.mesh.get_surface_count()):
				if mi.get_active_material(si) == target:
					mi.set_surface_override_material(si, repl)
	for c: Node in node.get_children():
		_replace_material_recursive(c, target, repl)
