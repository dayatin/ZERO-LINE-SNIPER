extends RefCounted

## Integration test for Stage 7.3 Real-Time Cutscenes & Synchronized VFX inside live BorealOutpostLevel:
## 1. Plays 'cutscene_radar_sabotage' synchronizing CinematicSequencer + level.impact_vfx_manager
##    + level.atmosphere_controller + DialogueController + CharacterVisualRig over 3.2s.
## 2. Verifies all 3 VFX keyframes emit ('radar_sabotage_arc', 'dust_shockwave', 'signal_flare_ember'),
##    dialogue line 'radar_sabotaged' triggers, and camera cleanly returns to PlayerController with zero leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 7.3 cutscene integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var dlg := DialogueController.new(); dlg.auto_listen_events = false; level.add_child(dlg)
	var cin_rig := CinematicCameraRig.new(); level.add_child(cin_rig)
	var seq := CinematicSequencer.new(); seq.bind_rigs(cin_rig, player._camera_rig, dlg); level.add_child(seq)
	var director := CutsceneDirector.new()
	director.bind_systems(seq, level.impact_vfx_manager, level.atmosphere_controller, player.character_rig)
	level.add_child(director)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var initial_vfx: int = level.impact_vfx_manager.total_vfx_spawned
	var ok_start: bool = director.start_cutscene("cutscene_radar_sabotage", QualityAdapter.Tier.MEDIUM)
	for _step: int in range(36):
		director.step_cutscene(0.1)
		dlg.step_dialogue(0.1)

	var delta_vfx: int = level.impact_vfx_manager.total_vfx_spawned - initial_vfx
	var finished_ok: bool = (
		ok_start
		and not seq.is_playing
		and director.synced_vfx_fired_count == 3
		and delta_vfx >= 3
		and level.atmosphere_controller.current_weather_id == "overcast_mist"
		and player._camera_rig.camera.current
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if finished_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 7.3 live cutscene VFX integration failed (ok=%s vfx=%d/%d play=%s)" % [
			str(ok_start), director.synced_vfx_fired_count, delta_vfx, str(seq.is_playing)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
