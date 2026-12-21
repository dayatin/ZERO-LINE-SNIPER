extends RefCounted

## Subphase P28.5 Integration & Unit Suite — Counter-Sniper Intelligence & Adaptive Tactics.
## Verifies:
##   1. Multi-shot acoustic nest triangulation narrows bearing cone across repeat shots and resets on player reposition.
##   2. Post-shot & suppression-triggered tactical relocation moves counter-sniper to alternate overwatch nests.
##   3. Anti-NVG illumination flare deployment enforces darkness & cooldown and emits EventBus.counter_sniper_flare_deployed.
##   4. Thermal-baffled cloak reduces counter-sniper thermal IR signature multiplier to 0.28.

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
	var cs := CounterSniperController.new()

	# 1. Thermal-baffled cloak signature attenuation
	_check(is_equal_approx(cs.get_thermal_signature_multiplier(), 1.0), "Standard counter-sniper thermal multiplier is 1.0")
	cs.thermal_baffled_cloak = true
	_check(is_equal_approx(cs.get_thermal_signature_multiplier(), 0.28), "Thermal-baffled cloak reduces IR signature multiplier to 0.28")

	# 2. Multi-shot triangulation narrowing & reposition reset
	var t1: Dictionary = cs.record_hostile_shot(Vector3(0.0, 5.0, 0.0), 36.0)
	var t2: Dictionary = cs.record_hostile_shot(Vector3(2.0, 5.0, -1.0), 36.0)
	var t3: Dictionary = cs.record_hostile_shot(Vector3(1.0, 5.0, 1.0), 36.0)
	_check(float(t3.get("triangulated_cone_deg", 99.0)) < float(t2.get("triangulated_cone_deg", 0.0)) and bool(t3.get("locked", false)), "3 repeat shots from same nest narrow cone to <= 10 deg lock")
	var t_repo: Dictionary = cs.record_hostile_shot(Vector3(45.0, 6.0, -10.0), 36.0)
	_check(int(t_repo.get("triangulation_shots", 0)) == 1 and float(t_repo.get("triangulated_cone_deg", 0.0)) >= 35.0, "Player repositioning >15m resets counter-sniper triangulation lock")

	# 3. Post-shot & suppression tactical relocation
	cs.register_overwatch_nests([Vector3(0.0, 4.0, -90.0), Vector3(-28.0, 6.0, -96.0), Vector3(26.0, 5.0, -104.0)])
	var no_move: Dictionary = cs.evaluate_relocation(Vector3(0.0, 4.0, -90.0), Vector3.ZERO, 0.1)
	_check(not bool(no_move.get("relocate", true)), "Counter-sniper holds secure nest before 2 shots or heavy suppression")
	cs.shots_from_current_nest = 2
	var move_res: Dictionary = cs.evaluate_relocation(Vector3(0.0, 4.0, -90.0), Vector3.ZERO, 0.0)
	_check(bool(move_res.get("relocate", false)) and (move_res.get("target_pos", Vector3.ZERO) as Vector3).distance_to(Vector3(0.0, 4.0, -90.0)) >= 12.0, "Counter-sniper relocates to alternate overwatch nest after 2 shots")
	_check(cs.shots_from_current_nest == 0 and cs.relocations_count == 1, "Relocation resets nest shot counter and increments relocations_count")

	# 4. Anti-NVG illumination flare counterplay
	var flare_events: Array[String] = []
	var on_flare := func(nid: String, _o: Vector3, _r: float, _d: float) -> void: flare_events.append(nid)
	EventBus.counter_sniper_flare_deployed.connect(on_flare)

	var day_f: Dictionary = cs.deploy_illumination_flare("hunter_sniper", Vector3.ZERO, false)
	_check(not bool(day_f.get("deployed", true)), "Illumination flare skipped in bright daylight")
	var night_f: Dictionary = cs.deploy_illumination_flare("hunter_sniper", Vector3.ZERO, true)
	_check(bool(night_f.get("deployed", false)) and "hunter_sniper" in flare_events, "Night anti-NVG illumination flare deploys and emits EventBus signal")
	var cd_f: Dictionary = cs.deploy_illumination_flare("hunter_sniper", Vector3.ZERO, true)
	_check(not bool(cd_f.get("deployed", true)) and str(cd_f.get("reason", "")) == "cooldown", "Flare cooldown prevents immediate spam")
	cs.step(19.0)
	var night_f2: Dictionary = cs.deploy_illumination_flare("hunter_sniper", Vector3.ZERO, true)
	_check(bool(night_f2.get("deployed", false)) and cs.flares_deployed == 2, "Flare deploys again after 18s cooldown")

	EventBus.counter_sniper_flare_deployed.disconnect(on_flare)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
