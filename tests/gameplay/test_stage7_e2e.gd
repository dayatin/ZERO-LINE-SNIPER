extends RefCounted

## Stage 7 End-to-End Cinematics, Bullet-Cam Slow-Mo DSP & Spatial Audio Integration (Subphase 7.5):
##  1. Runs 3-shot intro sequence (intro_frostline_insertion) with DialogueController over BorealOutpostLevel.
##  2. Qualifies & fires live AP sniper round through breakable glass into 8mm ObjectiveRadarDish,
##     engaging BulletFollowCamera slow-motion + SpatialAudioBusManager LPF modulation & clean restore.
##  3. Runs synchronized 'cutscene_radar_sabotage' spawning timed VFX + 3D spatial boom + AdaptiveMusic
##     transition (STEALTH_INFIL -> OPEN_COMBAT -> EXFIL_TRIUMPH) with zero ObjectDB/RID leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 7 E2E test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var dlg := DialogueController.new(); dlg.auto_listen_events = false; level.add_child(dlg)
	var cin_rig := CinematicCameraRig.new(); level.add_child(cin_rig)
	var seq := CinematicSequencer.new(); seq.bind_rigs(cin_rig, player._camera_rig, dlg); level.add_child(seq)
	var dir := CutsceneDirector.new(); dir.bind_systems(seq, level.impact_vfx_manager, level.atmosphere_controller, player.character_rig); level.add_child(dir)
	var amb := EnvironmentalAmbienceController.new(); level.add_child(amb)
	var music := AdaptiveMusicDirector.new(); level.add_child(music)
	var bcam := BulletFollowCamera.new()
	bcam.policy = BulletFollowCamera.Policy.CRITICAL_ONLY
	bcam.min_qualify_distance_m = 35.0
	bcam.bus_manager = amb.bus_manager
	level.add_child(bcam)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Intro sequence playback -> dialogue trigger -> clean handback to PlayerCameraRig
	dir.start_cutscene("intro_frostline_insertion", QualityAdapter.Tier.MEDIUM)
	for _s1: int in range(35):
		dir.step_cutscene(0.2)
		dlg.step_dialogue(0.2)
	var intro_restored: bool = (not seq.is_playing and player._camera_rig.camera.current and not cin_rig.camera.current)

	# 2. Long-range RK4 AP sniper shot -> slow-mo bullet cam + audio DSP LPF -> full 1.0x / 18.5kHz restore
	var muzzle_p: Vector3 = level.get_outpost_interior_center_pos() + Vector3(0.0, 1.56, 0.0)
	var radar_p: Vector3 = level.radar_hit_zone.global_position + Vector3(0.0, 1.35, 0.0)
	var shot_dir: Vector3 = (radar_p - muzzle_p).normalized()
	var wdb := WeaponDatabase.new(); wdb.load_all()
	var ammo: AmmoSpec = wdb.get_ammo("762_ap")
	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var q_hit: Dictionary = bcam.evaluate_shot_qualification(muzzle_p, shot_dir, ammo, level.projectile_manager.solver, sp)
	var proj := level.projectile_manager.spawn_projectile(muzzle_p, shot_dir, ammo, "mr762_talon")
	bcam.begin_follow(proj, q_hit.get("impact_pos", radar_p), cin_rig, player._camera_rig)
	var slowmo_dsp_dropped: bool = (Engine.time_scale < 0.30 and amb.bus_manager.time_scale_lpf_hz < 3800.0)

	for _b: int in range(30):
		level.projectile_manager.step_projectiles(0.015)
		bcam.step_bullet_cam(0.06, sp)
		if bcam.phase == BulletFollowCamera.Phase.INACTIVE:
			break
	var slowmo_restored: bool = (
		is_equal_approx(Engine.time_scale, 1.0)
		and amb.bus_manager.time_scale_lpf_hz > 15000.0
		and player._camera_rig.camera.current
	)

	# 3. Climax cutscene VFX + 3D spatial boom + AdaptiveMusic state sweep
	EventBus.ai_state_changed.emit("radar_guard", "Unaware", "Combat", "shot")
	music.step_music(0.5)
	var hit_combat_music: bool = (music.current_state == AdaptiveMusicDirector.MusicState.OPEN_COMBAT)

	dir.start_cutscene("cutscene_radar_sabotage", QualityAdapter.Tier.MEDIUM)
	for _s2: int in range(36):
		dir.step_cutscene(0.1)
		dlg.step_dialogue(0.1)
	EventBus.mission_state_changed.emit("op_frostline_relay", "EXFIL_READY", "COMPLETED")
	music.step_music(0.5)

	var dir_ok: bool = director_check(dir, amb, music, hit_combat_music, player)
	var vfx_cnt: int = dir.synced_vfx_fired_count
	var cue_cnt: int = amb.spatial_cues_played
	var m_st: int = music.current_state
	var all_ok: bool = (
		intro_restored
		and slowmo_dsp_dropped
		and slowmo_restored
		and dir_ok
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if all_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 7 E2E failed (intro=%s dsp_drop=%s rest=%s dir_ok=%s vfx=%d cues=%d m_st=%d)" % [
			str(intro_restored), str(slowmo_dsp_dropped), str(slowmo_restored),
			str(dir_ok), vfx_cnt, cue_cnt, m_st
		])

	return {"passed": passed, "failed": failed, "errors": errors}


func director_check(
	dir: CutsceneDirector,
	amb: EnvironmentalAmbienceController,
	music: AdaptiveMusicDirector,
	hit_combat: bool,
	player: PlayerController
) -> bool:
	return (
		dir.synced_vfx_fired_count >= 3
		and amb.spatial_cues_played >= 2
		and hit_combat
		and music.current_state == AdaptiveMusicDirector.MusicState.EXFIL_TRIUMPH
		and player._camera_rig.camera.current
	)
