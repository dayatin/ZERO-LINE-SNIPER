class_name CareerStatisticsTracker
extends RefCounted

## Career Statistics Aggregation & Derived Tactical KPIs (Subphase P27.6).
## Updates PlayerProfile.career_stats from live shot, survival, and mission outcomes
## and produces structured career dossier summaries for UI and persistence validation.


static func record_shot(profile: PlayerProfile, hit: bool, distance_m: float = 0.0, is_headshot: bool = false) -> void:
	if profile == null:
		return
	var cs: Dictionary = profile.career_stats
	cs["shots_fired"] = int(cs.get("shots_fired", 0)) + 1
	if hit:
		cs["shots_hit"] = int(cs.get("shots_hit", 0)) + 1
		if distance_m > float(cs.get("longest_kill_m", 0.0)):
			cs["longest_kill_m"] = snappedf(distance_m, 0.1)
		if is_headshot:
			cs["headshots"] = int(cs.get("headshots", 0)) + 1


static func record_mission_telemetry(
	profile: PlayerProfile,
	outcome: Dictionary,
	survival: PlayerSurvivalSystem = null
) -> void:
	if profile == null:
		return
	var cs: Dictionary = profile.career_stats
	var status: String = str(outcome.get("status", ""))
	if status == "COMPLETED":
		cs["missions_completed"] = int(cs.get("missions_completed", 0)) + 1
		if bool(outcome.get("stealth_ghost", false)):
			cs["ghost_missions"] = int(cs.get("ghost_missions", 0)) + 1
	elif status == "FAILED":
		cs["missions_failed"] = int(cs.get("missions_failed", 0)) + 1
	cs["total_play_time_s"] = snappedf(float(cs.get("total_play_time_s", 0.0)) + maxf(float(outcome.get("elapsed_s", 0.0)), 0.0), 0.1)
	if survival != null:
		cs["injuries_treated"] = int(cs.get("injuries_treated", 0)) + survival.injuries_treated_count


static func build_career_dossier(profile: PlayerProfile) -> Dictionary:
	if profile == null:
		return {}
	var cs: Dictionary = profile.career_stats
	var fired: int = maxi(int(cs.get("shots_fired", 0)), 0)
	var hits: int = maxi(int(cs.get("shots_hit", 0)), 0)
	var hs: int = maxi(int(cs.get("headshots", 0)), 0)
	var done: int = maxi(int(cs.get("missions_completed", 0)), 0)
	var failed: int = maxi(int(cs.get("missions_failed", 0)), 0)
	var ghost: int = maxi(int(cs.get("ghost_missions", 0)), 0)
	var total_ops: int = done + failed

	var acc_pct: float = snappedf(clampf((float(hits) / float(fired)) * 100.0, 0.0, 100.0), 0.1) if fired > 0 else 0.0
	var hs_pct: float = snappedf(clampf((float(hs) / float(hits)) * 100.0, 0.0, 100.0), 0.1) if hits > 0 else 0.0
	var ghost_pct: float = snappedf(clampf((float(ghost) / float(done)) * 100.0, 0.0, 100.0), 0.1) if done > 0 else 0.0
	var surv_pct: float = snappedf(clampf((float(done) / float(total_ops)) * 100.0, 0.0, 100.0), 0.1) if total_ops > 0 else 100.0

	return {
		"callsign": profile.callsign,
		"rank_level": profile.rank_level,
		"rank_xp": profile.rank_xp,
		"requisition_credits": profile.requisition_credits,
		"skill_points": profile.skill_points,
		"accuracy_pct": acc_pct,
		"headshot_ratio_pct": hs_pct,
		"ghost_rate_pct": ghost_pct,
		"survival_rate_pct": surv_pct,
		"longest_kill_m": float(cs.get("longest_kill_m", 0.0)),
		"injuries_treated": int(cs.get("injuries_treated", 0)),
		"total_play_time_s": float(cs.get("total_play_time_s", 0.0)),
		"total_medals": profile.earned_medals.size(),
		"perks_unlocked_count": profile.unlocked_perks.size(),
		"equipment_owned_count": profile.owned_equipment.size(),
	}
