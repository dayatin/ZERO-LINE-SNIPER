extends RefCounted

## Integration tests for Subphase P31.6:
## Verifies ShaderPrewarmer prewarms all 7 core .gdshader files cleanly,
## and ScopeOverlay.apply_quality_tier() scales PiP resolution & NVG/thermal grain ALU flags.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. ShaderPrewarmer loads all 7 active project shaders with zero missing
	var prewarmer := ShaderPrewarmer.new()
	var sh_res: Dictionary = prewarmer.prewarm_core_shaders(null)
	var missing: Array = sh_res.get("missing", [])
	if int(sh_res.get("shaders_loaded", 0)) == 7 and missing.is_empty():
		passed += 1
	else:
		failed += 1
		errors.append("ShaderPrewarmer missed core shaders: %s" % str(sh_res))

	# 2. ScopeOverlay tier scaling gates PiP resolution and NVG/thermal grain shader parameter
	var ov := ScopeOverlay.new()
	if host != null:
		host.add_child(ov)
		await host.get_tree().process_frame
	var ultra_cfg: Dictionary = ov.apply_quality_tier(int(QualityAdapter.Tier.ULTRA))
	var med_cfg: Dictionary = ov.apply_quality_tier(int(QualityAdapter.Tier.MEDIUM))
	var mob_cfg: Dictionary = ov.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var grain_mob: float = float(ov.get_shader_material().get_shader_parameter("enable_grain")) if ov.get_shader_material() != null else -1.0
	if (
		int(ultra_cfg.get("pip_resolution", 0)) == 512
		and bool(ultra_cfg.get("grain_enabled", false))
		and int(med_cfg.get("pip_resolution", 0)) == 256
		and int(mob_cfg.get("pip_resolution", 0)) == 0
		and not bool(mob_cfg.get("grain_enabled", true))
		and is_equal_approx(grain_mob, 0.0)
	):
		passed += 1
	else:
		failed += 1
		errors.append("ScopeOverlay tier scaling mismatch (u=%s m=%s mob=%s g=%.2f)" % [str(ultra_cfg), str(med_cfg), str(mob_cfg), grain_mob])

	if host != null:
		ov.queue_free()
		await host.get_tree().process_frame
	else:
		ov.free()

	return {"passed": passed, "failed": failed, "errors": errors}
