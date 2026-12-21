class_name TacticalDecisionTreeFactory
extends RefCounted

## Role-Specific Tactical Behavior Tree Factory (Subphase P28.2).
## Constructs deterministic AiBehaviorTree instances for PATROL_RIFLEMAN, RADIO_OPERATOR,
## and COUNTER_SNIPER roles operating over AiMemoryBlackboard + AiCognitiveStateMachine.


static func _cond_morale_broken(ctx: Dictionary) -> bool:
	var mem: AiMemoryBlackboard = ctx.get("memory", null) as AiMemoryBlackboard
	return mem != null and mem.morale < 0.28


static func _act_retreat(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "RETREAT"
	return AiBehaviorTree.Status.SUCCESS


static func _cond_heavily_suppressed(ctx: Dictionary) -> bool:
	var mem: AiMemoryBlackboard = ctx.get("memory", null) as AiMemoryBlackboard
	return mem != null and mem.suppression_level >= 0.55


static func _act_take_cover(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "TAKE_COVER"
	return AiBehaviorTree.Status.SUCCESS


static func _cond_has_combat(ctx: Dictionary) -> bool:
	var mem: AiMemoryBlackboard = ctx.get("memory", null) as AiMemoryBlackboard
	var fsm: AiCognitiveStateMachine = ctx.get("fsm", null) as AiCognitiveStateMachine
	var in_combat: bool = fsm != null and fsm.current_state == AiCognitiveStateMachine.State.COMBAT
	return in_combat or (mem != null and mem.has_known_player_pos and mem.belief_confidence >= 0.45)


static func _cond_radio_intact(ctx: Dictionary) -> bool:
	return bool(ctx.get("radio_intact", true))


static func _act_counter_snipe(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "COUNTER_SNIPE_OVERWATCH"
	return AiBehaviorTree.Status.SUCCESS


static func _act_radio_call(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "CALL_RADIO_REINFORCEMENTS"
	ctx["radio_calls_made"] = int(ctx.get("radio_calls_made", 0)) + 1
	return AiBehaviorTree.Status.SUCCESS


static func _act_suppress_hold(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "SUPPRESS_AND_HOLD"
	return AiBehaviorTree.Status.SUCCESS


static func _act_flank(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "FLANK_THREAT"
	return AiBehaviorTree.Status.SUCCESS


static func _score_flank(ctx: Dictionary) -> float:
	var order: String = str(ctx.get("tactical_order", ""))
	return 0.90 if order == "FLANK" else 0.45


static func _act_engage(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "ENGAGE_TARGET"
	return AiBehaviorTree.Status.SUCCESS


static func _score_engage(ctx: Dictionary) -> float:
	var mem: AiMemoryBlackboard = ctx.get("memory", null) as AiMemoryBlackboard
	var conf: float = mem.belief_confidence if mem != null else 0.0
	return 0.50 + conf * 0.40


static func _cond_suspicious(ctx: Dictionary) -> bool:
	var mem: AiMemoryBlackboard = ctx.get("memory", null) as AiMemoryBlackboard
	return mem != null and (mem.has_investigate_target or mem.suspicion >= 0.30)


static func _act_investigate(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "INVESTIGATE_THREAT"
	return AiBehaviorTree.Status.SUCCESS


static func _act_patrol(ctx: Dictionary, _dt: float) -> AiBehaviorTree.Status:
	ctx["intent"] = "PATROL_ROUTINE"
	return AiBehaviorTree.Status.SUCCESS


static func build_for_role(role_name: String = "PATROL_RIFLEMAN") -> AiBehaviorTree:
	var role_u: String = role_name.strip_edges().to_upper()

	var retreat_seq := AiBehaviorTree.BTSequence.new("RetreatSequence", [
		AiBehaviorTree.BTCondition.new("IsMoraleBroken", Callable(TacticalDecisionTreeFactory, "_cond_morale_broken")),
		AiBehaviorTree.BTAction.new("RETREAT", Callable(TacticalDecisionTreeFactory, "_act_retreat")),
	])

	var cover_seq := AiBehaviorTree.BTSequence.new("SeekCoverSequence", [
		AiBehaviorTree.BTCondition.new("IsHeavilySuppressed", Callable(TacticalDecisionTreeFactory, "_cond_heavily_suppressed")),
		AiBehaviorTree.BTAction.new("TAKE_COVER", Callable(TacticalDecisionTreeFactory, "_act_take_cover")),
	])

	var combat_branch: AiBehaviorTree.BTNode = _build_combat_branch(role_u)

	var investigate_seq := AiBehaviorTree.BTSequence.new("InvestigateSequence", [
		AiBehaviorTree.BTCondition.new("HasSuspicionOrClue", Callable(TacticalDecisionTreeFactory, "_cond_suspicious")),
		AiBehaviorTree.BTAction.new("INVESTIGATE_THREAT", Callable(TacticalDecisionTreeFactory, "_act_investigate")),
	])

	var patrol_act := AiBehaviorTree.BTAction.new("PATROL_ROUTINE", Callable(TacticalDecisionTreeFactory, "_act_patrol"))

	var root := AiBehaviorTree.BTSelector.new("TacticalRoot_" + role_u, [
		retreat_seq,
		cover_seq,
		combat_branch,
		investigate_seq,
		patrol_act,
	])
	return AiBehaviorTree.new(root)


static func _build_combat_branch(role_u: String) -> AiBehaviorTree.BTNode:
	var has_combat := AiBehaviorTree.BTCondition.new("HasCombatThreat", Callable(TacticalDecisionTreeFactory, "_cond_has_combat"))

	if role_u == "COUNTER_SNIPER":
		var snipe_act := AiBehaviorTree.BTAction.new("COUNTER_SNIPE_OVERWATCH", Callable(TacticalDecisionTreeFactory, "_act_counter_snipe"))
		return AiBehaviorTree.BTSequence.new("CounterSniperCombat", [has_combat, snipe_act])

	if role_u == "RADIO_OPERATOR":
		var radio_seq := AiBehaviorTree.BTSequence.new("RadioCallSeq", [
			AiBehaviorTree.BTCondition.new("IsRadioIntact", Callable(TacticalDecisionTreeFactory, "_cond_radio_intact")),
			AiBehaviorTree.BTAction.new("CALL_RADIO_REINFORCEMENTS", Callable(TacticalDecisionTreeFactory, "_act_radio_call")),
		])
		var radio_call := AiBehaviorTree.BTCooldown.new("RadioCallCooldown", 12.0, radio_seq)
		var hold_act := AiBehaviorTree.BTAction.new("SUPPRESS_AND_HOLD", Callable(TacticalDecisionTreeFactory, "_act_suppress_hold"))
		var radio_sel := AiBehaviorTree.BTSelector.new("RadioOrHold", [radio_call, hold_act])
		return AiBehaviorTree.BTSequence.new("RadioOpCombat", [has_combat, radio_sel])

	var util := AiBehaviorTree.BTUtilitySelector.new("RiflemanCombatUtility")
	util.add_option(
		AiBehaviorTree.BTAction.new("FLANK_THREAT", Callable(TacticalDecisionTreeFactory, "_act_flank")),
		Callable(TacticalDecisionTreeFactory, "_score_flank")
	)
	util.add_option(
		AiBehaviorTree.BTAction.new("ENGAGE_TARGET", Callable(TacticalDecisionTreeFactory, "_act_engage")),
		Callable(TacticalDecisionTreeFactory, "_score_engage")
	)
	return AiBehaviorTree.BTSequence.new("RiflemanCombat", [has_combat, util])
