extends RefCounted

## Unit tests for Stage 5.6 AiLodScheduler:
## 1. Distance-tiered step intervals (Close=1x, Mid=4x, Far=15x) & accumulated delta conservation.
## 2. Combat state tier promotion (Mid -> Close, Far -> Mid).
## 3. QualityAdapter tier scaling (MOBILE_BATTERY shrinks LOD radii).


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var root := Node3D.new()
	var a_close := TacticalNpcAgent.new(); a_close.npc_id = "lod_close"; a_close.position = Vector3(0.0, 0.0, -25.0)
	var a_mid := TacticalNpcAgent.new(); a_mid.npc_id = "lod_mid"; a_mid.position = Vector3(0.0, 0.0, -85.0)
	var a_far := TacticalNpcAgent.new(); a_far.npc_id = "lod_far"; a_far.position = Vector3(0.0, 0.0, -150.0)
	for a: TacticalNpcAgent in [a_close, a_mid, a_far]:
		root.add_child(a)

	var sched := AiLodScheduler.new()
	sched.register_agent(a_close)
	sched.register_agent(a_mid)
	sched.register_agent(a_far)

	# 1. Step 16 frames @ 0.05s each -> Close ticks 16x, Mid ticks ~4x, Far ticks ~1x; skipped > 0
	for _f: int in range(16):
		sched.step_all(0.05, Vector3.ZERO)

	var close_ticks: int = sched.slots[0].exec_count
	var mid_ticks: int = sched.slots[1].exec_count
	var far_ticks: int = sched.slots[2].exec_count
	if close_ticks == 16 and mid_ticks == 4 and (far_ticks >= 1 and far_ticks <= 2) and sched.ticks_skipped >= 24:
		passed += 1
	else:
		failed += 1
		errors.append("AI LOD step counts failed: close=%d mid=%d far=%d skipped=%d" % [close_ticks, mid_ticks, far_ticks, sched.ticks_skipped])

	# 2. Combat promotion lifts Mid (85m) -> CLOSE and Far (150m) -> MID
	a_mid.fsm.force_state(AiCognitiveStateMachine.State.COMBAT, "test")
	a_far.fsm.force_state(AiCognitiveStateMachine.State.SUPPRESSED, "test")
	var t_mid_prom: int = int(sched.compute_tier(a_mid, Vector3.ZERO))
	var t_far_prom: int = int(sched.compute_tier(a_far, Vector3.ZERO))
	if t_mid_prom == int(AiLodScheduler.LodTier.CLOSE) and t_far_prom == int(AiLodScheduler.LodTier.MID):
		passed += 1
	else:
		failed += 1
		errors.append("Combat AI LOD promotion failed (mid=%d far=%d)" % [t_mid_prom, t_far_prom])

	# 3. Mobile-Battery quality tier shrinks 55m Close radius -> 33m (40m agent becomes MID)
	var a_40 := TacticalNpcAgent.new(); a_40.npc_id = "lod_40"; a_40.position = Vector3(0.0, 0.0, -40.0)
	root.add_child(a_40)
	sched.apply_quality_tier(QualityAdapter.Tier.MOBILE_BATTERY)
	if sched.compute_tier(a_40, Vector3.ZERO) == AiLodScheduler.LodTier.MID:
		passed += 1
	else:
		failed += 1
		errors.append("Quality tier AI LOD radius scaling failed")

	sched.clear_agents()
	root.free()
	return {"passed": passed, "failed": failed, "errors": errors}
