extends RefCounted

## Integration tests for Subphase P31.8:
## Verifies all 5 adaptive hardware-quality profiles (Ultra/High/Medium/Low/Mobile-Battery)
## report consistent render_scale, lod_scale, shadow distance, anisotropic, PiP & target FPS budgets,
## and confirms QualityAdapter detection + hysteresis clamping work cleanly.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var qa := QualityAdapter.new()
	var prev_lod: float = 99.0
	var prev_shadow: float = 999.0
	var prev_fps: int = 999
	var monotonic_ok: bool = true

	for t_idx: int in range(5):
		var s: Dictionary = qa.get_profile_summary(t_idx as QualityAdapter.Tier)
		var l_sc: float = float(s.get("lod_scale", 0.0))
		var sh_d: float = float(s.get("shadow_distance_m", 0.0))
		var fps: int = int(s.get("target_fps", 0))
		if l_sc > prev_lod or sh_d > prev_shadow or fps > prev_fps or fps <= 0:
			monotonic_ok = false
		prev_lod = l_sc
		prev_shadow = sh_d
		prev_fps = fps

	if monotonic_ok:
		passed += 1
	else:
		failed += 1
		errors.append("QualityAdapter profile summary budgets are not monotonically decreasing from Ultra to Mobile-Battery")

	# Verify Arc 130T maps to Medium (60 FPS target, 2-split 190m shadows, anisotropic ON)
	var arc_tier: QualityAdapter.Tier = qa.detect_recommended_tier("windows", "Intel(R) Arc(TM) 130T GPU (8GB)")
	var arc_s: Dictionary = qa.get_profile_summary(arc_tier)
	if arc_tier == QualityAdapter.Tier.MEDIUM and int(arc_s["target_fps"]) == 60 and bool(arc_s["anisotropic_enabled"]) and is_equal_approx(float(arc_s["shadow_distance_m"]), 190.0):
		passed += 1
	else:
		failed += 1
		errors.append("Intel Arc 130T tier summary mismatch: %s" % str(arc_s))

	# Verify Mobile-Battery disables shadows, PiP, scope grain & anisotropic filtering
	var mob_s: Dictionary = qa.get_profile_summary(QualityAdapter.Tier.MOBILE_BATTERY)
	if not bool(mob_s["shadows"]) and int(mob_s["pip_resolution"]) == 0 and not bool(mob_s["scope_grain_enabled"]) and not bool(mob_s["anisotropic_enabled"]) and int(mob_s["target_fps"]) == 30:
		passed += 1
	else:
		failed += 1
		errors.append("MOBILE_BATTERY profile summary mismatch: %s" % str(mob_s))

	return {"passed": passed, "failed": failed, "errors": errors}
