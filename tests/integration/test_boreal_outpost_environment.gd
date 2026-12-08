extends RefCounted

## Integration tests for Stage 4.2 BorealOutpostLevel (Core Biomes, Interiors & Props):
## 1. Instantiates boreal_outpost.tscn with Boreal Alpine terrain, altitude atmosphere,
##    wind corridor, all 5 production Blender .glb kits, and patrolling enemy rifleman.
## 2. Verifies PlayerController walks cleanly through env_field_outpost_v1's open
##    south doorway into the interior floor and activates OutpostCommsInteractable.
## 3. Verifies ballistic shot from inside outpost shatters OutpostWindowGlass (glass_shards)
##    and penetrates cleanly downrange onto ObjectiveRadarDish / HitZoneTarget.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for BorealOutpost integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	if level_scene == null:
		return {"passed": 0, "failed": 1, "errors": ["Failed to load res://scenes/boreal_outpost.tscn"]}
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Verify biome spec, atmospheric solver, 5 Blender kits, and patrolling enemy loaded
	var kits_ok: bool = (
		level.biome_spec != null
		and level.biome_spec.id == "boreal_alpine"
		and is_equal_approx(level.projectile_manager.solver.altitude_m, 1650.0)
		and level.field_outpost != null
		and level.radar_dish_node != null
		and level.radar_hit_zone != null
		and level.placed_pines.size() == 12
		and level.placed_boulders.size() == 5
		and level.placed_cliffs.size() == 4
		and is_instance_valid(level.enemy_rifleman)
		and level.enemy_rifleman.enable_hit_zones
		and level.warmup_materials.size() >= 10
	)
	if kits_ok:
		passed += 1
	else:
		failed += 1
		errors.append("BorealOutpost kits/atmosphere incomplete: pines=%d boulders=%d cliffs=%d mats=%d" % [
			level.placed_pines.size(), level.placed_boulders.size(), level.placed_cliffs.size(), level.warmup_materials.size()
		])

	# 2. Verify PlayerController walks cleanly through open doorway into outpost interior & activates console
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	var approach_pos: Vector3 = level.get_outpost_door_approach_pos()
	player.global_position = approach_pos
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = 0.0
	player.stamina = 100.0
	await tree.physics_frame

	input.set_touch_move_vector(Vector2(0.0, -1.0))
	for _step: int in range(95):
		player.step_simulation(0.02, input)
		await tree.physics_frame
	input.set_touch_move_vector(Vector2.ZERO)

	var outpost_ground_y: float = level.terrain_chunk.sample_height_at(0.0, -45.0)
	var entered_ok: bool = (
		player.global_position.z < -43.5
		and absf(player.global_position.x) < 1.2
		and player.global_position.y >= outpost_ground_y - 0.15
	)
	var console_ok: bool = level.outpost_comms_console != null and level.outpost_comms_console.interact(player)
	if entered_ok and console_ok and level.outpost_comms_console.is_active:
		passed += 1
	else:
		failed += 1
		errors.append("Outpost doorway entry/console failed: pos=%s ground_y=%.2f console=%s" % [
			str(player.global_position), outpost_ground_y, str(console_ok)
		])

	# 3. Verify firing north through OutpostWindowGlass shatters glass & delivers ballistic hit downrange
	var pm: ProjectileManager = level.projectile_manager
	var glass_hits: Array[String] = []
	var pen_cb := func(imp: Dictionary) -> void:
		glass_hits.append(str(imp.get("surface_material", "")))
	if EventBus != null:
		EventBus.projectile_penetrated.connect(pen_cb)

	# Pause patrolling enemy right at lateral flank so radar sightline stays clear & stable
	level.set_physics_process(false)
	level.enemy_rifleman.position.x = 6.5

	var shoot_pos: Vector3 = level.get_outpost_interior_center_pos()
	player.global_position = shoot_pos
	player.stance = PlayerController.Stance.STANDING
	player._camera_rig.yaw = 0.0

	var eye_pos: Vector3 = shoot_pos + Vector3(0.0, 1.68, 0.0)
	var radar_pos: Vector3 = level.radar_dish_node.global_position + Vector3(0.0, 1.45, 0.0)
	var to_radar: Vector3 = radar_pos - eye_pos
	var horiz_dist: float = Vector2(to_radar.x, to_radar.z).length()
	player._camera_rig.pitch = atan2(to_radar.y, horiz_dist)
	player.weapon_controller.optic_controller.zero_distance_idx = 0 # 100m zero
	for _c: int in range(15):
		player.weapon_controller.step(0.05)
	await tree.physics_frame

	var before_impacts: int = pm.total_impacts
	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	for _f: int in range(35):
		pm.step_projectiles(0.02)
		if level.radar_hit_zone.hit_count >= 1:
			break

	if EventBus != null and EventBus.projectile_penetrated.is_connected(pen_cb):
		EventBus.projectile_penetrated.disconnect(pen_cb)

	var vfx_triggered: bool = (
		level.impact_vfx_manager != null
		and level.impact_vfx_manager.total_vfx_spawned >= 1
	)
	if (
		level.outpost_window_broken
		and glass_hits.has("glass")
		and pm.total_impacts > before_impacts
		and level.radar_hit_zone.hit_count >= 1
		and vfx_triggered
	):
		passed += 1
	else:
		failed += 1
		errors.append("Outpost window glass->radar shot failed: broken=%s pen=%s radar_hits=%d impacts=%d vfx=%d last=%s" % [
			str(level.outpost_window_broken),
			str(glass_hits),
			level.radar_hit_zone.hit_count,
			pm.total_impacts - before_impacts,
			level.impact_vfx_manager.total_vfx_spawned if level.impact_vfx_manager != null else -1,
			str(pm.last_impact),
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
