extends RefCounted

## Unit tests for Stage 5.3 Cognitive State Machine & Non-Omniscient Episodic Memory:
## 1. Escalates cleanly across Unaware -> Curious -> Investigating -> Combat -> Suppressed -> Retreating.
## 2. Memory expires smoothly back through Alerted/Searching -> Unaware with no X-ray updates
##    when sniper stays hidden and relocates cleanly.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var mem := AiMemoryBlackboard.new()
	var fsm := AiCognitiveStateMachine.new()
	fsm.npc_id = "test_npc"

	# 1. Subtle stimulus -> CURIOUS; sustained footstep/clued stimulus -> INVESTIGATING
	mem.record_acoustic_stimulus({"kind": "wildlife_alarm", "origin": Vector3(10.0, 0.0, -30.0), "bearing_cone_deg": 28.0})
	var s1: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.3, mem, 0.1, false)
	mem.record_acoustic_stimulus({"kind": "footstep", "origin": Vector3(12.0, 0.0, -28.0), "bearing_cone_deg": 16.0})
	var s2: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.4, mem, 0.1, false)
	if s1 == AiCognitiveStateMachine.State.CURIOUS and s2 == AiCognitiveStateMachine.State.INVESTIGATING:
		passed += 1
	else:
		failed += 1
		errors.append("Suspicion escalation failed: s1=%s s2=%s" % [fsm.get_state_name(s1), fsm.get_state_name(s2)])

	# 2. Direct visual acquire -> COMBAT; near-miss crack suppression -> SUPPRESSED; low morale -> RETREATING
	var old_nest := Vector3(5.0, 2.0, 0.0)
	mem.record_visual_contact(old_nest, 0.92, false)
	var s_combat: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.3, mem, 0.92, true)
	mem.suppression_level = 0.78
	var s_supp: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.3, mem, 0.0, false)
	mem.morale = 0.15
	var s_retreat: AiCognitiveStateMachine.State = fsm.evaluate_transitions(0.3, mem, 0.0, false)
	if (
		s_combat == AiCognitiveStateMachine.State.COMBAT
		and s_supp == AiCognitiveStateMachine.State.SUPPRESSED
		and s_retreat == AiCognitiveStateMachine.State.RETREATING
	):
		passed += 1
	else:
		failed += 1
		errors.append("Combat/Suppression/Retreat transitions failed: c=%s s=%s r=%s" % [
			fsm.get_state_name(s_combat), fsm.get_state_name(s_supp), fsm.get_state_name(s_retreat)
		])

	# 3. Non-omniscient memory decay & cool-down: stays anchored on old_nest until expiry -> UNAWARE
	mem.morale = 1.0
	fsm.force_state(AiCognitiveStateMachine.State.COMBAT, "test_reset")
	for _sec: int in range(10):
		mem.step_decay(1.0)
		fsm.evaluate_transitions(1.0, mem, 0.0, false)
	var searching_stale: bool = (
		fsm.current_state == AiCognitiveStateMachine.State.ALERTED_SEARCHING
		and mem.last_known_player_pos.is_equal_approx(old_nest)
	)
	for _sec2: int in range(70):
		mem.step_decay(1.0)
		fsm.evaluate_transitions(1.0, mem, 0.0, false)
	var cooled_unaware: bool = (fsm.current_state == AiCognitiveStateMachine.State.UNAWARE and not mem.has_known_player_pos)

	if searching_stale and cooled_unaware:
		passed += 1
	else:
		failed += 1
		errors.append("Memory decay/cool-down failed: stale=%s aware_state=%s known=%s" % [
			str(searching_stale), fsm.get_state_name(), str(mem.has_known_player_pos)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
