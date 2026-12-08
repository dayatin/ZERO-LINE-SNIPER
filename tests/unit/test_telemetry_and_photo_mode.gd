extends RefCounted

## Unit tests for Stage 8.5: ShotTelemetryRecorder RK4 arc breadcrumbs & debrief JSON,
## plus PhotoModeController 28m tether clamp, FOV/Roll/DOF lens limits & camera cleanup.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. ShotTelemetryRecorder captures launch + RK4 breadcrumbs + impact + hit-zone telemetry
	var wdb := WeaponDatabase.new(); wdb.load_all()
	var solver := BallisticsSolver.new()
	var rec := ShotTelemetryRecorder.new()
	rec.auto_listen_events = false
	rec.bind_ballistics(solver, wdb)

	rec._on_projectile_launched("mr762_talon", "762_ap", Vector3.ZERO, Vector3(0.0, 2.0, -880.0))
	rec._on_projectile_impacted({
		"distance_m": 145.5,
		"impact_speed_mps": 762.0,
		"energy_j": 3280.0,
		"outcome": "STOP",
		"surface_material": "armor_plate",
		"hit_pos": Vector3(0.0, 0.2, -145.5),
	})
	rec._on_hit_zone_damaged("SniperTarget_01", "HEAD", 300.0, true, 0.0)
	var exp_json: String = rec.export_replay_json()
	var d_ok: bool = (
		rec.records.size() == 1
		and (rec.records[0]["arc_points"] as Array).size() >= 16
		and is_equal_approx(float(rec.records[0]["distance_m"]), 145.5)
		and bool(rec.records[0]["armor_defeated"])
		and exp_json.contains("SniperTarget_01")
	)
	rec.free()
	if d_ok:
		passed += 1
	else:
		failed += 1
		errors.append("ShotTelemetryRecorder launch/impact/arc recording or JSON export failed")

	# 2. PhotoModeController tether clamp (<= 28m) and FOV/Roll limits
	var photo := PhotoModeController.new()
	photo.enter_photo_mode(null, null, Vector3(10.0, 2.0, -20.0))
	var moved_pos: Vector3 = photo.move_freecam(Vector3(120.0, 0.0, 0.0), null)
	photo.set_lens_controls(10.0, 45.0, true, 24.0)
	var dist_from_anchor: float = moved_pos.distance_to(Vector3(10.0, 2.0, -20.0))
	var p_ok: bool = (
		photo.active
		and dist_from_anchor <= PhotoModeController.MAX_TETHER_RADIUS_M + 0.05
		and is_equal_approx(photo.fov_deg, PhotoModeController.FOV_MIN_DEG)
		and is_equal_approx(photo.roll_deg, PhotoModeController.MAX_ROLL_DEG)
		and photo.dof_enabled
		and photo.toggle_grid() == false
	)
	photo.exit_photo_mode()
	photo.free()

	if p_ok:
		passed += 1
	else:
		failed += 1
		errors.append("PhotoModeController tether clamp or FOV/Roll lens bounds failed")

	return {"passed": passed, "failed": failed, "errors": errors}
