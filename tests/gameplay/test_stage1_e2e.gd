extends RefCounted

## Stage 1 End-to-End Gameplay Regression Suite:
## Exercises the full Stage 1 playable loop inside ProvingGroundLevel:
## Input -> Locomotion & Stances -> Barrier Vault -> Watchtower Climb & Dismount ->
## Floodlight Interaction -> Atomic SHA-256 Save & Reload.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 1 E2E test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Sprint + Crouch + Prone stance sequence on firing pad
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player._camera_rig.yaw = 0.0
	input.set_touch_move_vector(Vector2(0.0, -1.0))
	input.feed_touch_action(&"sprint", true)
	for _i in range(20):
		player.step_simulation(0.02, input)
	input.feed_touch_action(&"sprint", false)
	input.set_touch_move_vector(Vector2.ZERO)
	var moved_forward: bool = player.global_position.z < -1.0

	input.feed_touch_action(&"crouch", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"crouch", false)
	var crouched: bool = player.stance == PlayerController.Stance.CROUCHING
	# Untoggle crouch before prone/standing check
	input.feed_touch_action(&"crouch", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"crouch", false)

	if moved_forward and crouched and player.stance == PlayerController.Stance.STANDING:
		passed += 1
	else:
		failed += 1
		errors.append("E2E locomotion/stance step failed: z=%.2f crouched=%s" % [player.global_position.z, str(crouched)])

	# 2. Vault over concrete barrier + climb ObservationWatchtower to top deck
	player.global_position = Vector3(0.0, 0.0, -6.2)
	player.stamina = 100.0
	await tree.physics_frame
	input.feed_touch_action(&"jump_vault", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"jump_vault", false)
	for _i in range(30):
		player.step_simulation(0.02, input)
	var barrier_cleared: bool = player.global_position.z < -7.5

	# Walk up to watchtower ladder and climb onto 2.40m deck
	var tower_climb: ClimbableVolume = pg.watchtower_climb_volume
	player.global_position = Vector3(tower_climb.global_position.x, 0.0, tower_climb.global_position.z - 0.1)
	player.enter_climb_volume(tower_climb)
	input.set_touch_move_vector(Vector2(0.0, -1.0))
	for _i in range(60):
		player.step_simulation(0.02, input)
	input.set_touch_move_vector(Vector2.ZERO)
	var tower_topped: bool = player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.y >= 2.35

	if barrier_cleared and tower_topped:
		passed += 1
	else:
		failed += 1
		errors.append("E2E vault/climb failed: barrier_cleared=%s tower_topped=%s pos=%s" % [
			str(barrier_cleared), str(tower_topped), str(player.global_position)
		])

	# 3. Trigger RangeFloodlightSwitch & save/reload E2E mission state atomically
	pg.floodlight_switch.interact(player)
	var temp_dir: String = OS.get_temp_dir().path_join("zeroline_e2e_%d" % Time.get_ticks_usec())
	var store := StorageAdapter.new(temp_dir)
	var save_res: Dictionary = store.save_slot("e2e_proving_ground", {
		"floodlights_on": pg.floodlight_switch.is_active,
		"player_y": player.global_position.y,
	})
	var load_res: Dictionary = store.load_slot("e2e_proving_ground")

	for ext: String in [".dat", ".bak", ".tmp"]:
		var p: String = temp_dir.path_join("e2e_proving_ground" + ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(temp_dir)

	if (
		pg.range_floodlights[0].light_energy > 4.0
		and save_res.get("ok", false)
		and load_res.get("ok", false)
		and bool(load_res["data"]["floodlights_on"])
	):
		passed += 1
	else:
		failed += 1
		errors.append("E2E interaction/persistence step failed")

	pg.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
