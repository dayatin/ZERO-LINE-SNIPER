class_name SurvivalOpsModifier
extends RefCounted

## Stealth & Survival Operations Ruleset Controller (Stage 6.3 / GDD §6).
## Enforces scarce reserve ammunition caps on PlayerController slots and amplifies
## enemy forensic awareness & hunter-killer morale persistence inside survival deployments.

const SURVIVAL_RESERVE_CAPS := {
	"mr762_talon": 5,
	"s90_whisper": 6,
	"p9c_kestrel": 8,
}
const DEFAULT_RESERVE_CAP := 6

var enabled: bool = false
var hunter_killer_escalated: bool = false
var reserve_rounds_capped_total: int = 0
var alert_aggression_multiplier: float = 1.35


func configure(p_enabled: bool = true, p_aggression: float = 1.35) -> void:
	enabled = p_enabled
	alert_aggression_multiplier = maxf(p_aggression, 1.0)
	hunter_killer_escalated = false
	reserve_rounds_capped_total = 0


func apply_to_player(player: PlayerController) -> int:
	if not enabled or player == null or player.weapon_controller == null:
		return 0
	var total_res: int = 0
	for slot: WeaponController.WeaponSlotInstance in player.weapon_controller.slots:
		if slot == null or slot.spec == null:
			continue
		var cap: int = int(SURVIVAL_RESERVE_CAPS.get(slot.spec.id, DEFAULT_RESERVE_CAP))
		slot.reserve_rounds = mini(slot.reserve_rounds, cap)
		slot.mag_rounds = mini(slot.mag_rounds, slot.spec.magazine_capacity)
		total_res += slot.reserve_rounds
	reserve_rounds_capped_total = total_res
	return total_res


func apply_to_squad(squad: SquadCoordinator) -> int:
	if not enabled or squad == null:
		return 0
	var tuned: int = 0
	for m: SquadCoordinator.SquadMemberEntry in squad.members:
		var ag: TacticalNpcAgent = m.agent
		if is_instance_valid(ag):
			ag.memory.morale = minf(1.0, ag.memory.morale + 0.15)
			ag.memory.suspicion = maxf(ag.memory.suspicion, 0.18 * (alert_aggression_multiplier - 1.0))
			tuned += 1
	return tuned


func trigger_hunter_killer_pursuit(squad: SquadCoordinator, last_sniper_pos: Vector3) -> int:
	if not enabled or squad == null:
		return 0
	hunter_killer_escalated = true
	return squad.broadcast_threat_intel(
		squad.members[0].agent if not squad.members.is_empty() else null,
		last_sniper_pos,
		0.78
	)
