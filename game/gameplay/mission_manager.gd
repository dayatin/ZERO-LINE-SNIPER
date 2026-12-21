class_name MissionManager
extends Node

## Runtime Mission Execution, Objective Dependency Graph & Dynamic Outcome Evaluator (Stage 6.1).
## Evaluates primary, optional secondary, bonus, and fail-trigger objectives strictly from
## real EventBus gameplay events without soft-locks when optional goals fail.

enum MissionState {
	IDLE = 0,
	BRIEFING = 1,
	ACTIVE = 2,
	EXFIL_READY = 3,
	COMPLETED = 4,
	FAILED = 5,
	ABORTED = 6,
}

enum ObjectiveStatus {
	LOCKED = 0,
	ACTIVE = 1,
	COMPLETED = 2,
	FAILED = 3,
	CANCELLED = 4,
}

const STATE_NAMES := ["IDLE", "BRIEFING", "ACTIVE", "EXFIL_READY", "COMPLETED", "FAILED", "ABORTED"]
const OBJ_STATUS_NAMES := ["LOCKED", "ACTIVE", "COMPLETED", "FAILED", "CANCELLED"]

class ObjectiveRuntime extends RefCounted:
	var spec: ObjectiveSpec = null
	var status: ObjectiveStatus = ObjectiveStatus.ACTIVE
	var progress: int = 0
	var hold_elapsed_s: float = 0.0
	var completed_at_s: float = -1.0

var auto_listen_events: bool = true
var active_mission: MissionSpec = null
var current_state: MissionState = MissionState.IDLE
var objective_states: Array[ObjectiveRuntime] = []
var objective_map: Dictionary = {}

var elapsed_s: float = 0.0
var combat_alerts_triggered: int = 0
var shots_fired: int = 0
var headshots_count: int = 0
var operational_mode: String = "campaign"
var difficulty_tier: int = DifficultyProfile.Tier.VETERAN
var survival_modifier: SurvivalOpsModifier = null
var last_outcome: Dictionary = {}
var active_phase_id: String = ""
var active_phase_index: int = -1
var completed_phase_ids: PackedStringArray = PackedStringArray()
var active_branch_ids: PackedStringArray = PackedStringArray()
var triggered_checkpoint_ids: PackedStringArray = PackedStringArray()
var branch_consequence_flags: PackedStringArray = PackedStringArray()
var _level_ref_cache: Node = null
var _apply_world_env_cache: bool = false


func _ready() -> void:
	if auto_listen_events and EventBus != null:
		if not EventBus.hit_zone_damaged.is_connected(_on_hit_zone_damaged):
			EventBus.hit_zone_damaged.connect(_on_hit_zone_damaged)
		if not EventBus.world_interaction_triggered.is_connected(_on_world_interaction_triggered):
			EventBus.world_interaction_triggered.connect(_on_world_interaction_triggered)
		if not EventBus.ai_eliminated.is_connected(_on_ai_eliminated):
			EventBus.ai_eliminated.connect(_on_ai_eliminated)
		if not EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.connect(_on_ai_state_changed)
		if not EventBus.weapon_fired.is_connected(_on_weapon_fired):
			EventBus.weapon_fired.connect(_on_weapon_fired)
		if not EventBus.recon_target_surveilled.is_connected(_on_recon_target_surveilled):
			EventBus.recon_target_surveilled.connect(_on_recon_target_surveilled)
		if not EventBus.intel_extracted.is_connected(_on_intel_extracted):
			EventBus.intel_extracted.connect(_on_intel_extracted)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.hit_zone_damaged.is_connected(_on_hit_zone_damaged):
			EventBus.hit_zone_damaged.disconnect(_on_hit_zone_damaged)
		if EventBus.world_interaction_triggered.is_connected(_on_world_interaction_triggered):
			EventBus.world_interaction_triggered.disconnect(_on_world_interaction_triggered)
		if EventBus.ai_eliminated.is_connected(_on_ai_eliminated):
			EventBus.ai_eliminated.disconnect(_on_ai_eliminated)
		if EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.disconnect(_on_ai_state_changed)
		if EventBus.weapon_fired.is_connected(_on_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_weapon_fired)
		if EventBus.recon_target_surveilled.is_connected(_on_recon_target_surveilled):
			EventBus.recon_target_surveilled.disconnect(_on_recon_target_surveilled)
		if EventBus.intel_extracted.is_connected(_on_intel_extracted):
			EventBus.intel_extracted.disconnect(_on_intel_extracted)


func start_mission(
	spec: MissionSpec,
	apply_world_env: bool = false,
	level_ref: Node = null,
	p_mode: String = "campaign",
	p_survival: SurvivalOpsModifier = null
) -> bool:
	if spec == null or not spec.validate().is_empty():
		return false

	active_mission = spec
	operational_mode = p_mode
	survival_modifier = p_survival
	_level_ref_cache = level_ref
	_apply_world_env_cache = apply_world_env
	objective_states.clear()
	objective_map.clear()
	elapsed_s = 0.0
	combat_alerts_triggered = 0
	shots_fired = 0
	headshots_count = 0
	last_outcome.clear()
	active_phase_id = ""
	active_phase_index = -1
	completed_phase_ids = PackedStringArray()
	active_branch_ids = PackedStringArray()
	triggered_checkpoint_ids = PackedStringArray()
	branch_consequence_flags = PackedStringArray()

	if not spec.phases.is_empty():
		active_phase_index = 0
		active_phase_id = str(spec.phases[0].get("id", "")).strip_edges()

	for o_spec: ObjectiveSpec in spec.objectives:
		var rt := ObjectiveRuntime.new()
		rt.spec = o_spec
		var phase_locked: bool = not o_spec.phase_id.is_empty() and o_spec.phase_id != active_phase_id
		var branch_locked: bool = not o_spec.branch_id.is_empty()
		var has_deps: bool = not o_spec.unlocks_on_objectives.is_empty() or o_spec.kind == ObjectiveSpec.Kind.REACH_EXFIL
		rt.status = ObjectiveStatus.LOCKED if (has_deps or phase_locked or branch_locked) else ObjectiveStatus.ACTIVE
		objective_states.append(rt)
		objective_map[o_spec.id] = rt

	_set_state(MissionState.ACTIVE)
	if not spec.phases.is_empty():
		var ph0_title: String = str(spec.phases[0].get("title", active_phase_id))
		if EventBus != null:
			EventBus.mission_phase_changed.emit(spec.id, "", active_phase_id, ph0_title)
		_evaluate_branches("on_phase_entered", active_phase_id)
	_refresh_dependencies()

	if apply_world_env and level_ref != null and level_ref.atmosphere_controller != null:
		level_ref.atmosphere_controller.transition_weather(spec.weather_id, 0.0)
		level_ref.atmosphere_controller.set_time_of_day(spec.time_of_day_hours)
	return true


func abort_mission(reason: String = "player_aborted") -> Dictionary:
	if current_state in [MissionState.COMPLETED, MissionState.FAILED, MissionState.ABORTED, MissionState.IDLE]:
		return last_outcome
	_set_state(MissionState.ABORTED)
	return _finalize_outcome("ABORTED", reason)


func fail_mission(reason: String = "player_kia") -> Dictionary:
	if current_state in [MissionState.COMPLETED, MissionState.FAILED, MissionState.ABORTED, MissionState.IDLE]:
		return last_outcome
	_set_state(MissionState.FAILED)
	return _finalize_outcome("FAILED", reason)


func set_difficulty_tier(tier: int) -> void:
	difficulty_tier = clampi(tier, DifficultyProfile.Tier.MARKSMAN, DifficultyProfile.Tier.REALISM)


func get_remaining_time_s() -> float:
	if active_mission == null or active_mission.time_limit_s <= 0.0:
		return -1.0
	return maxf(active_mission.time_limit_s - elapsed_s, 0.0)


func step_mission(delta_s: float, actor_pos: Vector3, has_actor_pos: bool = true) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	elapsed_s += delta_s
	if active_mission != null and active_mission.time_limit_s > 0.0 and elapsed_s >= active_mission.time_limit_s:
		fail_mission("contract_time_expired")
		return
	if not has_actor_pos or active_mission == null:
		return

	# Evaluate active HOLD_VANTAGE objectives
	for rt: ObjectiveRuntime in objective_states:
		if rt.status != ObjectiveStatus.ACTIVE or rt.spec.kind != ObjectiveSpec.Kind.HOLD_VANTAGE:
			continue
		var v_dist: float = Vector2(actor_pos.x - rt.spec.world_pos.x, actor_pos.z - rt.spec.world_pos.z).length()
		if v_dist <= rt.spec.zone_radius_m:
			rt.hold_elapsed_s += delta_s
			if rt.hold_elapsed_s >= rt.spec.hold_duration_s:
				_mark_objective_completed(rt)
				_refresh_dependencies()
				if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
					return

	# Evaluate spatial checkpoints
	for cp: Dictionary in active_mission.checkpoints:
		var cp_id: String = str(cp.get("id", "")).strip_edges()
		if cp_id.is_empty() or (cp_id in triggered_checkpoint_ids):
			continue
		if not str(cp.get("trigger_on_objective", "")).strip_edges().is_empty():
			continue
		var cp_phase: String = str(cp.get("phase_id", "")).strip_edges()
		if not cp_phase.is_empty() and cp_phase != active_phase_id:
			continue
		var cp_pos: Vector3 = MissionSpec._parse_vec3(cp.get("world_pos", null), Vector3.ZERO)
		var cp_rad: float = maxf(float(cp.get("radius_m", 6.0)), 1.0)
		if Vector2(actor_pos.x - cp_pos.x, actor_pos.z - cp_pos.z).length() <= cp_rad:
			triggered_checkpoint_ids.append(cp_id)
			if EventBus != null:
				EventBus.mission_checkpoint_reached.emit(active_mission.id, cp_id, cp_pos)

	var exfil_rt: ObjectiveRuntime = _find_active_exfil()
	if exfil_rt != null:
		var tgt: Vector3 = exfil_rt.spec.world_pos if exfil_rt.spec.world_pos != Vector3.ZERO else active_mission.exfil_pos
		var rad: float = exfil_rt.spec.zone_radius_m if exfil_rt.spec.zone_radius_m > 0.0 else active_mission.exfil_radius_m
		var flat_dist: float = Vector2(actor_pos.x - tgt.x, actor_pos.z - tgt.z).length()
		if flat_dist <= rad:
			_mark_objective_completed(exfil_rt)
			_complete_mission()


func get_objective_status(obj_id: String) -> ObjectiveStatus:
	var rt: ObjectiveRuntime = objective_map.get(obj_id, null) as ObjectiveRuntime
	return rt.status if rt != null else ObjectiveStatus.LOCKED


func get_active_phase_id() -> String:
	return active_phase_id


func is_branch_active(branch_id: String) -> bool:
	return branch_id in active_branch_ids


func export_checkpoint_state() -> Dictionary:
	var obj_prog: Dictionary = {}
	for rt: ObjectiveRuntime in objective_states:
		obj_prog[rt.spec.id] = {
			"status": int(rt.status),
			"progress": rt.progress,
			"hold_elapsed_s": snappedf(rt.hold_elapsed_s, 0.01),
			"completed_at_s": snappedf(rt.completed_at_s, 0.01),
		}
	return {
		"mission_id": active_mission.id if active_mission != null else "",
		"mission_state": int(current_state),
		"elapsed_s": snappedf(elapsed_s, 0.01),
		"combat_alerts": combat_alerts_triggered,
		"shots_fired": shots_fired,
		"headshots": headshots_count,
		"active_phase_id": active_phase_id,
		"active_phase_index": active_phase_index,
		"completed_phases": Array(completed_phase_ids),
		"active_branches": Array(active_branch_ids),
		"triggered_checkpoints": Array(triggered_checkpoint_ids),
		"branch_consequence_flags": Array(branch_consequence_flags),
		"objectives": obj_prog,
	}


func restore_from_checkpoint(data: Dictionary) -> bool:
	if active_mission == null:
		return false
	var cp_mid: String = str(data.get("mission_id", "")).strip_edges()
	if not cp_mid.is_empty() and cp_mid != active_mission.id:
		return false

	elapsed_s = maxf(float(data.get("elapsed_s", 0.0)), 0.0)
	combat_alerts_triggered = maxi(int(data.get("combat_alerts", 0)), 0)
	shots_fired = maxi(int(data.get("shots_fired", 0)), 0)
	headshots_count = maxi(int(data.get("headshots", 0)), 0)
	active_phase_id = str(data.get("active_phase_id", active_phase_id))
	active_phase_index = int(data.get("active_phase_index", active_phase_index))

	completed_phase_ids = PackedStringArray()
	for p: Variant in (data.get("completed_phases", []) as Array):
		completed_phase_ids.append(str(p))

	active_branch_ids = PackedStringArray()
	for b: Variant in (data.get("active_branches", []) as Array):
		active_branch_ids.append(str(b))

	triggered_checkpoint_ids = PackedStringArray()
	for cp: Variant in (data.get("triggered_checkpoints", []) as Array):
		triggered_checkpoint_ids.append(str(cp))

	branch_consequence_flags = PackedStringArray()
	for bf: Variant in (data.get("branch_consequence_flags", []) as Array):
		branch_consequence_flags.append(str(bf))

	var obj_dict: Variant = data.get("objectives", {})
	if obj_dict is Dictionary:
		var od := obj_dict as Dictionary
		for rt: ObjectiveRuntime in objective_states:
			if od.has(rt.spec.id) and od[rt.spec.id] is Dictionary:
				var entry := od[rt.spec.id] as Dictionary
				rt.status = clampi(int(entry.get("status", int(rt.status))), 0, int(ObjectiveStatus.CANCELLED)) as ObjectiveStatus
				rt.progress = maxi(int(entry.get("progress", 0)), 0)
				rt.hold_elapsed_s = maxf(float(entry.get("hold_elapsed_s", 0.0)), 0.0)
				rt.completed_at_s = float(entry.get("completed_at_s", -1.0))
				_emit_objective_update(rt)

	var restored_state: int = int(data.get("mission_state", int(MissionState.ACTIVE)))
	if restored_state != int(MissionState.EXFIL_READY):
		restored_state = int(MissionState.ACTIVE)
	_set_state(restored_state as MissionState)
	return true


func fail_objective(obj_id: String, reason: String = "failed") -> void:
	var rt: ObjectiveRuntime = objective_map.get(obj_id, null) as ObjectiveRuntime
	if rt == null or rt.status in [ObjectiveStatus.COMPLETED, ObjectiveStatus.FAILED, ObjectiveStatus.CANCELLED]:
		return
	rt.status = ObjectiveStatus.FAILED
	_emit_objective_update(rt)
	var recovery_branches: int = _evaluate_branches("on_objective_failed", obj_id)
	if rt.spec.priority == ObjectiveSpec.Priority.FAIL_IF_TRIGGERED:
		_set_state(MissionState.FAILED)
		_finalize_outcome("FAILED", reason)
	elif rt.spec.priority == ObjectiveSpec.Priority.PRIMARY and recovery_branches == 0:
		_set_state(MissionState.FAILED)
		_finalize_outcome("FAILED", reason)


func _is_objective_applicable(rt: ObjectiveRuntime) -> bool:
	if rt.status == ObjectiveStatus.CANCELLED:
		return false
	if not rt.spec.branch_id.is_empty() and not (rt.spec.branch_id in active_branch_ids):
		return false
	return true


func _enter_phase(next_idx: int) -> void:
	if active_mission == null or next_idx < 0 or next_idx >= active_mission.phases.size():
		return
	var prev_id: String = active_phase_id
	if not prev_id.is_empty() and not (prev_id in completed_phase_ids):
		completed_phase_ids.append(prev_id)
	active_phase_index = next_idx
	var ph: Dictionary = active_mission.phases[next_idx]
	active_phase_id = str(ph.get("id", "")).strip_edges()
	var ph_title: String = str(ph.get("title", active_phase_id))
	if EventBus != null:
		EventBus.mission_phase_changed.emit(active_mission.id, prev_id, active_phase_id, ph_title)
	if _apply_world_env_cache and _level_ref_cache != null and _level_ref_cache.atmosphere_controller != null:
		var ph_weather: String = str(ph.get("weather_id", "")).strip_edges()
		if not ph_weather.is_empty():
			_level_ref_cache.atmosphere_controller.transition_weather(ph_weather, 2.0)
		if ph.has("time_of_day_hours"):
			_level_ref_cache.atmosphere_controller.set_time_of_day(float(ph.get("time_of_day_hours", active_mission.time_of_day_hours)))
	if bool(ph.get("auto_checkpoint", false)):
		var auto_cp_id: String = "phase_cp_" + active_phase_id
		if not (auto_cp_id in triggered_checkpoint_ids):
			triggered_checkpoint_ids.append(auto_cp_id)
			if EventBus != null:
				EventBus.mission_checkpoint_reached.emit(active_mission.id, auto_cp_id, active_mission.insertion_pos)
	_evaluate_branches("on_phase_entered", active_phase_id)


func _evaluate_branches(trigger_kind: String, trigger_key: String) -> int:
	if active_mission == null or active_mission.branches.is_empty():
		return 0
	var activated_count: int = 0
	for br: Dictionary in active_mission.branches:
		var bid: String = str(br.get("id", "")).strip_edges()
		if bid.is_empty() or (bid in active_branch_ids):
			continue
		if str(br.get("trigger_kind", "")).strip_edges().to_lower() != trigger_kind:
			continue
		var br_key: String = str(br.get("trigger_key", "")).strip_edges()
		if not br_key.is_empty() and br_key != "*" and br_key != trigger_key:
			continue
		active_branch_ids.append(bid)
		activated_count += 1
		var cflag: String = str(br.get("consequence_flag", "")).strip_edges()
		if not cflag.is_empty() and not (cflag in branch_consequence_flags):
			branch_consequence_flags.append(cflag)
		var cancels: Variant = br.get("cancel_objectives", [])
		if cancels is Array:
			for cid: Variant in cancels as Array:
				var c_rt: ObjectiveRuntime = objective_map.get(str(cid).strip_edges(), null) as ObjectiveRuntime
				if c_rt != null and not (c_rt.status in [ObjectiveStatus.COMPLETED, ObjectiveStatus.CANCELLED]):
					c_rt.status = ObjectiveStatus.CANCELLED
					_emit_objective_update(c_rt)
		if EventBus != null:
			EventBus.mission_branch_activated.emit(active_mission.id, bid, "%s:%s" % [trigger_kind, trigger_key])
	if activated_count > 0:
		_refresh_dependencies()
	return activated_count


func _check_phase_advancement() -> bool:
	if active_mission == null or active_phase_index < 0 or active_phase_index + 1 >= active_mission.phases.size():
		return false
	var phase_primaries: int = 0
	for rt: ObjectiveRuntime in objective_states:
		if rt.spec.phase_id != active_phase_id or not _is_objective_applicable(rt):
			continue
		if rt.spec.priority == ObjectiveSpec.Priority.PRIMARY:
			phase_primaries += 1
			if rt.status != ObjectiveStatus.COMPLETED:
				return false
	if phase_primaries == 0:
		return false
	_enter_phase(active_phase_index + 1)
	return true


func _find_active_exfil() -> ObjectiveRuntime:
	for rt: ObjectiveRuntime in objective_states:
		if rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL and rt.status == ObjectiveStatus.ACTIVE:
			return rt
	return null


func _refresh_dependencies() -> void:
	if current_state in [MissionState.COMPLETED, MissionState.FAILED, MissionState.ABORTED]:
		return

	_check_phase_advancement()

	var exfil_unlocked_now: bool = false
	for rt: ObjectiveRuntime in objective_states:
		if rt.status != ObjectiveStatus.LOCKED:
			continue
		if not rt.spec.phase_id.is_empty() and rt.spec.phase_id != active_phase_id and not (rt.spec.phase_id in completed_phase_ids):
			continue
		if not rt.spec.branch_id.is_empty() and not (rt.spec.branch_id in active_branch_ids):
			continue
		var deps_met: bool = true
		if not rt.spec.unlocks_on_objectives.is_empty():
			for dep_id: String in rt.spec.unlocks_on_objectives:
				var dep_rt: ObjectiveRuntime = objective_map.get(dep_id, null) as ObjectiveRuntime
				if dep_rt == null or not (dep_rt.status in [ObjectiveStatus.COMPLETED, ObjectiveStatus.CANCELLED]):
					deps_met = false
					break
		elif rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL:
			for other_rt: ObjectiveRuntime in objective_states:
				if other_rt != rt and _is_objective_applicable(other_rt) and other_rt.spec.priority == ObjectiveSpec.Priority.PRIMARY and other_rt.status != ObjectiveStatus.COMPLETED:
					deps_met = false
					break
		if deps_met:
			rt.status = ObjectiveStatus.ACTIVE
			_emit_objective_update(rt)
			if rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL:
				exfil_unlocked_now = true

	if exfil_unlocked_now and current_state == MissionState.ACTIVE:
		_set_state(MissionState.EXFIL_READY)
	elif _all_primaries_completed() and current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]:
		_complete_mission()


func _all_primaries_completed() -> bool:
	var applicable_primaries: int = 0
	for rt: ObjectiveRuntime in objective_states:
		if not _is_objective_applicable(rt):
			continue
		if rt.spec.priority == ObjectiveSpec.Priority.PRIMARY:
			applicable_primaries += 1
			if rt.status != ObjectiveStatus.COMPLETED:
				return false
	return applicable_primaries > 0


func _complete_mission() -> void:
	for rt: ObjectiveRuntime in objective_states:
		if rt.spec.kind == ObjectiveSpec.Kind.STEALTH_GHOST and rt.status == ObjectiveStatus.ACTIVE:
			_mark_objective_completed(rt)
	_set_state(MissionState.COMPLETED)
	_finalize_outcome("COMPLETED", "objectives_complete")


func _mark_objective_completed(rt: ObjectiveRuntime) -> void:
	rt.progress = rt.spec.required_count
	rt.status = ObjectiveStatus.COMPLETED
	rt.completed_at_s = snappedf(elapsed_s, 0.01)
	_emit_objective_update(rt)
	if active_mission != null:
		for cp: Dictionary in active_mission.checkpoints:
			var cp_id: String = str(cp.get("id", "")).strip_edges()
			if cp_id.is_empty() or (cp_id in triggered_checkpoint_ids):
				continue
			if str(cp.get("trigger_on_objective", "")).strip_edges() == rt.spec.id:
				triggered_checkpoint_ids.append(cp_id)
				if EventBus != null:
					var cp_pos: Vector3 = MissionSpec._parse_vec3(cp.get("world_pos", null), rt.spec.world_pos)
					EventBus.mission_checkpoint_reached.emit(active_mission.id, cp_id, cp_pos)
	_evaluate_branches("on_objective_completed", rt.spec.id)


func _advance_progress(rt: ObjectiveRuntime) -> void:
	if rt.status != ObjectiveStatus.ACTIVE:
		return
	rt.progress = mini(rt.progress + 1, rt.spec.required_count)
	if rt.progress >= rt.spec.required_count:
		_mark_objective_completed(rt)
		_refresh_dependencies()
	else:
		_emit_objective_update(rt)


func _finalize_outcome(outcome_status: String, reason: String) -> Dictionary:
	var flags := PackedStringArray()
	var sec_total: int = 0
	var sec_done: int = 0
	var ghost_ok: bool = false

	for rt: ObjectiveRuntime in objective_states:
		if rt.status == ObjectiveStatus.COMPLETED and not rt.spec.consequence_flag.is_empty():
			flags.append(rt.spec.consequence_flag)
		if rt.spec.priority == ObjectiveSpec.Priority.SECONDARY:
			sec_total += 1
			if rt.status == ObjectiveStatus.COMPLETED:
				sec_done += 1
		if rt.spec.kind == ObjectiveSpec.Kind.STEALTH_GHOST and rt.status == ObjectiveStatus.COMPLETED:
			ghost_ok = true

	var grade: String = "F"
	if outcome_status == "COMPLETED":
		if ghost_ok and sec_done == sec_total:
			grade = "S"
		elif ghost_ok or sec_done == sec_total:
			grade = "A"
		else:
			grade = "B"

	for bflag: String in branch_consequence_flags:
		if not (bflag in flags):
			flags.append(bflag)

	var diff_spec: Dictionary = DifficultyProfile.get_spec(difficulty_tier)
	last_outcome = {
		"mission_id": active_mission.id if active_mission != null else "",
		"mission_kind": active_mission.mission_kind if active_mission != null else "campaign",
		"region_id": active_mission.region_id if active_mission != null else "",
		"operational_mode": operational_mode,
		"difficulty_tier": difficulty_tier,
		"difficulty_id": str(diff_spec.get("id", "veteran")),
		"difficulty_label": str(diff_spec.get("label", "Veteran (Standard)")),
		"xp_multiplier": float(diff_spec.get("xp_multiplier", 1.0)),
		"survival_mode": survival_modifier != null and survival_modifier.enabled,
		"status": outcome_status,
		"reason": reason,
		"grade": grade,
		"elapsed_s": snappedf(elapsed_s, 0.01),
		"stealth_ghost": ghost_ok,
		"combat_alerts": combat_alerts_triggered,
		"shots_fired": shots_fired,
		"headshots": headshots_count,
		"secondary_completed": sec_done,
		"secondary_total": sec_total,
		"consequence_flags": flags,
		"active_phase_id": active_phase_id,
		"completed_phases": completed_phase_ids,
		"active_branches": active_branch_ids,
		"triggered_checkpoints": triggered_checkpoint_ids,
	}
	if EventBus != null and active_mission != null:
		EventBus.mission_outcome_recorded.emit(active_mission.id, last_outcome)
	return last_outcome


func _set_state(new_st: MissionState) -> void:
	if new_st == current_state:
		return
	var prev_str: String = STATE_NAMES[int(current_state)]
	current_state = new_st
	if EventBus != null and active_mission != null:
		EventBus.mission_state_changed.emit(active_mission.id, prev_str, STATE_NAMES[int(new_st)])


func _emit_objective_update(rt: ObjectiveRuntime) -> void:
	if EventBus != null and active_mission != null:
		EventBus.mission_objective_updated.emit(
			active_mission.id, rt.spec.id, OBJ_STATUS_NAMES[int(rt.status)], rt.progress, rt.spec.required_count
		)


func _on_hit_zone_damaged(target_name: String, _zone_name: String, _damage: float, _ad: bool, hp_left: float) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]) or hp_left > 0.0:
		return
	for rt: ObjectiveRuntime in objective_states:
		if rt.status == ObjectiveStatus.ACTIVE and rt.spec.kind == ObjectiveSpec.Kind.DESTROY_HITZONE and rt.spec.target_key == target_name:
			_advance_progress(rt)


func _on_world_interaction_triggered(target_name: String, _new_state: bool) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	for rt: ObjectiveRuntime in objective_states:
		if rt.status == ObjectiveStatus.ACTIVE and rt.spec.kind == ObjectiveSpec.Kind.INTERACT_OBJECT and rt.spec.target_key == target_name:
			_advance_progress(rt)


func _on_ai_eliminated(npc_id: String, is_headshot: bool, _world_pos: Vector3) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	if is_headshot:
		headshots_count += 1
	for rt: ObjectiveRuntime in objective_states:
		if rt.status != ObjectiveStatus.ACTIVE or rt.spec.kind != ObjectiveSpec.Kind.ELIMINATE_TARGET:
			continue
		if rt.spec.target_key == npc_id or rt.spec.target_key == "*":
			if rt.spec.require_headshot and not is_headshot:
				continue
			_advance_progress(rt)


func _on_ai_state_changed(_npc_id: String, _prev_state: String, new_state: String, _reason: String) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	if new_state == "Combat":
		combat_alerts_triggered += 1
		_evaluate_branches("on_combat_alert", "Combat")
	for rt: ObjectiveRuntime in objective_states:
		if rt.status != ObjectiveStatus.ACTIVE:
			continue
		if rt.spec.kind == ObjectiveSpec.Kind.STEALTH_GHOST and new_state == rt.spec.target_key:
			fail_objective(rt.spec.id, "stealth_compromised")
		elif rt.spec.priority == ObjectiveSpec.Priority.FAIL_IF_TRIGGERED and new_state == rt.spec.target_key:
			fail_objective(rt.spec.id, "fail_condition_triggered")


func _on_weapon_fired(_weapon_id: String, _ammo_id: String, _shot_count: int) -> void:
	if current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]:
		shots_fired += 1


func _on_recon_target_surveilled(target_key: String, _source: String, _world_pos: Vector3) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	for rt: ObjectiveRuntime in objective_states:
		if rt.status == ObjectiveStatus.ACTIVE and rt.spec.kind == ObjectiveSpec.Kind.RECON_SURVEIL:
			if rt.spec.target_key == target_key or rt.spec.target_key == "*":
				_advance_progress(rt)


func _on_intel_extracted(intel_key: String, _world_pos: Vector3) -> void:
	if not (current_state in [MissionState.ACTIVE, MissionState.EXFIL_READY]):
		return
	for rt: ObjectiveRuntime in objective_states:
		if rt.status == ObjectiveStatus.ACTIVE and rt.spec.kind == ObjectiveSpec.Kind.EXTRACT_INTEL:
			if rt.spec.target_key == intel_key or rt.spec.target_key == "*":
				_advance_progress(rt)
