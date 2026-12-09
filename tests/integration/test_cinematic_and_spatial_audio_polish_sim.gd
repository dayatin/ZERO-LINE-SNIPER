extends RefCounted

## Integration tests for Stage 17.3 Enhanced Bullet-Cam Framing/DOF & Shake,
## Wide Panoramic Establishing Shots & Location-Dependent Spatial Soundscape Blending.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 17.3 test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var cin_rig := CinematicCameraRig.new()
	cin_rig.name = "CinRig173"
	level.add_child(cin_rig)

	var bcam := BulletFollowCamera.new()
	bcam.name = "BulletCam173"
	bcam.min_qualify_distance_m = 35.0
	bcam.policy = BulletFollowCamera.Policy.CRITICAL_ONLY
	level.add_child(bcam)

	var dlg := DialogueController.new(); dlg.auto_listen_events = false; level.add_child(dlg)
	var seq := CinematicSequencer.new(); seq.bind_rigs(cin_rig, player._camera_rig, dlg); level.add_child(seq)
	var director := CutsceneDirector.new()
	director.bind_systems(seq, level.impact_vfx_manager, level.atmosphere_controller, player.character_rig)
	level.add_child(director)

	var amb := EnvironmentalAmbienceController.new()
	amb.name = "Ambience173"
	level.add_child(amb)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Bullet-Cam Spring Tracking, CameraAttributesPractical Rack Focus DOF & Shake + Clean Restore
	var muzzle_pos: Vector3 = level.get_outpost_interior_center_pos() + Vector3(0.0, 1.56, 0.0)
	var radar_target: Vector3 = level.radar_hit_zone.global_position + Vector3(0.0, 1.35, 0.0)
	var dir_hit: Vector3 = (radar_target - muzzle_pos).normalized()
	var db := WeaponDatabase.new(); db.load_all()
	var ammo: AmmoSpec = db.get_ammo("762_ap")
	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state

	var q_hit: Dictionary = bcam.evaluate_shot_qualification(muzzle_pos, dir_hit, ammo, level.projectile_manager.solver, sp)
	var proj := level.projectile_manager.spawn_projectile(muzzle_pos, dir_hit, ammo, "mr762_talon")
	bcam.begin_follow(proj, q_hit.get("impact_pos", radar_target), cin_rig, player._camera_rig)

	var saw_dof_during_flight: bool = false
	var saw_shake_offset: bool = false
	var saw_impact: bool = false
	for _s: int in range(32):
		level.projectile_manager.step_projectiles(0.015)
		bcam.step_bullet_cam(0.05, sp)
		if bcam.dof_rack_active and cin_rig.cam_attributes.dof_blur_far_enabled and cin_rig.cam_attributes.dof_blur_near_enabled:
			saw_dof_during_flight = true
		if bcam.last_shake_offset.length() > 0.0001:
			saw_shake_offset = true
		if bcam.phase == BulletFollowCamera.Phase.IMPACT_LINGER:
			saw_impact = true
		if saw_impact and bcam.phase == BulletFollowCamera.Phase.INACTIVE:
			break

	var bcam_restored: bool = (
		saw_dof_during_flight and saw_shake_offset and saw_impact
		and bcam.phase == BulletFollowCamera.Phase.INACTIVE
		and not bcam.dof_rack_active
		and not cin_rig.cam_attributes.dof_blur_far_enabled
		and is_equal_approx(Engine.time_scale, 1.0)
		and player._camera_rig.camera.current
	)
	if bcam_restored:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 17.3 BulletFollowCamera DOF/shake/restore failed (dof=%s shake=%s imp=%s restored=%s)" % [
			str(saw_dof_during_flight), str(saw_shake_offset), str(saw_impact), str(player._camera_rig.camera.current)
		])

	# 2. Wide Panoramic Establishing Shot (establishing_boreal_valley) + Letterbox + Seamless Handoff
	var est_ok: bool = director.start_establishing_shot("overcast_mist", 16.5, QualityAdapter.Tier.MEDIUM)
	var max_letterbox: float = 0.0
	var max_fov: float = 0.0
	var peak_cam_y: float = -999.0
	for _c: int in range(44):
		director.step_cutscene(0.1)
		max_letterbox = maxf(max_letterbox, director.letterbox_bar_ratio)
		if seq.is_playing:
			max_fov = maxf(max_fov, cin_rig.camera.fov)
			peak_cam_y = maxf(peak_cam_y, cin_rig.global_position.y)
		if not seq.is_playing:
			break

	if (
		est_ok
		and director.establishing_shots_played >= 1
		and max_letterbox >= 0.08
		and max_fov >= 50.0
		and peak_cam_y >= 20.0
		and not seq.is_playing
		and is_zero_approx(director.letterbox_bar_ratio)
		and player._camera_rig.camera.current
	):
		passed += 1
	else:
		failed += 1
		errors.append("Wide establishing shot failed (est=%s lb=%.3f->%.3f fov=%.1f y=%.1f handoff=%s)" % [
			str(est_ok), max_letterbox, director.letterbox_bar_ratio, max_fov, peak_cam_y, str(player._camera_rig.camera.current)
		])

	# 3. Location-Dependent Spatial Soundscape Crossfading + Distant Bird Cue
	amb.set_environment_state("clear_day", false)
	var tarn_pos := Vector3(-14.0, 2.0, -24.0)
	for _f: int in range(8):
		amb.update_listener_zone(Vector3(-14.0, 3.0, -26.0), {"forest": 0.95, "water_pos": tarn_pos, "ridge": 0.0, "indoors": false}, 0.25)
	var f_vol: float = amb.forest_volume_db
	var w_vol: float = amb.river_volume_db

	for _r: int in range(8):
		amb.update_listener_zone(Vector3(10.0, 24.0, -70.0), {"forest": 0.0, "water": 0.0, "ridge": 1.0, "indoors": false}, 0.25)
	var ridge_vol: float = amb.ridge_volume_db

	amb.set_environment_state("heavy_rain", true)
	for _i: int in range(8):
		amb.update_listener_zone(level.get_outpost_interior_center_pos(), {"forest": 0.2, "water": 0.0, "ridge": 0.2, "indoors": true}, 0.25)
	var roof_vol: float = amb.roof_rain_volume_db

	if f_vol > -22.0 and w_vol > -20.0 and ridge_vol > -18.0 and roof_vol > -22.0 and amb.spatial_cues_played >= 1:
		passed += 1
	else:
		failed += 1
		errors.append("Location spatial ambience crossfades failed (f=%.1f w=%.1f ridge=%.1f roof=%.1f cues=%d)" % [
			f_vol, w_vol, ridge_vol, roof_vol, amb.spatial_cues_played
		])

	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
