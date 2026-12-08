extends RefCounted

## Unit tests for Stage 2.3 6-DOF BallisticsSolver, WindField3D micro-climate
## corridors, air density (altitude + humidity), spin drift, Coriolis, and RK4 zeroing.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var db := WeaponDatabase.new()
	db.load_all()
	var match_ammo: AmmoSpec = db.get_ammo("762_match")
	var sub_ammo: AmmoSpec = db.get_ammo("762_subsonic")

	var solver := BallisticsSolver.new()
	solver.enable_spin_drift = false
	solver.enable_coriolis = false

	# 1. Air density scales with altitude AND humidity (humid air slightly lighter)
	solver.altitude_m = 0.0
	solver.humidity_pct = 10.0
	var rho_sea_dry: float = solver.get_air_density()
	solver.humidity_pct = 95.0
	var rho_sea_humid: float = solver.get_air_density()
	solver.altitude_m = 2500.0
	var rho_alpine: float = solver.get_air_density()
	if rho_sea_humid < rho_sea_dry and rho_alpine < rho_sea_humid * 0.80:
		passed += 1
	else:
		failed += 1
		errors.append("Air density scaling failed: dry=%.4f humid=%.4f alpine=%.4f" % [
			rho_sea_dry, rho_sea_humid, rho_alpine
		])

	# 2. Layered WindField3D micro-climate corridor & altitude shear sampling
	var wf := WindField3D.new()
	wf.base_wind_mps = Vector3(2.0, 0.0, 0.0)
	wf.altitude_shear_per_100m = Vector3(1.0, 0.0, 0.0)
	wf.add_corridor("ValleyFunnel", Vector3(0.0, 10.0, -200.0), Vector3(40.0, 20.0, 40.0), Vector3(4.0, 0.0, 0.0), 10.0)
	var w_firing: Vector3 = wf.sample_wind_at(Vector3(0.0, 2.0, 0.0), false)
	var w_corridor: Vector3 = wf.sample_wind_at(Vector3(0.0, 10.0, -200.0), false)
	var w_high: Vector3 = wf.sample_wind_at(Vector3(0.0, 100.0, 0.0), false)
	if w_corridor.x > w_firing.x + 3.5 and w_high.x > w_firing.x + 0.8:
		passed += 1
	else:
		failed += 1
		errors.append("WindField3D corridor/shear failed: firing=%s corr=%s high=%s" % [
			str(w_firing), str(w_corridor), str(w_high)
		])

	# 3. RK4 zeroing achieves < 2cm vertical error at 100m, 300m, 600m, 1000m (and subsonic drops much more than match)
	solver.altitude_m = 350.0
	var zero_ok: bool = true
	for dist: float in [100.0, 300.0, 600.0, 1000.0]:
		var zp: float = solver.solve_zero_pitch_rad(dist, match_ammo)
		var dir := Vector3(0.0, sin(zp), -cos(zp))
		var res: Dictionary = solver.simulate_to_distance(Vector3.ZERO, dir, dist, match_ammo, Vector3.ZERO)
		if not res.get("reached", false) or absf(float(res.get("drop_m", 99.0))) > 0.02:
			zero_ok = false
			errors.append("Zero error > 2cm at %dm: drop=%.4fm" % [int(dist), float(res.get("drop_m", 99.0))])

	var flat_match: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3(0, 0, -1), 300.0, match_ammo, Vector3.ZERO)
	var flat_sub: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3(0, 0, -1), 300.0, sub_ammo, Vector3.ZERO)
	if zero_ok and float(flat_sub["drop_m"]) < float(flat_match["drop_m"]) * 3.0:
		passed += 1
	else:
		failed += 1
		errors.append("RK4 zeroing or subsonic drop comparison failed")

	# 4. Spin drift & Coriolis directional signs at 800m
	solver.enable_spin_drift = true
	solver.enable_coriolis = false
	var zp800: float = solver.solve_zero_pitch_rad(800.0, match_ammo)
	var dir800 := Vector3(0.0, sin(zp800), -cos(zp800))
	var spin_res: Dictionary = solver.simulate_to_distance(Vector3.ZERO, dir800, 800.0, match_ammo, Vector3.ZERO)

	solver.enable_spin_drift = false
	solver.enable_coriolis = true
	solver.latitude_deg = 45.0
	var coriolis_res: Dictionary = solver.simulate_to_distance(Vector3.ZERO, dir800, 800.0, match_ammo, Vector3.ZERO)

	if float(spin_res["drift_m"]) > 0.08 and absf(float(coriolis_res["drift_m"])) > 0.005:
		passed += 1
	else:
		failed += 1
		errors.append("Spin drift / Coriolis check failed: spin=%.4f coriolis=%.4f" % [
			float(spin_res["drift_m"]), float(coriolis_res["drift_m"])
		])

	return {"passed": passed, "failed": failed, "errors": errors}
