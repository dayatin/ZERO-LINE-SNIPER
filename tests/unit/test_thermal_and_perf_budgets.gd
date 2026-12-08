extends RefCounted

## Unit tests for Stage 10.1: ThermalAndPowerGovernor FPS caps & thermal ceilings,
## QualityAdapter mobile auto-upscale caps, PoolManager.trim_half_all, and PerfTelemetry p99.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Mobile thermal/battery pressure throttles FPS & locks tier to MOBILE_BATTERY
	var q := QualityAdapter.new()
	q.detect_recommended_tier("android", "Mali-G78")
	q.apply_tier(QualityAdapter.Tier.LOW, null, false)
	var gov := ThermalAndPowerGovernor.new()
	var crit_res: Dictionary = gov.evaluate_power_and_thermals(q, true, null, 15, ThermalAndPowerGovernor.ThermalState.CRITICAL, 400.0)
	var up_blocked: bool = not q.evaluate_hysteresis(12.0, 4.0, null)

	if (
		int(crit_res["target_fps_cap"]) == 30
		and bool(crit_res["clamped_tier"])
		and q.current_tier == QualityAdapter.Tier.MOBILE_BATTERY
		and q.auto_upscale_ceiling == QualityAdapter.Tier.MEDIUM
		and up_blocked
	):
		passed += 1
	else:
		failed += 1
		errors.append("ThermalAndPowerGovernor mobile throttling or hysteresis ceiling failed")

	# 2. Memory pressure warning & PoolManager.trim_half_all()
	var pm := PoolManager.new()
	pm.register_pool(&"test_obj", func() -> Dictionary: return {"id": 1}, 12, 32)
	var before_cnt: int = pm.available_count(&"test_obj")
	var mem_res: Dictionary = gov.evaluate_power_and_thermals(q, true, null, 85, ThermalAndPowerGovernor.ThermalState.NOMINAL, 1750.0)
	var trimmed: int = pm.trim_half_all()
	var after_cnt: int = pm.available_count(&"test_obj")
	if int(mem_res["memory_warning_level"]) >= 1 and before_cnt == 12 and trimmed == 6 and after_cnt == 6:
		passed += 1
	else:
		failed += 1
		errors.append("Memory pressure detection or PoolManager.trim_half_all() failed")

	# 3. PerfTelemetry p99 & VRAM/object snapshot
	var pt := PerfTelemetry.new()
	for i: int in range(50):
		pt.record_frame(0.012 if i < 48 else 0.045)
	var snap: Dictionary = pt.get_snapshot()
	if float(snap.get("p99_frame_ms", 0.0)) >= 40.0 and snap.has("video_mem_mb") and int(snap.get("object_count", 0)) > 0:
		passed += 1
	else:
		failed += 1
		errors.append("PerfTelemetry p99 or VRAM/object snapshot verification failed")

	return {"passed": passed, "failed": failed, "errors": errors}
