extends RefCounted

## Stage 4 End-to-End Living World & Environment Integration Suite (Subphase 4.6):
## Exercises the complete Stage 4 feature stack inside BorealOutpostLevel:
##  1. ORM-packed PBR terrain shader + 5 Blender environment/prop kits + patrolling enemy.
##  2. AtmosphereController weather transition (clear_day -> alpine_blizzard) & dawn/dusk lighting.
##  3. Entering BorealFieldOutpost doorway, shattering window glass, hitting radar objective,
##     flushing wildlife crows, stamping/decaying forensic footprints, and streaming HLOD sectors.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 4 E2E test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Verify full Stage 4 world assembly & ShaderPrewarmer warmup
	var prewarmer := ShaderPrewarmer.new()
	var warm_res: Dictionary = prewarmer.warmup_materials(level, level.warmup_materials)
	var sm: ShaderMaterial = level.terrain_chunk.shader_material
	var pbr_bound: bool = sm != null and float(sm.get_shader_parameter("use_pbr_textures")) >= 0.99
	if (
		pbr_bound
		and int(warm_res.get("compiled", 0)) >= 8
		and level.streaming_controller != null
		and level.streaming_controller.sectors.size() == 2
		and level.foliage_field.clump_count >= 200
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 4 E2E world assembly/warmup incomplete: pbr=%s warm=%s" % [str(pbr_bound), str(warm_res)])

	# 2. Simulate full living-world operation: blizzard storm + footsteps + wildlife flush + HLOD far/near sweep
	level.set_physics_process(false)
	level.enemy_rifleman.position.x = 6.5

	level.atmosphere_controller.transition_weather("alpine_blizzard", 0.0)
	level.atmosphere_controller.set_time_of_day(18.0) # Dusk horizon lighting
	var snow_active: bool = level.atmosphere_controller.is_precipitation_active("snow")

	# Sweep streaming controller far away (> 92m -> HLOD ON) and back inside outpost (HLOD OFF)
	level.streaming_controller.update_streaming(Vector3(0.0, 20.0, 65.0))
	var hlod_far: int = level.streaming_controller.active_hlod_count
	level.streaming_controller.update_streaming(level.get_outpost_interior_center_pos())
	var hlod_near: int = level.streaming_controller.active_hlod_count

	# Enter outpost -> fire through window glass -> shatter glass & hit radar + trigger forensic traces & crow flush
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	var shoot_pos: Vector3 = level.get_outpost_interior_center_pos()
	player.global_position = shoot_pos
	player._camera_rig.yaw = 0.0
	var eye_p: Vector3 = shoot_pos + Vector3(0.0, 1.68, 0.0)
	var radar_p: Vector3 = level.radar_dish_node.global_position + Vector3(0.0, 1.45, 0.0)
	var d_vec: Vector3 = radar_p - eye_p
	player._camera_rig.pitch = atan2(d_vec.y, Vector2(d_vec.x, d_vec.z).length())
	player.weapon_controller.optic_controller.zero_distance_idx = 0
	for _c: int in range(15):
		player.weapon_controller.step(0.05)
	await tree.physics_frame

	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	for _f: int in range(35):
		level.projectile_manager.step_projectiles(0.02)
		if level.radar_hit_zone.hit_count >= 1:
			break

	level.forensic_traces.record_footprint(shoot_pos, 0.0, "soil", true)
	level.forensic_traces.record_brass_casing(shoot_pos, 0.0)

	if (
		snow_active
		and hlod_far >= 1
		and hlod_near == 0
		and level.outpost_window_broken
		and level.radar_hit_zone.hit_count >= 1
		and level.forensic_traces.total_scars >= 1
		and level.wildlife_flocks.alarm_count >= 1
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 4 E2E gameplay loop failed: snow=%s hlod=%d->%d glass=%s radar=%d scars=%d alarms=%d" % [
			str(snow_active), hlod_far, hlod_near, str(level.outpost_window_broken),
			level.radar_hit_zone.hit_count, level.forensic_traces.total_scars, level.wildlife_flocks.alarm_count
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
