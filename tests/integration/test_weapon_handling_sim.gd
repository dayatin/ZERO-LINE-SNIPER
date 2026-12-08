extends RefCounted

## Physics integration tests for Stage 2.1 WeaponController:
## 1. Barrel clearance raycast forces OBSTRUCTED state near a wall and blocks firing.
## 2. Stepping back clears OBSTRUCTED -> READY and allows firing.
## 3. Cover bracing near prop_concrete_barrier_v1 or prone engages stability bonus.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for weapon handling integration test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	# Solid wall at Z = -20.0 to test barrel clearance obstruction
	var wall := StaticBody3D.new()
	var wcol := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(4.0, 3.0, 0.4)
	wcol.shape = wbox
	wcol.position = Vector3(10.0, 1.5, -20.0)
	wall.add_child(wcol)
	pg.add_child(wall)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()

	# 1. Stand right up against wall at Z = -19.5 (0.3 m from front face at -19.8) -> OBSTRUCTED
	player.global_position = Vector3(10.0, 0.0, -19.5)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = 0.0
	await tree.physics_frame
	player.step_simulation(0.02, input)
	var obstructed_ok: bool = player.weapon_controller.is_barrel_obstructed and player.weapon_controller.state == WeaponController.State.OBSTRUCTED
	var blocked_shot: Dictionary = player.weapon_controller.try_fire(int(player.stance))

	# Step back to Z = -18.0 -> clears obstruction
	player.global_position = Vector3(10.0, 0.0, -18.0)
	await tree.physics_frame
	player.step_simulation(0.02, input)
	var cleared_ok: bool = not player.weapon_controller.is_barrel_obstructed and player.weapon_controller.state == WeaponController.State.READY

	if obstructed_ok and not blocked_shot.get("fired", true) and cleared_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Barrel obstruction integration failed: obs=%s cleared=%s" % [str(obstructed_ok), str(cleared_ok)])

	# 2. Crouch behind placed prop_concrete_barrier_v1 at (0, 0, -7.2) -> weapon becomes BRACED
	player.global_position = Vector3(0.0, 0.0, -6.5)
	player._camera_rig.yaw = 0.0
	player.request_stance(PlayerController.Stance.CROUCHING)
	await tree.physics_frame
	player.step_simulation(0.02, input)
	if player.weapon_controller.is_braced and player.weapon_controller.get_recoil_stability_multiplier(int(player.stance)) < 0.35:
		passed += 1
	else:
		failed += 1
		errors.append("Cover bracing integration failed: braced=%s" % str(player.weapon_controller.is_braced))

	pg.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
