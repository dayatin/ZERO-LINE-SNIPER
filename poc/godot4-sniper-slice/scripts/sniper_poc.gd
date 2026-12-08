extends Node3D

## Stage 0.2 Representative Sniper Vertical-Slice POC
## Validates 3D PBR rendering, wind shader, 6-DOF ballistics, FFP scope zoom/zeroing,
## adaptive quality tiers, responsive Desktop/Mobile HUD, and automated telemetry.

const BallisticsSolver = preload("res://scripts/ballistics_solver.gd")
const ZERO_DISTANCES := [100.0, 300.0, 600.0]
const ZOOM_FOVS := [65.0, 18.0, 7.5, 4.5] # 1x (hip), 4x, 10x, 16x
const ZOOM_LABELS := ["1x", "4x", "10x", "16x"]
const QUALITY_TIERS := ["High", "Medium", "Low"]

var solver: BallisticsSolver = BallisticsSolver.new()
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var hud_label: Label
var reticle_ctrl: Control
var mobile_panel: Control

var zoom_idx: int = 0
var zero_idx: int = 1 # Default 300m zero
var quality_idx: int = 0
var mobile_ui_mode: bool = false
var yaw: float = 0.0
var pitch: float = 0.0
var sway_time: float = 0.0

var active_projectiles: Array[Dictionary] = []
var last_shot_summary: String = "Ready — Press SPACE/LMB to fire, RMB/Z to zoom, Q/E zero, T quality, M mobile HUD"

# Benchmark harness state
var benchmark_mode: bool = false
var benchmark_out_path: String = "res://benchmark_results.json"
var bench_elapsed: float = 0.0
var bench_duration: float = 5.0
var bench_frame_times_ms: Array[float] = []
var bench_shots_fired: int = 0
var bench_hits_recorded: int = 0
var bench_phase: int = 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()

	if "--run-tests" in args:
		set_process(false)
		var exit_code := _run_ballistics_unit_tests()
		get_tree().quit(exit_code)
		return

	for a in args:
		if a == "--benchmark":
			benchmark_mode = true
		elif a.begins_with("--benchmark-out="):
			benchmark_out_path = a.substr("--benchmark-out=".length())

	_build_environment()
	_build_range_geometry()
	_build_camera_and_hud()
	_apply_quality_tier(quality_idx)

	if benchmark_mode:
		print("[POC] Starting automated 5-second GPU/ballistics benchmark...")
		zoom_idx = 2 # 10x scope
		camera.fov = ZOOM_FOVS[zoom_idx]


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.19, 0.34, 0.56)
	sky_mat.sky_horizon_color = Color(0.62, 0.70, 0.78)
	sky_mat.ground_bottom_color = Color(0.15, 0.17, 0.14)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.0007
	env.fog_light_color = Color(0.68, 0.74, 0.80)
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 700.0
	add_child(sun)


func _build_range_geometry() -> void:
	# Ground plane (800m x 240m range)
	var ground_body := StaticBody3D.new()
	ground_body.name = "RangeGround"
	var ground_mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240.0, 800.0)
	plane.subdivide_width = 16
	plane.subdivide_depth = 40
	ground_mesh_inst.mesh = plane
	ground_mesh_inst.position = Vector3(0.0, 0.0, -360.0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.24, 0.27, 0.20)
	ground_mat.roughness = 0.92
	ground_mesh_inst.material_override = ground_mat
	ground_body.add_child(ground_mesh_inst)

	var ground_col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240.0, 1.0, 800.0)
	ground_col.shape = box
	ground_col.position = Vector3(0.0, -0.5, -360.0)
	ground_body.add_child(ground_col)
	add_child(ground_body)

	# Wind-swaying foliage clusters along the range using custom wind shader
	var wind_shader: Shader = load("res://shaders/wind_foliage.gdshader")
	var foliage_mat := ShaderMaterial.new()
	foliage_mat.shader = wind_shader
	foliage_mat.set_shader_parameter("wind_dir", solver.wind_velocity.normalized())
	foliage_mat.set_shader_parameter("wind_strength", solver.wind_velocity.length())

	var foliage_mesh := BoxMesh.new()
	foliage_mesh.size = Vector3(0.45, 1.8, 0.45)

	for i in range(60):
		var z_pos: float = -25.0 - float(i) * 10.5
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var x_pos: float = side * (9.0 + float((i * 7) % 18))
		var bush := MeshInstance3D.new()
		bush.mesh = foliage_mesh
		bush.material_override = foliage_mat
		bush.position = Vector3(x_pos, 0.9, z_pos)
		add_child(bush)

	# Distance-staged steel targets at 100m, 300m, 600m
	var target_specs := [
		{"dist": 100.0, "x": -4.0, "color": Color(0.85, 0.25, 0.20)},
		{"dist": 300.0, "x": 0.0,  "color": Color(0.92, 0.62, 0.14)},
		{"dist": 600.0, "x": 6.0,  "color": Color(0.20, 0.72, 0.90)}
	]
	for spec in target_specs:
		var t_body := StaticBody3D.new()
		t_body.name = "Target_%dm" % int(spec.dist)
		t_body.position = Vector3(spec.x, 1.7, -spec.dist)
		t_body.set_meta("distance_m", spec.dist)

		var t_mesh := MeshInstance3D.new()
		var t_box := BoxMesh.new()
		t_box.size = Vector3(1.2, 1.8, 0.2)
		t_mesh.mesh = t_box
		var t_mat := StandardMaterial3D.new()
		t_mat.albedo_color = spec.color
		t_mat.metallic = 0.55
		t_mat.roughness = 0.35
		t_mesh.material_override = t_mat
		t_body.add_child(t_mesh)

		var t_col := CollisionShape3D.new()
		var t_shape := BoxShape3D.new()
		t_shape.size = Vector3(1.2, 1.8, 0.25)
		t_col.shape = t_shape
		t_body.add_child(t_col)
		add_child(t_body)


func _build_camera_and_hud() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 1.7, 0.0)
	camera.fov = ZOOM_FOVS[zoom_idx]
	camera.far = 1500.0
	camera.current = true
	add_child(camera)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	# Scope MIL reticle overlay
	reticle_ctrl = Control.new()
	reticle_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	reticle_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_ctrl.draw.connect(_draw_reticle)
	canvas.add_child(reticle_ctrl)

	# Telemetry HUD
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	canvas.add_child(panel)

	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 14)
	panel.add_child(hud_label)

	# Responsive Mobile Touch Controls (toggled with M)
	mobile_panel = HBoxContainer.new()
	mobile_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	mobile_panel.offset_top = -84
	mobile_panel.offset_left = 24
	mobile_panel.offset_right = -24
	mobile_panel.offset_bottom = -16
	mobile_panel.visible = mobile_ui_mode
	canvas.add_child(mobile_panel)

	var btn_fire := Button.new()
	btn_fire.text = "FIRE"
	btn_fire.custom_minimum_size = Vector2(120, 56)
	btn_fire.pressed.connect(_fire_round)
	mobile_panel.add_child(btn_fire)

	var btn_zoom := Button.new()
	btn_zoom.text = "ZOOM"
	btn_zoom.custom_minimum_size = Vector2(110, 56)
	btn_zoom.pressed.connect(_cycle_zoom)
	mobile_panel.add_child(btn_zoom)

	var btn_zero := Button.new()
	btn_zero.text = "ZERO"
	btn_zero.custom_minimum_size = Vector2(110, 56)
	btn_zero.pressed.connect(_cycle_zero)
	mobile_panel.add_child(btn_zero)


func _draw_reticle() -> void:
	if zoom_idx == 0:
		return
	var vp := reticle_ctrl.get_viewport_rect().size
	var center := vp * 0.5
	var radius: float = minf(vp.x, vp.y) * 0.42
	# Scope bezel ring
	reticle_ctrl.draw_arc(center, radius, 0.0, TAU, 96, Color(0.02, 0.02, 0.02, 0.92), 6.0)
	# Crosshairs
	reticle_ctrl.draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), Color(0.08, 0.08, 0.08, 0.85), 1.5)
	reticle_ctrl.draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), Color(0.08, 0.08, 0.08, 0.85), 1.5)
	# FFP MIL hash marks scaled with zoom
	var mil_px: float = 16.0 * float(zoom_idx)
	for i in range(1, 5):
		var off: float = mil_px * float(i)
		if off < radius * 0.85:
			reticle_ctrl.draw_line(center + Vector2(-8, off), center + Vector2(8, off), Color(0.1, 0.1, 0.1, 0.85), 1.5)
			reticle_ctrl.draw_line(center + Vector2(off, -6), center + Vector2(off, 6), Color(0.1, 0.1, 0.1, 0.85), 1.5)
			reticle_ctrl.draw_line(center + Vector2(-off, -6), center + Vector2(-off, 6), Color(0.1, 0.1, 0.1, 0.85), 1.5)


func _unhandled_input(event: InputEvent) -> void:
	if benchmark_mode:
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_SPACE:
				_fire_round()
			KEY_Z:
				_cycle_zoom()
			KEY_E:
				_cycle_zero()
			KEY_Q:
				zero_idx = (zero_idx + ZERO_DISTANCES.size() - 1) % ZERO_DISTANCES.size()
			KEY_T:
				quality_idx = (quality_idx + 1) % QUALITY_TIERS.size()
				_apply_quality_tier(quality_idx)
			KEY_M:
				mobile_ui_mode = not mobile_ui_mode
				mobile_panel.visible = mobile_ui_mode
			KEY_ESCAPE:
				get_tree().quit(0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_fire_round()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cycle_zoom()


func _cycle_zoom() -> void:
	zoom_idx = (zoom_idx + 1) % ZOOM_FOVS.size()
	camera.fov = ZOOM_FOVS[zoom_idx]
	reticle_ctrl.queue_redraw()


func _cycle_zero() -> void:
	zero_idx = (zero_idx + 1) % ZERO_DISTANCES.size()


func _apply_quality_tier(tier_idx: int) -> void:
	var vp := get_viewport()
	match tier_idx:
		0: # High
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			sun.shadow_enabled = true
			world_env.environment.fog_enabled = true
		1: # Medium
			vp.scaling_3d_scale = 0.85
			vp.msaa_3d = Viewport.MSAA_2X
			sun.shadow_enabled = true
			world_env.environment.fog_enabled = true
		2: # Low / Mobile Battery
			vp.scaling_3d_scale = 0.70
			vp.msaa_3d = Viewport.MSAA_DISABLED
			sun.shadow_enabled = false
			world_env.environment.fog_enabled = false


func _fire_round() -> void:
	var zero_dist: float = ZERO_DISTANCES[zero_idx]
	var zero_pitch: float = solver.compute_zero_pitch_rad(zero_dist)
	var basis := camera.global_transform.basis
	var forward: Vector3 = (-basis.z).normalized()
	var launch_dir: Vector3 = (forward + basis.y * tan(zero_pitch)).normalized()

	var tracer := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	tracer.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.75, 0.2)
	mat.emission_energy_multiplier = 3.0
	tracer.material_override = mat
	tracer.position = camera.global_position + forward * 1.0
	add_child(tracer)

	active_projectiles.append({
		"pos": tracer.position,
		"vel": launch_dir * solver.muzzle_velocity,
		"origin": tracer.position,
		"age": 0.0,
		"node": tracer
	})
	bench_shots_fired += 1


func _process(delta: float) -> void:
	sway_time += delta
	if benchmark_mode:
		_step_benchmark(delta)
	else:
		# Subtle breathing sway
		var sway_y: float = sin(sway_time * 1.4) * 0.0012
		camera.rotation = Vector3(pitch + sway_y, yaw, 0.0)

	_step_projectiles(delta)
	_update_hud()


func _step_projectiles(delta: float) -> void:
	var space_state := get_world_3d().direct_space_state
	var substeps := 4
	var sub_dt: float = clampf(delta, 0.001, 0.05) / float(substeps)

	var i := active_projectiles.size() - 1
	while i >= 0:
		var p: Dictionary = active_projectiles[i]
		var hit_found := false
		for _s in range(substeps):
			var prev_pos: Vector3 = p.pos
			var res := solver.step_rk4(p.pos, p.vel, sub_dt, solver.wind_velocity)
			p.pos = res.pos
			p.vel = res.vel
			p.age += sub_dt

			var query := PhysicsRayQueryParameters3D.create(prev_pos, p.pos)
			var hit := space_state.intersect_ray(query)
			if not hit.is_empty():
				var dist: float = p.origin.distance_to(hit.position)
				var collider_name: String = hit.collider.name if hit.collider else "Unknown"
				last_shot_summary = "IMPACT: %s @ %.1fm | ToF %.3fs | V_imp %.0fm/s" % [
					collider_name, dist, p.age, p.vel.length()
				]
				if collider_name.begins_with("Target_"):
					bench_hits_recorded += 1
				hit_found = true
				break

		if hit_found or p.age > 3.5:
			if is_instance_valid(p.node):
				p.node.queue_free()
			active_projectiles.remove_at(i)
		else:
			p.node.position = p.pos
		i -= 1


func _step_benchmark(delta: float) -> void:
	bench_elapsed += delta
	bench_frame_times_ms.append(delta * 1000.0)

	# Sweep camera smoothly across the 300m target and cycle quality tiers
	var sweep: float = sin(bench_elapsed * 0.9) * 0.04
	camera.rotation = Vector3(0.0, sweep, 0.0)

	if bench_phase == 0 and bench_elapsed >= 0.8:
		bench_phase = 1
		zero_idx = 1 # 300m
		camera.rotation = Vector3.ZERO
		_fire_round()
	elif bench_phase == 1 and bench_elapsed >= 2.0:
		bench_phase = 2
		_apply_quality_tier(1) # Medium
		_fire_round()
	elif bench_phase == 2 and bench_elapsed >= 3.5:
		bench_phase = 3
		_apply_quality_tier(2) # Low
		_fire_round()

	if bench_elapsed >= bench_duration:
		_write_benchmark_report()
		get_tree().quit(0)


func _write_benchmark_report() -> void:
	var sorted_ms := bench_frame_times_ms.duplicate()
	sorted_ms.sort()
	var n := sorted_ms.size()
	var sum_ms := 0.0
	for v in sorted_ms:
		sum_ms += v
	var avg_ms: float = sum_ms / maxf(float(n), 1.0)
	var p95_ms: float = sorted_ms[clampi(int(float(n) * 0.95), 0, max(n - 1, 0))] if n > 0 else 0.0
	var p99_ms: float = sorted_ms[clampi(int(float(n) * 0.99), 0, max(n - 1, 0))] if n > 0 else 0.0

	var report := {
		"engine_version": Engine.get_version_info().string,
		"os_name": OS.get_name(),
		"gpu_adapter": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"rendering_method": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"frames_sampled": n,
		"duration_s": snappedf(bench_elapsed, 0.01),
		"avg_fps": snappedf(1000.0 / maxf(avg_ms, 0.001), 0.1),
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p95_frame_ms": snappedf(p95_ms, 0.01),
		"p99_frame_ms": snappedf(p99_ms, 0.01),
		"static_ram_mb": snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1),
		"peak_ram_mb": snappedf(float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0), 0.1),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"shots_fired": bench_shots_fired,
		"target_hits": bench_hits_recorded,
		"last_shot": last_shot_summary
	}

	var json_str := JSON.stringify(report, "  ")
	var out_file := FileAccess.open(benchmark_out_path, FileAccess.WRITE)
	if out_file:
		out_file.store_string(json_str + "\n")
		out_file.close()
		print("[POC] Benchmark report saved to: ", benchmark_out_path)
	else:
		push_error("[POC] Failed to write benchmark report to: " + benchmark_out_path)
	print(json_str)


func _update_hud() -> void:
	var fps := Engine.get_frames_per_second()
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	hud_label.text = (
		"ZERO LINE — Stage 0.2 Engine Eval POC (%s)\n"
		+ "FPS: %d | RAM: %.1f MB | Tier: %s | UI: %s\n"
		+ "Optic: %s | Zero: %dm | Wind: (%.1f, %.1f) m/s | Alt: %dm\n"
		+ "%s"
	) % [
		RenderingServer.get_video_adapter_name(),
		fps,
		ram_mb,
		QUALITY_TIERS[quality_idx],
		"Mobile" if mobile_ui_mode else "Desktop",
		ZOOM_LABELS[zoom_idx],
		int(ZERO_DISTANCES[zero_idx]),
		solver.wind_velocity.x,
		solver.wind_velocity.z,
		int(solver.altitude_m),
		last_shot_summary
	]


func _run_ballistics_unit_tests() -> int:
	print("[TEST] Running BallisticsSolver unit tests...")
	# 1. Air density decreases with altitude
	var s: BallisticsSolver = BallisticsSolver.new()
	var failures: Array[String] = []

	s.altitude_m = 0.0
	var rho_sea: float = s.get_air_density()
	s.altitude_m = 2000.0
	var rho_high: float = s.get_air_density()
	if not (rho_high < rho_sea and rho_sea > 1.20 and rho_sea < 1.25):
		failures.append("Air density altitude scaling failed: sea=%.4f high=%.4f" % [rho_sea, rho_high])

	# 2. Flat shot at 300m drops due to gravity & loses velocity due to drag
	s.altitude_m = 400.0
	var flat_300: Dictionary = s.simulate_to_distance(Vector3.ZERO, Vector3(0, 0, -1), 300.0, Vector3.ZERO)
	if not flat_300.reached or flat_300.drop_m >= -0.4 or flat_300.speed_mps >= s.muzzle_velocity:
		failures.append("Flat 300m gravity/drag failed: %s" % str(flat_300))

	# 3. Zeroed shots at 100m, 300m, 600m land within 2 cm vertical error in calm wind
	for dist: float in [100.0, 300.0, 600.0]:
		var zp: float = s.compute_zero_pitch_rad(dist)
		var dir := Vector3(0.0, sin(zp), -cos(zp))
		var res: Dictionary = s.simulate_to_distance(Vector3.ZERO, dir, dist, Vector3.ZERO)
		if not res.reached or absf(res.drop_m) > 0.02:
			failures.append("Zeroing at %dm exceeded 2cm tolerance: drop=%.4fm" % [int(dist), res.drop_m])

	# 4. Positive +X crosswind drifts bullet in +X direction at 600m
	var zp600: float = s.compute_zero_pitch_rad(600.0)
	var dir600 := Vector3(0.0, sin(zp600), -cos(zp600))
	var windy: Dictionary = s.simulate_to_distance(Vector3.ZERO, dir600, 600.0, Vector3(5.0, 0.0, 0.0))
	if not windy.reached or windy.drift_m <= 0.15:
		failures.append("Crosswind drift at 600m failed: drift=%.4fm" % windy.drift_m)

	if failures.is_empty():
		print("[TEST] PASS: All 4 ballistics test suites passed (600m 5m/s crosswind drift = %.3fm, ToF = %.3fs, V_imp = %.1fm/s)." % [
			windy.drift_m, windy.time_s, windy.speed_mps
		])
		return 0
	else:
		for f in failures:
			push_error("[TEST] FAIL: " + f)
		return 1
