class_name CampaignDirector
extends RefCounted

## Multi-Stage Campaign Orchestrator (Subphase P26.3).
## Coordinates CampaignArcSpec chapter unlocks, RegionalPersistence consequence carry-over,
## operational modifiers (alert multiplier, reinforcements, XP bonus, intel advisories),
## MissionManager chapter launch, and serializable campaign history.

var arc: CampaignArcSpec = null
var mission_db: MissionDatabase = null
var regional_persistence: RegionalPersistence = null
var completed_missions: PackedStringArray = PackedStringArray()
var mission_history: Array[Dictionary] = []
var active_mission_id: String = ""


func initialize(
	p_arc: CampaignArcSpec,
	p_db: MissionDatabase,
	p_regional: RegionalPersistence = null
) -> Dictionary:
	arc = p_arc
	mission_db = p_db
	regional_persistence = p_regional if p_regional != null else RegionalPersistence.new()
	if arc == null:
		return {"ok": false, "errors": ["CampaignArcSpec is null"]}
	var errs: Array[String] = arc.validate_against(mission_db)
	return {"ok": errs.is_empty(), "errors": errs}


func reset_progress() -> void:
	completed_missions = PackedStringArray()
	mission_history.clear()
	active_mission_id = ""
	if regional_persistence != null:
		regional_persistence.reset()


func get_all_world_flags() -> PackedStringArray:
	var out := PackedStringArray()
	if regional_persistence == null:
		return out
	for reg_id: Variant in regional_persistence.regions.keys():
		var reg_flags: PackedStringArray = regional_persistence.get_region_flags(str(reg_id))
		for f: String in reg_flags:
			if not (f in out):
				out.append(f)
	return out


func get_unlocked_missions() -> PackedStringArray:
	if arc == null:
		return PackedStringArray()
	return arc.get_unlocked_missions(completed_missions, get_all_world_flags())


func is_mission_unlocked(mission_id: String) -> bool:
	return mission_id in get_unlocked_missions()


func get_next_recommended_mission() -> String:
	if arc == null:
		return ""
	return arc.get_next_recommended_mission(completed_missions, get_all_world_flags())


func get_completed_chapter_count() -> int:
	if arc == null:
		return 0
	var count: int = 0
	for ch: Dictionary in arc.chapters:
		var mid: String = str(ch.get("mission_id", "")).strip_edges()
		if mid in completed_missions:
			count += 1
	return count


func get_campaign_completion_ratio() -> float:
	if arc == null or arc.chapters.is_empty():
		return 0.0
	return float(get_completed_chapter_count()) / float(arc.chapters.size())


func compute_operational_modifiers(mission_id: String) -> Dictionary:
	var spec: MissionSpec = mission_db.get_mission(mission_id) if mission_db != null else null
	var reg_id: String = spec.region_id if spec != null and not spec.region_id.is_empty() else "meridian_north_01"
	var heat: float = regional_persistence.get_alert_heat(reg_id) if regional_persistence != null else 0.0
	var world_flags: PackedStringArray = get_all_world_flags()

	var alert_mult: float = 1.0 + heat * 0.35
	var reinforcement_delta: int = 1 if heat >= 0.55 else 0
	var xp_bonus_mult: float = 1.0
	var advisories: Array[String] = []
	var applied_flags := PackedStringArray()

	if heat >= 0.55:
		advisories.append("Elevated regional heat (%.0f%%): expect reinforced patrols." % [heat * 100.0])

	if arc != null:
		for rule: Dictionary in arc.consequence_rules:
			var req_flag: String = str(rule.get("when_flag", "")).strip_edges()
			if req_flag.is_empty() or not (req_flag in world_flags):
				continue
			var targets: Variant = rule.get("target_missions", [])
			if targets is Array and not (targets as Array).is_empty():
				var matched: bool = false
				for t: Variant in targets as Array:
					if str(t).strip_edges() == mission_id:
						matched = true
						break
				if not matched:
					continue
			applied_flags.append(req_flag)
			alert_mult *= float(rule.get("garrison_alert_multiplier", 1.0))
			reinforcement_delta += int(rule.get("patrol_reinforcement_delta", 0))
			xp_bonus_mult *= float(rule.get("xp_bonus_multiplier", 1.0))
			var adv: String = str(rule.get("advisory", "")).strip_edges()
			if not adv.is_empty():
				advisories.append(adv)

	return {
		"mission_id": mission_id,
		"region_id": reg_id,
		"alert_heat": snappedf(heat, 0.01),
		"garrison_alert_multiplier": snappedf(clampf(alert_mult, 0.5, 2.0), 0.01),
		"patrol_reinforcement_delta": clampi(reinforcement_delta, -2, 4),
		"xp_bonus_multiplier": snappedf(clampf(xp_bonus_mult, 0.5, 2.0), 0.01),
		"advisories": advisories,
		"applied_flags": applied_flags,
	}


func launch_chapter(
	mission_id: String,
	mgr: MissionManager,
	apply_world_env: bool = false,
	level_ref: Node = null,
	survival: SurvivalOpsModifier = null
) -> Dictionary:
	if arc == null or mission_db == null or mgr == null:
		return {"ok": false, "error": "director_not_initialized"}
	if not is_mission_unlocked(mission_id):
		return {"ok": false, "error": "chapter_locked"}
	var spec: MissionSpec = mission_db.get_mission(mission_id)
	if spec == null:
		return {"ok": false, "error": "mission_not_found"}

	var mods: Dictionary = compute_operational_modifiers(mission_id)
	var started: bool = mgr.start_mission(spec, apply_world_env, level_ref, "campaign", survival)
	if not started:
		return {"ok": false, "error": "mission_start_failed"}

	active_mission_id = mission_id
	return {"ok": true, "mission_id": mission_id, "modifiers": mods}


func record_mission_outcome(outcome: Dictionary) -> Dictionary:
	var prev_unlocked: PackedStringArray = get_unlocked_missions()
	var mid: String = str(outcome.get("mission_id", "")).strip_edges()
	var status: String = str(outcome.get("status", "")).strip_edges()

	if regional_persistence != null:
		regional_persistence.apply_outcome(outcome)

	if status == "COMPLETED" and not mid.is_empty() and not (mid in completed_missions):
		completed_missions.append(mid)

	mission_history.append({
		"mission_id": mid,
		"status": status,
		"grade": str(outcome.get("grade", "F")),
		"elapsed_s": float(outcome.get("elapsed_s", 0.0)),
		"stealth_ghost": bool(outcome.get("stealth_ghost", false)),
		"consequence_flags": Array(outcome.get("consequence_flags", PackedStringArray())),
		"active_branches": Array(outcome.get("active_branches", PackedStringArray())),
	})

	if mid == active_mission_id:
		active_mission_id = ""

	var new_unlocked: PackedStringArray = get_unlocked_missions()
	var newly_unlocked := PackedStringArray()
	for u: String in new_unlocked:
		if not (u in prev_unlocked):
			newly_unlocked.append(u)

	var done_count: int = get_completed_chapter_count()
	var total_chapters: int = arc.chapters.size() if arc != null else 0
	if EventBus != null and arc != null:
		EventBus.campaign_progress_updated.emit(arc.id, done_count, total_chapters, new_unlocked)

	return {
		"completed_count": done_count,
		"total_chapters": total_chapters,
		"completion_ratio": get_campaign_completion_ratio(),
		"unlocked_missions": new_unlocked,
		"newly_unlocked": newly_unlocked,
	}


func to_dict() -> Dictionary:
	return {
		"campaign_id": arc.id if arc != null else "",
		"completed_missions": Array(completed_missions),
		"mission_history": mission_history.duplicate(true),
		"regional_persistence": regional_persistence.to_dict() if regional_persistence != null else {},
	}


func from_dict(d: Dictionary) -> void:
	completed_missions = PackedStringArray()
	var cm: Variant = d.get("completed_missions", [])
	if cm is Array:
		for m: Variant in cm as Array:
			var ms: String = str(m).strip_edges()
			if not ms.is_empty() and not (ms in completed_missions):
				completed_missions.append(ms)
	mission_history.clear()
	var mh: Variant = d.get("mission_history", [])
	if mh is Array:
		for entry: Variant in mh as Array:
			if entry is Dictionary:
				mission_history.append((entry as Dictionary).duplicate(true))
	if regional_persistence != null and d.get("regional_persistence", null) is Dictionary:
		regional_persistence.from_dict(d["regional_persistence"] as Dictionary)
