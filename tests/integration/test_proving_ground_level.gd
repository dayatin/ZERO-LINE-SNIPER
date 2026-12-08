extends RefCounted

## Integration tests for Stage 1.5 ProvingGroundLevel:
## 1. Instantiates proving_ground.tscn with all 4 Blender .glb production assets.
## 2. Verifies RangeFloodlightSwitch toggles SpotLight3D illumination on targets.
## 3. Verifies player vaults over a placed prop_concrete_barrier_v1 inside the real level.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for proving ground integration test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Verify all production assets & range components instantiated cleanly
	if (
		pg.placed_barriers.size() == 3
		and pg.placed_targets.size() == 4
		and pg.watchtower_climb_volume != null
		and pg.floodlight_switch != null
		and pg.range_floodlights.size() == 4
		and pg.warmup_materials.size() >= 6
	):
		passed += 1
	else:
		failed += 1
		errors.append("ProvingGround assets incomplete: barriers=%d targets=%d mats=%d" % [
			pg.placed_barriers.size(), pg.placed_targets.size(), pg.warmup_materials.size()
		])

	# 2. Interact with RangeFloodlightSwitch -> SpotLight3D energy turns ON
	var before_energy: float = pg.range_floodlights[0].light_energy
	pg.floodlight_switch.interact(player)
	var after_energy: float = pg.range_floodlights[0].light_energy
	if is_equal_approx(before_energy, 0.0) and after_energy > 4.0:
		passed += 1
	else:
		failed += 1
		errors.append("RangeFloodlightSwitch did not toggle SpotLight3D energy: %.1f -> %.1f" % [before_energy, after_energy])

	# 3. Vault over the placed prop_concrete_barrier_v1 at (0, 0, -7.2)
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	player.global_position = Vector3(0.0, 0.0, -6.2)
	player._camera_rig.yaw = 0.0
	player.stamina = 100.0
	await tree.physics_frame
	input.feed_touch_action(&"jump_vault", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"jump_vault", false)
	var vaulted: bool = player.traversal_state == PlayerController.TraversalState.VAULTING
	for _i in range(30):
		player.step_simulation(0.02, input)
	if vaulted and player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.z < -7.5:
		passed += 1
	else:
		failed += 1
		errors.append("Concrete barrier vault in ProvingGround failed: vaulted=%s pos=%s" % [str(vaulted), str(player.global_position)])

	pg.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
