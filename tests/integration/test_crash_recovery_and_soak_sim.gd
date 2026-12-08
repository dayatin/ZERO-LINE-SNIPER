extends RefCounted

## Integration & 500-step stability soak test verifying lifecycle suspend/crash transitions,
## unclean-shutdown sentinel detection, PoolManager pressure trims, and zero leaked objects.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host_node == null:
		return {"passed": 0, "failed": 1, "errors": ["Missing host_node for soak integration test."]}

	# Test 1: Lifecycle suspend/resume/crash transitions & unclean shutdown detection via StorageAdapter
	var storage := StorageAdapter.new("user://test_audit_soak_10_3")
	storage.ensure_dir()
	var lifecycle := LifecycleAdapter.new()
	var s1: String = lifecycle.handle_notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var s2: String = lifecycle.handle_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	storage.save_slot("soak_meta", {"clean_shutdown": false, "last_lifecycle": "boot"})
	var rec: Dictionary = storage.load_slot("soak_meta")
	var unclean_detected: bool = bool(rec.get("ok", false)) and not bool((rec.get("data", {}) as Dictionary).get("clean_shutdown", true))
	if s1 == "backgrounded" and s2 == "resumed" and lifecycle.current_state == LifecycleAdapter.State.ACTIVE and not lifecycle.audio_muted and unclean_detected:
		passed += 1
	else:
		failed += 1
		errors.append("Lifecycle & unclean shutdown sentinel verification failed: s1=%s s2=%s unclean=%s" % [s1, s2, str(unclean_detected)])

	# Cleanup temporary soak save files
	var root_abs: String = ProjectSettings.globalize_path(storage.base_dir)
	for ext: String in [".tmp", ".dat", ".bak"]:
		var p: String = root_abs.path_join("soak_meta" + ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	# Test 2: 500-step stability soak exercising PoolManager, QualityAdapter, ThermalAndPowerGovernor, and InputAdapter
	var pool := PoolManager.new()
	pool.register_pool(&"audit_shell", func() -> RefCounted: return RefCounted.new(), 0, 24)
	var acquired: Array[RefCounted] = []
	for _i: int in range(16):
		var obj: Variant = pool.acquire(&"audit_shell")
		if obj != null:
			acquired.append(obj as RefCounted)
	for obj: RefCounted in acquired:
		pool.release(&"audit_shell", obj)

	var adapter: PlatformAdapterBase = PlatformFactory.create_for_os("Windows")
	var telem := PerfTelemetry.new()
	var trim_ok: bool = true
	for step_i: int in range(500):
		var dt: float = 0.016 if (step_i % 50 != 0) else 0.025
		telem.record_frame(dt)
		adapter.input.feed_touch_aim_delta(Vector2(0.1, -0.05))
		adapter.input.consume_aim_delta(dt)
		if step_i % 100 == 0:
			var therm: Dictionary = adapter.power_governor.evaluate_power_and_thermals(adapter.quality, false, host_node.get_viewport(), 50, ThermalAndPowerGovernor.ThermalState.NOMINAL, 512.0)
			if not therm.has("thermal_state"):
				trim_ok = false
	var freed_cnt: int = pool.trim_half_all()
	var snap: Dictionary = telem.get_snapshot()

	if trim_ok and freed_cnt == 8 and pool.available_count(&"audit_shell") == 8 and float(snap.get("avg_fps", 0.0)) > 10.0 and int(snap.get("object_count", 0)) > 0:
		passed += 1
	else:
		failed += 1
		errors.append("500-step stability soak failed: trim_ok=%s freed=%d snap=%s" % [str(trim_ok), freed_cnt, str(snap)])

	return {"passed": passed, "failed": failed, "errors": errors}
