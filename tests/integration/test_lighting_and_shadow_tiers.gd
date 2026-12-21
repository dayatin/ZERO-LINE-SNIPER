extends RefCounted

## Integration tests for Subphase P31.5:
## Verifies AtmosphereController.apply_lighting_tier() directional shadow cascade modes,
## distance caps, Forward+ SSAO/volumetric fog/SDFGI gating, Mobile-Battery shadow off,
## and live propagation into PbrMaterialLibrary filtering.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P31.5 lighting/shadow tier tests"]}

	var ac := AtmosphereController.new()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var sun := DirectionalLight3D.new()
	var pbr := PbrMaterialLibrary.new()
	ac.pbr_library = pbr
	host.add_child(we)
	host.add_child(sun)
	host.add_child(ac)
	ac.bind_world(we, sun, null, null, null)

	# 1. ULTRA: 4-split shadows @ 320m, SDFGI gated on Forward+
	var u: Dictionary = ac.apply_lighting_tier(int(QualityAdapter.Tier.ULTRA))
	if sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and is_equal_approx(sun.directional_shadow_max_distance, 320.0) and bool(u["sdfgi"]):
		passed += 1
	else:
		failed += 1
		errors.append("ULTRA lighting tier mismatch: %s" % str(u))

	# 2. MEDIUM: 2-split shadows @ 190m, SDFGI off
	var m: Dictionary = ac.apply_lighting_tier(int(QualityAdapter.Tier.MEDIUM))
	if sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and is_equal_approx(sun.directional_shadow_max_distance, 190.0) and not bool(m["sdfgi"]):
		passed += 1
	else:
		failed += 1
		errors.append("MEDIUM lighting tier mismatch: %s" % str(m))

	# 3. LOW: Orthogonal shadows @ 110m, SSAO & volumetric fog off
	var l: Dictionary = ac.apply_lighting_tier(int(QualityAdapter.Tier.LOW))
	if sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL and is_equal_approx(sun.directional_shadow_max_distance, 110.0) and not bool(l["ssao"]) and not bool(l["volumetric_fog"]):
		passed += 1
	else:
		failed += 1
		errors.append("LOW lighting tier mismatch: %s" % str(l))

	# 4. MOBILE_BATTERY: shadows disabled, glow off, PbrMaterialLibrary anisotropic disabled
	ac.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var pbr_stats: Dictionary = pbr.get_cache_stats()
	if not sun.shadow_enabled and not we.environment.glow_enabled and not bool(pbr_stats.get("anisotropic_enabled", true)):
		passed += 1
	else:
		failed += 1
		errors.append("MOBILE_BATTERY lighting/PBR propagation mismatch")

	ac.queue_free()
	sun.queue_free()
	we.queue_free()
	await host.get_tree().process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
