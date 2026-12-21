class_name EcosystemLodScheduler
extends RefCounted

## Distance-Tiered & Hardware-Quality-Scaled Wildlife Simulation Scheduler (Subphase P29.6).
## Throttles wildlife needs/locomotion updates across ACTIVE (<=75m), MID (<=160m),
## FAR (<=280m), and DORMANT (>280m) tiers while enforcing per-quality-tier density budgets.

enum EcoTier {
	ACTIVE = 0,
	MID = 1,
	FAR = 2,
	DORMANT = 3,
}

const DIST_ACTIVE_M := 75.0
const DIST_MID_M := 160.0
const DIST_FAR_M := 280.0

const TIER_INTERVALS := [1, 3, 8, 999999]
const QUALITY_DENSITY_SCALES := {
	0: 0.35, # Mobile-Battery
	1: 0.50, # Low
	2: 0.75, # Medium
	3: 1.00, # High
	4: 1.00, # Ultra
}


class EcoSlot extends RefCounted:
	var id: String = ""
	var species_spec: Dictionary = {}
	var loco: WildlifeLocomotionController.LocomotionState = null
	var needs: WildlifeNeedsController.AnimalNeedsState = null
	var phase_offset: int = 0
	var pending_dt: float = 0.0
	var last_tier: EcoTier = EcoTier.ACTIVE
	var exec_count: int = 0


var slots: Array[EcoSlot] = []
var quality_tier_idx: int = 3
var frame_counter: int = 0
var ticks_executed: int = 0
var ticks_skipped: int = 0
var step_calls: int = 0
var total_step_ms: float = 0.0
var max_step_ms: float = 0.0


func clear() -> void:
	slots.clear()
	frame_counter = 0
	ticks_executed = 0
	ticks_skipped = 0
	step_calls = 0
	total_step_ms = 0.0
	max_step_ms = 0.0


func apply_quality_tier(tier_idx: int) -> void:
	quality_tier_idx = clampi(tier_idx, 0, 4)


func get_active_density_cap() -> int:
	var scale_f: float = float(QUALITY_DENSITY_SCALES.get(quality_tier_idx, 1.0))
	return maxi(int(ceil(float(slots.size()) * scale_f)), 1) if not slots.is_empty() else 0


func register_entity(
	entity_id: String,
	species_spec: Dictionary,
	loco_state: WildlifeLocomotionController.LocomotionState,
	needs_state: WildlifeNeedsController.AnimalNeedsState
) -> EcoSlot:
	var sl := EcoSlot.new()
	sl.id = entity_id
	sl.species_spec = species_spec
	sl.loco = loco_state
	sl.needs = needs_state
	sl.phase_offset = slots.size() % 8
	slots.append(sl)
	return sl


func compute_tier(pos: Vector3, viewer_pos: Vector3) -> EcoTier:
	var d: float = pos.distance_to(viewer_pos)
	if d <= DIST_ACTIVE_M:
		return EcoTier.ACTIVE
	if d <= DIST_MID_M:
		return EcoTier.MID
	if d <= DIST_FAR_M:
		return EcoTier.FAR
	return EcoTier.DORMANT


func step_all(delta_s: float, viewer_pos: Vector3, weather_id: String = "clear_day") -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	frame_counter += 1
	var cap: int = get_active_density_cap()
	var exec_now: int = 0
	var skip_now: int = 0
	var dormant_now: int = 0

	for idx: int in range(slots.size()):
		var sl: EcoSlot = slots[idx]
		if idx >= cap:
			sl.last_tier = EcoTier.DORMANT
			dormant_now += 1
			ticks_skipped += 1
			skip_now += 1
			continue

		var tier: EcoTier = compute_tier(sl.loco.position, viewer_pos)
		sl.last_tier = tier
		if tier == EcoTier.DORMANT:
			dormant_now += 1
			ticks_skipped += 1
			skip_now += 1
			continue

		sl.pending_dt += delta_s
		var interval: int = TIER_INTERVALS[int(tier)]
		if interval <= 1 or ((frame_counter + sl.phase_offset) % interval == 0):
			var dt_accum: float = sl.pending_dt
			sl.pending_dt = 0.0
			var n_res: Dictionary = WildlifeNeedsController.step_needs(sl.needs, sl.loco.position, dt_accum, weather_id)
			var tgt: Vector3 = n_res.get("target_pos", sl.loco.position) as Vector3
			var urg: float = float(n_res.get("urgency", 0.2))
			var lclass: String = str(sl.species_spec.get("locomotion", "QUADRUPED"))
			if lclass == "FLYING":
				WildlifeLocomotionController.step_avian(sl.loco, sl.species_spec, tgt, urg, dt_accum)
			elif lclass == "SWIMMING":
				WildlifeLocomotionController.step_aquatic(sl.loco, sl.species_spec, tgt, urg, dt_accum)
			else:
				WildlifeLocomotionController.step_quadruped(sl.loco, sl.species_spec, tgt, urg, dt_accum)
			sl.exec_count += 1
			ticks_executed += 1
			exec_now += 1
		else:
			ticks_skipped += 1
			skip_now += 1

	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) * 0.001
	total_step_ms += elapsed_ms
	max_step_ms = maxf(max_step_ms, elapsed_ms)
	step_calls += 1

	return {
		"executed": exec_now,
		"skipped": skip_now,
		"dormant": dormant_now,
		"step_ms": snappedf(elapsed_ms, 0.001),
	}


func get_telemetry() -> Dictionary:
	var total: int = ticks_executed + ticks_skipped
	var skip_pct: float = (float(ticks_skipped) / float(total)) * 100.0 if total > 0 else 0.0
	var avg_ms: float = total_step_ms / maxf(float(step_calls), 1.0)
	return {
		"entity_count": slots.size(),
		"active_density_cap": get_active_density_cap(),
		"ticks_executed": ticks_executed,
		"ticks_skipped": ticks_skipped,
		"skip_ratio_pct": snappedf(skip_pct, 0.1),
		"avg_step_ms": snappedf(avg_ms, 0.001),
		"max_step_ms": snappedf(max_step_ms, 0.001),
	}
