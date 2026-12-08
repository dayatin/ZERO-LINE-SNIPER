extends RefCounted

## Unit tests for Stage 1.1 Core Services and Five-Platform Adapters.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. PlatformFactory resolves all 5 mandatory OS targets accurately
	var expected := {
		"Windows": ["windows", "desktop", false, "forward_plus"],
		"Linux": ["linux", "desktop", false, "forward_plus"],
		"macOS": ["macos", "desktop", false, "forward_plus"],
		"Android": ["android", "mobile", true, "mobile"],
		"iOS": ["ios", "mobile", true, "mobile"],
	}
	for os_name: String in expected.keys():
		var ad: PlatformAdapterBase = PlatformFactory.create_for_os(os_name)
		var exp: Array = expected[os_name]
		if ad.platform_id == exp[0] and ad.display_form_factor == exp[1] and ad.supports_touch == exp[2] and ad.default_renderer == exp[3]:
			passed += 1
		else:
			failed += 1
			errors.append("PlatformFactory mismatch for %s: %s" % [os_name, str(ad.get_capabilities())])

	# 2. QualityAdapter hardware detection (Intel Arc iGPU -> Medium, RTX -> High, Android -> Low/Mobile-Battery)
	var qa := QualityAdapter.new()
	if qa.detect_recommended_tier("windows", "Intel(R) Arc(TM) 130T GPU (8GB)") == QualityAdapter.Tier.MEDIUM:
		passed += 1
	else:
		failed += 1
		errors.append("Intel Arc 130T should map to MEDIUM balanced tier")

	if qa.detect_recommended_tier("windows", "NVIDIA GeForce RTX 4070") == QualityAdapter.Tier.HIGH:
		passed += 1
	else:
		failed += 1
		errors.append("Discrete RTX GPU should map to HIGH tier")

	if qa.detect_recommended_tier("android", "Mali-G57") == QualityAdapter.Tier.MOBILE_BATTERY:
		passed += 1
	else:
		failed += 1
		errors.append("Mid-tier mobile GPU should map to MOBILE_BATTERY tier")

	# 3. QualityAdapter hysteresis scales down after >3s overrun and up after >10s headroom
	qa.apply_tier(QualityAdapter.Tier.HIGH, null, false)
	var scaled_down: bool = false
	for _i in range(4):
		if qa.evaluate_hysteresis(1.0, 26.0, null):
			scaled_down = true
	if scaled_down and qa.current_tier == QualityAdapter.Tier.MEDIUM:
		passed += 1
	else:
		failed += 1
		errors.append("Hysteresis failed to scale down HIGH -> MEDIUM after >3s overrun")

	var scaled_up: bool = false
	for _i in range(11):
		if qa.evaluate_hysteresis(1.0, 8.0, null):
			scaled_up = true
	if scaled_up and qa.current_tier == QualityAdapter.Tier.HIGH:
		passed += 1
	else:
		failed += 1
		errors.append("Hysteresis failed to scale up MEDIUM -> HIGH after >10s headroom")

	# 4. PoolManager pre-allocation, acquire, release & max cap
	var pool := PoolManager.new()
	var counter := [0]
	pool.register_pool(&"bullets", func() -> Dictionary:
		counter[0] += 1
		return {"id": counter[0]}
	, 2, 3)
	var b1: Variant = pool.acquire(&"bullets")
	var b2: Variant = pool.acquire(&"bullets")
	var b3: Variant = pool.acquire(&"bullets")
	var ok_reuse: bool = pool.release(&"bullets", b1) and pool.release(&"bullets", b2) and pool.release(&"bullets", b3)
	var capped: bool = not pool.release(&"bullets", {"id": 99})
	if ok_reuse and capped and pool.available_count(&"bullets") == 3 and counter[0] == 3:
		passed += 1
	else:
		failed += 1
		errors.append("PoolManager acquire/release/cap invariant failed")

	# 5. PerfTelemetry p95 and avg frame stats
	var tel := PerfTelemetry.new()
	for _i in range(19):
		tel.record_frame(0.010) # 10 ms
	tel.record_frame(0.030)     # 30 ms outlier
	var snap: Dictionary = tel.get_snapshot()
	if snap["frames_total"] == 20 and snap["p95_frame_ms"] >= 29.9 and snap["avg_frame_ms"] < 12.0:
		passed += 1
	else:
		failed += 1
		errors.append("PerfTelemetry snapshot math invalid: %s" % str(snap))

	# 6. LifecycleAdapter focus/pause/resume/memory pressure
	var lc := LifecycleAdapter.new()
	var ev1: String = lc.handle_notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var paused_ok: bool = (ev1 == "backgrounded" and lc.simulation_paused and lc.audio_muted)
	var ev2: String = lc.handle_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	var resumed_ok: bool = (ev2 == "resumed" and not lc.simulation_paused and not lc.audio_muted)
	lc.handle_memory_pressure(2)
	if paused_ok and resumed_ok and lc.last_memory_pressure_level == 2:
		passed += 1
	else:
		failed += 1
		errors.append("LifecycleAdapter state transitions failed")

	return {"passed": passed, "failed": failed, "errors": errors}
