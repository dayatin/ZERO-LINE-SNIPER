extends RefCounted

## Integration tests for Stage 5.4 Squad Coordination & Counter-Sniper AI inside BorealOutpostLevel:
## 1. Spawns a 3-NPC squad (Patrol, RadioOperator, CounterSniper) on baked Terrain + NavMesh.
## 2. Assigns bounding Overwatch/Suppression vs Lateral Flanking routes and executes movement cleanly.
## 3. Counter-Sniper acquires narrowed sniper target, deploys smoke, and fires live ProjectileManager
##    round toward sniper nest while casualty detection triggers missing-ally alerts without leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5.4 squad integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await level.nav_manager.ensure_map_synced(tree, Vector3(-4.0, 9.0, -56.0))

	var sq := SquadCoordinator.new()
	sq.name = "AlphaSquadCoordinator"
	level.add_child(sq)

	var a1 := TacticalNpcAgent.new(); a1.npc_id = "alpha_1"; a1.numeric_id = 11
	a1.position = Vector3(-5.0, level.terrain_chunk.sample_height_at(-5.0, -56.0), -56.0)
	var a2 := TacticalNpcAgent.new(); a2.npc_id = "alpha_2_radio"; a2.numeric_id = 12
	a2.position = Vector3(6.0, level.terrain_chunk.sample_height_at(6.0, -58.0), -58.0)
	var cs_agent := TacticalNpcAgent.new(); cs_agent.npc_id = "alpha_3_sniper"; cs_agent.numeric_id = 13
	cs_agent.position = Vector3(2.0, level.terrain_chunk.sample_height_at(2.0, -82.0), -82.0)

	for ag: TacticalNpcAgent in [a1, a2, cs_agent]:
		ag.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller)
		ag.squad_coordinator = sq
		sq.add_child(ag)

	sq.register_member(a1, SquadCoordinator.Role.PATROL)
	sq.register_member(a2, SquadCoordinator.Role.RADIO_OPERATOR)
	sq.register_member(cs_agent, SquadCoordinator.Role.COUNTER_SNIPER)
	await tree.physics_frame

	# 1. Broadcast threat -> assign bounding overwatch + lateral flanking tactics + walk flanker
	var threat_pos: Vector3 = level.get_player_spawn_transform().origin # (0, y, 0)
	sq.broadcast_threat_intel(a1, threat_pos, 0.92)
	var split: Dictionary = sq.assign_squad_tactics(threat_pos)

	a2.fsm.force_state(AiCognitiveStateMachine.State.COMBAT, "engage")
	var start_a2: Vector3 = a2.position
	for _s: int in range(30):
		a2.step_agent(0.05)

	if (
		int(split["overwatch"]) >= 1
		and int(split["flank"]) >= 1
		and a2.tactical_order == "FLANK"
		and a2.position.distance_to(start_a2) > 2.0
		and cs_agent.tactical_order == "OVERWATCH"
	):
		passed += 1
	else:
		failed += 1
		errors.append("Squad flanking split failed: split=%s order=%s moved=%.2f cs_order=%s" % [
			str(split), a2.tactical_order, a2.position.distance_to(start_a2), cs_agent.tactical_order
		])

	# 2. Deploy tactical smoke + fire Counter-Sniper live ProjectileManager round + casualty alert check
	var smoke := sq.deploy_smoke_screen(a1.position, 6.5, 12.0)
	var db := WeaponDatabase.new(); db.load_all()
	var ammo_match: AmmoSpec = db.get_ammo("762_match")
	var proj := cs_agent.counter_sniper.attempt_counter_fire(cs_agent, threat_pos, 10.0, level.projectile_manager, ammo_match, true)
	for _p: int in range(25):
		level.projectile_manager.step_projectiles(0.02)

	# Eliminate alpha_1 -> check_casualties alerts alpha_2 / counter-sniper via missing_allies
	a1.visual_rig.damage_reactor.is_dead = true
	var newly_found: int = sq.check_casualties()

	if (
		smoke != null
		and proj != null
		and cs_agent.counter_sniper.shots_fired == 1
		and newly_found == 1
		and ("alpha_1" in cs_agent.memory.missing_allies)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Counter-sniper/smoke/casualty check failed: proj=%s shots=%d found=%d missing=%s" % [
			str(proj != null), cs_agent.counter_sniper.shots_fired, newly_found, str(cs_agent.memory.missing_allies)
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
