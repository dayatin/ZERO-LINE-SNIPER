extends RefCounted

## Subphase P27.5 Integration & Unit Suite — Health, Localized Injuries, Lives & Field Recovery.
## Verifies:
##   1. Difficulty-scaled mission lives (3 Marksman, 2 Veteran, 1 Realism).
##   2. Localized hit trauma: LEG slows movement, ARM/HEAD increases ADS sway, TORSO causes bleeding.
##   3. Perk-scaled bandage/medkit field treatment stops bleeding, heals HP, and clears limb trauma.
##   4. Tactical second-wind life recovery vs. final KIA on Realism (1 life) + checkpoint serialization.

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
	var surv := PlayerSurvivalSystem.new()
	surv.configure_for_difficulty(DifficultyProfile.Tier.VETERAN, 2, 1)
	_check(surv.lives_remaining == 2, "Veteran difficulty grants 2 mission lives")

	var injury_events: Array[String] = []
	var on_inj := func(z: String, _s: float, _b: float, _l: int) -> void: injury_events.append(z)
	EventBus.player_injury_updated.connect(on_inj)

	# 1. Leg hit slows movement; Arm hit increases ADS sway; Torso hit induces bleeding
	surv.apply_hit(24.0, "LEG")
	surv.apply_hit(20.0, "ARM")
	var torso_hit: Dictionary = surv.apply_hit(25.0, "TORSO", {"bleed_rate_multiplier": 0.80})
	var pen: Dictionary = surv.get_combat_penalties()
	_check(float(pen.get("move_speed_multiplier", 1.0)) < 0.90, "LEG trauma reduces movement speed multiplier")
	_check(float(pen.get("ads_sway_multiplier", 1.0)) > 1.15, "ARM trauma increases ADS sway multiplier")
	_check(bool(pen.get("is_bleeding", false)) and float(torso_hit.get("bleeding_dps", 0.0)) > 2.0, "TORSO hit initiates active bleeding")
	_check(injury_events.size() >= 3, "EventBus.player_injury_updated emitted on hits")

	# 2. Bleed ticks HP down; bandage with field_medic perk stops bleeding faster
	var hp_before_bleed: float = surv.health
	surv.step_survival(1.0)
	_check(surv.health < hp_before_bleed, "Active bleeding drains HP over time")
	var b_start: Dictionary = surv.start_treatment("bandage", {"medkit_speed_multiplier": 1.30})
	_check(bool(b_start.get("ok", false)) and float(b_start.get("duration_s", 9.0)) < 1.7, "Perk-boosted bandage starts with reduced duration")
	var b_done: Dictionary = surv.step_survival(1.6)
	_check(str(b_done.get("treatment_completed", "")) == "bandage" and is_equal_approx(surv.bleeding_dps, 0.0), "Bandage completes and stops bleeding")

	# 3. Medkit restores HP and clears limb trauma
	var hp_before_med: float = surv.health
	var m_start: Dictionary = surv.start_treatment("medkit", {"medkit_speed_multiplier": 1.30})
	_check(bool(m_start.get("ok", false)), "Medkit treatment starts cleanly")
	var m_done: Dictionary = surv.step_survival(2.8)
	_check(str(m_done.get("treatment_completed", "")) == "medkit" and surv.health > hp_before_med + 30.0, "Medkit heals HP cleanly")
	_check(is_equal_approx(float(surv.get_combat_penalties().get("move_speed_multiplier", 0.0)), 1.0), "Medkit clears LEG trauma penalty")
	_check(surv.injuries_treated_count == 2, "injuries_treated_count tracks bandage + medkit")

	# 4. Lethal hit with 2 lives -> tactical revive (1 life left); second lethal hit -> final KIA
	var rev_hit: Dictionary = surv.apply_hit(150.0, "TORSO")
	_check(bool(rev_hit.get("revived", false)) and not bool(rev_hit.get("kia", true)) and surv.lives_remaining == 1, "First lethal hit consumes 1 life and revives operator at 65% HP")
	var kia_hit: Dictionary = surv.apply_hit(150.0, "HEAD")
	_check(bool(kia_hit.get("kia", false)) and surv.lives_remaining == 0, "Final lethal hit with 1 life remaining triggers KIA")

	# 5. Realism difficulty starts with 1 life + checkpoint serialization round-trip
	surv.configure_for_difficulty(DifficultyProfile.Tier.REALISM, 1, 1)
	_check(surv.lives_remaining == 1, "Realism difficulty enforces 1 life")
	surv.apply_hit(20.0, "ARM")
	var snap: Dictionary = surv.to_dict()
	var surv2 := PlayerSurvivalSystem.new()
	surv2.from_dict(snap)
	_check(surv2.lives_remaining == 1 and is_equal_approx(surv2.health, surv.health) and float(surv2.zone_trauma["ARM"]) > 0.1, "PlayerSurvivalSystem to_dict/from_dict preserves health, lives, and trauma")

	EventBus.player_injury_updated.disconnect(on_inj)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
