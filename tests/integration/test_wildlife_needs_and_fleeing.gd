extends RefCounted

## Subphase P29.3 Integration & Unit Suite — Wildlife Feeding, Drinking, Resting & Fleeing.
## Verifies:
##   1. High thirst steers animal to water shoreline and satisfies thirst upon arrival.
##   2. High hunger steers animal to grazing clearing and satisfies hunger; high fatigue triggers RESTING.
##   3. Storm weather triggers SHELTERING for storm-sheltering species.
##   4. Threat stimulus overrides all biological needs with FLEEING away from threat at gallop urgency.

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
	var n := WildlifeNeedsController.AnimalNeedsState.new()
	n.grazing_pos = Vector3(0.0, 0.0, 0.0)
	n.water_pos = Vector3(25.0, 0.0, 0.0)
	n.shelter_pos = Vector3(-20.0, 0.0, -10.0)

	# 1. Thirst dominates -> DRINKING at shoreline reduces thirst
	n.thirst = 0.82
	n.hunger = 0.30
	n.fatigue = 0.15
	var d_res: Dictionary = WildlifeNeedsController.step_needs(n, Vector3(24.0, 0.0, 0.0), 2.0, "clear_day")
	_check(str(d_res.get("state", "")) == "DRINKING" and n.thirst < 0.60, "Parched animal drinks at shoreline and reduces thirst")

	# 2. Hunger dominates -> FEEDING at clearing reduces hunger
	n.thirst = 0.10
	n.hunger = 0.78
	var f_res: Dictionary = WildlifeNeedsController.step_needs(n, Vector3(1.0, 0.0, 0.0), 2.0, "clear_day")
	_check(str(f_res.get("state", "")) == "FEEDING" and n.hunger < 0.60, "Hungry animal grazes at clearing and reduces hunger")

	# 3. Fatigue dominates -> RESTING at shelter restores stamina
	n.hunger = 0.15
	n.fatigue = 0.85
	var r_res: Dictionary = WildlifeNeedsController.step_needs(n, n.shelter_pos, 2.0, "clear_day")
	_check(str(r_res.get("state", "")) == "RESTING" and n.fatigue < 0.60, "Fatigued animal rests at shelter and recovers fatigue")

	# 4. Blizzard triggers SHELTERING for storm-sheltering species
	var s_res: Dictionary = WildlifeNeedsController.step_needs(n, Vector3(0.0, 0.0, 0.0), 1.0, "alpine_blizzard")
	_check(str(s_res.get("state", "")) == "SHELTERING" and (s_res.get("target_pos", Vector3.ZERO) as Vector3).is_equal_approx(n.shelter_pos), "Alpine blizzard drives storm-sheltering species toward timber shelter")

	# 5. Threat stimulus overrides blizzard/needs -> FLEEING away from threat
	var flee_pt: Vector3 = WildlifeNeedsController.apply_threat_stimulus(n, Vector3(10.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), 0.95, 50.0)
	_check(flee_pt.x > 55.0, "Flee destination projects away from threat origin")
	var fl_res: Dictionary = WildlifeNeedsController.step_needs(n, Vector3(10.0, 0.0, 0.0), 0.5, "alpine_blizzard")
	_check(str(fl_res.get("state", "")) == "FLEEING" and float(fl_res.get("urgency", 0.0)) >= 0.85, "Threat overrides storm/needs with high-urgency FLEEING")

	# 6. Fear decays calmly once out of danger
	WildlifeNeedsController.step_needs(n, flee_pt, 12.0, "clear_day")
	_check(n.fear < 0.15 and n.activity != WildlifeNeedsController.ActivityState.FLEEING, "Fear decays and animal resumes normal ecological routine")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
