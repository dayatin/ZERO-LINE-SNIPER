extends RefCounted

## Integration tests for Stage 2.6 Impact VFX & Acoustic Ballistics in ProvingGroundLevel:
## 1. Firing rifle triggers immediate muzzle VFX + local gunshot audio event.
## 2. 100 m steel hit spawns metal_sparks VFX and queues speed-of-sound delayed impact_steel return (~0.29 s).
## 3. Concrete barrier shot spawns concrete_dust VFX and impact_concrete echo cleanly.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 2.6 VFX & audio integration test"]}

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

	var vfx: ImpactVfxManager = pg.impact_vfx_manager
	var ac: AcousticBallisticsController = pg.acoustic_controller
	var pm: ProjectileManager = pg.projectile_manager

	if vfx == null or ac == null or pm == null:
		pg.queue_free()
		await tree.process_frame
		return {"passed": 0, "failed": 1, "errors": ["ProvingGroundLevel missing VFX/Acoustic/Projectile managers"]}

	ac.listener_pos_override = Vector3(-4.0, 1.68, 0.0)
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()

	# 1. Aim & fire zeroed round at 100 m AR500 steel target (-4, 0, -100)
	player.global_position = Vector3(-4.0, 0.0, 0.0)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = atan2(0.85 - 1.68, 100.0)
	player.weapon_controller.optic_controller.zero_distance_idx = 0
	await tree.physics_frame

	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"fire", false)
	ac.step_acoustics(0.01)

	var muzzle_ok: bool = vfx.total_vfx_spawned >= 1 and vfx.last_vfx_info.get("vfx_preset", "") == "muzzle_suppressed"
	var local_shot_ok: bool = not ac.dispatched_events.is_empty() and ac.dispatched_events[0].get("clip_id", "") == "gunshot_suppressed"
	if muzzle_ok and local_shot_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Muzzle VFX or local suppressed shot audio failed: vfx=%s ac=%s" % [str(vfx.last_vfx_info), str(ac.dispatched_events)])

	# 2. Step projectile to 100 m steel target -> verify metal_sparks & delayed steel gong (~0.292 s after hit)
	for _i: int in range(30):
		pm.step_projectiles(0.02)
		if pm.total_impacts >= 1:
			break

	var spark_ok: bool = vfx.last_vfx_info.get("vfx_preset", "") == "metal_sparks"
	var pending_steel_delay: float = -1.0
	for pev: Dictionary in ac.pending_events:
		if pev.get("clip_id", "") == "impact_steel":
			pending_steel_delay = float(pev.get("delay_s", -1.0))

	# Wait half delay (0.14 s) -> impact_steel should still be waiting due to speed of sound; then finish delay -> dispatched!
	ac.step_acoustics(0.14)
	var steel_dispatched_early: bool = false
	for dev: Dictionary in ac.dispatched_events:
		if dev.get("clip_id", "") == "impact_steel":
			steel_dispatched_early = true
	var still_delayed: bool = not steel_dispatched_early
	ac.step_acoustics(0.25)
	var steel_dispatched: bool = false
	for dev: Dictionary in ac.dispatched_events:
		if dev.get("clip_id", "") == "impact_steel":
			steel_dispatched = true

	if spark_ok and absf(pending_steel_delay - (100.0 / 343.0)) < 0.03 and still_delayed and steel_dispatched:
		passed += 1
	else:
		failed += 1
		errors.append("100m steel VFX/echo failed (spark=%s delay=%.3f still=%s disp=%s)" % [
			str(spark_ok), pending_steel_delay, str(still_delayed), str(steel_dispatched)
		])

	# 3. Direct concrete barrier impact check -> concrete_dust + impact_concrete
	vfx.spawn_impact_vfx({
		"surface_material": "concrete",
		"outcome": "STOP",
		"hit_pos": Vector3(0.0, 0.8, -12.0),
		"hit_normal": Vector3(0.0, 0.0, 1.0),
		"impact_speed_mps": 790.0,
	})
	var conc_res: Dictionary = ac.queue_impact_acoustics({
		"surface_material": "concrete",
		"hit_pos": Vector3(0.0, 0.8, -12.0),
		"impact_speed_mps": 790.0,
	})
	if vfx.last_vfx_info.get("vfx_preset", "") == "concrete_dust" and conc_res.get("clip_id", "") == "impact_concrete":
		passed += 1
	else:
		failed += 1
		errors.append("Concrete VFX/audio routing failed: vfx=%s ac=%s" % [str(vfx.last_vfx_info), str(conc_res)])

	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
