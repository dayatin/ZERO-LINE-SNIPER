class_name DailyScheduleDirector
extends Node

## Stage 17.1 Non-Synchronized Daily Human Schedules, Occupations & Civilian Threat Reactions.
## Drives time-of-day (AtmosphereController) and weather-dependent tasks for guards, mechanics,
## woodcutters, radio technicians, and scouts with per-individual phase offsets so NPCs never
## move in robotic unison, plus realistic civilian flee/shelter panic upon nearby gunfire.

const PHASE_VARIATION_HOURS := 0.38

enum Occupation {
	GUARD = 0,
	RADIO_TECH = 1,
	MECHANIC = 2,
	WOODCUTTER = 3,
	SCOUT = 4,
}


class ScheduledActor extends RefCounted:
	var actor_id: String = ""
	var agent: TacticalNpcAgent = null
	var civilian_rig: CharacterVisualRig = null
	var occupation: Occupation = Occupation.GUARD
	var occupation_name: String = "guard"
	var phase_offset_hours: float = 0.0
	var stagger_delay_s: float = 0.0
	var current_task: String = "day_occupation"
	var current_mode: String = "day_patrol"
	var civilian_alert_state: String = "CALM" # CALM, FLEEING, HIDING
	var panic_remaining_s: float = 0.0
	var stations: Dictionary = {} # work_pos, night_pos, shelter_pos, shift_pos, work_points (Array[Vector3])
	var work_waypoint_idx: int = 0
	var dwell_timer_s: float = 0.0
	var step_count: int = 0
	var last_transition_hour: float = -1.0
	var heart_rate_bpm: float = 72.0


var entries: Array[ScheduledActor] = []
var atmosphere: AtmosphereController = null
var terrain_chunk: TerrainChunkBuilder = null
var disturbance_source: Node3D = null
var auto_listen_events: bool = true

var shift_transitions_count: int = 0
var panic_events_count: int = 0
var last_step_ms: float = 0.0
var total_step_ms: float = 0.0
var step_calls: int = 0

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 17012026


func _ready() -> void:
	if auto_listen_events and EventBus != null and not EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.connect(_on_weapon_fired)


func _exit_tree() -> void:
	if EventBus != null and EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)
	entries.clear()


func bind_world(p_atmo: AtmosphereController, p_terrain: TerrainChunkBuilder = null) -> void:
	atmosphere = p_atmo
	terrain_chunk = p_terrain


func clear_entries() -> void:
	entries.clear()


func get_avg_step_ms() -> float:
	return total_step_ms / maxf(float(step_calls), 1.0)


func register_agent(
	agent: TacticalNpcAgent,
	occupation_id: String,
	stations: Dictionary,
	phase_offset_hours: float = NAN
) -> ScheduledActor:
	if agent == null:
		return null
	var e := _build_entry(agent.npc_id, occupation_id, stations, phase_offset_hours)
	e.agent = agent
	if stations.has("shelter_pos"):
		agent.shelter_position = stations["shelter_pos"]
		agent.has_shelter_position = true
	entries.append(e)
	return e


func register_civilian(
	rig: CharacterVisualRig,
	civ_id: String,
	occupation_id: String,
	stations: Dictionary,
	phase_offset_hours: float = NAN
) -> ScheduledActor:
	if rig == null:
		return null
	var e := _build_entry(civ_id, occupation_id, stations, phase_offset_hours)
	e.civilian_rig = rig
	entries.append(e)
	return e


func _build_entry(
	actor_id: String,
	occupation_id: String,
	stations: Dictionary,
	phase_offset_hours: float
) -> ScheduledActor:
	var e := ScheduledActor.new()
	e.actor_id = actor_id
	e.occupation_name = occupation_id
	e.occupation = _parse_occupation(occupation_id)
	e.stations = stations.duplicate(true)
	if is_nan(phase_offset_hours):
		# Spread offsets across [-PHASE_VARIATION_HOURS, +PHASE_VARIATION_HOURS] deterministically
		e.phase_offset_hours = lerpf(-PHASE_VARIATION_HOURS, PHASE_VARIATION_HOURS, _rng.randf())
	else:
		e.phase_offset_hours = clampf(phase_offset_hours, -0.75, 0.75)
	e.stagger_delay_s = _rng.randf_range(0.0, 2.2)
	return e


func resolve_task_for_time(entry: ScheduledActor, hour_24: float, weather_id: String) -> Dictionary:
	if entry.civilian_rig != null and entry.civilian_alert_state != "CALM":
		var shelter: Vector3 = entry.stations.get("shelter_pos", entry.civilian_rig.position)
		return {
			"task": "flee_to_shelter" if entry.civilian_alert_state == "FLEEING" else "cower_in_shelter",
			"mode": "shelter_storm",
			"target_pos": shelter,
			"move_speed": 4.4 if entry.civilian_alert_state == "FLEEING" else 0.0,
			"crouched": entry.civilian_alert_state == "HIDING",
		}

	if weather_id == "heavy_rain" or weather_id == "alpine_blizzard":
		var w_shelter: Vector3 = entry.stations.get("shelter_pos", entry.stations.get("night_pos", Vector3.ZERO))
		return {
			"task": "shelter_under_roof",
			"mode": "shelter_storm",
			"target_pos": w_shelter,
			"move_speed": 1.85,
			"crouched": false,
		}

	var eff_h: float = fposmod(hour_24 + entry.phase_offset_hours, 24.0)
	var work_p: Vector3 = entry.stations.get("work_pos", Vector3.ZERO)
	var night_p: Vector3 = entry.stations.get("night_pos", work_p)
	var shift_p: Vector3 = entry.stations.get("shift_pos", work_p)
	var shelter_p: Vector3 = entry.stations.get("shelter_pos", night_p)

	match entry.occupation:
		Occupation.GUARD, Occupation.SCOUT:
			if eff_h >= 5.5 and eff_h < 7.25:
				return {"task": "dawn_shift_change", "mode": "day_patrol", "target_pos": shift_p, "move_speed": 1.65, "crouched": false}
			elif eff_h >= 7.25 and eff_h < 17.5:
				var task_n: String = "ridge_overwatch" if entry.occupation == Occupation.SCOUT else "perimeter_patrol"
				return {"task": task_n, "mode": "day_patrol", "target_pos": work_p, "move_speed": 1.45, "crouched": false}
			elif eff_h >= 17.5 and eff_h < 20.5:
				return {"task": "dusk_perimeter_sweep", "mode": "day_patrol", "target_pos": shift_p, "move_speed": 1.55, "crouched": false}
			else:
				return {"task": "night_lantern_watch", "mode": "night_watch", "target_pos": night_p, "move_speed": 1.15, "crouched": false}
		Occupation.RADIO_TECH:
			if eff_h >= 5.5 and eff_h < 7.5:
				return {"task": "dawn_briefing", "mode": "day_patrol", "target_pos": shift_p, "move_speed": 1.45, "crouched": false}
			elif eff_h >= 7.5 and eff_h < 17.5:
				return {"task": "radio_console_duty", "mode": "day_patrol", "target_pos": work_p, "move_speed": 1.30, "crouched": false}
			elif eff_h >= 17.5 and eff_h < 21.0:
				return {"task": "generator_inspection", "mode": "day_patrol", "target_pos": shift_p, "move_speed": 1.35, "crouched": false}
			else:
				return {"task": "night_watch_relief", "mode": "night_watch", "target_pos": shelter_p, "move_speed": 1.15, "crouched": false}
		Occupation.MECHANIC, Occupation.WOODCUTTER:
			if eff_h >= 5.5 and eff_h < 7.5:
				return {"task": "dawn_tool_prep", "mode": "day_patrol", "target_pos": shift_p, "move_speed": 1.35, "crouched": false}
			elif eff_h >= 7.5 and eff_h < 17.5:
				var occ_task: String = "vehicle_maintenance" if entry.occupation == Occupation.MECHANIC else "timber_stacking"
				return {"task": occ_task, "mode": "day_patrol", "target_pos": work_p, "move_speed": 1.35, "crouched": false}
			elif eff_h >= 17.5 and eff_h < 20.5:
				return {"task": "dusk_cabin_hearth", "mode": "day_patrol", "target_pos": night_p, "move_speed": 1.25, "crouched": false}
			else:
				return {"task": "night_cabin_rest", "mode": "night_watch", "target_pos": shelter_p, "move_speed": 1.10, "crouched": false}
	return {"task": "day_occupation", "mode": "day_patrol", "target_pos": work_p, "move_speed": 1.35, "crouched": false}


func step_schedules(delta_s: float, hour_override: float = -1.0, weather_override: String = "") -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	var hour_24: float = hour_override if hour_override >= 0.0 else (atmosphere.time_of_day_hours if atmosphere != null else 12.0)
	var weather_id: String = weather_override if not weather_override.is_empty() else (atmosphere.current_weather_id if atmosphere != null else "clear_day")
	var space_state: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_viewport() != null and get_viewport().get_world_3d() != null:
		space_state = get_viewport().get_world_3d().direct_space_state

	var task_hist: Dictionary = {}
	for entry: ScheduledActor in entries:
		if entry.panic_remaining_s > 0.0:
			entry.panic_remaining_s = maxf(entry.panic_remaining_s - delta_s, 0.0)
			if entry.panic_remaining_s <= 0.0 and entry.civilian_rig != null:
				entry.civilian_alert_state = "CALM"

		var spec: Dictionary = resolve_task_for_time(entry, hour_24, weather_id)
		var new_task: String = str(spec["task"])
		var new_mode: String = str(spec["mode"])
		if new_task != entry.current_task:
			entry.current_task = new_task
			entry.last_transition_hour = hour_24
			shift_transitions_count += 1
		entry.current_mode = new_mode
		task_hist[new_task] = int(task_hist.get(new_task, 0)) + 1

		var goal: Vector3 = spec["target_pos"]
		var wp_list: Variant = entry.stations.get("work_points", [])
		if (new_task in ["perimeter_patrol", "ridge_overwatch", "vehicle_maintenance", "timber_stacking"]) and typeof(wp_list) == TYPE_ARRAY and not (wp_list as Array).is_empty():
			var arr: Array = wp_list as Array
			goal = arr[entry.work_waypoint_idx % arr.size()]

		if is_instance_valid(entry.agent):
			entry.agent.schedule_mode = new_mode
			if new_mode == "shelter_storm" and entry.stations.has("shelter_pos"):
				entry.agent.shelter_position = entry.stations["shelter_pos"]
				entry.agent.has_shelter_position = true
			elif entry.agent.fsm.current_state == AiCognitiveStateMachine.State.UNAWARE:
				if new_task == "dawn_shift_change" or new_task == "dusk_perimeter_sweep":
					if entry.agent.position.distance_to(goal) > 1.4:
						entry.agent.set_move_target(goal)
				elif entry.agent.patrol_waypoints.is_empty() and typeof(wp_list) == TYPE_ARRAY:
					var pat: Array[Vector3] = []
					for v: Variant in wp_list as Array:
						if v is Vector3:
							pat.append(v)
					if not pat.is_empty():
						entry.agent.patrol_waypoints = pat
		elif is_instance_valid(entry.civilian_rig):
			_step_civilian_actor(entry, goal, float(spec["move_speed"]), bool(spec["crouched"]), delta_s, space_state, wp_list)

		entry.step_count += 1

	var dt_ms: float = float(Time.get_ticks_usec() - t0) * 0.001
	last_step_ms = dt_ms
	total_step_ms += dt_ms
	step_calls += 1

	return {
		"actors": entries.size(),
		"transitions": shift_transitions_count,
		"panics": panic_events_count,
		"tasks": task_hist,
		"step_ms": dt_ms,
	}


func react_to_gunfire(origin: Vector3, panic_radius_m: float = 55.0) -> int:
	var affected: int = 0
	for entry: ScheduledActor in entries:
		if is_instance_valid(entry.civilian_rig):
			var c_pos: Vector3 = entry.civilian_rig.global_position if entry.civilian_rig.is_inside_tree() else entry.civilian_rig.position
			if c_pos.distance_to(origin) <= panic_radius_m:
				entry.civilian_alert_state = "FLEEING"
				entry.panic_remaining_s = 22.0
				entry.heart_rate_bpm = 138.0
				affected += 1
		elif is_instance_valid(entry.agent):
			var a_pos: Vector3 = entry.agent.global_position if entry.agent.is_inside_tree() else entry.agent.position
			if a_pos.distance_to(origin) <= panic_radius_m * 1.45:
				entry.agent.receive_acoustic_stimulus(origin, "gunshot")
				affected += 1
	if affected > 0:
		panic_events_count += 1
	return affected


func _on_weapon_fired(weapon_id: String, ammo_id: String, _shot_count: int) -> void:
	var suppressed: bool = ("subsonic" in ammo_id or "whisper" in weapon_id or "kestrel" in weapon_id)
	var hear_radius_m: float = 20.0 if suppressed else 78.0
	var src: Node3D = disturbance_source
	if not is_instance_valid(src) and ServiceRegistry != null:
		src = ServiceRegistry.get_service(&"player") as Node3D
	var origin: Vector3 = (
		(src.global_position if src.is_inside_tree() else src.position)
		if is_instance_valid(src)
		else Vector3.ZERO
	)
	react_to_gunfire(origin, hear_radius_m)


func _step_civilian_actor(
	entry: ScheduledActor,
	goal_raw: Vector3,
	move_speed: float,
	force_crouch: bool,
	delta_s: float,
	space_state: PhysicsDirectSpaceState3D,
	wp_list: Variant
) -> void:
	var rig: CharacterVisualRig = entry.civilian_rig
	var goal: Vector3 = goal_raw
	if terrain_chunk != null:
		goal.y = terrain_chunk.sample_height_at(goal.x, goal.z)

	var flat_delta := Vector3(goal.x - rig.position.x, 0.0, goal.z - rig.position.z)
	var dist: float = flat_delta.length()
	var actual_speed: float = 0.0
	var stance: int = 1 if force_crouch else 0
	var target_bpm: float = 136.0 if entry.civilian_alert_state != "CALM" else (96.0 if move_speed > 1.2 else 70.0)

	if dist > 0.65 and move_speed > 0.05:
		var dir: Vector3 = flat_delta / dist
		var step_d: float = minf(move_speed * delta_s, dist)
		rig.position.x += dir.x * step_d
		rig.position.z += dir.z * step_d
		if terrain_chunk != null:
			rig.position.y = terrain_chunk.sample_height_at(rig.position.x, rig.position.z)
		rig.rotation.y = atan2(-dir.x, -dir.z)
		actual_speed = step_d / maxf(delta_s, 0.0001)
	else:
		if entry.civilian_alert_state == "FLEEING":
			entry.civilian_alert_state = "HIDING"
			stance = 1
		elif typeof(wp_list) == TYPE_ARRAY and (wp_list as Array).size() > 1 and (entry.current_task in ["vehicle_maintenance", "timber_stacking"]):
			entry.dwell_timer_s += delta_s
			if entry.dwell_timer_s >= 3.0:
				entry.dwell_timer_s = 0.0
				entry.work_waypoint_idx = (entry.work_waypoint_idx + 1) % (wp_list as Array).size()

	entry.heart_rate_bpm = lerpf(entry.heart_rate_bpm, target_bpm, minf(delta_s * 3.0, 1.0))
	var flinch_exerted: bool = (entry.civilian_alert_state != "CALM")
	rig.update_locomotion(delta_s, stance, actual_speed, false, false, 0.0, space_state, [], 0.0, flinch_exerted, 0.0, entry.heart_rate_bpm, false)


static func _parse_occupation(occ_str: String) -> Occupation:
	match occ_str.to_lower():
		"radio_tech", "radio_operator":
			return Occupation.RADIO_TECH
		"mechanic":
			return Occupation.MECHANIC
		"woodcutter":
			return Occupation.WOODCUTTER
		"scout":
			return Occupation.SCOUT
		_:
			return Occupation.GUARD
