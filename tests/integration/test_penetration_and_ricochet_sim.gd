extends RefCounted

## Physics integration tests for Stage 2.4 TerminalBallistics + ProjectileManager:
## 1. 7.62 AP penetrates a 0.12 m wooden cover board and hits a HitZoneTarget behind it.
## 2. 7.62 Subsonic fails to penetrate a 0.30 m wooden barrier and stops inside.
## 3. Shallow 10 deg concrete shot ricochets upward and strikes a downrange backstop.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for penetration/ricochet integration test"]}

	var arena := Node3D.new()
	arena.name = "TerminalBallisticsArena"
	host.add_child(arena)

	var pm := ProjectileManager.new()
	pm.set_physics_process(false)
	pm.solver.enable_spin_drift = false
	pm.solver.enable_coriolis = false
	pm.solver.wind_field.base_wind_mps = Vector3.ZERO
	pm.solver.wind_field.altitude_shear_per_100m = Vector3.ZERO
	pm.solver.wind_field.gust_amplitude_mps = 0.0
	arena.add_child(pm)

	# 1. Thin 0.12m wood barrier at Z = -10.0m + HitZoneTarget behind at Z = -12.0m
	var wood_wall := StaticBody3D.new()
	wood_wall.name = "WoodCoverPanel"
	wood_wall.set_meta("ballistic_material", "wood")
	var w_col := CollisionShape3D.new()
	var w_box := BoxShape3D.new()
	w_box.size = Vector3(3.0, 2.5, 0.12)
	w_col.shape = w_box
	w_col.position = Vector3(0.0, 1.25, -10.0)
	wood_wall.add_child(w_col)
	arena.add_child(wood_wall)

	var dummy_body := StaticBody3D.new()
	dummy_body.name = "TargetBehindWood"
	dummy_body.set_meta("ballistic_material", "ar500_steel")
	var d_col := CollisionShape3D.new()
	var d_box := BoxShape3D.new()
	d_box.size = Vector3(1.2, 1.6, 0.2)
	d_col.shape = d_box
	d_col.position = Vector3(0.0, 0.8, -12.0)
	dummy_body.add_child(d_col)
	var hz := HitZoneTarget.new()
	hz.name = "DummyHitZone"
	hz.position = Vector3(0.0, 0.0, -12.0)
	dummy_body.add_child(hz)
	arena.add_child(dummy_body)

	# 2. Thick 0.30m wood block at X = +6.0m (stops 7.62 Subsonic: 3.0mm / 45 = 0.067m max)
	var thick_wood := StaticBody3D.new()
	thick_wood.name = "ThickWoodBlock"
	thick_wood.set_meta("ballistic_material", "wood")
	var tw_col := CollisionShape3D.new()
	var tw_box := BoxShape3D.new()
	tw_box.size = Vector3(2.0, 2.0, 0.30)
	tw_col.shape = tw_box
	tw_col.position = Vector3(6.0, 1.0, -10.0)
	thick_wood.add_child(tw_col)
	arena.add_child(thick_wood)

	# 3. Horizontal concrete slab at X = -6.0m + vertical catch wall at Z = -18.0m for ricochet
	var conc_slab := StaticBody3D.new()
	conc_slab.name = "ConcreteRunway"
	conc_slab.set_meta("ballistic_material", "concrete")
	var cs_col := CollisionShape3D.new()
	var cs_box := BoxShape3D.new()
	cs_box.size = Vector3(4.0, 0.5, 16.0)
	cs_col.shape = cs_box
	cs_col.position = Vector3(-6.0, -0.25, -10.0)
	conc_slab.add_child(cs_col)
	arena.add_child(conc_slab)

	var catch_wall := StaticBody3D.new()
	catch_wall.name = "RicochetCatchWall"
	catch_wall.set_meta("ballistic_material", "soil")
	var cw_col := CollisionShape3D.new()
	var cw_box := BoxShape3D.new()
	cw_box.size = Vector3(6.0, 5.0, 0.5)
	cw_col.shape = cw_box
	cw_col.position = Vector3(-6.0, 2.5, -18.0)
	catch_wall.add_child(cw_col)
	arena.add_child(catch_wall)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var db := WeaponDatabase.new()
	db.load_all()
	var ap_ammo: AmmoSpec = db.get_ammo("762_ap")
	var sub_ammo: AmmoSpec = db.get_ammo("762_subsonic")
	var match_ammo: AmmoSpec = db.get_ammo("762_match")

	# Test A: 7.62 AP punches through 0.12m wood panel and damages HitZoneTarget behind it
	pm.spawn_projectile(Vector3(0.0, 1.25, -2.0), Vector3(0.0, 0.0, -1.0), ap_ammo, "mr762_talon")
	for _i: int in range(15):
		pm.step_projectiles(0.02)
		if hz.hit_count > 0:
			break
	if hz.hit_count == 1 and hz.last_zone_name == "HEAD" and hz.last_damage > 150.0:
		passed += 1
	else:
		failed += 1
		errors.append("AP wood penetration -> HitZone failed: hits=%d zone=%s dmg=%.1f" % [
			hz.hit_count, hz.last_zone_name, hz.last_damage
		])

	# Test B: 7.62 Subsonic stops on 0.30m thick wood block (does not penetrate)
	var before_imp: int = pm.total_impacts
	pm.spawn_projectile(Vector3(6.0, 1.0, -2.0), Vector3(0.0, 0.0, -1.0), sub_ammo, "s90_whisper")
	for _i: int in range(25):
		pm.step_projectiles(0.02)
		if pm.total_impacts > before_imp:
			break
	if pm.last_impact.get("outcome", "") == "STOP" and pm.last_impact.get("collider_name", "") == "ThickWoodBlock":
		passed += 1
	else:
		failed += 1
		errors.append("Subsonic thick wood stop failed: %s" % str(pm.last_impact))

	# Test C: Shallow 10 deg shot onto concrete ricochets upward and hits RicochetCatchWall
	var saw_ricochet := [false]
	var conn := func(imp: Dictionary) -> void:
		if imp.get("outcome", "") == "RICOCHET":
			saw_ricochet[0] = true
	EventBus.projectile_ricocheted.connect(conn)

	var dir_10deg := Vector3(0.0, -sin(deg_to_rad(10.0)), -cos(deg_to_rad(10.0)))
	pm.spawn_projectile(Vector3(-6.0, 1.2, -2.0), dir_10deg, match_ammo, "mr762_talon")
	for _i: int in range(30):
		pm.step_projectiles(0.02)
		if pm.last_impact.get("collider_name", "") == "RicochetCatchWall":
			break
	EventBus.projectile_ricocheted.disconnect(conn)

	if saw_ricochet[0] and pm.last_impact.get("collider_name", "") == "RicochetCatchWall":
		passed += 1
	else:
		failed += 1
		errors.append("Concrete ricochet integration failed: saw_ric=%s last=%s" % [str(saw_ricochet[0]), str(pm.last_impact)])

	arena.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
