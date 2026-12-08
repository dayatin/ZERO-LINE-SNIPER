extends RefCounted

## SceneTree integration tests for Stage 9.2: Live ProvingGroundLevel cold-bore & grouping
## firing range drills over PhysicsServer3D steel targets and micro-climate wind corridors.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for ProvingGround drill sim test"]}

	var pg := (load("res://scenes/proving_ground.tscn") as PackedScene).instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var dir := RangeChallengeDirector.new()
	dir.bind_storage(StorageAdapter.new("user://test_9_2_sim"))
	dir.bind_proving_ground(pg)
	pg.add_child(dir)

	var panel := RangeChallengePanel.new()
	pg.add_child(panel)
	panel.bind_director(dir)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# Disable valley wind temporarily for deterministic zeroed 300m cold-bore center impact,
	# proving live ProjectileManager -> PhysicsServer3D -> HitZoneTarget -> RangeChallengeDirector flow.
	pg.projectile_manager.solver.wind_field.base_wind_mps = Vector3.ZERO
	pg.projectile_manager.solver.wind_field.clear_corridors()

	var wdb := WeaponDatabase.new(); wdb.load_all()
	var ammo: AmmoSpec = wdb.get_ammo("762_match")

	# 1. Start drill_cold_bore_300m via panel -> fire live RK4 zeroed round onto SteelTarget_300m
	panel.toggle_panel(true)
	panel.selected_drill_id = "drill_cold_bore_300m"
	var started_ok: bool = panel.start_selected_drill()

	var muzzle_p := Vector3(0.0, 1.0, 0.0)
	var pitch_rad: float = pg.projectile_manager.solver.solve_zero_pitch_rad(300.0, ammo, 0.005)
	var shot_dir := Vector3(0.0, sin(pitch_rad), -cos(pitch_rad))
	EventBus.weapon_fired.emit("mr762_talon", "762_match", 1)
	pg.projectile_manager.spawn_projectile(muzzle_p, shot_dir, ammo, "mr762_talon")
	for _s: int in range(32):
		pg.projectile_manager.step_projectiles(0.015)
		dir.step_drill(0.015)
		if dir.state == RangeChallengeDirector.DrillState.COMPLETED:
			break

	var cb_ok: bool = (
		started_ok
		and dir.state == RangeChallengeDirector.DrillState.COMPLETED
		and float(dir.last_summary.get("spread_moa", 99.0)) < 1.6
	)

	# 2. Sequence target check on drill_distance_ladder (100m -> 200m) via panel cycle
	panel.selected_drill_id = "drill_distance_ladder"
	panel.start_selected_drill()
	var exp1: String = dir.get_expected_target_name()
	EventBus.weapon_fired.emit("mr762_talon", "762_match", 2)
	EventBus.projectile_impacted.emit({"collider_name": "SteelTarget_100m", "hit_pos": Vector3(-4.0, 1.0, -100.0), "distance_m": 100.0})
	var exp2: String = dir.get_expected_target_name()
	var next_id: String = panel.cycle_drill()

	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	if cb_ok and exp1 == "SteelTarget_100m" and exp2 == "SteelTarget_200m" and not next_id.is_empty():
		passed += 1
	else:
		failed += 1
		errors.append("Firing range drills live sim failed (cb_ok=%s exp1=%s exp2=%s)" % [str(cb_ok), exp1, exp2])

	return {"passed": passed, "failed": failed, "errors": errors}
