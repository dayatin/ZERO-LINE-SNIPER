extends RefCounted

## Unit tests for Stage 4.3 PBR Material Library:
## 1. All 6 production materials load from pbr_library.json.
## 2. Albedo PNGs strictly obey ART_BIBLE sRGB 30-235 luminance calibration.
## 3. ORM channel packing separates AO (R), Roughness (G), Metallic (B) cleanly.
## 4. Built StandardMaterial3D resources bind ORM + OpenGL Normal maps cleanly.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var lib := PbrMaterialLibrary.new()
	var ids: PackedStringArray = lib.list_material_ids()
	if ids.size() == 6:
		passed += 1
	else:
		failed += 1
		errors.append("Expected 6 PBR materials, got %d" % ids.size())

	# Verify ORM & Albedo pixel calibration on loaded Texture2D images
	var calib_ok: bool = true
	for mat_id: String in ids:
		var spec: Dictionary = lib.get_spec(mat_id)
		var alb_tex: Texture2D = lib.load_texture(str(spec.get("albedo_path", "")))
		var orm_tex: Texture2D = lib.load_texture(str(spec.get("orm_path", "")))
		var nrm_tex: Texture2D = lib.load_texture(str(spec.get("normal_path", "")))
		if alb_tex == null or orm_tex == null or nrm_tex == null:
			calib_ok = false
			errors.append("Missing texture for " + mat_id)
			continue
		var alb_img: Image = alb_tex.get_image()
		if alb_img.is_compressed():
			alb_img.decompress()
		var alb_stats: Dictionary = PbrMaterialLibrary.inspect_albedo_srgb_bounds(alb_img, 8)
		if not bool(alb_stats.get("valid", false)):
			calib_ok = false
			errors.append("Albedo calibration failed for %s: %s" % [mat_id, str(alb_stats)])

		var orm_img: Image = orm_tex.get_image()
		if orm_img.is_compressed():
			orm_img.decompress()
		var orm_stats: Dictionary = PbrMaterialLibrary.inspect_orm_channels(orm_img, 8)
		var exp_metal: float = float(spec.get("metallic", 0.0))
		if absf(float(orm_stats.get("metal_mean", -1.0)) - exp_metal) > 0.08 or not bool(orm_stats.get("valid", false)):
			calib_ok = false
			errors.append("ORM calibration failed for %s: exp_m=%.2f got=%s" % [mat_id, exp_metal, str(orm_stats)])
	if calib_ok:
		passed += 1
	else:
		failed += 1

	# Verify StandardMaterial3D ORM channel bindings & gunmetal vs concrete differentiation
	var m_conc: StandardMaterial3D = lib.get_standard_material("mat_cast_concrete")
	var m_steel: StandardMaterial3D = lib.get_standard_material("mat_brushed_gunmetal")
	if (
		m_conc != null
		and m_steel != null
		and m_conc.ao_enabled
		and m_conc.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED
		and m_conc.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		and m_conc.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		and m_conc.normal_enabled
		and is_equal_approx(m_conc.metallic, 0.0)
		and m_steel.metallic > 0.75
	):
		passed += 1
	else:
		failed += 1
		errors.append("StandardMaterial3D ORM/Normal binding mismatch")

	return {"passed": passed, "failed": failed, "errors": errors}
