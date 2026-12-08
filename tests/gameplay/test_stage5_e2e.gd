extends RefCounted

## Stage 5 End-to-End AI & World Simulation Suite (Subphase 5.6):
## Exercises the complete Stage 5 pipeline inside BorealOutpostLevel:
##  1. Distance-tiered AiLodScheduler managing Close/Mid/Far agents over baked NavMesh & CoverGraph.
##  2. Wildlife alarm + forensic clue discovery + repeat-shot acoustic triangulation.
##  3. Squad threat broadcast, lateral flanking route, and CounterSniperController ballistic shot.
##  4. Radio-operator elimination breaking long-range comms + morale collapse driving smoke-screened retreat.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5 E2E test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	var shelter_pos: Vector3 = level.get_outpost_interior_center_pos()
	await level.nav_manager.ensure_map_synced(tree, shelter_pos)

	var sq := SquadCoordinator.new()
	sq.name = "Stage5E2ESquad"
	level.add_child(sq)
	sq.set_rally_point(shelter_pos)

	var sched := AiLodScheduler.new()
	sched.register_squad(sq)

	var sniper_nest: Vector3 = level.get_player_spawn_transform().origin # (0, y, 0)
	var a_near := TacticalNpcAgent.new(); a_near.npc_id = "e2e_near"; a_near.numeric_id = 31
	a_near.position = Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -34.0), -34.0)
	var a_radio := TacticalNpcAgent.new(); a_radio.npc_id = "e2e_radio"; a_radio.numeric_id = 32
	a_radio.position = Vector3(8.0, level.terrain_chunk.sample_height_at(8.0, -78.0), -78.0)
	var a_cs := TacticalNpcAgent.new(); a_cs.npc_id = "e2e_cs"; a_cs.numeric_id = 33
	a_cs.position = Vector3(-2.0, level.terrain_chunk.sample_height_at(-2.0, -86.0), -86.0)
	var a_far := TacticalNpcAgent.new(); a_far.npc_id = "e2e_far"; a_far.numeric_id = 34
	a_far.position = Vector3(24.0, level.terrain_chunk.sample_height_at(24.0, -138.0), -138.0)

	for ag: TacticalNpcAgent in [a_near, a_radio, a_cs, a_far]:
		ag.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller, level.forensic_traces)
		ag.squad_coordinator = sq
		sq.add_child(ag)
		sched.register_agent(ag)

	sq.register_member(a_near, SquadCoordinator.Role.PATROL)
	sq.register_member(a_radio, SquadCoordinator.Role.RADIO_OPERATOR)
	sq.register_member(a_cs, SquadCoordinator.Role.COUNTER_SNIPER)
	sq.register_member(a_far, SquadCoordinator.Role.PATROL)
	await tree.physics_frame

	# 1. Step LOD scheduler across Close/Mid/Far + record traces & wildlife disturbance
	level.forensic_traces.record_footprint(a_near.position + Vector3(0.4, 0.0, 0.8), 0.0, "soil", true)
	level.wildlife_flocks.check_disturbance(Vector3(-15.0, 0.0, -34.0), 8.0, "rifle_branch")
	for _i: int in range(16):
		sched.step_all(0.05, sniper_nest, null, level.foliage_field)

	if sched.ticks_skipped > 0 and a_near.forensic_sensor.discovered_count >= 1 and sq.wildlife_alarms_relayed >= 1:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 5 E2E LOD/living-world tick failed (skip=%d found=%d wildlife=%d)" % [
			sched.ticks_skipped, a_near.forensic_sensor.discovered_count, sq.wildlife_alarms_relayed
		])

	# 2. Progressive repeat-shot triangulation -> squad flanking -> live CounterSniper ballistic return fire
	var db := WeaponDatabase.new()
	db.load_all()
	var w_spec: WeaponSpec = db.get_weapon("mr762_talon")
	var ammo: AmmoSpec = db.get_ammo(w_spec.default_ammo_id)
	for _shot: int in range(3):
		a_cs.receive_acoustic_stimulus(sniper_nest, "gunshot", "mr762_talon", ammo)
		for _t: int in range(12):
			sched.step_all(0.05, sniper_nest, null, level.foliage_field)

	sq.broadcast_threat_intel(a_cs, sniper_nest, 0.92)
	var tactics: Dictionary = sq.assign_squad_tactics(sniper_nest)
	var proj := a_cs.counter_sniper.attempt_counter_fire(
		a_cs, sniper_nest, a_cs.memory.last_bearing_cone_deg, level.projectile_manager, ammo, true
	)
	if a_cs.acoustics._nest_shot_count >= 3 and a_cs.acoustics.current_bearing_cone_deg <= 12.0 and int(tactics["flank"]) >= 1 and proj != null and a_cs.counter_sniper.shots_fired == 1:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 5 E2E triangulation/tactics/counter-fire failed (tri=%d cone=%.1f flank=%s shots=%d)" % [
			a_cs.acoustics._nest_shot_count, a_cs.acoustics.current_bearing_cone_deg, str(tactics), a_cs.counter_sniper.shots_fired
		])

	# 3. Eliminate RADIO_OPERATOR -> radio network drops -> morale shock triggers smoke-covered retreat
	a_radio._ensure_rig()
	a_radio.visual_rig.damage_reactor.is_dead = true
	a_near.memory.record_missing_ally(a_radio.npc_id, a_radio.position)
	a_near.memory.morale = 0.14
	for _r: int in range(18):
		sched.step_all(0.05, sniper_nest, null, level.foliage_field)

	if (
		not sq.is_radio_network_active()
		and a_near.fsm.current_state == AiCognitiveStateMachine.State.RETREATING
		and sq.active_smokes.size() >= 1
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 5 E2E radio-disruption & smoke retreat failed (radio=%s st=%d smokes=%d)" % [
			str(sq.is_radio_network_active()), a_near.fsm.current_state, sq.active_smokes.size()
		])

	sched.clear_agents()
	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
