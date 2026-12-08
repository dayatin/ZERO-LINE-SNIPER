extends RefCounted

## Integration tests for Stage 2.2 ScopeOverlay + scope_lens.gdshader + PlayerController
## ADS FOV zoom, zoom-scaled aim sensitivity, and iron-sights sidearm transition.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for optic aiming integration test"]}

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var scope := ScopeOverlay.new()
	host.add_child(scope)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	input.set_toggle_mode(&"ads", false)

	# 1. Engage ADS + Zoom In on MR-762 Talon (Vortex-M 4-16x) -> ScopeOverlay visible, FOV drops, shader loads
	input.feed_touch_action(&"ads", true)
	input.feed_touch_action(&"zoom_in", true)
	for _i in range(25):
		player.step_simulation(0.02, input)
	scope.update_overlay(true, player.weapon_controller.optic_controller, player.weapon_controller, player._camera_rig.camera, player._camera_rig.base_fov)

	var mag: float = player.weapon_controller.optic_controller.get_magnification()
	var zoomed_fov: float = player._camera_rig.camera.fov
	var shader_ok: bool = scope.get_shader_material() != null
	if scope.visible and is_equal_approx(mag, 8.0) and zoomed_fov < 18.0 and shader_ok:
		passed += 1
	else:
		failed += 1
		errors.append("ScopeOverlay ADS zoom integration failed: vis=%s mag=%.1f fov=%.2f shader=%s" % [
			str(scope.visible), mag, zoomed_fov, str(shader_ok)
		])

	# 2. Switch to P-9C Kestrel (iron_sights) -> ScopeOverlay hides even while ADS, FOV returns to cheek-weld (56 deg)
	input.feed_touch_action(&"switch_weapon", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"switch_weapon", false)
	for _i in range(25):
		player.step_simulation(0.02, input)
	scope.update_overlay(true, player.weapon_controller.optic_controller, player.weapon_controller, player._camera_rig.camera, player._camera_rig.base_fov)

	if not scope.visible and not player.weapon_controller.optic_controller.is_magnified_scope() and player._camera_rig.camera.fov > 48.0:
		passed += 1
	else:
		failed += 1
		errors.append("Sidearm iron-sights optic transition failed: vis=%s fov=%.2f" % [str(scope.visible), player._camera_rig.camera.fov])

	scope.queue_free()
	player.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
