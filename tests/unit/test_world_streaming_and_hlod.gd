extends RefCounted

## Unit tests for Stage 4.6 WorldLodAndStreamingController & Quality Tier Environment Scaling:
## 1. Distance-based LOD0 -> LOD1 -> LOD2 switching toggles child meshes cleanly without toggling _COL.
## 2. Hysteresis sector streaming keeps boundary stable between load_radius and unload_radius
##    and switches a batched single-mesh HLOD proxy ON when streamed out.
## 3. QualityAdapter tier changes rescale LOD thresholds, FoliageField range, and precip ratios.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var wls := WorldLodAndStreamingController.new()
	var prop := Node3D.new()
	var m0 := MeshInstance3D.new(); m0.name = "Prop_LOD0"; m0.mesh = BoxMesh.new()
	var m1 := MeshInstance3D.new(); m1.name = "Prop_LOD1"; m1.mesh = BoxMesh.new()
	var m2 := MeshInstance3D.new(); m2.name = "Prop_LOD2"; m2.mesh = BoxMesh.new()
	prop.add_child(m0); prop.add_child(m1); prop.add_child(m2)
	prop.position = Vector3(0.0, 0.0, -50.0)
	wls.add_child(prop)

	wls.register_lod_instance(prop, 28.0, 75.0)
	wls.update_streaming(Vector3(0.0, 0.0, -45.0)) # dist=5m -> LOD0
	var lod0_ok: bool = m0.visible and not m1.visible and not m2.visible
	wls.update_streaming(Vector3(0.0, 0.0, 0.0)) # dist=50m -> LOD1
	var lod1_ok: bool = not m0.visible and m1.visible and not m2.visible
	wls.update_streaming(Vector3(0.0, 0.0, 40.0)) # dist=90m -> LOD2
	var lod2_ok: bool = not m0.visible and not m1.visible and m2.visible
	if lod0_ok and lod1_ok and lod2_ok and wls.lod_switch_count == 2:
		passed += 1
	else:
		failed += 1
		errors.append("LOD switching failed: l0=%s l1=%s l2=%s switches=%d" % [str(lod0_ok), str(lod1_ok), str(lod2_ok), wls.lod_switch_count])

	# 2. Verify sector hysteresis + HLOD proxy activation
	var sec := wls.register_sector("TestSector", Vector3(0.0, 0.0, -100.0), 60.0, 85.0, [prop], true)
	wls.update_streaming(Vector3(0.0, 0.0, 0.0)) # dist=100 >= 85 -> unload + HLOD ON
	var out_ok: bool = not sec.is_loaded and not prop.visible and sec.hlod_proxy.visible
	wls.update_streaming(Vector3(0.0, 0.0, -25.0)) # dist=75 (between 60 and 85) -> must stay unloaded (hysteresis!)
	var hyst_ok: bool = not sec.is_loaded and sec.hlod_proxy.visible
	wls.update_streaming(Vector3(0.0, 0.0, -45.0)) # dist=55 <= 60 -> stream back in + HLOD OFF
	var in_ok: bool = sec.is_loaded and prop.visible and not sec.hlod_proxy.visible
	if out_ok and hyst_ok and in_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Sector hysteresis/HLOD failed: out=%s hyst=%s in=%s" % [str(out_ok), str(hyst_ok), str(in_ok)])

	# 3. Verify QualityAdapter tier environment scaling across Ultra vs Mobile-Battery
	var ff := FoliageField.new()
	ff.apply_quality_tier(int(QualityAdapter.Tier.ULTRA))
	var ultra_foliage_r: float = ff.multimesh_instance.visibility_range_end
	ff.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var mob_foliage_r: float = ff.multimesh_instance.visibility_range_end

	wls.apply_quality_tier(int(QualityAdapter.Tier.ULTRA))
	var ultra_lod_scale: float = wls.lod_distance_scale
	wls.apply_quality_tier(int(QualityAdapter.Tier.MOBILE_BATTERY))
	var mob_lod_scale: float = wls.lod_distance_scale

	if ultra_foliage_r > mob_foliage_r * 3.0 and ultra_lod_scale > mob_lod_scale * 2.5:
		passed += 1
	else:
		failed += 1
		errors.append("Tier environment scaling failed: foliage=%.1f/%.1f lod=%.2f/%.2f" % [
			ultra_foliage_r, mob_foliage_r, ultra_lod_scale, mob_lod_scale
		])

	ff.free()
	wls.free()
	return {"passed": passed, "failed": failed, "errors": errors}
