extends RefCounted

## SceneTree integration tests for Stage 9.3: ScenarioEditorPanel composition,
## SHA-256 save, sandbox validation, and live playtest launch onto BorealOutpostLevel & MissionManager.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for ScenarioEditor playtest sim"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)
	var mgr := MissionManager.new()
	level.add_child(mgr)

	var panel := ScenarioEditorPanel.new()
	level.add_child(panel)
	panel.bind_systems(StorageAdapter.new("user://test_9_3_ui"), mgr, level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	panel.toggle_panel(true)
	var nxt_w: String = panel.cycle_weather_preset()
	var nxt_obj: String = panel.cycle_objective_preset()
	var add_r: Dictionary = panel.add_patrol_unit()
	var save_r: Dictionary = panel.save_draft()
	var launch_r: Dictionary = panel.launch_playtest()
	await tree.process_frame

	var ok: bool = (
		not panel.panel_open
		and not nxt_w.is_empty()
		and nxt_obj == "eliminate_hvt"
		and bool(add_r.get("ok", false))
		and bool(save_r.get("ok", false))
		and bool(launch_r.get("ok", false))
		and mgr.current_state == MissionManager.MissionState.ACTIVE
		and mgr.active_mission != null
		and mgr.active_mission.squad_spawns.size() >= 3
		and mgr.objective_states.size() >= 2
		and level.atmosphere_controller.current_weather_id == nxt_w
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if ok:
		passed += 1
	else:
		failed += 1
		errors.append("ScenarioEditorPanel failed to save or launch live custom scenario onto BorealOutpostLevel")

	return {"passed": passed, "failed": failed, "errors": errors}
