extends RefCounted

## SceneTree & PhysicsServer3D Integration Tests for Subphase 20.2 (DEFECT-011):
## 1. Live BorealOutpost garrison spawns squad agents (Patrol, Radio, Counter-Sniper HVT) under AiLodScheduler
## 2. Binocular spotting tags TacticalNpcAgent onto compass markers; HUD displays bearing + stealth status + HP
## 3. Eliminating HVT updates MissionManager objective; Radar destruction disrupts SquadCoordinator radio relay
## 4. Enemy return-fire / damage reduces PlayerController health, flashes HUD vignette & triggers KIA MissionState.FAILED


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 20.2 AI combat test"]}

	var tree: SceneTree = host.get_tree()
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var mission_mgr := MissionManager.new()
	host.add_child(mission_mgr)

	var hud := TacticalHudController.new()
	host.add_child(hud)

	var director := SceneDirector.new()
	await tree.process_frame

	var res: Dictionary = director.switch_level(host, "boreal_outpost", player, mission_mgr, "op_frostline_relay")
	await tree.physics_frame
	var bo: BorealOutpostLevel = director.boreal_outpost_ref

	# 1. Garrison spawned with 3 tactical roles + AiLodScheduler active
	var garrison_ok: bool = (
		bool(res.get("garrison_spawned", false))
		and bo != null
		and bo.garrison_agents.size() == 3
		and bo.squad_coordinator != null
		and bo.ai_lod_scheduler != null
		and bo.squad_coordinator.is_radio_network_active()
	)
	if garrison_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Live garrison setup failed: count=%d" % (bo.garrison_agents.size() if bo != null else -1))

	# 2. Binocular target spotter tags nearest garrison agent onto compass HUD
	var hvt_agent: TacticalNpcAgent = null
	var patrol_agent: TacticalNpcAgent = null
	if bo != null:
		for ag: TacticalNpcAgent in bo.garrison_agents:
			if ag.npc_id == "hvt_commander":
				hvt_agent = ag
			elif ag.npc_id == "outpost_patrol_1":
				patrol_agent = ag

	var spotted_entry := {}
	if patrol_agent != null:
		var p_eye: Vector3 = player.global_position + Vector3(0.0, player.get_eye_height(), 0.0)
		var tgt_torso: Vector3 = patrol_agent.global_position + Vector3(0.0, 1.15, 0.0)
		var aim_vec: Vector3 = tgt_torso - p_eye
		var yaw_to: float = atan2(-aim_vec.x, -aim_vec.z)
		var pitch_to: float = atan2(aim_vec.y, Vector2(aim_vec.x, aim_vec.z).length())
		player._camera_rig.yaw = yaw_to
		player._camera_rig.pitch = pitch_to
		spotted_entry = player.spot_current_binocular_target()

	hud.update_state(player, bo.projectile_manager.solver if bo != null else null, null, {"avg_fps": 60.0}, "Medium", "OP FROSTLINE")
	var compass_tagged: bool = not spotted_entry.is_empty() and not hud._compass_markers.is_empty() and "BRG " in hud.get_stealth_status_text()
	if compass_tagged:
		passed += 1
	else:
		failed += 1
		errors.append("Binocular enemy spot or compass blip failed: spot=%s markers=%d stealth='%s'" % [
			str(spotted_entry), hud._compass_markers.size(), hud.get_stealth_status_text()
		])

	# 3. Loud shot + AI combat state steps squad intel, HUD stealth shifts to COMBAT, CounterSniper can fire,
	#    HVT kill completes optional objective, and Radar destruction disrupts radio relay
	if bo != null and bo.garrison_agents.size() >= 1:
		for ag: TacticalNpcAgent in bo.garrison_agents:
			ag.memory.record_visual_contact(player.global_position, 1.0, false)
			ag.memory.suspicion = 1.0
			ag.fsm.force_state(AiCognitiveStateMachine.State.COMBAT, "test_engaged")
			ag.vision.has_line_of_sight = true
			ag.vision.awareness = 1.0
		for _t: int in range(8):
			bo._physics_process(0.05)
		bo._emit_awareness_summary()

	var stealth_combat_txt: String = hud.get_stealth_status_text()
	var counter_fired: bool = hvt_agent != null and hvt_agent.counter_sniper.shots_fired >= 1
	var avg_ai_ms: float = bo.ai_lod_scheduler.get_avg_step_ms() if (bo != null and bo.ai_lod_scheduler != null) else 99.0

	if hvt_agent != null and hvt_agent.visual_rig != null and hvt_agent.visual_rig.head_hit_zone != null:
		var wpos: Vector3 = hvt_agent.visual_rig.head_hit_zone.global_position + Vector3(0.0, 1.35, 0.0)
		hvt_agent.visual_rig.head_hit_zone.apply_hit(wpos, 500.0, 12.0)

	if bo != null and bo.radar_hit_zone != null:
		bo.radar_hit_zone.apply_hit(bo.radar_hit_zone.global_position, 999.0, 20.0)

	var hvt_obj_done: bool = mission_mgr.get_objective_status("eliminate_hvt") == MissionManager.ObjectiveStatus.COMPLETED
	var radio_cut: bool = bo != null and bo.squad_coordinator != null and not bo.squad_coordinator.radio_relay_intact

	if ("COMBAT" in stealth_combat_txt or "ALERT" in stealth_combat_txt) and counter_fired and hvt_obj_done and radio_cut and avg_ai_ms <= 5.0:
		passed += 1
	else:
		failed += 1
		errors.append("Live combat/HVT/radio step failed: stealth='%s' fired=%s hvt=%s radio_cut=%s ai_ms=%.2f" % [
			stealth_combat_txt, counter_fired, hvt_obj_done, radio_cut, avg_ai_ms
		])

	# 4. Player HitZone damage reduces HP, flashes vignette & KIA fails active mission cleanly
	var kia_signal_seen := [false]
	var kia_cb := func(_r: String) -> void:
		kia_signal_seen[0] = true
		mission_mgr.fail_mission("player_kia")
	if EventBus != null:
		EventBus.player_killed.connect(kia_cb)

	player.apply_damage(40.0, "TORSO")
	var hp_after_hit: float = player.health
	var vig_on: bool = hud._damage_vignette != null and hud._damage_vignette.visible
	player.apply_damage(100.0, "HEAD")

	if EventBus != null and EventBus.player_killed.is_connected(kia_cb):
		EventBus.player_killed.disconnect(kia_cb)

	if hp_after_hit < 100.0 and hp_after_hit > 0.0 and vig_on and player.is_dead and kia_signal_seen[0] and mission_mgr.current_state == MissionManager.MissionState.FAILED:
		passed += 1
	else:
		failed += 1
		errors.append("Player damage/KIA flow failed: hp=%.1f vig=%s dead=%s kia=%s st=%s" % [
			hp_after_hit, vig_on, player.is_dead, kia_signal_seen[0], MissionManager.STATE_NAMES[int(mission_mgr.current_state)]
		])

	director.unload_active_level(host)
	hud.queue_free()
	mission_mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
