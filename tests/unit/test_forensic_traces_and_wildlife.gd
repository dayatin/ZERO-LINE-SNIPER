extends RefCounted

## Unit tests for Stage 4.5 ForensicTraceManager, Foliage trample math & WildlifeFlockController:
## 1. ForensicTraceManager records footprints, brass casings, and impact scars in bounded pools
##    and filters them cleanly via query_traces_near().
## 2. Severe weather (alpine_blizzard / heavy_rain) accelerates footprint decay 4x vs clear_day.
## 3. WildlifeFlockController distinguishes suppressed vs unsuppressed gunfire radius and sprints.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var ftm := ForensicTraceManager.new()
	ftm.auto_listen_events = false
	ftm._ensure_pools()

	var fp_soil := ftm.record_footprint(Vector3(10.0, 0.0, -20.0), 0.2, "soil", true)
	var fp_conc := ftm.record_footprint(Vector3(10.0, 0.0, -20.0), 0.2, "concrete", false)
	var casing := ftm.record_brass_casing(Vector3(10.5, 0.0, -20.0), 0.0)
	var scar := ftm.record_impact_scar(Vector3(12.0, 1.5, -50.0), Vector3.BACK, "concrete")

	var near_nest: Array[Dictionary] = ftm.query_traces_near(Vector3(10.2, 0.0, -20.0), 2.5)
	if fp_soil != null and fp_conc == null and casing != null and scar != null and near_nest.size() == 2:
		passed += 1
	else:
		failed += 1
		errors.append("Forensic trace recording/query mismatch: count=%d conc=%s" % [near_nest.size(), str(fp_conc)])

	# 2. Check weather-driven footprint decay (180s base lifetime -> 45s in heavy_rain/alpine_blizzard)
	ftm.current_weather_id = "alpine_blizzard"
	ftm.step_decay(50.0) # 50 * 4 = 200s effective age -> footprint cleared, casing remains!
	var after_blizzard_fp: Array[Dictionary] = ftm.query_traces_near(Vector3(10.2, 0.0, -20.0), 5.0, "footprint")
	var after_blizzard_casing: Array[Dictionary] = ftm.query_traces_near(Vector3(10.2, 0.0, -20.0), 5.0, "brass_casing")
	if after_blizzard_fp.is_empty() and after_blizzard_casing.size() == 1:
		passed += 1
	else:
		failed += 1
		errors.append("Weather footprint decay mismatch: fp=%d casing=%d" % [after_blizzard_fp.size(), after_blizzard_casing.size()])

	# 3. Check Foliage trample math & Wildlife noise thresholds
	var crush_near: float = FoliageField.compute_trample_crush(Vector3(2.0, 0.0, 2.0), Vector3(2.1, 0.0, 2.0))
	var crush_far: float = FoliageField.compute_trample_crush(Vector3(2.0, 0.0, 2.0), Vector3(8.0, 0.0, 2.0))

	var wf := WildlifeFlockController.new()
	wf.auto_listen_events = false
	var fl := wf.spawn_flock("TestFlock", Vector3(40.0, 0.0, -40.0), 3, null)
	var src := Node3D.new()
	src.position = Vector3(110.0, 0.0, -40.0) # 70m away from flock
	wf.add_child(src)
	wf.disturbance_source = src

	# Quiet suppressed shot at 70m should NOT startle birds (radius 24m)
	wf._on_weapon_fired("s90_whisper", "762_subsonic", 1)
	var calm_after_suppressed: bool = not fl.startled
	# Loud unsuppressed shot at 70m SHOULD startle birds (radius 135m)
	wf._on_weapon_fired("mr762_talon", "762_match", 2)
	var startled_after_loud: bool = fl.startled

	if crush_near > 0.8 and is_equal_approx(crush_far, 0.0) and calm_after_suppressed and startled_after_loud:
		passed += 1
	else:
		failed += 1
		errors.append("Foliage/Wildlife test failed: crush=%.2f/%.2f calm=%s startled=%s" % [
			crush_near, crush_far, str(calm_after_suppressed), str(startled_after_loud)
		])

	wf.free()
	ftm.free()
	return {"passed": passed, "failed": failed, "errors": errors}
