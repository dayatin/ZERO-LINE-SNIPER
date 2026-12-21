class_name ProgressionManager
extends RefCounted

## Player Career XP, Operator Rank, Equipment Unlocks & Medal Progression (Stage 6.4).
## Evaluates versioned unlock_catalog.json gates strictly from completed mission outcomes.

const DEFAULT_CATALOG_PATH := "res://data/progression/unlock_catalog.json"
const XP_PER_RANK := 250
const RANK_TITLES := [
	"Recruit",
	"Marksman",
	"Sharpshooter",
	"Recon Specialist",
	"Long-Range Phantom",
	"Zero Line Operative",
	"Shadow Vanguard",
	"Master Ballistician",
	"Meridian Specter",
	"Apex Zero Line Commander",
]
const MEDAL_TIERS := ["BRONZE", "SILVER", "GOLD", "PLATINUM"]
const MEDAL_TIER_CREDITS := [75, 150, 275, 450]
const RANK_UP_CREDIT_BONUS := 150
const MEDAL_CATALOG := [
	{"id": "medal_ghost", "title": "Ghost Commendation", "metric": "ghost_missions", "thresholds": [1, 3, 6, 10]},
	{"id": "medal_longshot", "title": "Ballistic Longshot", "metric": "longest_hit_m", "thresholds": [150, 300, 450, 600]},
	{"id": "medal_headhunter", "title": "Precision Headhunter", "metric": "headshots_total", "thresholds": [3, 10, 25, 50]},
	{"id": "medal_spotter", "title": "Co-Op Spotter Support", "metric": "spotter_assists", "thresholds": [1, 5, 12, 25]},
	{"id": "medal_campaign_ace", "title": "Meridian Campaign Ace", "metric": "missions_completed", "thresholds": [1, 4, 8, 15]},
]
const ACHIEVEMENTS := [
	{"id": "ach_first_blood", "title": "First Blood", "desc": "Confirm your first target or enemy hit."},
	{"id": "ach_steel_100", "title": "Steel Ringer", "desc": "Score a confirmed hit at 100 m or farther."},
	{"id": "ach_long_shot_300", "title": "Long Shot 300m+", "desc": "Score a confirmed hit at 300 m or farther."},
	{"id": "ach_ghost_500", "title": "500m Ghost", "desc": "Score a precision hit at 480 m or farther."},
	{"id": "ach_headhunter", "title": "Headhunter", "desc": "Land 5 career lethal headshots."},
	{"id": "ach_silent_valley", "title": "Silent Valley", "desc": "Complete an operation with Ghost Stealth Bonus."},
	{"id": "ach_rank_marksman", "title": "Qualified Marksman", "desc": "Reach Operator Rank 2."},
	{"id": "ach_rank_operative", "title": "Zero Line Operative", "desc": "Reach Operator Rank 6."},
	{"id": "ach_radar_saboteur", "title": "Signal Blackout", "desc": "Destroy Vanguard Telemetry Radar."},
	{"id": "ach_s_rank", "title": "Surgical Perfection", "desc": "Earn an S Rank on any Campaign Operation."},
	{"id": "ach_drill_medal", "title": "Range Qualifier", "desc": "Earn a medal on a Proving Ground drill."},
	{"id": "ach_steel_master", "title": "Steel Master", "desc": "Record 10 confirmed target hits."},
	{"id": "ach_blizzard_survivor", "title": "Iron Blizzard Survivor", "desc": "Complete Operation Iron Blizzard in the Sub-Arctic Tundra."},
	{"id": "ach_coastal_saboteur", "title": "Cold Tide Saboteur", "desc": "Complete Operation Cold Tide in the Coastal Fjord Harbor."},
	{"id": "ach_medal_collector", "title": "Decorated Operator", "desc": "Earn at least 3 tactical commendation medals."},
	{"id": "ach_rank_apex", "title": "Apex Commander", "desc": "Reach Operator Rank 10 (Apex Zero Line Commander)."},
]

var xp: int = 0
var rank: int = 1
var missions_completed: int = 0
var ghost_missions: int = 0
var headshots_total: int = 0
var career_hits: int = 0
var spotter_assists: int = 0
var range_best_score: int = 0
var longest_hit_m: float = 0.0
var skill_points_earned: int = 0
var credits_earned: int = 0
var completed_mission_ids: PackedStringArray = PackedStringArray()
var unlocked_achievements: PackedStringArray = PackedStringArray()
var earned_medals: Dictionary = {}
var best_grades: Dictionary = {}
var best_times_s: Dictionary = {}
var unlocked_items: Dictionary = {}
var catalog_entries: Array[Dictionary] = []


func _init(catalog_path: String = DEFAULT_CATALOG_PATH) -> void:
	load_catalog(catalog_path)


func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	catalog_entries.clear()
	unlocked_items.clear()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	for item: Variant in d.get("entries", []):
		if item is Dictionary:
			var ed := (item as Dictionary).duplicate(true)
			catalog_entries.append(ed)
			if bool(ed.get("unlocked_by_default", false)):
				unlocked_items[str(ed.get("item_id", ""))] = true
	return not catalog_entries.is_empty()


func is_unlocked(item_id: String) -> bool:
	return bool(unlocked_items.get(item_id, false))


func get_rank_title(r: int = -1) -> String:
	var use_r: int = r if r >= 1 else rank
	var idx: int = clampi(use_r - 1, 0, RANK_TITLES.size() - 1)
	return RANK_TITLES[idx]


func get_xp_into_rank() -> int:
	return xp % XP_PER_RANK


func has_achievement(ach_id: String) -> bool:
	return ach_id in unlocked_achievements


func record_live_shot_hit(distance_m: float, is_headshot: bool = false, points: int = 0, total_range_score: int = 0) -> Dictionary:
	var prev_rank: int = rank
	var base_xp: int = 55 if distance_m >= 450.0 else (30 if distance_m >= 250.0 else 15)
	var earned: int = base_xp + (20 if is_headshot else 0)
	xp += earned
	rank = 1 + int(xp / XP_PER_RANK)
	career_hits += 1
	if is_headshot:
		headshots_total += 1
	longest_hit_m = maxf(longest_hit_m, distance_m)
	range_best_score = maxi(range_best_score, maxi(points, total_range_score))
	var newly_unlocked: PackedStringArray = evaluate_unlocks()
	var new_achs: PackedStringArray = evaluate_achievements({"distance_m": distance_m})
	if EventBus != null:
		EventBus.progression_updated.emit(xp, rank, unlocked_items.size())
	return {
		"xp_earned": earned,
		"prev_rank": prev_rank,
		"new_rank": rank,
		"newly_unlocked": newly_unlocked,
		"new_achievements": new_achs,
	}


func record_spotter_assist(_target_name: String, distance_m: float, bonus_xp: int = 65) -> Dictionary:
	var prev_rank: int = rank
	var earned: int = maxi(bonus_xp, 15)
	xp += earned
	rank = 1 + int(xp / XP_PER_RANK)
	spotter_assists += 1
	var newly_unlocked: PackedStringArray = evaluate_unlocks()
	var new_achs: PackedStringArray = evaluate_achievements({"distance_m": distance_m})
	if EventBus != null:
		EventBus.progression_updated.emit(xp, rank, unlocked_items.size())
	return {
		"xp_earned": earned,
		"spotter_assists": spotter_assists,
		"prev_rank": prev_rank,
		"new_rank": rank,
		"newly_unlocked": newly_unlocked,
		"new_achievements": new_achs,
	}


func record_drill_result(drill_id: String, score: float, medal: String) -> Dictionary:
	var prev_rank: int = rank
	var earned: int = 80 if medal == "GOLD" else (50 if medal == "SILVER" else (30 if medal == "BRONZE" else 10))
	xp += earned
	rank = 1 + int(xp / XP_PER_RANK)
	range_best_score = maxi(range_best_score, roundi(score))
	var newly_unlocked: PackedStringArray = evaluate_unlocks()
	var new_achs: PackedStringArray = evaluate_achievements({"drill_id": drill_id, "medal": medal})
	if EventBus != null:
		EventBus.progression_updated.emit(xp, rank, unlocked_items.size())
	return {
		"xp_earned": earned,
		"prev_rank": prev_rank,
		"new_rank": rank,
		"newly_unlocked": newly_unlocked,
		"new_achievements": new_achs,
	}


func record_mission_outcome(outcome: Dictionary, regional_flags: PackedStringArray = PackedStringArray()) -> Dictionary:
	var st: String = str(outcome.get("status", ""))
	if st != "COMPLETED":
		return {"xp_earned": 0, "prev_rank": rank, "new_rank": rank, "newly_unlocked": PackedStringArray(), "new_achievements": PackedStringArray()}

	var prev_rank: int = rank
	var mid: String = str(outcome.get("mission_id", ""))
	var grade: String = str(outcome.get("grade", "B"))
	var sec_done: int = int(outcome.get("secondary_completed", 0))
	var hs: int = int(outcome.get("headshots", 0))
	var ghost: bool = bool(outcome.get("stealth_ghost", false))
	var elapsed_s: float = float(outcome.get("elapsed_s", 0.0))

	var grade_bonus: int = 200 if grade == "S" else (120 if grade == "A" else 60)
	var mult: float = maxf(float(outcome.get("xp_multiplier", 1.0)), 0.25)
	var earned: int = roundi(float(200 + grade_bonus + sec_done * 50 + hs * 20 + (100 if ghost else 0)) * mult)
	xp += earned
	rank = 1 + int(xp / XP_PER_RANK)
	missions_completed += 1
	headshots_total += hs
	if ghost:
		ghost_missions += 1
	if not mid.is_empty() and not (mid in completed_mission_ids):
		completed_mission_ids.append(mid)
	best_grades[mid] = _higher_grade(str(best_grades.get(mid, "")), grade)
	if not mid.is_empty() and elapsed_s > 0.0:
		var prev_t: float = float(best_times_s.get(mid, 0.0))
		best_times_s[mid] = elapsed_s if prev_t <= 0.0 else minf(prev_t, elapsed_s)

	var newly_unlocked: PackedStringArray = evaluate_unlocks(regional_flags)
	var rank_rewards: Dictionary = _award_rank_up_rewards(prev_rank, rank)
	var new_medals: Array[Dictionary] = evaluate_medals()
	var medal_credits: int = 0
	for md: Dictionary in new_medals:
		medal_credits += int(md.get("credit_reward", 0))
	var mission_credit_payout: int = roundi(float(120 + (100 if grade == "S" else (60 if grade == "A" else 30)) + (50 if ghost else 0)) * mult)
	credits_earned += mission_credit_payout
	var new_achs: PackedStringArray = evaluate_achievements({
		"grade": grade,
		"stealth_ghost": ghost,
		"flags": regional_flags,
	})
	if EventBus != null:
		EventBus.progression_updated.emit(xp, rank, unlocked_items.size())
	return {
		"xp_earned": earned,
		"prev_rank": prev_rank,
		"new_rank": rank,
		"skill_points_gained": int(rank_rewards.get("skill_points", 0)),
		"credits_gained": mission_credit_payout + int(rank_rewards.get("credits", 0)) + medal_credits,
		"new_medals": new_medals,
		"newly_unlocked": newly_unlocked,
		"new_achievements": new_achs,
	}


func _award_rank_up_rewards(prev_rank: int, new_rank: int) -> Dictionary:
	var gained_ranks: int = maxi(new_rank - prev_rank, 0)
	if gained_ranks == 0:
		return {"skill_points": 0, "credits": 0}
	var sp_gain: int = gained_ranks
	var cr_gain: int = gained_ranks * RANK_UP_CREDIT_BONUS
	skill_points_earned += sp_gain
	credits_earned += cr_gain
	return {"skill_points": sp_gain, "credits": cr_gain}


func evaluate_medals() -> Array[Dictionary]:
	var awarded: Array[Dictionary] = []
	var metric_vals := {
		"ghost_missions": float(ghost_missions),
		"longest_hit_m": longest_hit_m,
		"headshots_total": float(headshots_total),
		"spotter_assists": float(spotter_assists),
		"missions_completed": float(missions_completed),
	}
	for spec: Dictionary in MEDAL_CATALOG:
		var mid: String = str(spec["id"])
		var m_val: float = float(metric_vals.get(str(spec["metric"]), 0.0))
		var thresholds: Array = spec["thresholds"]
		var highest_tier_idx: int = -1
		for idx: int in range(thresholds.size()):
			if m_val >= float(thresholds[idx]):
				highest_tier_idx = idx
		if highest_tier_idx < 0:
			continue
		var prev_idx: int = int((earned_medals.get(mid, {}) as Dictionary).get("tier_index", -1))
		if highest_tier_idx > prev_idx:
			var tier_name: String = MEDAL_TIERS[highest_tier_idx]
			var cr: int = int(MEDAL_TIER_CREDITS[highest_tier_idx])
			credits_earned += cr
			var rec := {
				"id": mid,
				"title": str(spec["title"]),
				"tier": tier_name,
				"tier_index": highest_tier_idx,
				"credit_reward": cr,
			}
			earned_medals[mid] = rec
			awarded.append(rec.duplicate(true))
			if EventBus != null:
				EventBus.medal_awarded.emit(mid, str(spec["title"]), tier_name, cr)
	return awarded


func evaluate_achievements(ctx: Dictionary = {}) -> PackedStringArray:
	var earned := PackedStringArray()
	var d_m: float = float(ctx.get("distance_m", longest_hit_m))
	var flags: PackedStringArray = ctx.get("flags", PackedStringArray()) as PackedStringArray
	var grade: String = str(ctx.get("grade", ""))
	var medal: String = str(ctx.get("medal", ""))

	var checks := {
		"ach_first_blood": career_hits >= 1 or missions_completed >= 1,
		"ach_steel_100": longest_hit_m >= 98.0 or d_m >= 98.0,
		"ach_long_shot_300": longest_hit_m >= 295.0 or d_m >= 295.0,
		"ach_ghost_500": longest_hit_m >= 480.0 or d_m >= 480.0,
		"ach_headhunter": headshots_total >= 5,
		"ach_silent_valley": ghost_missions >= 1 or bool(ctx.get("stealth_ghost", false)),
		"ach_rank_marksman": rank >= 2,
		"ach_rank_operative": rank >= 6,
		"ach_radar_saboteur": "radar_destroyed" in flags,
		"ach_s_rank": grade == "S",
		"ach_drill_medal": medal in ["GOLD", "SILVER", "BRONZE"],
		"ach_steel_master": career_hits >= 10,
		"ach_blizzard_survivor": "op_iron_blizzard" in completed_mission_ids,
		"ach_coastal_saboteur": "op_cold_tide" in completed_mission_ids,
		"ach_medal_collector": earned_medals.size() >= 3,
		"ach_rank_apex": rank >= 10,
	}
	for spec: Dictionary in ACHIEVEMENTS:
		var aid: String = str(spec["id"])
		if aid in unlocked_achievements:
			continue
		if bool(checks.get(aid, false)):
			unlocked_achievements.append(aid)
			earned.append(aid)
			if EventBus != null:
				EventBus.achievement_unlocked.emit(aid, str(spec["title"]), str(spec["desc"]))
	return earned


func evaluate_unlocks(regional_flags: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var added := PackedStringArray()
	for entry: Dictionary in catalog_entries:
		var item_id: String = str(entry.get("item_id", ""))
		if item_id.is_empty() or unlocked_items.has(item_id):
			continue
		var qualifies: bool = false
		if entry.has("min_xp") and xp >= int(entry["min_xp"]):
			qualifies = true
		if entry.has("min_rank") and rank >= int(entry["min_rank"]):
			qualifies = true
		if entry.has("min_ghost_missions") and ghost_missions >= int(entry["min_ghost_missions"]):
			qualifies = true
		if entry.has("min_headshots") and headshots_total >= int(entry["min_headshots"]):
			qualifies = true
		if entry.has("requires_flag"):
			var req_f: String = str(entry["requires_flag"])
			if req_f in regional_flags:
				qualifies = true
		if qualifies:
			unlocked_items[item_id] = true
			added.append(item_id)
	return added


func to_dict() -> Dictionary:
	var unlocked_list: Array[String] = []
	for k: Variant in unlocked_items.keys():
		if bool(unlocked_items[k]):
			unlocked_list.append(str(k))
	unlocked_list.sort()
	var completed_arr: Array[String] = []
	for m: String in completed_mission_ids:
		completed_arr.append(m)
	var ach_arr: Array[String] = []
	for a: String in unlocked_achievements:
		ach_arr.append(a)
	return {
		"xp": xp,
		"rank": rank,
		"missions_completed": missions_completed,
		"ghost_missions": ghost_missions,
		"headshots_total": headshots_total,
		"career_hits": career_hits,
		"spotter_assists": spotter_assists,
		"range_best_score": range_best_score,
		"longest_hit_m": snappedf(longest_hit_m, 0.1),
		"skill_points_earned": skill_points_earned,
		"credits_earned": credits_earned,
		"earned_medals": earned_medals.duplicate(true),
		"completed_mission_ids": completed_arr,
		"unlocked_achievements": ach_arr,
		"best_grades": best_grades.duplicate(true),
		"best_times_s": best_times_s.duplicate(true),
		"unlocked_items": unlocked_list,
	}


func from_dict(d: Dictionary) -> void:
	xp = int(d.get("xp", 0))
	rank = maxi(int(d.get("rank", 1)), 1)
	missions_completed = int(d.get("missions_completed", 0))
	ghost_missions = int(d.get("ghost_missions", 0))
	headshots_total = int(d.get("headshots_total", 0))
	career_hits = int(d.get("career_hits", 0))
	spotter_assists = int(d.get("spotter_assists", 0))
	range_best_score = int(d.get("range_best_score", 0))
	longest_hit_m = float(d.get("longest_hit_m", 0.0))
	skill_points_earned = maxi(int(d.get("skill_points_earned", 0)), 0)
	credits_earned = maxi(int(d.get("credits_earned", 0)), 0)
	var em: Variant = d.get("earned_medals", {})
	earned_medals = (em as Dictionary).duplicate(true) if em is Dictionary else {}
	completed_mission_ids = PackedStringArray()
	for m: Variant in d.get("completed_mission_ids", []):
		completed_mission_ids.append(str(m))
	unlocked_achievements = PackedStringArray()
	for a: Variant in d.get("unlocked_achievements", []):
		unlocked_achievements.append(str(a))
	best_grades = (d.get("best_grades", {}) as Dictionary).duplicate(true)
	var bt: Variant = d.get("best_times_s", {})
	best_times_s = (bt as Dictionary).duplicate(true) if bt is Dictionary else {}
	unlocked_items.clear()
	for ed: Dictionary in catalog_entries:
		if bool(ed.get("unlocked_by_default", false)):
			unlocked_items[str(ed.get("item_id", ""))] = true
	for u: Variant in d.get("unlocked_items", []):
		unlocked_items[str(u)] = true


static func _higher_grade(prev_g: String, new_g: String) -> String:
	const ORDER := {"": 0, "F": 1, "C": 2, "B": 3, "A": 4, "S": 5}
	return new_g if int(ORDER.get(new_g, 0)) >= int(ORDER.get(prev_g, 0)) else prev_g
