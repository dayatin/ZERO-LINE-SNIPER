extends RefCounted

## Integration tests for Stage 17.1 Living Human Schedules, Occupations,
## Civilian Reactions & Spline-Following Road Traffic inside BorealOutpostLevel.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 17.1 test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Level wiring: DailyScheduleDirector + RoadTrafficController + 4-wheel convoy truck
	var dir: DailyScheduleDirector = level.daily_schedule_director
	var traffic: RoadTrafficController = level.road_traffic_controller
	var wiring_ok: bool = (
		dir != null and traffic != null
		and dir.entries.size() >= 2
		and traffic.vehicles.size() >= 1
		and traffic.vehicles[0].wheels.size() == 4
		and traffic.vehicles[0].front_wheels.size() == 2
		and traffic.vehicles[0].total_length_m > 40.0
	)
	if wiring_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 17.1 BorealOutpost wiring failed (dir_entries=%d trucks=%d wheels=%d)" % [
			dir.entries.size() if dir != null else -1,
			traffic.vehicles.size() if traffic != null else -1,
			traffic.vehicles[0].wheels.size() if (traffic != null and not traffic.vehicles.is_empty()) else -1,
		])
		return {"passed": passed, "failed": failed, "errors": errors}

	# 2. Non-synchronized phase-offset transitions + weather sheltering
	dir.step_schedules(0.05, 12.0, "clear_day")
	var mid_t0: String = dir.entries[0].current_task
	var mid_t1: String = dir.entries[1].current_task
	# Check boundary hour 17.65h: actor 0 (-0.22h -> 17.43h, still day occupation) vs actor 1 (+0.26h -> 17.91h, evening hearth)
	dir.step_schedules(0.05, 17.65, "clear_day")
	var async_t0: String = dir.entries[0].current_task
	var async_t1: String = dir.entries[1].current_task
	dir.step_schedules(0.05, 22.5, "clear_day")
	var night_t0: String = dir.entries[0].current_task
	dir.step_schedules(0.05, 12.0, "heavy_rain")
	var rain_t0: String = dir.entries[0].current_task

	if (
		mid_t0 == "vehicle_maintenance"
		and mid_t1 == "timber_stacking"
		and async_t0 != async_t1
		and night_t0 == "night_cabin_rest"
		and rain_t0 == "shelter_under_roof"
	):
		passed += 1
	else:
		failed += 1
		errors.append("Non-synchronized schedule/weather transitions failed (mid=%s/%s async=%s/%s night=%s rain=%s)" % [
			mid_t0, mid_t1, async_t0, async_t1, night_t0, rain_t0
		])

	# 3. Civilian threat reaction (gunfire flee -> crouch in indoor shelter)
	dir.step_schedules(0.05, 12.0, "clear_day")
	var mech_rig: CharacterVisualRig = dir.entries[0].civilian_rig
	var shelter_pos: Vector3 = dir.entries[0].stations["shelter_pos"]
	mech_rig.position = Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -37.0), -37.0)
	var panic_hit: int = dir.react_to_gunfire(mech_rig.position + Vector3(6.0, 0.0, 4.0), 50.0)
	var saw_flee: bool = (dir.entries[0].civilian_alert_state == "FLEEING")
	var start_d_shelter: float = Vector2(mech_rig.position.x, mech_rig.position.z).distance_to(Vector2(shelter_pos.x, shelter_pos.z))
	for _f: int in range(45):
		dir.step_schedules(0.08, 12.0, "clear_day")
	var end_d_shelter: float = Vector2(mech_rig.position.x, mech_rig.position.z).distance_to(Vector2(shelter_pos.x, shelter_pos.z))
	if panic_hit >= 1 and saw_flee and end_d_shelter < start_d_shelter - 2.0 and dir.entries[0].heart_rate_bpm >= 110.0:
		passed += 1
	else:
		failed += 1
		errors.append("Civilian gunfire flee/shelter reaction failed (hit=%d flee=%s dist %.2f->%.2f bpm=%.1f)" % [
			panic_hit, str(saw_flee), start_d_shelter, end_d_shelter, dir.entries[0].heart_rate_bpm
		])

	# Reset civilian panic for clean obstacle check
	dir.entries[0].civilian_alert_state = "CALM"
	dir.entries[0].panic_remaining_s = 0.0

	# 4. Spline traffic progression, wheel rotation, night/fog headlights & obstacle braking
	var truck: RoadTrafficController.TrafficVehicle = traffic.vehicles[0]
	var start_dist: float = truck.distance_m
	for _t1: int in range(20):
		traffic.step_traffic(0.05, 12.0, 1.0)
	var day_lights: bool = truck.headlights_on
	var wheel_rot_day: float = truck.wheels[0].rotation.x
	var progressed: bool = absf(truck.distance_m - start_dist) > 1.5

	# Night headlights on + dense fog headlights on
	traffic.step_traffic(0.05, 22.5, 1.0)
	var night_lights: bool = truck.headlights_on
	traffic.step_traffic(0.05, 12.0, 0.45)
	var fog_lights: bool = truck.headlights_on
	traffic.step_traffic(0.05, 12.0, 1.0)

	# Obstacle directly 5 m ahead in lane -> brakes cleanly, then resumes when cleared
	var block_pos: Vector3 = truck.root_node.position + truck.forward_dir * 5.0
	traffic.register_dynamic_obstacle(block_pos, 1.6, "roadblock")
	for _tb: int in range(25):
		traffic.step_traffic(0.05, 12.0, 1.0)
	var braked_ok: bool = (truck.state == "BRAKING" and truck.current_speed_mps < 0.25)
	traffic.clear_dynamic_obstacles()
	for _tr: int in range(25):
		traffic.step_traffic(0.05, 12.0, 1.0)
	var resumed_ok: bool = (truck.state == "CRUISING" and truck.current_speed_mps > 2.0)

	if progressed and wheel_rot_day > 1.5 and (not day_lights) and night_lights and fog_lights and braked_ok and resumed_ok:
		passed += 1
	else:
		failed += 1
		errors.append("RoadTraffic progression/headlights/braking failed (prog=%s rot=%.2f lights=%s/%s/%s brake=%s resume=%s)" % [
			str(progressed), wheel_rot_day, str(day_lights), str(night_lights), str(fog_lights), str(braked_ok), str(resumed_ok)
		])

	# 5. Patrol truck ambush stop-and-dismount vs Civilian truck evasion + AiLodScheduler perf check
	var hwy_pts: Array[Vector3] = RoadTrafficController.extract_road_waypoints(level.road_network, "MountainSupplyHighway")
	var civ_truck: RoadTrafficController.TrafficVehicle = traffic.spawn_vehicle("SupplyPickupCiv", "civilian", hwy_pts, 5.8, "ping_pong", 0.12, false)
	var dismount_guard := TacticalNpcAgent.new()
	dismount_guard.npc_id = "convoy_escort_1"
	dismount_guard.numeric_id = 77
	dismount_guard.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller, level.forensic_traces)
	level.add_child(dismount_guard)
	traffic.assign_dismount_passenger(truck, dismount_guard)

	var ambush_res: Dictionary = traffic.react_to_gunfire(truck.root_node.position + Vector3(12.0, 0.0, 0.0), 120.0)
	traffic.step_traffic(0.1, 12.0, 1.0)

	var sched := AiLodScheduler.new()
	for idx: int in range(8):
		var ag := TacticalNpcAgent.new()
		ag.npc_id = "sched_npc_%d" % idx
		ag.numeric_id = 80 + idx
		ag.position = Vector3(-12.0 + float(idx) * 2.5, 4.0, -35.0)
		ag.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller, level.forensic_traces)
		level.add_child(ag)
		sched.register_agent(ag)
		dir.register_agent(ag, "guard" if idx % 2 == 0 else "scout", {
			"work_pos": ag.position,
			"shift_pos": ag.position + Vector3(3.0, 0.0, 0.0),
			"night_pos": ag.position + Vector3(-2.0, 0.0, 2.0),
			"shelter_pos": shelter_pos,
		})

	for _p: int in range(30):
		dir.step_schedules(0.016, 14.0, "clear_day")
		traffic.step_traffic(0.016, 14.0, 1.0)
		sched.step_all(0.016, Vector3(0.0, 4.0, -25.0))

	var perf_ok: bool = sched.get_avg_step_ms() <= 1.5 and dir.get_avg_step_ms() <= 1.0 and traffic.get_avg_step_ms() <= 1.0
	var ambush_ok: bool = (
		int(ambush_res.get("patrols_stopped", 0)) >= 1
		and truck.state == "AMBUSH_STOPPED"
		and truck.dismounted
		and dismount_guard.fsm.current_state == AiCognitiveStateMachine.State.ALERTED_SEARCHING
		and civ_truck != null and civ_truck.state == "EVADING"
	)
	if ambush_ok and perf_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Ambush dismount/evasion or perf failed (ambush=%s ai_ms=%.3f dir_ms=%.3f tr_ms=%.3f)" % [
			str(ambush_ok), sched.get_avg_step_ms(), dir.get_avg_step_ms(), traffic.get_avg_step_ms()
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
