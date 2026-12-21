class_name AiLodScheduler
extends RefCounted

## Distance-Tiered Multi-Agent AI Simulation LOD Scheduler (Stage 5.6 / PERFORMANCE.md §3.4).
## Schedules Close (60 Hz / 1x), Mid (~15 Hz / 4x stagger), and Far (~4 Hz / 15x stagger)
## NPC perception & FSM updates round-robin across frames with full accumulated-delta conservation.

enum LodTier {
	CLOSE = 0,
	MID = 1,
	FAR = 2,
}

const INTERVAL_CLOSE := 1
const INTERVAL_MID := 4
const INTERVAL_FAR := 15

class AgentLodSlot extends RefCounted:
	var agent: TacticalNpcAgent = null
	var phase_offset: int = 0
	var pending_delta_s: float = 0.0
	var last_tier: LodTier = LodTier.CLOSE
	var exec_count: int = 0

var close_radius_m: float = 55.0
var mid_radius_m: float = 125.0
var quality_scale: float = 1.0

var slots: Array[AgentLodSlot] = []
var frame_counter: int = 0
var ticks_executed: int = 0
var ticks_skipped: int = 0
var tier_close_count: int = 0
var tier_mid_count: int = 0
var tier_far_count: int = 0
var last_step_ms: float = 0.0
var max_step_ms: float = 0.0
var total_step_ms: float = 0.0
var step_calls: int = 0
var squad_coordinators: Array[SquadCoordinator] = []


func reset_counters() -> void:
	frame_counter = 0
	ticks_executed = 0
	ticks_skipped = 0
	last_step_ms = 0.0
	max_step_ms = 0.0
	total_step_ms = 0.0
	step_calls = 0


func clear_agents() -> void:
	slots.clear()
	squad_coordinators.clear()
	tier_close_count = 0
	tier_mid_count = 0
	tier_far_count = 0


func apply_quality_tier(tier_id: int) -> void:
	match tier_id:
		QualityAdapter.Tier.ULTRA:
			quality_scale = 1.35
		QualityAdapter.Tier.HIGH:
			quality_scale = 1.20
		QualityAdapter.Tier.MEDIUM:
			quality_scale = 1.00
		QualityAdapter.Tier.LOW:
			quality_scale = 0.78
		QualityAdapter.Tier.MOBILE_BATTERY:
			quality_scale = 0.60
		_:
			quality_scale = 1.00


func register_agent(agent: TacticalNpcAgent) -> void:
	if agent == null:
		return
	for s: AgentLodSlot in slots:
		if s.agent == agent:
			return
	var slot := AgentLodSlot.new()
	slot.agent = agent
	slot.phase_offset = slots.size()
	slots.append(slot)


func register_squad(sq: SquadCoordinator) -> void:
	if sq != null and not (sq in squad_coordinators):
		squad_coordinators.append(sq)


func compute_tier(agent: TacticalNpcAgent, viewer_pos: Vector3) -> LodTier:
	var pos: Vector3 = agent.global_position if agent.is_inside_tree() else agent.position
	var dist: float = pos.distance_to(viewer_pos)
	var c_rad: float = close_radius_m * quality_scale
	var m_rad: float = mid_radius_m * quality_scale

	var base_tier: LodTier = LodTier.FAR
	if dist <= c_rad:
		base_tier = LodTier.CLOSE
	elif dist <= m_rad:
		base_tier = LodTier.MID

	# Promote active COMBAT/SUPPRESSED agents one tier for gunfight responsiveness
	if agent.fsm.current_state in [AiCognitiveStateMachine.State.COMBAT, AiCognitiveStateMachine.State.SUPPRESSED]:
		if base_tier == LodTier.FAR:
			return LodTier.MID
		elif base_tier == LodTier.MID:
			return LodTier.CLOSE
	return base_tier


func get_avg_step_ms() -> float:
	return total_step_ms / maxf(float(step_calls), 1.0)


func get_lod_telemetry() -> Dictionary:
	var total_candidates: int = ticks_executed + ticks_skipped
	var skip_pct: float = (float(ticks_skipped) / float(total_candidates)) * 100.0 if total_candidates > 0 else 0.0
	return {
		"agent_count": slots.size(),
		"ticks_executed": ticks_executed,
		"ticks_skipped": ticks_skipped,
		"skip_ratio_pct": snappedf(skip_pct, 0.1),
		"avg_step_ms": snappedf(get_avg_step_ms(), 0.001),
		"max_step_ms": snappedf(max_step_ms, 0.001),
		"close_count": tier_close_count,
		"mid_count": tier_mid_count,
		"far_count": tier_far_count,
	}


func step_all(
	delta_s: float,
	viewer_pos: Vector3,
	player_node: PlayerController = null,
	foliage: FoliageField = null
) -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	frame_counter += 1
	tier_close_count = 0
	tier_mid_count = 0
	tier_far_count = 0

	for sq: SquadCoordinator in squad_coordinators:
		if is_instance_valid(sq):
			sq.step_coordinator(delta_s)

	var exec_now: int = 0
	var skip_now: int = 0
	var far_exec_now: int = 0
	for slot: AgentLodSlot in slots:
		if not is_instance_valid(slot.agent):
			continue
		slot.pending_delta_s += delta_s
		var tier: LodTier = compute_tier(slot.agent, viewer_pos)
		slot.last_tier = tier

		var interval: int = INTERVAL_CLOSE
		if tier == LodTier.CLOSE:
			tier_close_count += 1
			interval = INTERVAL_CLOSE
		elif tier == LodTier.MID:
			tier_mid_count += 1
			interval = INTERVAL_MID
		else:
			tier_far_count += 1
			interval = INTERVAL_FAR

		var far_capped: bool = (tier == LodTier.FAR and far_exec_now >= 4)
		if (not far_capped) and (interval <= 1 or ((frame_counter + slot.phase_offset) % interval == 0)):
			var dt_accum: float = slot.pending_delta_s
			slot.pending_delta_s = 0.0
			slot.agent.step_agent(dt_accum, player_node, foliage)
			slot.exec_count += 1
			ticks_executed += 1
			exec_now += 1
			if tier == LodTier.FAR:
				far_exec_now += 1
		else:
			ticks_skipped += 1
			skip_now += 1

	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) * 0.001
	last_step_ms = elapsed_ms
	max_step_ms = maxf(max_step_ms, elapsed_ms)
	total_step_ms += elapsed_ms
	step_calls += 1

	return {
		"executed": exec_now,
		"skipped": skip_now,
		"close": tier_close_count,
		"mid": tier_mid_count,
		"far": tier_far_count,
		"step_ms": elapsed_ms,
	}
