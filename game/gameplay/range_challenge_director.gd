class_name RangeChallengeDirector
extends Node

## Competitive Proving Ground Ballistic Training & Challenge Scoring Director (Stage 9.2).
## Tracks timed drills, sequential steel target progression, exact extreme-spread MOA
## group sizing, Gold/Silver/Bronze awards, and SHA-256 personal best persistence.

enum DrillState {
	IDLE = 0,
	ACTIVE = 1,
	COMPLETED = 2,
	FAILED = 3,
}

const STATE_NAMES := ["IDLE", "ACTIVE", "COMPLETED", "FAILED"]
const SAVE_SLOT := "range_challenges"

var drills: Dictionary = {}
var personal_bests: Dictionary = {}
var storage: StorageAdapter = null
var auto_listen_events: bool = true

var state: DrillState = DrillState.IDLE
var active_drill: ChallengeSpec = null
var step_idx: int = 0
var elapsed_s: float = 0.0
var shots_fired: int = 0
var hits_recorded: Array[Dictionary] = []
var target_centers: Dictionary = {}
var last_summary: Dictionary = {}


func _ready() -> void:
	load_drills()
	if auto_listen_events and EventBus != null:
		if not EventBus.weapon_fired.is_connected(_on_weapon_fired):
			EventBus.weapon_fired.connect(_on_weapon_fired)
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.weapon_fired.is_connected(_on_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_weapon_fired)
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)


func load_drills(path: String = ChallengeSpec.DEFAULT_DRILLS_PATH) -> int:
	drills = ChallengeSpec.load_drills(path)
	return drills.size()


func bind_storage(p_storage: StorageAdapter) -> void:
	storage = p_storage
	if storage != null:
		var res: Dictionary = storage.load_slot(SAVE_SLOT)
		if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
			personal_bests = (res["data"] as Dictionary).duplicate(true)


func register_target_center(target_name: String, center_pos: Vector3) -> void:
	target_centers[target_name] = center_pos


func bind_proving_ground(pg: ProvingGroundLevel) -> void:
	target_centers.clear()
	if pg == null:
		return
	for t: Node3D in pg.placed_targets:
		if is_instance_valid(t):
			var cpos: Vector3 = (t.global_position if t.is_inside_tree() else t.position) + Vector3(0.0, 1.0, 0.0)
			target_centers[t.name] = cpos


func list_drill_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for k: Variant in drills.keys():
		ids.append(str(k))
	ids.sort()
	return ids


func start_drill(drill_id: String) -> bool:
	if drills.is_empty():
		load_drills()
	var spec := drills.get(drill_id, null) as ChallengeSpec
	if spec == null or spec.target_sequence.is_empty():
		return false
	active_drill = spec
	state = DrillState.ACTIVE
	step_idx = 0
	elapsed_s = 0.0
	shots_fired = 0
	hits_recorded.clear()
	last_summary.clear()
	if EventBus != null:
		EventBus.challenge_updated.emit(active_drill.id, STATE_NAMES[int(state)], 0.0, "ACTIVE")
	return true


func step_drill(delta_s: float) -> void:
	if state != DrillState.ACTIVE or active_drill == null:
		return
	elapsed_s += delta_s
	if elapsed_s > active_drill.par_time_s:
		_finish_drill(false, "TIME_EXPIRED")


func get_expected_target_name() -> String:
	if active_drill == null or step_idx >= active_drill.target_sequence.size():
		return ""
	return active_drill.target_sequence[step_idx]


func compute_group_spread_moa(hits: Array[Dictionary], mode_name: String = "grouping") -> float:
	if hits.is_empty():
		return 99.9
	var sum_dist_m: float = 0.0
	for h: Dictionary in hits:
		sum_dist_m += maxf(float(h.get("distance_m", 100.0)), 1.0)
	var mean_range_m: float = sum_dist_m / float(hits.size())

	if mode_name == "grouping" and hits.size() >= 2:
		var max_chord_m: float = 0.0
		for i: int in range(hits.size()):
			for j: int in range(i + 1, hits.size()):
				var p1: Vector3 = hits[i].get("hit_pos", Vector3.ZERO)
				var p2: Vector3 = hits[j].get("hit_pos", Vector3.ZERO)
				max_chord_m = maxf(max_chord_m, p1.distance_to(p2))
		return rad_to_deg(atan2(max_chord_m, mean_range_m)) * 60.0

	var max_offset_m: float = 0.0
	for h: Dictionary in hits:
		var hp: Vector3 = h.get("hit_pos", Vector3.ZERO)
		var tname: String = str(h.get("target_name", ""))
		if target_centers.has(tname):
			var cpos: Vector3 = target_centers[tname]
			max_offset_m = maxf(max_offset_m, Vector2(hp.x - cpos.x, hp.y - cpos.y).length())
	return rad_to_deg(atan2(max_offset_m, mean_range_m)) * 60.0


func _on_weapon_fired(_wid: String, _aid: String, _cnt: int) -> void:
	if state != DrillState.ACTIVE or active_drill == null:
		return
	shots_fired += 1


func _on_projectile_impacted(impact: Dictionary) -> void:
	if state != DrillState.ACTIVE or active_drill == null:
		return
	var expected: String = get_expected_target_name()
	var cname: String = str(impact.get("collider_name", ""))
	if cname == expected or (not expected.is_empty() and expected in cname):
		hits_recorded.append({
			"target_name": expected,
			"hit_pos": impact.get("hit_pos", Vector3.ZERO),
			"distance_m": float(impact.get("distance_m", 100.0)),
		})
		step_idx += 1
		if step_idx >= active_drill.target_sequence.size():
			_finish_drill(true, "COMPLETE")
			return
	if shots_fired >= active_drill.max_ammo and step_idx < active_drill.target_sequence.size():
		_finish_drill(false, "AMMO_EXHAUSTED")


func _finish_drill(completed_seq: bool, reason_str: String) -> void:
	if active_drill == null:
		return
	var spread_moa: float = compute_group_spread_moa(hits_recorded, active_drill.mode)
	var medal: String = "FAIL"
	var score: float = 0.0
	if completed_seq:
		state = DrillState.COMPLETED
		if spread_moa <= active_drill.gold_moa:
			medal = "GOLD"
		elif spread_moa <= active_drill.silver_moa:
			medal = "SILVER"
		elif spread_moa <= active_drill.bronze_moa:
			medal = "BRONZE"
		else:
			medal = "PASS"
		var time_bonus: float = maxf(0.0, active_drill.par_time_s - elapsed_s) * 8.0
		var acc_bonus: float = maxf(0.0, 10.0 - spread_moa) * 65.0
		score = snappedf(400.0 + time_bonus + acc_bonus, 0.1)
	else:
		state = DrillState.FAILED

	last_summary = {
		"drill_id": active_drill.id,
		"state": STATE_NAMES[int(state)],
		"reason": reason_str,
		"medal": medal,
		"score": score,
		"spread_moa": snappedf(spread_moa, 0.02),
		"elapsed_s": snappedf(elapsed_s, 0.05),
		"shots_fired": shots_fired,
		"hits": hits_recorded.size(),
	}

	if state == DrillState.COMPLETED:
		var prev: Dictionary = personal_bests.get(active_drill.id, {}) as Dictionary
		if score > float(prev.get("score", -1.0)):
			personal_bests[active_drill.id] = last_summary.duplicate(true)
			if storage != null:
				storage.save_slot(SAVE_SLOT, personal_bests)

	if EventBus != null:
		EventBus.challenge_updated.emit(active_drill.id, STATE_NAMES[int(state)], score, medal)
