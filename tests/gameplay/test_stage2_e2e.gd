extends RefCounted

## Stage 2 End-to-End Sniper Gameplay Regression Suite (Subphase 2.7):
## Exercises the full Stage 2 vertical slice inside ProvingGroundLevel:
## WeaponViewmodelRig & Prone/Bipod -> FFP Optic Zoom & Zeroing (300 m) ->
## 6-DOF Wind-Corridor Live Shot -> Bolt Cycling -> Metal Sparks VFX ->
## Delayed Speed-of-Sound Steel Echo -> 7.62 AP Armor Defeat -> P9C Kestrel Sidearm Swap.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 2 E2E test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	var vfx: ImpactVfxManager = pg.impact_vfx_manager
	var ac: AcousticBallisticsController = pg.acoustic_controller
	var pm: ProjectileManager = pg.projectile_manager
	if vfx == null or ac == null or pm == null:
		pg.queue_free()
		return {"passed": 0, "failed": 1, "errors": ["ProvingGroundLevel missing Stage 2 subsystems"]}

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	ac.listener_pos_override = Vector3(0.0, 0.38, 0.0)

	# 1. Prone + Bipod (clear downrange lane ahead of concrete cover) + FFP 4-16x ADS zoom + 300 m zero + windage hold
	player.global_position = Vector3(0.0, 0.05, -10.0)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = atan2(0.85 - 0.38, 290.0)
	input.feed_touch_action(&"prone", true)
	player.weapon_controller.bipod_deployed = true
	player.weapon_controller.optic_controller.zero_distance_idx = 2 # 300 m
	player.weapon_controller.optic_controller.cycle_zoom(1)
	player.weapon_controller.optic_controller.adjust_windage_clicks(-3)

	var overlay := ScopeOverlay.new()
	overlay.configure_pip_mode(false, host)
	host.add_child(overlay)

	input.feed_touch_action(&"ads", true)
	player.step_simulation(0.02, input)
	overlay.update_overlay(true, player.weapon_controller.optic_controller, player.weapon_controller, player._camera_rig.camera, player._camera_rig.base_fov)
	player.optic_overlay_active = overlay.visible
	player.step_simulation(0.02, input)

	var sway_mult_braced: float = player.weapon_controller.get_recoil_stability_multiplier(int(player.stance))
	var optic_rig_ok: bool = (
		player.stance == PlayerController.Stance.PRONE
		and player.weapon_controller.bipod_deployed
		and sway_mult_braced < 0.35
		and overlay.visible
		and player.viewmodel_rig != null
		and not player.viewmodel_rig.visible
	)
	if optic_rig_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 2 E2E prone/optic setup failed (ov=%s vm_vis=%s sway=%.2f)" % [
			str(overlay.visible), str(player.viewmodel_rig.visible if player.viewmodel_rig != null else true), sway_mult_braced
		])

	# Lower scope overlay and fire live 300 m round toward SteelTarget_300m + verify bolt lift
	input.feed_touch_action(&"ads", false)
	overlay.update_overlay(false, player.weapon_controller.optic_controller, player.weapon_controller, player._camera_rig.camera, player._camera_rig.base_fov)
	player.optic_overlay_active = false
	await tree.physics_frame

	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	ac.step_acoustics(0.01)

	var bolt_node := player.viewmodel_rig.get_part_node("mr762_talon", "Talon_Bolt_LOD0")
	var bolt_rest_rot: Vector3 = player.viewmodel_rig.get_part_rest_rotation("mr762_talon", "Talon_Bolt_LOD0")
	var saw_bolt_lift: bool = false
	for _f: int in range(60):
		player.step_simulation(0.02, input)
		pm.step_projectiles(0.02)
		if bolt_node != null and bolt_node.rotation.z > bolt_rest_rot.z + 0.30:
			saw_bolt_lift = true

	var hit300: Dictionary = pm.last_impact.duplicate()
	var spark_spawned: bool = vfx.last_vfx_info.get("vfx_preset", "") == "metal_sparks"
	# Advance acoustics 1.1s so ~0.875s speed-of-sound steel echo dispatches cleanly
	ac.step_acoustics(1.10)
	var steel_echo: bool = false
	for dev: Dictionary in ac.dispatched_events:
		if dev.get("clip_id", "") == "impact_steel":
			steel_echo = true

	if saw_bolt_lift and hit300.get("collider_name", "") == "SteelTarget_300m" and spark_spawned and steel_echo:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 2 E2E 300m shot loop failed (bolt=%s hit=%s vfx=%s echo=%s)" % [
			str(saw_bolt_lift), str(hit300.get("collider_name", "")), str(vfx.last_vfx_info), str(steel_echo)
		])

	# 3. Load 7.62 AP -> penetrate armor plate HitZoneTarget (RHA >= 10mm)
	var armor_target := HitZoneTarget.new()
	armor_target.name = "ArmorTarget_E2E"
	armor_target.position = Vector3(0, 0, -50)
	armor_target.armor_rha_mm = 10.0
	pg.add_child(armor_target)

	var ap_spec: AmmoSpec = player.weapon_controller.database.get_ammo("762_ap")
	var tb := TerminalBallistics.new()
	var hz_res: Dictionary = tb.evaluate_hit(pg.get_world_3d().direct_space_state, Vector3(0, 0.90, -50), Vector3.BACK, armor_target, Vector3(0, 0, -835), ap_spec, 0, 0)
	var ap_defeated: bool = bool(hz_res.get("hit_zone", {}).get("armor_defeated", false)) and armor_target.health < armor_target.max_health
	if ap_defeated:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 2 E2E 7.62 AP armor defeat failed: %s" % str(hz_res))

	# 4. Switch to secondary P9C Kestrel -> verify viewmodel swap & subsonic slide blowback
	input.feed_touch_action(&"switch_weapon", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"switch_weapon", false)
	for _s: int in range(45):
		player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	ac.step_acoustics(0.01)

	var k_slide := player.viewmodel_rig.get_part_node("p9c_kestrel", "Kestrel_Slide_LOD0")
	var k_slide_rest: Vector3 = player.viewmodel_rig.get_part_rest_position("p9c_kestrel", "Kestrel_Slide_LOD0")
	var sidearm_ok: bool = (
		player.viewmodel_rig.active_weapon_id == "p9c_kestrel"
		and k_slide != null
		and k_slide.position.z > k_slide_rest.z + 0.02
	)
	if sidearm_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 2 E2E sidearm swap/slide blowback failed (id=%s)" % player.viewmodel_rig.active_weapon_id)

	overlay.queue_free()
	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
