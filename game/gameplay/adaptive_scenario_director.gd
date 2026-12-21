class_name AdaptiveScenarioDirector
extends Node

## Branching Mission & Adaptive Scenario Director (Subphase P26.5).
## Bridges CampaignDirector regional modifiers, VantagePointSystem compromised nests,
## MissionManager live branch activations, and SquadCoordinator tactical escalations
## into dynamic escalation tiers and persistent consequence flags.

enum EscalationTier {
	COVERT = 0,
	GUARDED = 1,
	HUNTING = 2,
	LOCKDOWN = 3,
}

const TIER_NAMES := ["COVERT", "GUARDED", "HUNTING", "LOCKDOWN"]

var auto_listen_events: bool = true
var active_mission_id: String = ""
var squad_coordinator: SquadCoordinator = null
var operational_modifiers: Dictionary = {}
var escalation_tier: EscalationTier = EscalationTier.COVERT
var dynamic_consequences: PackedStringArray = PackedStringArray()
var adaptations_log: Array[Dictionary] = []
var eliminations_count: int = 0
var headshot_streak: int = 0
var squad_sweeps_ordered: int = 0


func _ready() -> void:
	if auto_listen_events and EventBus != null:
		if not EventBus.vantage_compromised.is_connected(_on_vantage_compromised):
			EventBus.vantage_compromised.connect(_on_vantage_compromised)
		if not EventBus.mission_branch_activated.is_connected(_on_mission_branch_activated):
			EventBus.mission_branch_activated.connect(_on_mission_branch_activated)
		if not EventBus.ai_eliminated.is_connected(_on_ai_eliminated):
			EventBus.ai_eliminated.connect(_on_ai_eliminated)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.vantage_compromised.is_connected(_on_vantage_compromised):
			EventBus.vantage_compromised.disconnect(_on_vantage_compromised)
		if EventBus.mission_branch_activated.is_connected(_on_mission_branch_activated):
			EventBus.mission_branch_activated.disconnect(_on_mission_branch_activated)
		if EventBus.ai_eliminated.is_connected(_on_ai_eliminated):
			EventBus.ai_eliminated.disconnect(_on_ai_eliminated)


func configure(
	p_mission_id: String,
	p_squad: SquadCoordinator = null,
	p_modifiers: Dictionary = {}
) -> void:
	active_mission_id = p_mission_id
	squad_coordinator = p_squad
	operational_modifiers = p_modifiers.duplicate(true)
	escalation_tier = EscalationTier.COVERT
	dynamic_consequences = PackedStringArray()
	adaptations_log.clear()
	eliminations_count = 0
	headshot_streak = 0
	squad_sweeps_ordered = 0

	var heat: float = float(operational_modifiers.get("alert_heat", 0.0))
	var alert_mult: float = float(operational_modifiers.get("garrison_alert_multiplier", 1.0))
	if heat >= 0.55 or alert_mult >= 1.20:
		escalation_tier = EscalationTier.GUARDED
		_record_adaptation(
			"regional_heat_elevated",
			"campaign_carryover",
			"Garrison starts GUARDED due to regional alert heat (%.0f%%)." % [heat * 100.0]
		)


func get_escalation_name() -> String:
	return TIER_NAMES[int(escalation_tier)]


func get_consequence_flags() -> PackedStringArray:
	return dynamic_consequences


func _add_consequence_flag(flag_id: String) -> void:
	var clean: String = flag_id.strip_edges()
	if not clean.is_empty() and not (clean in dynamic_consequences):
		dynamic_consequences.append(clean)


func _record_adaptation(adaptation_id: String, category: String, summary: String) -> void:
	adaptations_log.append({
		"id": adaptation_id,
		"category": category,
		"tier": get_escalation_name(),
		"summary": summary,
	})
	if EventBus != null and not active_mission_id.is_empty():
		EventBus.scenario_adaptation_triggered.emit(active_mission_id, adaptation_id, category, summary)


func _on_vantage_compromised(vantage_id: String, world_pos: Vector3, _nest_heat: float, recommended_repo: String) -> void:
	if active_mission_id.is_empty():
		return
	if int(escalation_tier) < int(EscalationTier.HUNTING):
		escalation_tier = EscalationTier.HUNTING
	_add_consequence_flag("nest_compromised_" + vantage_id)

	var swept: bool = false
	if squad_coordinator != null and is_instance_valid(squad_coordinator):
		squad_coordinator.assign_squad_tactics(world_pos)
		squad_sweeps_ordered += 1
		swept = true

	var repo_note: String = (" Reposition to %s." % recommended_repo) if not recommended_repo.is_empty() else ""
	_record_adaptation(
		"counter_nest_sweep_" + vantage_id,
		"vantage_counterplay",
		"Sniper nest %s compromised; garrison %s.%s" % [
			vantage_id,
			"dispatched flanking sweep" if swept else "escalated to HUNTING",
			repo_note,
		]
	)


func _on_mission_branch_activated(mission_id: String, branch_id: String, trigger_reason: String) -> void:
	if not active_mission_id.is_empty() and mission_id != active_mission_id:
		return
	_add_consequence_flag("branch_adapted_" + branch_id)
	if trigger_reason.begins_with("on_combat_alert"):
		escalation_tier = EscalationTier.LOCKDOWN
		_add_consequence_flag("sector_lockdown_triggered")
		if squad_coordinator != null and is_instance_valid(squad_coordinator) and not squad_coordinator.members.is_empty():
			var first_agent: TacticalNpcAgent = squad_coordinator.members[0].agent
			if is_instance_valid(first_agent):
				squad_coordinator.deploy_smoke_screen(first_agent.position, 6.5, 14.0)
	elif int(escalation_tier) < int(EscalationTier.GUARDED):
		escalation_tier = EscalationTier.GUARDED

	_record_adaptation(
		"branch_escalation_" + branch_id,
		"mission_branch",
		"Branch '%s' activated (%s); escalation tier now %s." % [branch_id, trigger_reason, get_escalation_name()]
	)


func _on_ai_eliminated(_npc_id: String, is_headshot: bool, _world_pos: Vector3) -> void:
	if active_mission_id.is_empty():
		return
	eliminations_count += 1
	if is_headshot:
		headshot_streak += 1
		if escalation_tier == EscalationTier.COVERT and headshot_streak == 2:
			_add_consequence_flag("ghost_precision_ops")
			_record_adaptation(
				"precision_morale_drop",
				"stealth_momentum",
				"Consecutive covert headshots recorded: ghost_precision_ops consequence earned."
			)
	else:
		headshot_streak = 0


func to_dict() -> Dictionary:
	return {
		"active_mission_id": active_mission_id,
		"escalation_tier": int(escalation_tier),
		"dynamic_consequences": Array(dynamic_consequences),
		"adaptations_log": adaptations_log.duplicate(true),
		"eliminations_count": eliminations_count,
		"headshot_streak": headshot_streak,
		"squad_sweeps_ordered": squad_sweeps_ordered,
	}


func from_dict(d: Dictionary) -> void:
	active_mission_id = str(d.get("active_mission_id", active_mission_id))
	escalation_tier = clampi(int(d.get("escalation_tier", 0)), 0, int(EscalationTier.LOCKDOWN)) as EscalationTier
	dynamic_consequences = PackedStringArray()
	var dc: Variant = d.get("dynamic_consequences", [])
	if dc is Array:
		for f: Variant in dc as Array:
			_add_consequence_flag(str(f))
	adaptations_log.clear()
	var al: Variant = d.get("adaptations_log", [])
	if al is Array:
		for item: Variant in al as Array:
			if item is Dictionary:
				adaptations_log.append((item as Dictionary).duplicate(true))
	eliminations_count = int(d.get("eliminations_count", 0))
	headshot_streak = int(d.get("headshot_streak", 0))
	squad_sweeps_ordered = int(d.get("squad_sweeps_ordered", 0))
