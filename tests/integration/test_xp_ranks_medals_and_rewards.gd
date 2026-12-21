extends RefCounted

## Subphase P27.2 Integration & Unit Suite — XP, 10-Rank Ladder, Medals, Rewards & Achievements.
## Verifies:
##   1. 10-rank operator title ladder preserves Ranks 1-6 and extends Ranks 7-10 up to Apex Zero Line Commander.
##   2. Mission outcomes grant XP, rank-up skill points (+1/rank) & requisition credit payouts.
##   3. Tiered commendation medals upgrade BRONZE -> SILVER -> GOLD -> PLATINUM without duplicate payouts & emit medal_awarded.
##   4. New Stage 26-27 achievements (ach_blizzard_survivor, ach_medal_collector, ach_rank_apex) & PlayerProfile sync.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	var prog := ProgressionManager.new()
	_check(prog.get_rank_title(1) == "Recruit" and prog.get_rank_title(6) == "Zero Line Operative", "Legacy Ranks 1-6 titles preserved")
	_check(prog.get_rank_title(10) == "Apex Zero Line Commander", "Rank 10 Apex title verified")

	var medal_events: Array[String] = []
	var on_medal := func(mid: String, _title: String, tier: String, _cr: int) -> void:
		medal_events.append("%s:%s" % [mid, tier])
	EventBus.medal_awarded.connect(on_medal)

	# 1. Record S-rank ghost mission on op_iron_blizzard -> awards XP, rank-up, skill points, credits, medals & ach_blizzard_survivor
	var res1: Dictionary = prog.record_mission_outcome({
		"mission_id": "op_iron_blizzard",
		"status": "COMPLETED",
		"grade": "S",
		"secondary_completed": 1,
		"headshots": 4,
		"stealth_ghost": true,
		"elapsed_s": 180.0,
	}, PackedStringArray(["radar_destroyed"]))

	_check(int(res1.get("xp_earned", 0)) >= 500, "S-rank ghost mission awards >= 500 XP")
	_check(int(res1.get("new_rank", 1)) >= 3, "Rank advances to >= 3")
	_check(int(res1.get("skill_points_gained", 0)) == int(res1.get("new_rank", 1)) - 1, "Rank-up grants +1 skill point per rank gained")
	_check(int(res1.get("credits_gained", 0)) > 400, "Mission + rank-up + medals grant credit payout")
	_check(prog.earned_medals.has("medal_ghost") and prog.earned_medals.has("medal_headhunter") and prog.earned_medals.has("medal_campaign_ace"), "Bronze medals awarded across Ghost, Headhunter, and Campaign Ace")
	_check("medal_ghost:BRONZE" in medal_events, "EventBus.medal_awarded emitted for medal_ghost:BRONZE")
	_check(prog.has_achievement("ach_blizzard_survivor") and prog.has_achievement("ach_medal_collector"), "New achievements ach_blizzard_survivor & ach_medal_collector unlocked")

	# 2. Re-evaluating medals without new progress awards 0 duplicates
	var dup_medals: Array[Dictionary] = prog.evaluate_medals()
	_check(dup_medals.is_empty(), "Re-evaluating medals without tier increase awards zero duplicates")

	# 3. Record 520m shot + upgrade medal_longshot to GOLD + push to Rank 10 Apex
	prog.record_live_shot_hit(520.0, true, 500, 500)
	var ls_medals: Array[Dictionary] = prog.evaluate_medals()
	_check(ls_medals.size() == 1 and str(ls_medals[0].get("tier", "")) == "GOLD", "520m hit upgrades medal_longshot directly to GOLD")

	prog.xp = 2300
	prog.record_mission_outcome({"mission_id": "op_cold_tide", "status": "COMPLETED", "grade": "A", "headshots": 2, "stealth_ghost": false})
	_check(prog.rank >= 10 and prog.has_achievement("ach_rank_apex") and prog.has_achievement("ach_coastal_saboteur"), "Rank 10 unlocks ach_rank_apex & op_cold_tide unlocks ach_coastal_saboteur")

	# 4. Sync into PlayerProfile & serialization round-trip
	var prof := PlayerProfile.new()
	prof.sync_from_progression(prog)
	_check(prof.earned_medals.size() >= 4 and prof.skill_points >= 9 and prof.requisition_credits > 1000, "PlayerProfile syncs medals, skill points, and requisition credits from ProgressionManager")

	var snap: Dictionary = prog.to_dict()
	var prog2 := ProgressionManager.new()
	prog2.from_dict(snap)
	_check(prog2.earned_medals.size() == prog.earned_medals.size() and prog2.credits_earned == prog.credits_earned, "ProgressionManager to_dict/from_dict preserves medals & credits")

	EventBus.medal_awarded.disconnect(on_medal)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
