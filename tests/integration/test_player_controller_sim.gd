extends RefCounted

## Physics integration tests for Stage 1.3 PlayerController & PlayerCameraRig:
## 1. Real move_and_slide() sprint locomotion + stamina drain + heart-rate rise + noise coupling.
## 2. Overhead ceiling clearance blocks standing up under low cover.
## 3. Third-person camera raycast prevents clipping behind a solid wall.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for physics integration test"]}

	var arena := Node3D.new()
	arena.name = "LocomotionTestArena"
	host.add_child(arena)

	# Ground floor
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	# Low ceiling slab at Z = -5, height Y = 1.40m (blocks standing 1.80m, allows crouch 1.22m)
	var ceiling_body := StaticBody3D.new()
	var ceiling_col := CollisionShape3D.new()
	var ceiling_shape := BoxShape3D.new()
	ceiling_shape.size = Vector3(6.0, 0.4, 6.0)
	ceiling_col.shape = ceiling_shape
	ceiling_col.position = Vector3(0.0, 1.60, -6.0) # Bottom face at Y = 1.40m
	ceiling_body.add_child(ceiling_col)
	arena.add_child(ceiling_body)

	# Solid wall at Z = +1.0 behind player to test TP camera anti-clipping
	var wall_body := StaticBody3D.new()
	var wall_col := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(8.0, 4.0, 0.4)
	wall_col.shape = wall_shape
	wall_col.position = Vector3(0.0, 2.0, 1.0)
	wall_body.add_child(wall_col)
	arena.add_child(wall_body)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn")
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	player.position = Vector3(0.0, 0.05, 0.0)
	arena.add_child(player)

	# Wait 2 physics frames for Godot PhysicsServer3D to register static colliders
	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Sprint locomotion drains stamina, raises heart rate, moves forward, and increases noise
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	input.set_touch_move_vector(Vector2(0.0, -1.0))
	input.feed_touch_action(&"sprint", true)

	var start_z: float = player.position.z
	var start_stamina: float = player.stamina
	var start_hr: float = player.heart_rate_bpm
	for _i in range(25):
		player.step_simulation(0.02, input)
	input.feed_touch_action(&"sprint", false)
	input.set_touch_move_vector(Vector2.ZERO)

	if (
		player.position.z < start_z - 1.5
		and player.stamina < start_stamina - 4.0
		and player.heart_rate_bpm > start_hr + 2.0
		and player.noise_radius_m >= 20.0
	):
		passed += 1
	else:
		failed += 1
		errors.append("Sprint physics/stamina/HR/noise integration failed: z=%.2f stam=%.1f hr=%.1f noise=%.1f" % [
			player.position.z, player.stamina, player.heart_rate_bpm, player.noise_radius_m
		])

	# 2. Overhead clearance blocks standing up underneath the Y=1.40m ceiling slab
	player.position = Vector3(0.0, 0.0, -6.0)
	player.request_stance(PlayerController.Stance.CROUCHING)
	await tree.physics_frame
	var blocked_stand: bool = player.request_stance(PlayerController.Stance.STANDING)
	if not blocked_stand and player.stance == PlayerController.Stance.CROUCHING:
		passed += 1
	else:
		failed += 1
		errors.append("Overhead clearance failed to block standing under 1.40m ceiling")

	# 3. Third-person camera anti-clipping pulls camera inside the wall at Z=+1.0
	player.position = Vector3(0.0, 0.0, 0.0)
	player.request_stance(PlayerController.Stance.STANDING)
	await tree.physics_frame
	var rig: PlayerCameraRig = player._camera_rig
	rig.yaw = 0.0
	rig.pitch = 0.0
	rig.third_person_requested = true
	for _i in range(30):
		rig.update_camera(0.03, player.get_eye_height(), 0.0, 0.0, false, false)

	# Desired TP offset is Z=+2.35m, but wall front face is at Z=+0.80m -> camera must stay < 0.85m
	if rig.camera.global_position.z < 0.85 and rig.camera.global_position.z > 0.15:
		passed += 1
	else:
		failed += 1
		errors.append("TP camera anti-clip failed: cam_z=%.3f (wall front is 0.80)" % rig.camera.global_position.z)

	arena.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
