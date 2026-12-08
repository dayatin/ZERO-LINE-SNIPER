extends RefCounted

## Integration test for Stage 7.2 BulletFollowCamera + live RK4 ProjectileManager inside BorealOutpostLevel:
## 1. Aims from Boreal Outpost interior window (through breakable glass!) at 8mm-armored ObjectiveRadarDish (95m).
## 2. Verifies CRITICAL_ONLY policy qualifies armored target prediction while miss shot into empty ridge does NOT qualify.
## 3. Spawns live ProjectileManager round, steps BulletFollowCamera through LAUNCH_CHASE -> TERMINAL_APPROACH
##    -> IMPACT_LINGER on live radar impact, and restores Engine.time_scale == 1.0 + PlayerCameraRig cleanly.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 7.2 bullet-cam integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var cin_rig := CinematicCameraRig.new()
	cin_rig.name = "BulletCinRig"
	level.add_child(cin_rig)

	var bcam := BulletFollowCamera.new()
	bcam.name = "BulletFollowCamera"
	bcam.min_qualify_distance_m = 35.0
	bcam.policy = BulletFollowCamera.Policy.CRITICAL_ONLY
	level.add_child(bcam)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var muzzle_pos: Vector3 = level.get_outpost_interior_center_pos() + Vector3(0.0, 1.56, 0.0)
	var radar_target: Vector3 = level.radar_hit_zone.global_position + Vector3(0.0, 1.35, 0.0)
	var dir_hit: Vector3 = (radar_target - muzzle_pos).normalized()
	var dir_miss: Vector3 = (muzzle_pos + Vector3(25.0, 18.0, -80.0) - muzzle_pos).normalized()

	var db := WeaponDatabase.new(); db.load_all()
	var ammo: AmmoSpec = db.get_ammo("762_ap")
	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state

	var q_miss: Dictionary = bcam.evaluate_shot_qualification(muzzle_pos, dir_miss, ammo, level.projectile_manager.solver, sp)
	var q_hit: Dictionary = bcam.evaluate_shot_qualification(muzzle_pos, dir_hit, ammo, level.projectile_manager.solver, sp)

	var proj := level.projectile_manager.spawn_projectile(muzzle_pos, dir_hit, ammo, "mr762_talon")
	var started: bool = bcam.begin_follow(proj, q_hit.get("impact_pos", radar_target), cin_rig, player._camera_rig)
	var claimed_cam: bool = cin_rig.camera.current and not player._camera_rig.camera.current

	var saw_impact: bool = false
	for _step: int in range(30):
		level.projectile_manager.step_projectiles(0.015)
		bcam.step_bullet_cam(0.06, sp)
		if bcam.phase == BulletFollowCamera.Phase.IMPACT_LINGER:
			saw_impact = true
		if saw_impact and bcam.phase == BulletFollowCamera.Phase.INACTIVE:
			break

	var clean_finish: bool = (
		not bool(q_miss.get("qualifies", true))
		and bool(q_hit.get("qualifies", false))
		and started and claimed_cam and saw_impact
		and level.radar_hit_zone.hit_count >= 1
		and bcam.phase == BulletFollowCamera.Phase.INACTIVE
		and is_equal_approx(Engine.time_scale, 1.0)
		and not cin_rig.camera.current
		and player._camera_rig.camera.current
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if clean_finish:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 7.2 live RK4 bullet-cam integration failed (miss=%s hit=%s saw_imp=%s radar_hits=%d ph=%d ts=%.2f)" % [
			str(q_miss), str(q_hit), str(saw_impact), level.radar_hit_zone.hit_count, bcam.phase, Engine.time_scale
		])

	return {"passed": passed, "failed": failed, "errors": errors}
