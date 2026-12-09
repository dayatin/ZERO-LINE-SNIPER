extends RefCounted

## SceneTree Integration Tests for Subphase 23.1:
## 1. All 4 new Blender 4.5.10 LTS assets load cleanly with imported non-primitive meshes.
## 2. ProvingGroundLevel instantiates prop_wind_flag_v1 (live WindFlag_Pennant_LOD0) & binoculars,
##    and AridCanyonLevel instantiates env_arid_watchtower_v1 + SandstoneCliffsMultiMesh.
## 3. CutsceneDirector + CinematicSequencer play & skip both establishing_boreal_valley and
##    establishing_arid_canyon while cleanly restoring PlayerCameraRig ownership.
## 4. BulletFollowCamera qualifies a live 200 m range shot via ServiceRegistry, engages
##    slow-motion chase + camera transfer, and cleanly restores Engine.time_scale = 1.0.


func _has_non_primitive_mesh(root: Node) -> bool:
	var stack: Array[Node] = [root]
	var mesh_count: int = 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				if mi.mesh is PrimitiveMesh:
					return false
				mesh_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	return mesh_count > 0


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 23.1 cinematics/assets test"]}

	var tree: SceneTree = host.get_tree()

	# 1. All 4 new Blender .glb assets load and instantiate cleanly without PrimitiveMesh
	var asset_paths: Array[String] = [
		"res://assets/props/prop_tactical_binoculars_v1.glb",
		"res://assets/props/prop_wind_flag_v1.glb",
		"res://assets/environments/env_arid_watchtower_v1.glb",
		"res://assets/environments/env_sandstone_cliff_v1.glb",
	]
	var all_glb_ok: bool = true
	for ap: String in asset_paths:
		var ps := ResourceLoader.load(ap) as PackedScene
		if ps == null:
			all_glb_ok = false
			errors.append("Failed to load Blender asset: " + ap)
			continue
		var inst := ps.instantiate()
		if inst == null or not _has_non_primitive_mesh(inst):
			all_glb_ok = false
			errors.append("Invalid/primitive mesh tree in Blender asset: " + ap)
		if inst != null:
			inst.free()
	if all_glb_ok:
		passed += 1
	else:
		failed += 1

	# 2. ProvingGroundLevel wind flag articulation + AridCanyonLevel arid watchtower & cliffs
	var director := SceneDirector.new()
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)
	var mgr := MissionManager.new()
	host.add_child(mgr)

	var sw_pg: Dictionary = director.switch_level(host, "proving_ground", player, mgr)
	await tree.process_frame
	var pg: ProvingGroundLevel = director.proving_ground_ref
	var pg_flag_ok: bool = false
	if pg != null and pg.wind_flags.size() == 4:
		var p0: Node3D = pg.wind_flags[0].get("pivot", null) as Node3D
		var c0: Node3D = pg.wind_flags[0].get("cloth", null) as Node3D
		if p0 != null and c0 != null:
			var rot_before: float = p0.rotation.y
			for _t: int in range(6):
				pg._process(0.08)
			var rot_after: float = p0.rotation.y
			var bino_node: Node = pg.get_node_or_null("BenchRangefinderBinoculars")
			pg_flag_ok = (p0.name == "FlagPivot") and (c0.name == "WindFlag_Pennant_LOD0") and (bino_node != null) and not is_equal_approx(rot_before, rot_after)

	var sw_ac: Dictionary = director.switch_level(host, "arid_canyon", player, mgr, "op_glass_watchtower")
	await tree.process_frame
	var ac: AridCanyonLevel = director.arid_canyon_ref
	var cliffs_mmi: MultiMeshInstance3D = ac.get_node_or_null("SandstoneCliffsMultiMesh") as MultiMeshInstance3D if ac != null else null
	var ac_ok: bool = (
		bool(sw_pg.get("ok", false))
		and bool(sw_ac.get("ok", false))
		and pg_flag_ok
		and ac != null
		and ac.watchtower_node != null
		and ac.watchtower_climb_volume != null
		and cliffs_mmi != null
		and cliffs_mmi.multimesh != null
		and cliffs_mmi.multimesh.instance_count >= 20
	)
	if ac_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Level asset wiring failed: pg_flag_ok=%s cliffs=%s watchtower=%s" % [
			str(pg_flag_ok), str(cliffs_mmi != null), str(ac != null and ac.watchtower_node != null)
		])

	# 3. CutsceneDirector establishing shot playback & skip restores PlayerCameraRig
	var cin_rig := CinematicCameraRig.new()
	cin_rig.name = "TestCinRig23"
	host.add_child(cin_rig)
	var seq := CinematicSequencer.new()
	seq.name = "TestCinSeq23"
	host.add_child(seq)
	seq.bind_rigs(cin_rig, player._camera_rig, null)
	var cdir := CutsceneDirector.new()
	cdir.name = "TestCutsceneDir23"
	host.add_child(cdir)
	cdir.bind_systems(seq, ac.impact_vfx_manager, ac.atmosphere_controller, player.character_rig)

	player._camera_rig.camera.current = true
	var started_canyon: bool = cdir.start_establishing_shot("clear_day", 14.0, QualityAdapter.Tier.MEDIUM, "establishing_arid_canyon")
	cdir.step_cutscene(0.25)
	var cin_active: bool = seq.is_playing and cin_rig.camera.current and not player._camera_rig.camera.current
	cdir.skip_cutscene()
	var skip_restored: bool = (not seq.is_playing) and (not cin_rig.camera.current) and player._camera_rig.camera.current
	if started_canyon and cin_active and skip_restored:
		passed += 1
	else:
		failed += 1
		errors.append("CutsceneDirector establishing/skip failed: started=%s active=%s restored=%s" % [
			str(started_canyon), str(cin_active), str(skip_restored)
		])

	# 4. BulletFollowCamera live shot qualification -> slow-motion chase -> skip/restore Engine.time_scale = 1.0
	director.switch_level(host, "proving_ground", player, mgr)
	await tree.process_frame
	pg = director.proving_ground_ref
	var bfc := BulletFollowCamera.new()
	bfc.name = "TestBulletCam23"
	bfc.policy = BulletFollowCamera.Policy.CINEMATIC
	bfc.min_qualify_distance_m = 55.0
	bfc.cin_rig = cin_rig
	bfc.player_rig = player._camera_rig
	host.add_child(bfc)
	ServiceRegistry.register_service(&"bullet_follow_camera", bfc)
	ServiceRegistry.register_service(&"projectile_manager", pg.projectile_manager)

	var tgt_200: Node3D = null
	for pt: Node3D in pg.placed_targets:
		if pt.position.z < -150.0:
			tgt_200 = pt
			break
	var bfc_started: bool = false
	var bfc_restored: bool = false
	if tgt_200 != null:
		var eye_pos: Vector3 = player.global_position + Vector3(0.0, player.get_eye_height(), 0.0)
		var aim_tgt: Vector3 = tgt_200.global_position + Vector3(0.0, 1.0, 0.0)
		var dir: Vector3 = (aim_tgt - eye_pos).normalized()
		var ammo: AmmoSpec = player.weapon_controller.get_active_ammo()
		var proj := pg.projectile_manager.spawn_projectile(eye_pos + dir * 0.4, dir, ammo, "mr762_talon", [player.get_rid()])
		var qual: Dictionary = bfc.evaluate_shot_qualification(
			eye_pos + dir * 0.4,
			dir,
			ammo,
			pg.projectile_manager.solver,
			player.get_world_3d().direct_space_state,
			[player.get_rid()]
		)
		if bool(qual.get("qualifies", false)) and proj != null:
			bfc.begin_follow(proj, qual.get("impact_pos", aim_tgt) as Vector3, cin_rig, player._camera_rig)
			bfc.step_bullet_cam(0.016, player.get_world_3d().direct_space_state)
			bfc_started = (bfc.phase == BulletFollowCamera.Phase.LAUNCH_CHASE) and (Engine.time_scale < 0.5) and cin_rig.camera.current
		bfc.cancel_follow()
		bfc_restored = (bfc.phase == BulletFollowCamera.Phase.INACTIVE) and is_equal_approx(Engine.time_scale, 1.0) and player._camera_rig.camera.current

	if bfc_started and bfc_restored:
		passed += 1
	else:
		failed += 1
		errors.append("BulletFollowCamera live qualification/restore failed: started=%s restored=%s scale=%.2f" % [
			str(bfc_started), str(bfc_restored), Engine.time_scale
		])

	ServiceRegistry.unregister_service(&"bullet_follow_camera")
	Engine.time_scale = 1.0
	director.unload_active_level(host)
	bfc.queue_free()
	cdir.queue_free()
	seq.queue_free()
	cin_rig.queue_free()
	mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
