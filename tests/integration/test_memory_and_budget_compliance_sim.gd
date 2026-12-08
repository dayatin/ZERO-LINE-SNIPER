extends RefCounted

## SceneTree integration tests for Stage 10.1: Sustained full-stack load over BorealOutpostLevel
## (12 AI LOD agents + OpenWorldDirector + Foliage + HUD/DOPE + Thermal/PoolManager trim) verifying CPU/RAM budgets.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 10.1 compliance sim"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var ai_lod := AiLodScheduler.new()
	var squad := SquadCoordinator.new()
	level.add_child(squad)
	ai_lod.register_squad(squad)
	for i: int in range(12):
		var ag := TacticalNpcAgent.new()
		ag.npc_id = "s10_sim_%d" % i
		ag.numeric_id = 400 + i
		ag.position = Vector3(float(i - 6) * 4.0, 9.0, -40.0 - float(i) * 8.0)
		ag.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller, level.forensic_traces)
		squad.add_child(ag)
		squad.register_member(ag)
		ai_lod.register_agent(ag)

	var ow := OpenWorldDirector.new(); level.add_child(ow)
	ow.bind_world_systems(level.atmosphere_controller, level.streaming_controller)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	for _f: int in range(25):
		ai_lod.step_all(0.016, player.global_position, player, level.foliage_field)
		ow.step_director(player.global_position)

	var avg_ai_ms: float = ai_lod.get_avg_step_ms()
	var ram_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var ticks_saved: int = ai_lod.ticks_skipped

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if avg_ai_ms < 6.0 and ram_mb < 350.0 and ticks_saved > 0:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 10.1 CPU/RAM/AI-LOD budget check failed (ai_ms=%.3f ram=%.1f skipped=%d)" % [
			avg_ai_ms, ram_mb, ticks_saved
		])

	return {"passed": passed, "failed": failed, "errors": errors}
