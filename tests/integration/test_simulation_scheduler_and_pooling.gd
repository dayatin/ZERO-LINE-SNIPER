extends RefCounted

## Integration tests for Subphase P31.7:
## Verifies SimulationScheduler priority-tiered execution, accumulated delta conservation,
## round-robin LOW task budget capping, and PoolManager.get_pool_stats() telemetry.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var sched := SimulationScheduler.new()
	sched.max_low_tasks_per_step = 1
	var deltas := {"crit": 0.0, "std": 0.0, "l1": 0.0, "l2": 0.0}

	sched.register_task(&"crit", func(dt: float) -> void: deltas["crit"] = float(deltas["crit"]) + dt, SimulationScheduler.Priority.CRITICAL, 0.0)
	sched.register_task(&"std", func(dt: float) -> void: deltas["std"] = float(deltas["std"]) + dt, SimulationScheduler.Priority.STANDARD, 0.10)
	sched.register_task(&"l1", func(dt: float) -> void: deltas["l1"] = float(deltas["l1"]) + dt, SimulationScheduler.Priority.LOW, 0.05)
	sched.register_task(&"l2", func(dt: float) -> void: deltas["l2"] = float(deltas["l2"]) + dt, SimulationScheduler.Priority.LOW, 0.05)

	# Run 6 steps of 0.05s = 0.30s total
	for _i: int in range(6):
		sched.step(0.05)

	var telem: Dictionary = sched.get_scheduler_telemetry()
	if (
		absf(float(deltas["crit"]) - 0.30) < 0.001
		and absf(float(deltas["std"]) - 0.30) < 0.001
		and absf(float(deltas["l1"]) - 0.25) < 0.001
		and absf(float(deltas["l2"]) - 0.30) < 0.001
		and int(telem.get("total_deferred", 0)) >= 1
	):
		passed += 1
	else:
		failed += 1
		errors.append("SimulationScheduler delta conservation/budget cap mismatch: deltas=%s telem=%s" % [str(deltas), str(telem)])

	# Verify PoolManager telemetry tracks hits, misses, releases, and hit_ratio
	var pm := PoolManager.new()
	pm.register_pool(&"casings", func() -> Dictionary: return {"c": 1}, 2, 8)
	var a: Variant = pm.acquire(&"casings") # hit
	var b: Variant = pm.acquire(&"casings") # hit
	var c: Variant = pm.acquire(&"casings") # miss (alloc)
	pm.release(&"casings", a)
	pm.release(&"casings", b)
	pm.release(&"casings", c)
	var ps: Dictionary = pm.get_pool_stats()
	if (
		int(ps.get("pools_registered", 0)) == 1
		and int(ps.get("total_available", 0)) == 3
		and int(ps.get("hits", 0)) == 2
		and int(ps.get("misses", 0)) == 1
		and int(ps.get("releases", 0)) == 3
		and absf(float(ps.get("hit_ratio", 0.0)) - 0.667) < 0.01
	):
		passed += 1
	else:
		failed += 1
		errors.append("PoolManager.get_pool_stats() mismatch: %s" % str(ps))

	return {"passed": passed, "failed": failed, "errors": errors}
