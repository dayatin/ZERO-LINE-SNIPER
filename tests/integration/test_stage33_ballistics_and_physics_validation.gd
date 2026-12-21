extends RefCounted

## Ballistics, Collision & Physics Validation Suite (Subphase P33.2).
## Quantitatively validates extreme-range RK4 trajectories (100-1500m), step-size
## convergence, air density laws, spin drift polarity, wind-corridor falloff,
## grazing angles, HitZoneTarget multipliers, and ragdoll impulse clamping/settling.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s (%s)" % [label, detail])


func run_tests() -> Dictionary:
	var solver := BallisticsSolver.new()
	var ammo := AmmoSpec.new()
	ammo.id = "762_match_val"
	ammo.muzzle_velocity_mps = 860.0
	ammo.ballistic_coefficient_g7 = 0.245
	ammo.bullet_mass_kg = 0.01134
	ammo.cross_section_m2 = 0.000048
	ammo.armor_penetration_mm = 12.0
	ammo.base_damage = 100.0

	# 1. Extreme-range RK4 monotonic drop, velocity decay, flight time, no NaN/INF
	var ranges: Array[float] = [100.0, 500.0, 1000.0, 1500.0]
	var prev_drop: float = 0.0
	var prev_speed: float = ammo.muzzle_velocity_mps + 1.0
	var prev_time: float = 0.0
	var drop_1000_coarse: float = 0.0
	for r_m: float in ranges:
		var sim: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, r_m, ammo, Vector3(4.0, 0.0, 0.0), 0.005, 8.0)
		var reached: bool = bool(sim.get("reached", false))
		var drop_m: float = absf(float(sim.get("drop_m", 0.0)))
		var speed: float = float(sim.get("speed_mps", 0.0))
		var t_s: float = float(sim.get("time_s", 0.0))
		var drift_m: float = float(sim.get("drift_m", 0.0))
		_check(reached and is_finite(drop_m) and is_finite(speed) and is_finite(t_s) and is_finite(drift_m), "rk4_range_%dm_finite" % int(r_m), str(sim))
		_check(drop_m > prev_drop and speed < prev_speed and t_s > prev_time, "rk4_range_%dm_monotonic" % int(r_m), "drop=%.2f speed=%.1f t=%.2f" % [drop_m, speed, t_s])
		_check(drift_m > 0.0, "rk4_range_%dm_crosswind_drift_positive" % int(r_m), "drift=%.3f" % drift_m)
		if is_equal_approx(r_m, 1000.0):
			drop_1000_coarse = drop_m
		prev_drop = drop_m
		prev_speed = speed
		prev_time = t_s

	# 2. RK4 step-size convergence at 1000m (dt=0.002 vs dt=0.005)
	var sim_fine: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, 1000.0, ammo, Vector3(4.0, 0.0, 0.0), 0.002, 8.0)
	var drop_1000_fine: float = absf(float(sim_fine.get("drop_m", 0.0)))
	var conv_err_m: float = absf(drop_1000_fine - drop_1000_coarse)
	_check(conv_err_m < 0.08, "rk4_step_size_convergence_1000m", "err=%.4fm (coarse=%.3f fine=%.3f)" % [conv_err_m, drop_1000_coarse, drop_1000_fine])

	# 3. Air density physical laws (altitude, temperature, humidity)
	solver.altitude_m = 0.0
	solver.temperature_c = 15.0
	solver.humidity_pct = 5.0
	var rho_sea_dry: float = solver.get_air_density()
	solver.humidity_pct = 95.0
	var rho_sea_humid: float = solver.get_air_density()
	solver.altitude_m = 2500.0
	var rho_high: float = solver.get_air_density()
	solver.altitude_m = 0.0
	solver.temperature_c = 35.0
	var rho_hot: float = solver.get_air_density()
	solver.temperature_c = -15.0
	var rho_cold: float = solver.get_air_density()
	_check(rho_high < rho_sea_dry and rho_hot < rho_cold and rho_sea_humid < rho_sea_dry, "air_density_physical_laws", "sea=%.4f humid=%.4f high=%.4f hot=%.4f cold=%.4f" % [rho_sea_dry, rho_sea_humid, rho_high, rho_hot, rho_cold])

	# 4. Spin drift twist polarity & Coriolis toggle
	solver.altitude_m = 350.0
	solver.temperature_c = 15.0
	solver.enable_spin_drift = true
	solver.barrel_twist_right_hand = true
	var sim_rh: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, 800.0, ammo, Vector3.ZERO, 0.005, 6.0)
	solver.barrel_twist_right_hand = false
	var sim_lh: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, 800.0, ammo, Vector3.ZERO, 0.005, 6.0)
	_check(float(sim_rh["drift_m"]) > 0.05 and float(sim_lh["drift_m"]) < -0.05, "spin_drift_polarity_mirrors", "rh=%.3f lh=%.3f" % [float(sim_rh["drift_m"]), float(sim_lh["drift_m"])])

	solver.enable_spin_drift = false
	solver.enable_coriolis = true
	solver.latitude_deg = 60.0
	var sim_cor: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, 1000.0, ammo, Vector3.ZERO, 0.005, 6.0)
	_check(absf(float(sim_cor["drift_m"])) > 0.005 and is_finite(float(sim_cor["drift_m"])), "coriolis_deflection_finite_nonzero", "cor=%.4f" % float(sim_cor["drift_m"]))

	# 5. Wind corridor spatial bounds & edge falloff
	var wf := WindField3D.new()
	wf.base_wind_mps = Vector3(2.0, 0.0, 0.0)
	wf.gust_amplitude_mps = 0.0
	wf.add_corridor("canyon_funnel", Vector3(0.0, 0.0, -100.0), Vector3(20.0, 10.0, 20.0), Vector3(6.0, 0.0, 0.0), 10.0)
	var w_out: Vector3 = wf.sample_wind_at(Vector3(0.0, 0.0, -20.0), false)
	var w_edge: Vector3 = wf.sample_wind_at(Vector3(15.0, 0.0, -100.0), false)
	var w_center: Vector3 = wf.sample_wind_at(Vector3(0.0, 0.0, -100.0), false)
	_check(is_equal_approx(w_out.x, 2.0) and w_edge.x > 2.5 and w_edge.x < 7.5 and is_equal_approx(w_center.x, 8.0), "wind_corridor_falloff_clean", "out=%.2f edge=%.2f center=%.2f" % [w_out.x, w_edge.x, w_center.x])

	# 6. TerminalBallistics grazing angles & penetration decay
	var tb := TerminalBallistics.new()
	var graz_par: float = tb.compute_grazing_angle_deg(Vector3.RIGHT, Vector3.UP)
	var graz_perp: float = tb.compute_grazing_angle_deg(Vector3.DOWN, Vector3.UP)
	_check(graz_par < 0.01 and absf(graz_perp - 90.0) < 0.01, "grazing_angle_extremes", "par=%.2f perp=%.2f" % [graz_par, graz_perp])
	var pen_full: float = tb.compute_remaining_penetration_mm(ammo, ammo.muzzle_velocity_mps)
	var pen_half: float = tb.compute_remaining_penetration_mm(ammo, ammo.muzzle_velocity_mps * 0.5)
	_check(pen_full > pen_half and is_equal_approx(pen_half, pen_full * 0.5), "penetration_scales_with_speed", "full=%.2f half=%.2f" % [pen_full, pen_half])

	# 7. HitZoneTarget multiplier ordering & armor plate defeat check
	var hz := HitZoneTarget.new()
	hz.max_health = 1000.0
	hz.health = 1000.0
	hz.armor_rha_mm = 10.0
	var r_head: Dictionary = hz.apply_hit(Vector3(0.0, 1.30, 0.0), 100.0, 5.0)
	var r_armor_stop: Dictionary = hz.apply_hit(Vector3(0.0, 0.90, 0.0), 100.0, 5.0)
	var r_armor_pen: Dictionary = hz.apply_hit(Vector3(0.0, 0.90, 0.0), 100.0, 14.0)
	var r_limb: Dictionary = hz.apply_hit(Vector3(0.0, 0.30, 0.0), 100.0, 5.0)
	_check(float(r_head.get("damage", 0.0)) > float(r_armor_pen.get("damage", 0.0)) and float(r_armor_pen.get("damage", 0.0)) > float(r_limb.get("damage", 0.0)), "hitzone_damage_ordering", "head=%.1f torso_pen=%.1f limb=%.1f" % [float(r_head.get("damage", 0.0)), float(r_armor_pen.get("damage", 0.0)), float(r_limb.get("damage", 0.0))])
	_check(not bool(r_armor_stop.get("armor_defeated", true)) and bool(r_armor_pen.get("armor_defeated", false)), "armor_plate_pen_threshold", "stop=%s pen=%s" % [str(r_armor_stop), str(r_armor_pen)])
	hz.free()

	# 8. RagdollPhysicsController impulse clamping & auto-settle safety
	var skel := Skeleton3D.new()
	for bname: String in ["Hips", "Spine", "Chest", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"]:
		skel.add_bone(bname)
	var rag := RagdollPhysicsController.new()
	var bone_cnt: int = rag.setup_for_skeleton(skel)
	_check(bone_cnt == 8, "ragdoll_builds_8_core_bones", "cnt=%d" % bone_cnt)
	rag.activate_ragdoll("HEAD", Vector3(0.0, 0.0, -500.0))
	_check(is_equal_approx(rag.last_impulse_applied.length(), RagdollPhysicsController.MAX_BALLISTIC_IMPULSE), "ragdoll_clamps_extreme_impulse", "len=%.2f" % rag.last_impulse_applied.length())
	_check(rag.step_ragdoll(rag.settle_timeout_s + 0.1) and rag.is_settled and not rag.is_active, "ragdoll_auto_settles", "settled=%s" % str(rag.is_settled))
	rag.cleanup()
	skel.free()

	return {"passed": _passed, "failed": _failed, "errors": _errors}
