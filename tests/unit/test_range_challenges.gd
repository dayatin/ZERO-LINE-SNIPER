extends RefCounted

## Unit tests for Stage 9.2: ChallengeSpec loading, MOA extreme spread math,
## Gold/Silver/Bronze/Fail evaluation, par timer expiry, and SHA-256 PB persistence.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Manifest load & MOA extreme spread calculation
	var drills: Dictionary = ChallengeSpec.load_drills()
	var dir := RangeChallengeDirector.new()
	dir.auto_listen_events = false
	var loaded_cnt: int = dir.load_drills()
	var st := StorageAdapter.new("user://test_9_2_rng")
	dir.bind_storage(st)

	var hits: Array[Dictionary] = [
		{"target_name": "SteelTarget_300m", "hit_pos": Vector3(0.0, 1.0, -300.0), "distance_m": 300.0},
		{"target_name": "SteelTarget_300m", "hit_pos": Vector3(0.06, 1.0, -300.0), "distance_m": 300.0},
		{"target_name": "SteelTarget_300m", "hit_pos": Vector3(0.03, 1.04, -300.0), "distance_m": 300.0},
	]
	var moa: float = dir.compute_group_spread_moa(hits, "grouping")
	if drills.size() == 3 and loaded_cnt == 3 and moa > 0.5 and moa < 1.0:
		passed += 1
	else:
		failed += 1
		errors.append("ChallengeSpec loading or 300m sub-MOA calculation failed (moa=%.3f)" % moa)

	# 2. Complete 3-shot Sub-MOA grouping drill -> GOLD & SHA-256 PB reload
	dir.start_drill("drill_submoa_grouping")
	dir.step_drill(4.5)
	for h: Dictionary in hits:
		dir._on_weapon_fired("mr762_talon", "762_match", 1)
		dir._on_projectile_impacted({"collider_name": "SteelTarget_300m", "hit_pos": h["hit_pos"], "distance_m": 300.0})

	var dir2 := RangeChallengeDirector.new()
	dir2.auto_listen_events = false
	dir2.load_drills()
	dir2.bind_storage(st)
	var pb: Dictionary = dir2.personal_bests.get("drill_submoa_grouping", {}) as Dictionary

	if (
		dir.state == RangeChallengeDirector.DrillState.COMPLETED
		and str(dir.last_summary.get("medal", "")) == "GOLD"
		and str(pb.get("medal", "")) == "GOLD"
		and float(pb.get("score", 0.0)) > 900.0
	):
		passed += 1
	else:
		failed += 1
		errors.append("RangeChallengeDirector GOLD award or PB persistence failed")

	# 3. Par timer expiration & out-of-ammo failure gates
	dir.start_drill("drill_cold_bore_300m")
	dir.step_drill(20.0)
	var timeout_ok: bool = (dir.state == RangeChallengeDirector.DrillState.FAILED and str(dir.last_summary.get("reason", "")) == "TIME_EXPIRED")

	dir.start_drill("drill_cold_bore_300m")
	dir._on_weapon_fired("mr762_talon", "762_match", 1)
	dir._on_projectile_impacted({"collider_name": "Terrain", "hit_pos": Vector3.ZERO, "distance_m": 50.0})
	var miss_fail_ok: bool = (dir.state == RangeChallengeDirector.DrillState.FAILED and str(dir.last_summary.get("reason", "")) == "AMMO_EXHAUSTED")

	dir.free()
	dir2.free()
	if timeout_ok and miss_fail_ok:
		passed += 1
	else:
		failed += 1
		errors.append("RangeChallengeDirector timeout or miss failure gate failed")

	return {"passed": passed, "failed": failed, "errors": errors}
