extends RefCounted

## Integration tests for Stage 5.3 TacticalNpcAgent Investigation & Suppression inside BorealOutpostLevel:
## 1. Live TacticalNpcAgent starts UNAWARE, hears an unsuppressed gunshot/footstep across valley,
##    escalates to INVESTIGATING, and physically walks along TacticalNavManager navmesh toward origin.
## 2. Under supersonic suppression, agent shifts to SUPPRESSED (CROUCHING), reserves a valid cover node
##    on TacticalCoverGraph, and cleanly frees the reservation upon lethal hit-zone elimination.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5.3 NPC integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var npc := TacticalNpcAgent.new()
	npc.npc_id = "guard_north_1"
	npc.numeric_id = 77
	npc.position = Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -68.0), -68.0)
	npc.bind_world(level.nav_manager, level.cover_graph, level.terrain_chunk, level.atmosphere_controller)
	level.add_child(npc)
	await level.nav_manager.ensure_map_synced(tree, npc.position)

	# 1. Trigger acoustic stimulus -> agent transitions UNAWARE -> INVESTIGATING and walks south along navmesh
	var state_log: Array[String] = []
	var st_cb := func(id: String, _p: String, n: String, _r: String) -> void:
		if id == "guard_north_1":
			state_log.append(n)
	if EventBus != null:
		EventBus.ai_state_changed.connect(st_cb)

	var start_pos: Vector3 = npc.position
	# Footstep at 10 m + nearby wildlife alarm elevate suspicion cleanly >= 0.52 -> INVESTIGATING
	var step_origin := Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -58.0), -58.0)
	var shot_origin := Vector3(-4.0, level.terrain_chunk.sample_height_at(-4.0, -32.0), -32.0)
	npc.receive_acoustic_stimulus(step_origin, "footstep")
	npc.receive_acoustic_stimulus(step_origin, "wildlife_alarm")
	for _f: int in range(45):
		npc.step_agent(0.05)

	var moved_dist: float = start_pos.distance_to(npc.position)
	if (
		npc.fsm.current_state == AiCognitiveStateMachine.State.INVESTIGATING
		and moved_dist > 2.5
		and npc.position.z > start_pos.z
	):
		passed += 1
	else:
		failed += 1
		errors.append("NPC investigation navigation failed: state=%s moved=%.2f z=%.2f->%.2f" % [
			npc.fsm.get_state_name(), moved_dist, start_pos.z, npc.position.z
		])

	# 2. Deliver heavy supersonic near-miss crack suppression -> SUPPRESSED + cover reservation -> lethal headshot frees cover
	var db := WeaponDatabase.new()
	db.load_all()
	var ammo_match: AmmoSpec = db.get_ammo("762_match")
	npc.receive_acoustic_stimulus(shot_origin, "gunshot", "mr762_talon", ammo_match)
	npc.receive_acoustic_stimulus(shot_origin, "gunshot", "mr762_talon", ammo_match)
	for _s: int in range(15):
		npc.step_agent(0.04)

	var suppressed_ok: bool = npc.fsm.current_state == AiCognitiveStateMachine.State.SUPPRESSED
	var cover_locked: bool = false
	for cn: TacticalCoverGraph.CoverNode in level.cover_graph.cover_nodes:
		if cn.reserved_by == 77:
			cover_locked = true
			break

	# Lethal hit on NPC HeadHitZone -> releases cover cleanly
	npc.visual_rig.head_hit_zone.apply_hit(npc.visual_rig.head_hit_zone.global_position, 200.0, 12.0)
	npc.step_agent(0.05)
	var cover_still_locked: bool = false
	for cn: TacticalCoverGraph.CoverNode in level.cover_graph.cover_nodes:
		if cn.reserved_by == 77:
			cover_still_locked = true
			break

	if EventBus != null and EventBus.ai_state_changed.is_connected(st_cb):
		EventBus.ai_state_changed.disconnect(st_cb)

	if suppressed_ok and cover_locked and not cover_still_locked and npc.visual_rig.damage_reactor.is_dead:
		passed += 1
	else:
		failed += 1
		errors.append("NPC suppression/cover/death cleanup failed: supp=%s locked=%s after_death=%s dead=%s" % [
			str(suppressed_ok), str(cover_locked), str(cover_still_locked), str(npc.visual_rig.damage_reactor.is_dead)
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
