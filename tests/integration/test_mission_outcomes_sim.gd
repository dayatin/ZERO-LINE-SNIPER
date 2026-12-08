extends RefCounted

## Integration test for Stage 6.1 MissionManager inside live BorealOutpostLevel:
## 1. Starts 'op_frostline_relay' syncing overcast_mist weather + 16.5 h lighting.
## 2. Destroys radar_hit_zone + interacts with outpost_comms_console -> unlocks EXFIL_READY.
## 3. Eliminates spawned HVT via headshot + extracts cleanly at exfil_pos -> Grade S + consequence flags.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 6.1 mission integration test"]}

	var db := MissionDatabase.new()
	db.load_all()
	var mission: MissionSpec = db.get_mission("op_frostline_relay")
	if mission == null:
		return {"passed": 0, "failed": 1, "errors": ["Missing op_frostline_relay mission JSON"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var mgr := MissionManager.new()
	mgr.name = "MissionManager"
	level.add_child(mgr)

	var started: bool = mgr.start_mission(mission, true, level)
	var env_ok: bool = level.atmosphere_controller.current_weather_id == "overcast_mist" and is_equal_approx(level.atmosphere_controller.time_of_day_hours, 16.5)

	# 1. Spawn live HVT enemy agent cleanly inside outpost perimeter
	var hvt := TacticalNpcAgent.new()
	hvt.npc_id = "hvt_commander"
	hvt.numeric_id = 61
	hvt.position = Vector3(2.0, level.terrain_chunk.sample_height_at(2.0, -86.0), -86.0)
	level.add_child(hvt)
	await tree.physics_frame

	# 2. Sabotage radar HitZone + interact with Outpost Comms Console -> EXFIL_READY
	level.radar_hit_zone.apply_hit(level.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	level.outpost_comms_console.interact(null)
	var unlocked_ok: bool = (mgr.current_state == MissionManager.MissionState.EXFIL_READY)

	# 3. Clean headshot elimination on HVT without triggering Combat + extract at exfil_pos
	hvt._ensure_rig()
	hvt.visual_rig.head_hit_zone.apply_hit(hvt.visual_rig.head_hit_zone.global_position, 220.0, 18.0)
	mgr.step_mission(2.0, mission.exfil_pos, true)

	var out: Dictionary = mgr.last_outcome
	var flags: PackedStringArray = out.get("consequence_flags", PackedStringArray())
	if (
		started
		and env_ok
		and unlocked_ok
		and mgr.current_state == MissionManager.MissionState.COMPLETED
		and str(out.get("grade", "")) == "S"
		and int(out.get("headshots", 0)) == 1
		and ("radar_destroyed" in flags)
		and ("comms_compromised" in flags)
		and ("vanguard_officer_down" in flags)
		and ("ghost_extract" in flags)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Live BorealOutpost mission outcomes failed (started=%s env=%s exfil_ready=%s out=%s)" % [
			str(started), str(env_ok), str(unlocked_ok), str(out)
		])

	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
