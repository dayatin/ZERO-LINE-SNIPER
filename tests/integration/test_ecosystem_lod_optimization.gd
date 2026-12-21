extends RefCounted

## Subphase P29.6 Integration Suite — 48-Entity Ecosystem LOD & Quality-Tier Optimization.
## Verifies:
##   1. 48 active wildlife entities across ACTIVE/MID/FAR/DORMANT distances achieve >= 40% tick skip efficiency.
##   2. Average ecosystem CPU step time stays <= 1.5 ms across 40 simulation ticks.
##   3. Mobile-Battery quality tier (0) clamps active wildlife density to 35% (17 / 48 entities).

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
	var reg := WildlifeSpeciesRegistry.new()
	var deer_spec: Dictionary = reg.get_species("boreal_red_deer")
	var crow_spec: Dictionary = reg.get_species("alpine_crow")

	var sched := EcosystemLodScheduler.new()
	sched.apply_quality_tier(3) # High (100% density)

	for i: int in range(48):
		var loco := WildlifeLocomotionController.LocomotionState.new()
		var dist: float = 40.0 if i < 12 else (120.0 if i < 24 else (220.0 if i < 36 else 340.0))
		loco.position = Vector3(float(i % 6) * 6.0, 0.0, -dist)
		var needs := WildlifeNeedsController.AnimalNeedsState.new()
		needs.grazing_pos = loco.position + Vector3(8.0, 0.0, 0.0)
		var sp: Dictionary = crow_spec if (i % 3 == 0) else deer_spec
		sched.register_entity("eco_%d" % i, sp, loco, needs)

	for _t: int in range(40):
		sched.step_all(0.033, Vector3.ZERO, "clear_day")

	var tel: Dictionary = sched.get_telemetry()
	_check(int(tel.get("entity_count", 0)) == 48, "EcosystemLodScheduler tracks all 48 wildlife entities")
	_check(float(tel.get("skip_ratio_pct", 0.0)) >= 40.0, "Distance-tiered wildlife LOD skips >= 40% of candidate updates")
	_check(float(tel.get("avg_step_ms", 99.0)) <= 1.5, "48-entity ecosystem simulation stays <= 1.5 ms avg CPU")
	_check(sched.slots[0].exec_count == 40 and sched.slots[40].exec_count == 0, "ACTIVE animals tick every frame while DORMANT (>280m) animals pause completely")

	# Mobile-Battery quality tier clamps active wildlife density to 35%
	sched.apply_quality_tier(0)
	_check(sched.get_active_density_cap() == 17, "Mobile-Battery tier clamps 48 wildlife entities to 35% active cap (17)")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
