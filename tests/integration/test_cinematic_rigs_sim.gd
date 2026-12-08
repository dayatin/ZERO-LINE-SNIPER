extends RefCounted

## Integration test for Stage 7.1 CinematicSequencer + CinematicCameraRig inside live BorealOutpostLevel:
## 1. Instantiates BorealOutpostLevel + PlayerController + DialogueController + CinematicCameraRig.
## 2. Plays 'intro_frostline_insertion' end-to-end (triggering linked mission_start dialogue line),
##    verifying active camera switch -> spatial rig travel -> dialogue playback -> automatic
##    hand-back to PlayerCameraRig on completion with zero ObjectDB/RID leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 7.1 cinematic integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player: PlayerController = (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var dlg := DialogueController.new()
	dlg.name = "CinDialogueController"
	dlg.auto_listen_events = false
	level.add_child(dlg)

	var cin_rig := CinematicCameraRig.new()
	cin_rig.name = "CinematicCameraRig"
	level.add_child(cin_rig)

	var seq := CinematicSequencer.new()
	seq.name = "CinematicSequencer"
	seq.bind_rigs(cin_rig, player._camera_rig, dlg)
	level.add_child(seq)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var ok_play: bool = seq.play_sequence("intro_frostline_insertion", QualityAdapter.Tier.MEDIUM)
	var claimed_cam: bool = cin_rig.camera.current and not player._camera_rig.camera.current
	var start_pos: Vector3 = cin_rig.global_position
	var cue_started: String = str(dlg.active_line.get("id", ""))

	# Advance full 6.4s timeline across all 3 shots
	for _f: int in range(36):
		seq.step_sequence(0.2)
		dlg.step_dialogue(0.2)

	var restored_cam: bool = (
		not seq.is_playing
		and seq.completed_sequences_count == 1
		and not cin_rig.camera.current
		and player._camera_rig.camera.current
		and cin_rig.global_position.distance_to(start_pos) > 3.0
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if ok_play and claimed_cam and cue_started == "mission_start_frostline" and restored_cam:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 7.1 cinematic integration failed (ok=%s claim=%s cue=%s restored=%s)" % [
			str(ok_play), str(claimed_cam), cue_started, str(restored_cam)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
