extends RefCounted

## Integration tests for Stage 5.5 Living-World Reactions inside BorealOutpostLevel:
## 1. WildlifeFlockController disturbance triggers SquadCoordinator alarm relay -> NPC Curious state.
## 2. Patrol NPC discovers recorded footprints, brass casing & dead squadmate -> morale drops
##    into RETREATING, SquadCoordinator pops smoke cover, and NPC moves toward outpost rally shelter.
## 3. Storm weather change shifts squad schedule_mode to shelter_storm cleanly without leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5.5 integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	var rally_pt: Vector3 = level.get_outpost_interior_center_pos()
	await level.nav_manager.ensure_map_synced(tree, rally_pt)

	var sq := SquadCoordinator.new()
	sq.name = "LivingWorldSquad"
	level.add_child(sq)

	var a1 := TacticalNpcAgent.new()
	a1.npc_id = "patrol_a"
	a1.numeric_id = 21
	a1.position = Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -34.0), -34.0)
	var a2 := TacticalNpcAgent.new()
	a2.npc_id = "patrol_b"
	a2.numeric_id = 22
	a2.position = Vector3(-1.5, level.terrain_chunk.sample_height_at(-1.5, -34.5), -34.5)

	for ag: TacticalNpcAgent in [a1, a2]:
		ag.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller, level.forensic_traces)
		ag.squad_coordinator = sq
		sq.add_child(ag)

	sq.register_member(a1, SquadCoordinator.Role.PATROL)
	sq.register_member(a2, SquadCoordinator.Role.PATROL)
	sq.set_rally_point(rally_pt)
	await tree.physics_frame

	# 1. Wildlife alarm from PineClearing_W -> triggers curiosity in nearby patrol_a
	var startled: int = level.wildlife_flocks.check_disturbance(Vector3(-15.0, 0.0, -34.0), 8.0, "sprint")
	for _s: int in range(6):
		a1.step_agent(0.1)
	if startled >= 1 and sq.wildlife_alarms_relayed >= 1 and a1.memory.suspicion >= 0.25:
		passed += 1
	else:
		failed += 1
		errors.append("Wildlife alarm living-world relay failed (startled=%d relayed=%d susp=%.2f)" % [startled, sq.wildlife_alarms_relayed, a1.memory.suspicion])

	# 2. Record traces near patrol_a + down patrol_b -> forensic discovery, morale collapse, smoke & retreat toward rally_pt
	level.forensic_traces.record_footprint(a1.position + Vector3(0.5, 0.0, 1.0), 0.0, "soil", true)
	level.forensic_traces.record_brass_casing(a1.position + Vector3(1.2, 0.0, 0.6), 0.0)
	a1.memory.morale = 0.45
	a2._ensure_rig()
	a2.visual_rig.damage_reactor.is_dead = true

	var start_dist: float = a1.position.distance_to(rally_pt)
	for _step: int in range(25):
		sq.step_coordinator(0.05)
		a1.step_agent(0.05)

	var end_dist: float = a1.position.distance_to(rally_pt)
	if (
		a1.forensic_sensor.bodies_found >= 1
		and a1.forensic_sensor.discovered_count >= 3
		and a1.fsm.current_state == AiCognitiveStateMachine.State.RETREATING
		and sq.active_smokes.size() >= 1
		and end_dist < start_dist - 1.5
	):
		passed += 1
	else:
		failed += 1
		errors.append("Forensic/morale retreat integration failed (found=%d bodies=%d st=%d smokes=%d dist %.2f->%.2f)" % [
			a1.forensic_sensor.discovered_count, a1.forensic_sensor.bodies_found,
			a1.fsm.current_state, sq.active_smokes.size(), start_dist, end_dist
		])

	# 3. Blizzard weather signal shifts squad schedule_mode -> shelter_storm
	level.atmosphere_controller.transition_weather("alpine_blizzard", 0.0)
	if sq.schedule_mode == "shelter_storm" and a1.schedule_mode == "shelter_storm":
		passed += 1
	else:
		failed += 1
		errors.append("Storm living-world schedule transition failed (%s)" % sq.schedule_mode)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
