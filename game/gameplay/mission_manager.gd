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
}

const STATE_NAMES := ["IDLE", "BRIEFING", "ACTIVE", "EXFIL_READY", "COMPLETED", "FAILED", "ABORTED"]
const OBJ_STATUS_NAMES := ["LOCKED", "ACTIVE", "COMPLETED", "FAILED"]

class ObjectiveRuntime extends RefCounted:
	var spec: ObjectiveSpec = null
	var status: ObjectiveStatus = ObjectiveStatus.ACTIVE
	var progress: int = 0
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


func start_mission(
	spec: MissionSpec,
	apply_world_env: bool = false,
	level_ref: BorealOutpostLevel = null,
	p_mode: String = "campaign",
	p_survival: SurvivalOpsModifier = null
) -> bool:
	if spec == null or not spec.validate().is_empty():
		return false

	active_mission = spec
	operational_mode = p_mode
	survival_modifier = p_survival
	objective_states.clear()
	objective_map.clear()
	elapsed_s = 0.0
	combat_alerts_triggered = 0
	shots_fired = 0
	headshots_count = 0
	last_outcome.clear()

	for o_spec: ObjectiveSpec in spec.objectives:
		var rt := ObjectiveRuntime.new()
		rt.spec = o_spec
		var has_deps: bool = not o_spec.unlocks_on_objectives.is_empty() or o_spec.kind == ObjectiveSpec.Kind.REACH_EXFIL
		rt.status = ObjectiveStatus.LOCKED if has_deps else ObjectiveStatus.ACTIVE
		objective_states.append(rt)
		objective_map[o_spec.id] = rt

	_set_state(MissionState.ACTIVE)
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


func fail_objective(obj_id: String, reason: String = "failed") -> void:
	var rt: ObjectiveRuntime = objective_map.get(obj_id, null) as ObjectiveRuntime
	if rt == null or rt.status in [ObjectiveStatus.COMPLETED, ObjectiveStatus.FAILED]:
		return
	rt.status = ObjectiveStatus.FAILED
	_emit_objective_update(rt)
	if rt.spec.priority == ObjectiveSpec.Priority.PRIMARY or rt.spec.priority == ObjectiveSpec.Priority.FAIL_IF_TRIGGERED:
		_set_state(MissionState.FAILED)
		_finalize_outcome("FAILED", reason)


func _find_active_exfil() -> ObjectiveRuntime:
	for rt: ObjectiveRuntime in objective_states:
		if rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL and rt.status == ObjectiveStatus.ACTIVE:
			return rt
	return null


func _refresh_dependencies() -> void:
	if current_state in [MissionState.COMPLETED, MissionState.FAILED, MissionState.ABORTED]:
		return

	var exfil_unlocked_now: bool = false
	for rt: ObjectiveRuntime in objective_states:
		if rt.status != ObjectiveStatus.LOCKED:
			continue
		var deps_met: bool = true
		if not rt.spec.unlocks_on_objectives.is_empty():
			for dep_id: String in rt.spec.unlocks_on_objectives:
				var dep_rt: ObjectiveRuntime = objective_map.get(dep_id, null) as ObjectiveRuntime
				if dep_rt == null or dep_rt.status != ObjectiveStatus.COMPLETED:
					deps_met = false
					break
		elif rt.spec.kind == ObjectiveSpec.Kind.REACH_EXFIL:
			for other_rt: ObjectiveRuntime in objective_states:
				if other_rt != rt and other_rt.spec.priority == ObjectiveSpec.Priority.PRIMARY and other_rt.status != ObjectiveStatus.COMPLETED:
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
	for rt: ObjectiveRuntime in objective_states:
		if rt.spec.priority == ObjectiveSpec.Priority.PRIMARY and rt.status != ObjectiveStatus.COMPLETED:
			return false
	return not objective_states.is_empty()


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
