extends RefCounted

## Subphase P28.2 Integration & Unit Suite — Modular Behavior Trees & Tactical Decision-Making.
## Verifies:
##   1. AiBehaviorTree Selector, Sequence, Inverter, Cooldown, and UtilitySelector deterministic execution.
##   2. Role-specific priority trees (PATROL_RIFLEMAN, RADIO_OPERATOR, COUNTER_SNIPER):
##      Retreat (low morale) > Take Cover (heavy suppression) > Role Combat > Investigate > Patrol.
##   3. Radio operator cooldown prevents duplicate reinforcement calls until cooldown elapses.
##   4. Live TacticalNpcAgent evaluates its role Behavior Tree during step_agent().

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
	# 1. Core BT primitives: Inverter & Cooldown
	var inv_ok := AiBehaviorTree.BTInverter.new("InvFail", AiBehaviorTree.BTCondition.new("AlwaysFalse", func(_c: Dictionary) -> bool: return false))
	_check(inv_ok.tick({}, 0.1) == AiBehaviorTree.Status.SUCCESS, "BTInverter flips FAILURE to SUCCESS")

	# 2. PATROL_RIFLEMAN priority hierarchy
	var rifle_bt: AiBehaviorTree = TacticalDecisionTreeFactory.build_for_role("PATROL_RIFLEMAN")
	var mem := AiMemoryBlackboard.new()
	var fsm := AiCognitiveStateMachine.new()
	var ctx := {"memory": mem, "fsm": fsm, "tactical_order": "PATROL"}

	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "PATROL_ROUTINE", "Calm rifleman selects PATROL_ROUTINE")

	mem.suspicion = 0.40
	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "INVESTIGATE_THREAT", "Suspicious rifleman selects INVESTIGATE_THREAT")

	mem.record_visual_contact(Vector3(10, 0, -40), 0.85, false)
	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "ENGAGE_TARGET", "High-confidence contact selects ENGAGE_TARGET")

	ctx["tactical_order"] = "FLANK"
	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "FLANK_THREAT", "UtilitySelector prefers FLANK_THREAT when ordered to FLANK")

	mem.suppression_level = 0.70
	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "TAKE_COVER", "Heavy suppression overrides combat with TAKE_COVER")

	mem.morale = 0.20
	rifle_bt.step(ctx, 0.1)
	_check(str(ctx.get("intent", "")) == "RETREAT", "Morale collapse overrides suppression with RETREAT")

	# 3. RADIO_OPERATOR cooldown behavior
	var radio_bt: AiBehaviorTree = TacticalDecisionTreeFactory.build_for_role("RADIO_OPERATOR")
	var r_mem := AiMemoryBlackboard.new()
	r_mem.record_visual_contact(Vector3(0, 0, -50), 0.90, false)
	var r_ctx := {"memory": r_mem, "fsm": fsm, "radio_intact": true}
	radio_bt.step(r_ctx, 0.1)
	_check(str(r_ctx.get("intent", "")) == "CALL_RADIO_REINFORCEMENTS" and int(r_ctx.get("radio_calls_made", 0)) == 1, "Radio operator calls reinforcements on first combat tick")
	radio_bt.step(r_ctx, 1.0)
	_check(str(r_ctx.get("intent", "")) == "SUPPRESS_AND_HOLD" and int(r_ctx.get("radio_calls_made", 0)) == 1, "BTCooldown falls back to SUPPRESS_AND_HOLD while radio call cools down")
	radio_bt.step(r_ctx, 12.0)
	_check(str(r_ctx.get("intent", "")) == "CALL_RADIO_REINFORCEMENTS" and int(r_ctx.get("radio_calls_made", 0)) == 2, "Radio operator calls again once 12s cooldown expires")

	# 4. COUNTER_SNIPER role + live TacticalNpcAgent integration
	var agent := TacticalNpcAgent.new()
	agent.npc_id = "bt_sniper_test"
	agent.is_counter_sniper_role = true
	host.add_child(agent)
	agent.memory.record_visual_contact(Vector3(0, 0, -120), 0.85, true)
	agent.step_agent(0.1, null, null)
	_check(agent.behavior_tree != null and agent.current_bt_intent == "COUNTER_SNIPE_OVERWATCH", "Live Counter-Sniper TacticalNpcAgent resolves COUNTER_SNIPE_OVERWATCH intent")
	agent.memory.morale = 0.15
	agent.step_agent(0.1, null, null)
	_check(agent.current_bt_intent == "RETREAT", "Live TacticalNpcAgent transitions BT intent to RETREAT on morale collapse")

	agent.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
