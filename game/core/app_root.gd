extends Node3D

## Zero Line — Production Application Root (Stage 1.1)
## Wires platform adapters, adaptive quality/hysteresis, shader prewarming,
## lifecycle events, and CLI test/smoke modes.

var platform: PlatformAdapterBase
var pool_manager: PoolManager = PoolManager.new()
var telemetry: PerfTelemetry = PerfTelemetry.new()
var prewarmer: ShaderPrewarmer = ShaderPrewarmer.new()

var _status_label: Label
var _telemetry_accum: float = 0.0
var _smoke_boot: bool = false
var _smoke_frames: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()

	if "--run-tests" in args:
		set_process(false)
		var rc: int = _run_test_suites()
		get_tree().quit(rc)
		return

	for a: String in args:
		if a == "--smoke-boot":
			_smoke_boot = true

	_bootstrap_services()
	_build_bootstrap_overlay()


func _bootstrap_services() -> void:
	platform = PlatformFactory.create_for_os(OS.get_name())
	var gpu_name: String = "headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
	var rec_tier: QualityAdapter.Tier = platform.quality.detect_recommended_tier(platform.platform_id, gpu_name)
	var profile: Dictionary = platform.quality.apply_tier(rec_tier, get_viewport(), false)

	ServiceRegistry.register_service(&"platform", platform)
	ServiceRegistry.register_service(&"pool_manager", pool_manager)
	ServiceRegistry.register_service(&"telemetry", telemetry)

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.28, 0.31, 0.27)
	base_mat.roughness = 0.6
	var warm_res: Dictionary = prewarmer.warmup_materials(self, [base_mat])

	EventBus.quality_tier_changed.emit(int(rec_tier), profile["name"], profile["render_scale"])
	EventBus.shader_warmup_completed.emit(int(warm_res["compiled"]), float(warm_res["duration_ms"]))


func _build_bootstrap_overlay() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	canvas.add_child(panel)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	panel.add_child(_status_label)
	_refresh_overlay()


func _refresh_overlay() -> void:
	if _status_label == null or platform == null:
		return
	var snap: Dictionary = telemetry.get_snapshot()
	var gpu_name: String = "Headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_video_adapter_name()
	var tier_name: String = QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)]
	_status_label.text = (
		"ZERO LINE — Stage 1.1 Bootstrap (%s / %s)\n"
		+ "GPU: %s | Quality Tier: %s (Scale %.2f, PiP: %s)\n"
		+ "FPS: %.1f | Avg: %.2f ms | p95: %.2f ms | RAM: %.1f MB | Lifecycle: %s"
	) % [
		platform.platform_id.to_upper(),
		platform.display_form_factor,
		gpu_name,
		tier_name,
		platform.quality.render_scale,
		str(platform.quality.pip_scope_enabled),
		snap["avg_fps"],
		snap["avg_frame_ms"],
		snap["p95_frame_ms"],
		snap["static_ram_mb"],
		str(platform.lifecycle.current_state),
	]


func _process(delta: float) -> void:
	if platform == null:
		return
	telemetry.record_frame(delta)
	if platform.quality.evaluate_hysteresis(delta, telemetry.get_p95_frame_ms(), get_viewport()):
		var t_idx: int = int(platform.quality.current_tier)
		EventBus.quality_tier_changed.emit(t_idx, QualityAdapter.TIER_NAMES[t_idx], platform.quality.render_scale)

	_telemetry_accum += delta
	if _telemetry_accum >= 0.25:
		_telemetry_accum = 0.0
		var snap: Dictionary = telemetry.get_snapshot()
		EventBus.telemetry_updated.emit(snap)
		_refresh_overlay()

	if _smoke_boot:
		_smoke_frames += 1
		if _smoke_frames >= 10:
			print("[SMOKE] Zero Line Stage 1.1 bootstrap verified (%d frames, tier=%s)" % [
				_smoke_frames,
				QualityAdapter.TIER_NAMES[int(platform.quality.current_tier)],
			])
			get_tree().quit(0)


func _notification(what: int) -> void:
	if platform == null:
		return
	var state_str: String = platform.lifecycle.handle_notification(what)
	if not state_str.is_empty():
		EventBus.lifecycle_state_changed.emit(state_str)
	if what == MainLoop.NOTIFICATION_APPLICATION_PAUSED or what == Node.NOTIFICATION_WM_CLOSE_REQUEST:
		# Flush clean runtime state on background/exit
		var autosave := {"last_lifecycle": state_str, "tier": int(platform.quality.current_tier)}
		var res: Dictionary = platform.storage.save_slot("autosave_meta", autosave)
		if res.get("ok", false):
			EventBus.save_completed.emit("autosave_meta", false)


func _run_test_suites() -> int:
	var runner_script: Script = load("res://core/test_harness.gd")
	var runner: Object = runner_script.new()
	return int(runner.call("run_all"))
