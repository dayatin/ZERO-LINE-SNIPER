extends RefCounted

## Subphase P28.7 Integration Suite — Navigation, AI LOD & 16-Agent BT Simulation Optimization.
## Verifies:
##   1. 16 concurrent BT-driven TacticalNpcAgents across Close/Mid/Far distances throttle cleanly via AiLodScheduler.
##   2. AiLodScheduler.get_lod_telemetry() reports >= 25% tick skip savings and avg_step_ms <= 3.0 ms.
##   3. TacticalNavManager dynamic obstacle registration, local avoidance steering, and clear_dynamic_obstacles() cleanup.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var lod := AiLodScheduler.new()
	var agents: Array[TacticalNpcAgent] = []

	# Spawn 16 agents: 4 Close (<=40m), 4 Mid (70-100m), 8 Far (150-220m)
	for i: int in range(16):
		var ag := TacticalNpcAgent.new()
		ag.npc_id = "lod_stress_%d" % i
		ag.numeric_id = 700 + i
		var z_dist: float = -25.0 - float(i) * 4.0 if i < 4 else (-75.0 - float(i - 4) * 8.0 if i < 8 else -155.0 - float(i - 8) * 10.0)
		ag.position = Vector3(float(i % 4) * 5.0 - 7.5, 0.0, z_dist)
		host.add_child(ag)
		lod.register_agent(ag)
		agents.append(ag)

	for _tick: int in range(40):
		lod.step_all(0.033, Vector3.ZERO, null, null)

	var tel: Dictionary = lod.get_lod_telemetry()
	_check(int(tel.get("agent_count", 0)) == 16, "AiLodScheduler tracks all 16 concurrent BT agents")
	_check(int(tel.get("close_count", 0)) == 4 and int(tel.get("mid_count", 0)) == 4 and int(tel.get("far_count", 0)) == 8, "Distance-tier classification cleanly separates 4 Close / 4 Mid / 8 Far agents")
	_check(float(tel.get("skip_ratio_pct", 0.0)) >= 25.0, "AI LOD achieves >= 25% tick skip efficiency under 16-agent load")
	_check(float(tel.get("avg_step_ms", 99.0)) <= 3.0, "16-agent BT AI step stays well under 3.0 ms avg budget")
	_check(agents[0].behavior_tree != null and agents[0].current_bt_intent == "PATROL_ROUTINE", "Stepped agents actively evaluate role Behavior Trees")

	# Dynamic obstacle avoidance & cleanup
	var nav := TacticalNavManager.new()
	host.add_child(nav)
	var blocker := Node3D.new()
	blocker.position = Vector3(0.0, 0.0, -5.0)
	host.add_child(blocker)
	var obs: NavigationObstacle3D = nav.register_dynamic_obstacle(blocker, 1.5, 2.0)
	_check(obs != null and nav.dynamic_obstacles.size() == 1, "Dynamic obstacle registered on TacticalNavManager")
	var steered: Vector3 = nav.steer_avoidance_check(Vector3(0.0, 0.0, -3.5), Vector3(0.0, 0.0, -7.0))
	_check(absf(steered.x) > 0.25, "Local avoidance steering deflects agent laterally around dynamic obstacle")
	var cleared: int = nav.clear_dynamic_obstacles()
	_check(cleared == 1 and nav.dynamic_obstacles.is_empty(), "clear_dynamic_obstacles() frees all dynamic obstacles cleanly")

	for ag: TacticalNpcAgent in agents:
		ag.queue_free()
	blocker.queue_free()
	nav.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
