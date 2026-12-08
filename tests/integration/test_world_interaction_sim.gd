extends RefCounted

## Physics integration tests for Stage 1.4:
## 1. Lateral lean is blocked from clipping through an adjacent wall.
## 2. TraversalProbe + PlayerController VAULT over a 1.0 m thin barrier.
## 3. TraversalProbe + PlayerController MANTLE onto a 1.7 m high ledge.
## 4. ClimbableVolume ascent and top dismount.
## 5. InteractionScanner raycast detection & trigger on a world Interactable.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for world interaction integration tests"]}

	var arena := Node3D.new()
	arena.name = "TraversalTestArena"
	host.add_child(arena)

	# Ground floor
	var floor_body := StaticBody3D.new()
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(50.0, 1.0, 50.0)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(fcol)
	arena.add_child(floor_body)

	# 1) Right-side wall at X = +0.25m to test lean collision clamping
	var right_wall := StaticBody3D.new()
	var rw_col := CollisionShape3D.new()
	var rw_box := BoxShape3D.new()
	rw_box.size = Vector3(0.2, 3.0, 4.0)
	rw_col.shape = rw_box
	rw_col.position = Vector3(0.35, 1.5, 0.0) # Inner face at X = +0.25m
	right_wall.add_child(rw_col)
	arena.add_child(right_wall)

	# 2) Thin vaultable barrier (height 1.0m, thickness 0.4m) at Z = -3.0
	var vault_wall := StaticBody3D.new()
	var vw_col := CollisionShape3D.new()
	var vw_box := BoxShape3D.new()
	vw_box.size = Vector3(3.0, 1.0, 0.4)
	vw_col.shape = vw_box
	vw_col.position = Vector3(4.0, 0.5, -3.0)
	vault_wall.add_child(vw_col)
	arena.add_child(vault_wall)

	# 3) Wide mantleable ledge (height 1.65m, depth 3.0m) at X = -4.0, Z = -4.0
	var ledge := StaticBody3D.new()
	var l_col := CollisionShape3D.new()
	var l_box := BoxShape3D.new()
	l_box.size = Vector3(3.0, 1.65, 3.0)
	l_col.shape = l_box
	l_col.position = Vector3(-4.0, 0.825, -4.0)
	ledge.add_child(l_col)
	arena.add_child(ledge)

	# 4) Interactable switch box at X = 0.0, Y = 1.4, Z = -8.0
	var switch_node := Interactable.new()
	switch_node.name = "TargetResetSwitch"
	switch_node.prompt_label = "Reset Range Targets"
	switch_node.position = Vector3(0.0, 1.4, -8.0)
	var sw_body := StaticBody3D.new()
	var sw_col := CollisionShape3D.new()
	var sw_box := BoxShape3D.new()
	sw_box.size = Vector3(0.6, 0.6, 0.6)
	sw_col.shape = sw_box
	sw_body.add_child(sw_col)
	switch_node.add_child(sw_body)
	arena.add_child(switch_node)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn")
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	arena.add_child(player)

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# Test A: Lean right next to X=+0.25m wall stops short of wall face
	player.global_position = Vector3(0.0, 0.0, 0.0)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = 0.0
	await tree.physics_frame
	for _i in range(25):
		player._camera_rig.update_camera(0.02, 1.68, 0.0, 0.0, false, false, 1.0)
	if player._camera_rig.camera.global_position.x < 0.22:
		passed += 1
	else:
		failed += 1
		errors.append("Lean wall-clipping check failed: cam_x=%.3f (wall inner face is 0.25)" % player._camera_rig.camera.global_position.x)

	# Test B: Vault over 1.0m thin barrier at (4.0, 0, -3.0)
	player.global_position = Vector3(4.0, 0.0, -2.1)
	player._camera_rig.yaw = 0.0
	player.stamina = 100.0
	await tree.physics_frame
	input.feed_touch_action(&"jump_vault", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"jump_vault", false)
	var was_vaulting: bool = player.traversal_state == PlayerController.TraversalState.VAULTING
	for _i in range(30):
		player.step_simulation(0.02, input)
	if was_vaulting and player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.z < -3.3:
		passed += 1
	else:
		failed += 1
		errors.append("Obstacle vault failed: was_vaulting=%s end_pos=%s" % [str(was_vaulting), str(player.global_position)])

	# Test C: Mantle onto 1.65m wide ledge at (-4.0, 0..1.65, -4.0) -> front face at Z=-2.5
	player.global_position = Vector3(-4.0, 0.0, -1.75)
	player._camera_rig.yaw = 0.0
	player.stamina = 100.0
	await tree.physics_frame
	input.feed_touch_action(&"jump_vault", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"jump_vault", false)
	var was_mantling: bool = player.traversal_state == PlayerController.TraversalState.MANTLING
	for _i in range(45):
		player.step_simulation(0.02, input)
	if was_mantling and player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.y >= 1.60:
		passed += 1
	else:
		failed += 1
		errors.append("Ledge mantle failed: was_mantling=%s end_pos=%s" % [str(was_mantling), str(player.global_position)])

	# Test D: ClimbableVolume vertical climb & top dismount
	var ladder := ClimbableVolume.new()
	ladder.position = Vector3(8.0, 0.0, -2.0)
	ladder.top_y_offset = 2.0
	arena.add_child(ladder)
	player.global_position = Vector3(8.0, 0.0, -1.6)
	player.enter_climb_volume(ladder)
	input.set_touch_move_vector(Vector2(0.0, -1.0)) # Forward = climb up
	for _i in range(50):
		player.step_simulation(0.02, input)
	input.set_touch_move_vector(Vector2.ZERO)
	if player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.y >= 2.0:
		passed += 1
	else:
		failed += 1
		errors.append("Ladder climb/dismount failed: state=%d pos=%s" % [int(player.traversal_state), str(player.global_position)])

	# Test E: InteractionScanner detects & triggers TargetResetSwitch within 2.6m
	player.global_position = Vector3(0.0, 0.0, -6.2) # 1.8m from switch at Z=-8.0
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = -0.10
	await tree.physics_frame
	input.feed_touch_action(&"interact", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"interact", false)
	if player.interaction_scanner.current_target == switch_node and switch_node.is_active and switch_node.interaction_count == 1:
		passed += 1
	else:
		failed += 1
		errors.append("InteractionScanner failed: target=%s active=%s count=%d" % [
			str(player.interaction_scanner.current_target), str(switch_node.is_active), switch_node.interaction_count
		])

	arena.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
