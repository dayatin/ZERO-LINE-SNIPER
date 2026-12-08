extends RefCounted

## Integration tests for Stage 6.3 Campaign Chapter II (ProvingGroundLevel) and
## Seeded Survival Contract Operations (BorealOutpostLevel).


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 6.3 integration test"]}

	var tree: SceneTree = host.get_tree()
	var mdb := MissionDatabase.new(); mdb.load_all()

	# 1. Chapter II (op_glass_watchtower) on ProvingGroundLevel
	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)
	await tree.physics_frame

	var mgr1 := MissionManager.new()
	mgr1.name = "WatchtowerMissionManager"
	pg.add_child(mgr1)
	var ch2: MissionSpec = mdb.get_mission("op_glass_watchtower")
	mgr1.start_mission(ch2, false, null, "campaign")

	var marksman := TacticalNpcAgent.new()
	marksman.npc_id = "hvt_marksman"
	marksman.position = Vector3(0.0, 0.0, -300.0)
	pg.add_child(marksman)
	await tree.physics_frame

	pg.floodlight_switch.interact(null)
	marksman._ensure_rig()
	marksman.visual_rig.head_hit_zone.apply_hit(marksman.visual_rig.head_hit_zone.global_position, 220.0, 18.0)
	mgr1.step_mission(1.5, ch2.exfil_pos, true)

	var out1: Dictionary = mgr1.last_outcome
	var flags1: PackedStringArray = out1.get("consequence_flags", PackedStringArray())
	if mgr1.current_state == MissionManager.MissionState.COMPLETED and ("sector_blackout" in flags1) and ("marksman_neutralized" in flags1):
		passed += 1
	else:
		failed += 1
		errors.append("Chapter II op_glass_watchtower integration failed: %s" % str(out1))

	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	# 2. Seeded Survival Contract on BorealOutpostLevel
	var bo_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = bo_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)
	await tree.physics_frame

	var gen := ContractGenerator.new()
	var contract: MissionSpec = gen.generate_contract(77, ContractGenerator.Archetype.HARDWARE_SABOTAGE)
	var surv := SurvivalOpsModifier.new()
	surv.configure(true, 1.45)
	surv.apply_to_player(player)

	var sq := SquadCoordinator.new()
	level.add_child(sq)
	var sentry := TacticalNpcAgent.new()
	sentry.npc_id = "surv_sentry"
	sq.add_child(sentry)
	sq.register_member(sentry)
	surv.apply_to_squad(sq)

	var mgr2 := MissionManager.new()
	level.add_child(mgr2)
	mgr2.start_mission(contract, true, level, "survival", surv)
	level.radar_hit_zone.apply_hit(level.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	mgr2.step_mission(2.0, contract.exfil_pos, true)

	var out2: Dictionary = mgr2.last_outcome
	if (
		mgr2.current_state == MissionManager.MissionState.COMPLETED
		and bool(out2.get("survival_mode", false))
		and str(out2.get("operational_mode", "")) == "survival"
		and player.weapon_controller.slots[0].reserve_rounds <= 5
		and sentry.memory.suspicion > 0.05
	):
		passed += 1
	else:
		failed += 1
		errors.append("Survival contract integration failed: %s" % str(out2))

	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
