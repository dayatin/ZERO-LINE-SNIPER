extends RefCounted

## Subphase P27.3 Integration & Unit Suite — Data-Driven Perks, Skills & Abilities.
## Verifies:
##   1. perks_catalog.json loads 9 perks across 3 branches (marksman, fieldcraft, engineering).
##   2. SkillPerkController enforces rank gates, skill-point budgets, prerequisite chains, and duplicate protection.
##   3. Aggregated gameplay modifiers compute and clamp realistically without breaking sniper simulation.
##   4. Respec refunds 100% of spent skill points cleanly & emits EventBus.perk_unlocked on purchase.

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
	var ctrl := SkillPerkController.new()
	_check(ctrl.perks.size() == 9 and ctrl.branches.size() == 3, "perks_catalog.json loads 9 perks across 3 branches")

	var prof := PlayerProfile.new()
	prof.rank_level = 1
	prof.skill_points = 1

	var unlock_events: Array[String] = []
	var on_unlock := func(pid: String, _br: String, _rem: int) -> void: unlock_events.append(pid)
	EventBus.perk_unlocked.connect(on_unlock)

	# 1. Prerequisite and rank gates enforced
	var fail_prereq: Dictionary = ctrl.unlock_perk("bolt_cadence_2", prof)
	_check(not bool(fail_prereq.get("ok", false)) and str(fail_prereq.get("reason", "")) == "rank_too_low", "Tier 2 perk blocked when rank_level < min_rank")

	# 2. Unlock Tier 1 perk cleanly
	var ok1: Dictionary = ctrl.unlock_perk("steady_lungs_1", prof)
	_check(bool(ok1.get("ok", false)) and prof.skill_points == 0, "Tier 1 steady_lungs_1 unlocks and deducts 1 SP")
	_check("steady_lungs_1" in unlock_events, "EventBus.perk_unlocked emitted")

	# 3. Duplicate & insufficient SP rejected
	var dup: Dictionary = ctrl.unlock_perk("steady_lungs_1", prof)
	_check(not bool(dup.get("ok", false)) and str(dup.get("reason", "")) == "already_unlocked", "Duplicate perk purchase rejected")
	var no_sp: Dictionary = ctrl.unlock_perk("ghost_step_1", prof)
	_check(not bool(no_sp.get("ok", false)) and str(no_sp.get("reason", "")) == "insufficient_skill_points", "Purchase rejected when skill_points == 0")

	# 4. Promote rank & grant SP -> unlock full Marksman chain + UAV perks & verify clamped modifiers
	prof.rank_level = 5
	prof.skill_points = 5
	var missing_pre: Dictionary = ctrl.unlock_perk("ballistic_mastery_3", prof)
	_check(not bool(missing_pre.get("ok", false)) and str(missing_pre.get("reason", "")).begins_with("missing_prerequisite"), "Tier 3 perk blocked without Tier 2 prerequisite")

	_check(bool(ctrl.unlock_perk("bolt_cadence_2", prof).get("ok", false)), "Tier 2 bolt_cadence_2 unlocks after prerequisite")
	_check(bool(ctrl.unlock_perk("ballistic_mastery_3", prof).get("ok", false)), "Tier 3 ballistic_mastery_3 unlocks at rank 5")
	_check(bool(ctrl.unlock_perk("uav_cells_1", prof).get("ok", false)), "Engineering uav_cells_1 unlocks")
	_check(bool(ctrl.unlock_perk("uav_relay_2", prof).get("ok", false)), "Engineering uav_relay_2 unlocks")

	var mods: Dictionary = ctrl.compute_modifiers(prof)
	_check(float(mods.get("breath_hold_multiplier", 1.0)) >= 1.45, "Stacked Marksman perks boost breath_hold_multiplier (~1.50)")
	_check(float(mods.get("ads_sway_multiplier", 1.0)) <= 0.80 and float(mods.get("ads_sway_multiplier", 0.0)) >= 0.72, "Stacked ADS sway multiplier stays within realistic clamp [0.72..0.80]")
	_check(is_equal_approx(float(mods.get("drone_range_bonus_m", 0.0)), 45.0), "uav_relay_2 grants +45m drone range bonus")

	# 5. Respec refunds all 6 spent skill points and resets modifiers to 1.0
	var refunded: int = ctrl.respec_all(prof)
	_check(refunded == 6 and prof.skill_points == 6 and prof.unlocked_perks.is_empty(), "respec_all refunds all 6 spent SP cleanly")
	var base_mods: Dictionary = ctrl.compute_modifiers(prof)
	_check(is_equal_approx(float(base_mods.get("breath_hold_multiplier", 0.0)), 1.0), "Modifiers reset cleanly to baseline 1.0 after respec")

	EventBus.perk_unlocked.disconnect(on_unlock)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
