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

	# 4. PerfTelemetry 1% low and 0.1% low FPS math & empty safety (P31.1)
	var empty_samples: Array[float] = []
	var empty_low: float = PerfTelemetry.compute_low_fps_from_ms(empty_samples, 0.01)
	var samples_200: Array[float] = []
	for k: int in range(198):
		samples_200.append(10.0)
	samples_200.append(25.0)
	samples_200.append(50.0)
	var low_1pct: float = PerfTelemetry.compute_low_fps_from_ms(samples_200, 0.01) # slowest 2 avg=37.5ms -> 26.67 FPS
	var low_01pct: float = PerfTelemetry.compute_low_fps_from_ms(samples_200, 0.001) # slowest 1=50.0ms -> 20.0 FPS
	var snap_1pct: float = float(snap.get("one_percent_low_fps", 0.0))
	var snap_01pct: float = float(snap.get("point_one_percent_low_fps", 0.0))
	var snap_avg: float = float(snap.get("avg_fps", 0.0))
	if empty_low == 0.0 and absf(low_1pct - 26.6667) < 0.2 and absf(low_01pct - 20.0) < 0.2 and snap_01pct <= snap_1pct and snap_1pct <= snap_avg and snap_1pct > 0.0:
		passed += 1
	else:
		failed += 1
		errors.append("PerfTelemetry 1%/0.1% low FPS check failed (low1=%.2f low01=%.2f snap=%s)" % [low_1pct, low_01pct, str(snap)])

	return {"passed": passed, "failed": failed, "errors": errors}
