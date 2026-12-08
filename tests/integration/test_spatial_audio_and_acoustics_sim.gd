extends RefCounted

## Integration test for Stage 7.4 Spatial Audio, Environmental Acoustics & Adaptive Music in BorealOutpostLevel:
## 1. EnvironmentalAmbienceController shifts acoustic space on alpine_blizzard & interior bunker entry.
## 2. WildlifeFlockController alarm flush plays 3D spatial crow_caw automatically via EventBus.
## 3. AdaptiveMusicDirector responds to AI Combat escalation and EXFIL_READY mission outcome cleanly.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 7.4 audio integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var amb := EnvironmentalAmbienceController.new()
	amb.name = "EnvironmentalAmbienceController"
	level.add_child(amb)

	var music := AdaptiveMusicDirector.new()
	music.name = "AdaptiveMusicDirector"
	level.add_child(music)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	# 1. Blizzard weather shift + entering BorealFieldOutpost interior updates LPF & reverb
	level.atmosphere_controller.transition_weather("alpine_blizzard", 0.0)
	var storm_outdoor_wet: float = amb.bus_manager.indoor_reverb_wet
	amb.set_environment_state(amb.current_weather_id, true)
	var storm_indoor_wet: float = amb.bus_manager.indoor_reverb_wet

	# 2. Wildlife flush plays spatialized 3D audio cue automatically
	var startled: int = level.wildlife_flocks.check_disturbance(Vector3(-15.0, 0.0, -34.0), 8.0, "sprint")

	# 3. AI Combat alert escalates adaptive music -> Mission EXFIL_READY transitions cleanly to EXFIL_TRIUMPH
	EventBus.ai_state_changed.emit("rifleman_1", "Unaware", "Combat", "visual")
	music.step_music(1.5)
	var combat_state_ok: bool = (music.current_state == AdaptiveMusicDirector.MusicState.OPEN_COMBAT)
	EventBus.mission_state_changed.emit("op_frostline_relay", "ACTIVE", "EXFIL_READY")
	music.step_music(1.0)
	var exfil_state_ok: bool = (music.current_state == AdaptiveMusicDirector.MusicState.EXFIL_TRIUMPH)

	var ok: bool = (
		amb.current_weather_id == "alpine_blizzard"
		and storm_indoor_wet > storm_outdoor_wet
		and amb.bunker_volume_db > -20.0
		and startled >= 1
		and amb.spatial_cues_played >= 1
		and combat_state_ok
		and exfil_state_ok
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 7.4 live audio integration failed (w=%s wet=%.2f->%.2f cues=%d cbt=%s exf=%s)" % [
			amb.current_weather_id, storm_outdoor_wet, storm_indoor_wet, amb.spatial_cues_played,
			str(combat_state_ok), str(exfil_state_ok)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
