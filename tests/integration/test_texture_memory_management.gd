extends RefCounted

## Integration tests for Subphase P31.4:
## Verifies PbrMaterialLibrary texture caching, tier-scaled anisotropic filtering,
## selective unused material eviction, full cache clearing, and ForensicTraceManager
## procedural decal texture cleanup.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var pbr := PbrMaterialLibrary.new()
	pbr.get_standard_material("mat_wet_basalt")
	pbr.get_standard_material("mat_frost_concrete")
	pbr.get_standard_material("mat_desert_fabric")
	var s1: Dictionary = pbr.get_cache_stats()
	if int(s1.get("cached_materials", 0)) == 3 and int(s1.get("cached_textures", 0)) == 9 and bool(s1.get("anisotropic_enabled", false)):
		passed += 1
	else:
		failed += 1
		errors.append("PbrMaterialLibrary initial cache stats mismatch: %s" % str(s1))

	# Tier scaling disables anisotropic filtering on LOW / MOBILE_BATTERY
	pbr.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var mat_basalt: StandardMaterial3D = pbr.get_standard_material("mat_wet_basalt")
	var s_mob: Dictionary = pbr.get_cache_stats()
	if mat_basalt != null and mat_basalt.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and not bool(s_mob.get("anisotropic_enabled", true)):
		passed += 1
	else:
		failed += 1
		errors.append("PbrMaterialLibrary failed to downscale texture filtering on MOBILE_BATTERY")

	# Selective eviction keeps only active biome materials & textures
	var evicted: int = pbr.evict_unused_materials(["mat_wet_basalt"])
	var s2: Dictionary = pbr.get_cache_stats()
	if evicted == 2 and int(s2.get("cached_materials", 0)) == 1 and int(s2.get("cached_textures", 0)) == 3:
		passed += 1
	else:
		failed += 1
		errors.append("PbrMaterialLibrary selective eviction mismatch (evicted=%d stats=%s)" % [evicted, str(s2)])

	# Full cache clear releases all cached refs
	pbr.clear_cache()
	var s3: Dictionary = pbr.get_cache_stats()
	if int(s3.get("cached_materials", 0)) == 0 and int(s3.get("cached_textures", 0)) == 0:
		passed += 1
	else:
		failed += 1
		errors.append("PbrMaterialLibrary.clear_cache() did not empty caches: %s" % str(s3))

	# ForensicTraceManager releases procedural decal textures cleanly on free
	if host != null:
		var ftm := ForensicTraceManager.new()
		host.add_child(ftm)
		ftm.record_footprint(Vector3.ZERO, 0.0, "snow", true)
		host.remove_child(ftm)
		var tex_cleared: bool = (ftm.get("_boot_decal_tex") == null and ftm.get("_tire_decal_tex") == null and ftm.get("_scar_decal_tex") == null)
		ftm.free()
		if tex_cleared:
			passed += 1
		else:
			failed += 1
			errors.append("ForensicTraceManager did not clear procedural decal textures on _exit_tree")

	return {"passed": passed, "failed": failed, "errors": errors}
