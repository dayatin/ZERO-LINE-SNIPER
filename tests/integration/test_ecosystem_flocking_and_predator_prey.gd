extends RefCounted

## Subphase P29.4 Integration & Unit Suite — Flocking, Migration & Predator-Prey Behavior.
## Verifies:
##   1. 3D Boids flocking separates colliding agents and keeps flock bounded inside tether_radius.
##   2. Time-of-day & storm herd migration switches cleanly across DAWN_DUSK_GRAZE, MIDDAY_WATER, NIGHT_BEDDING, and STORM_SHELTER.
##   3. Trophic predator-prey evaluation drives STALK -> CHASE and triggers WildlifeNeedsController FLEEING on hunted prey.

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
	# 1. Boids flocking separation & tether bounds
	var boids: Array[EcosystemBehaviorSimulator.BoidAgent] = []
	for i: int in range(6):
		var b := EcosystemBehaviorSimulator.BoidAgent.new()
		b.position = Vector3(float(i) * 0.4, 15.0, 0.0) # tightly clustered initially
		b.velocity = Vector3(5.0, 0.0, float(i - 2))
		boids.append(b)
	var b_res: Dictionary = {}
	for _t: int in range(15):
		b_res = EcosystemBehaviorSimulator.step_boids_flock(boids, Vector3(0, 15, 0), 0.15, 10.0, 14.0, 3.5, 35.0)
	_check(float(b_res.get("min_pair_dist", 0.0)) > 0.8, "Boids separation pushes clustered flockmates apart")
	_check(float(b_res.get("max_tether_dist", 999.0)) <= 45.0, "Boids anchor tether keeps flock cohesive near territory")

	# 2. Time-of-day & storm herd migration
	var corridor := {
		"graze_clearing": Vector3(0, 0, -40),
		"water_shore": Vector3(30, 0, -20),
		"night_bedding": Vector3(-25, 0, -60),
		"storm_valley": Vector3(-40, 0, -30),
	}
	_check(str(EcosystemBehaviorSimulator.resolve_migration_target(corridor, 6.5, "clear_day").get("phase", "")) == "DAWN_DUSK_GRAZE", "Dawn selects DAWN_DUSK_GRAZE clearing")
	_check(str(EcosystemBehaviorSimulator.resolve_migration_target(corridor, 13.0, "clear_day").get("phase", "")) == "MIDDAY_WATER", "Midday selects MIDDAY_WATER shoreline")
	_check(str(EcosystemBehaviorSimulator.resolve_migration_target(corridor, 23.0, "clear_day").get("phase", "")) == "NIGHT_BEDDING", "Night selects NIGHT_BEDDING cover")
	_check(str(EcosystemBehaviorSimulator.resolve_migration_target(corridor, 13.0, "alpine_blizzard").get("phase", "")) == "STORM_SHELTER", "Blizzard overrides midday with STORM_SHELTER")

	# 3. Trophic predator-prey STALK -> CHASE + prey flee trigger
	var reg := WildlifeSpeciesRegistry.new()
	var deer_needs := WildlifeNeedsController.AnimalNeedsState.new()
	var prey_list: Array[Dictionary] = [
		{"id": "stag_1", "species_id": "boreal_red_deer", "position": Vector3(40.0, 0.0, 0.0), "needs": deer_needs},
	]
	var stalk_r: Dictionary = EcosystemBehaviorSimulator.evaluate_predator_prey(reg, "boreal_gray_wolf", Vector3(0.0, 0.0, 0.0), prey_list, 55.0, 25.0)
	_check(str(stalk_r.get("mode", "")) == "STALK" and not bool(stalk_r.get("prey_flee_triggered", true)), "Wolf at 40m enters STALK without spooking deer yet")
	var chase_r: Dictionary = EcosystemBehaviorSimulator.evaluate_predator_prey(reg, "boreal_gray_wolf", Vector3(22.0, 0.0, 0.0), prey_list, 55.0, 25.0)
	_check(str(chase_r.get("mode", "")) == "CHASE" and bool(chase_r.get("prey_flee_triggered", false)), "Wolf closing to 18m enters CHASE and spooks deer into FLEEING")
	_check(deer_needs.activity == WildlifeNeedsController.ActivityState.FLEEING, "Hunted deer WildlifeNeedsState transitions to FLEEING")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
