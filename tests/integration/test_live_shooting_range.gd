extends RefCounted

## Physics integration tests for Stage 2.3 live shooting in ProvingGroundLevel:
## Fires zeroed MR-762 Talon rounds at Blender-authored AR500 steel targets
## (SteelTarget_100m & SteelTarget_300m) via ProjectileManager swept raycasts
## and verifies wind-corridor lateral deflection.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for live shooting range integration test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	var pm: ProjectileManager = pg.projectile_manager
	pm.set_physics_process(false)
	pm.solver.enable_spin_drift = false
	pm.solver.enable_coriolis = false
	# Disable wind first to verify dead-center zeroed hits on SteelTarget_100m & SteelTarget_300m
	pm.solver.wind_field.base_wind_mps = Vector3.ZERO
	pm.solver.wind_field.altitude_shear_per_100m = Vector3.ZERO
	pm.solver.wind_field.gust_amplitude_mps = 0.0
	pm.solver.wind_field.clear_corridors()

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()

	# 1. Zero 100m and fire at SteelTarget_100m at (-4.0, 0.0, -100.0)
	player.global_position = Vector3(-4.0, 0.0, 0.0)
	player._camera_rig.yaw = 0.0
	# Aim slightly downward toward torso center (eye 1.68m -> target center 0.85m over 100m = -0.0083 rad)
	player._camera_rig.pitch = atan2(0.85 - 1.68, 100.0)
	player.weapon_controller.optic_controller.zero_distance_idx = 0 # 100m
	await tree.physics_frame

	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	for _i: int in range(30):
		pm.step_projectiles(0.02)
		if pm.total_impacts >= 1:
			break

	var hit100: Dictionary = pm.last_impact.duplicate()
	var ok100: bool = hit100.get("collider_name", "") == "SteelTarget_100m" and absf(float(hit100.get("distance_m", 0.0)) - 100.0) < 3.0
	if ok100:
		passed += 1
	else:
		failed += 1
		errors.append("Live 100m target hit failed: %s" % str(hit100))

	# 2. Cycle bolt, zero 300m, aim at SteelTarget_300m (0, 0, -300) -> verify hit & wind corridor drift
	for _c: int in range(25):
		player.weapon_controller.step(0.05)

	player.global_position = Vector3(0.0, 0.0, 0.0)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = atan2(0.85 - 1.68, 300.0)
	player.weapon_controller.optic_controller.zero_distance_idx = 2 # 300m
	var prev_impacts: int = pm.total_impacts
	await tree.physics_frame

	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	for _i: int in range(45):
		pm.step_projectiles(0.02)
		if pm.total_impacts > prev_impacts:
			break

	var hit300: Dictionary = pm.last_impact.duplicate()
	var ok300: bool = hit300.get("collider_name", "") == "SteelTarget_300m" and absf(float(hit300.get("distance_m", 0.0)) - 300.0) < 3.5

	# Now enable 6 m/s +X crosswind corridor and confirm projectile drifts > +0.18m laterally
	pm.solver.wind_field.base_wind_mps = Vector3(6.0, 0.0, 0.0)
	var ammo: AmmoSpec = player.weapon_controller.get_active_ammo()
	var zp300: float = player.weapon_controller.optic_controller.compute_zero_pitch_rad(ammo, pm.solver)
	var windy_sim: Dictionary = pm.solver.simulate_to_distance(Vector3.ZERO, Vector3(0, sin(zp300), -cos(zp300)), 300.0, ammo, null)
	if ok300 and float(windy_sim.get("drift_m", 0.0)) > 0.18:
		passed += 1
	else:
		failed += 1
		errors.append("Live 300m hit / wind drift failed: hit300=%s drift=%.3f" % [str(hit300), float(windy_sim.get("drift_m", 0.0))])

	pg.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
