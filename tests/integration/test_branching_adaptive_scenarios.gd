extends RefCounted

## Subphase P26.5 Integration Suite — Branching Missions, Adaptive Scenarios & Consequences.
## Verifies:
##   1. CampaignDirector regional alert heat initializes AdaptiveScenarioDirector into GUARDED tier.
##   2. Covert consecutive headshots earn ghost_precision_ops dynamic consequence.
##   3. VantagePointSystem nest compromise escalates AdaptiveScenarioDirector to HUNTING and dispatches SquadCoordinator sweep.
##   4. MissionManager combat-alert branch escalates to LOCKDOWN, records dynamic consequences, and survives to_dict/from_dict.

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
	var adapt_events: Array[String] = []
	var on_adapt := func(_mid: String, aid: String, _cat: String, _sum: String) -> void:
		adapt_events.append(aid)
	EventBus.scenario_adaptation_triggered.connect(on_adapt)

	# 1. Elevated regional heat carryover starts GUARDED
	var dir_heat := AdaptiveScenarioDirector.new()
	host.add_child(dir_heat)
	dir_heat.configure("op_heat_test", null, {"alert_heat": 0.70, "garrison_alert_multiplier": 1.25})
	_check(dir_heat.escalation_tier == AdaptiveScenarioDirector.EscalationTier.GUARDED, "High regional heat starts scenario in GUARDED tier")
	_check("regional_heat_elevated" in adapt_events, "regional_heat_elevated adaptation emitted")
	dir_heat.queue_free()

	# 2. Full covert -> precision -> compromised vantage -> combat branch lockdown flow
	adapt_events.clear()
	var squad := SquadCoordinator.new()
	squad.auto_listen_world_events = false
	host.add_child(squad)

	var director := AdaptiveScenarioDirector.new()
	host.add_child(director)
	director.configure("op_branch_adapt", squad, {"alert_heat": 0.10, "garrison_alert_multiplier": 1.0})
	_check(director.escalation_tier == AdaptiveScenarioDirector.EscalationTier.COVERT, "Low regional heat starts scenario in COVERT tier")

	# Two covert headshots earn ghost_precision_ops
	EventBus.ai_eliminated.emit("sentry_1", true, Vector3(10.0, 0.0, -30.0))
	EventBus.ai_eliminated.emit("sentry_2", true, Vector3(14.0, 0.0, -32.0))
	_check("ghost_precision_ops" in director.get_consequence_flags(), "Two covert headshots award ghost_precision_ops consequence")
	_check("precision_morale_drop" in adapt_events, "precision_morale_drop adaptation emitted")

	# Compromised sniper nest escalates to HUNTING and dispatches squad sweep
	EventBus.vantage_compromised.emit("vp_ridge", Vector3(0.0, 4.0, 0.0), 0.82, "vp_bluff")
	_check(director.escalation_tier == AdaptiveScenarioDirector.EscalationTier.HUNTING, "Compromised nest escalates to HUNTING")
	_check(director.squad_sweeps_ordered == 1, "AdaptiveScenarioDirector dispatches SquadCoordinator sweep on compromised nest")
	_check("nest_compromised_vp_ridge" in director.get_consequence_flags(), "Compromised nest recorded in dynamic consequences")

	# Combat-alert branch escalates to LOCKDOWN
	EventBus.mission_branch_activated.emit("op_branch_adapt", "branch_loud_fallback", "on_combat_alert:Combat")
	_check(director.escalation_tier == AdaptiveScenarioDirector.EscalationTier.LOCKDOWN, "Combat-alert branch escalates scenario to LOCKDOWN")
	_check("sector_lockdown_triggered" in director.get_consequence_flags(), "LOCKDOWN records sector_lockdown_triggered consequence")
	_check("branch_adapted_branch_loud_fallback" in director.get_consequence_flags(), "Branch adaptation consequence flag recorded")

	# Serialization round-trip
	var snap: Dictionary = director.to_dict()
	var restored := AdaptiveScenarioDirector.new()
	restored.auto_listen_events = false
	host.add_child(restored)
	restored.from_dict(snap)
	_check(restored.escalation_tier == AdaptiveScenarioDirector.EscalationTier.LOCKDOWN, "Restored AdaptiveScenarioDirector preserves LOCKDOWN tier")
	_check(restored.squad_sweeps_ordered == 1 and "ghost_precision_ops" in restored.get_consequence_flags(), "Restored AdaptiveScenarioDirector preserves sweeps and consequence flags")

	EventBus.scenario_adaptation_triggered.disconnect(on_adapt)
	restored.queue_free()
	director.queue_free()
	squad.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
