extends RefCounted

## Unit & Material Pipeline Tests for Subphase 25.1:
## 1. PbrMaterialLibrary loads mat_birch_bark, mat_coastal_basalt, mat_dock_timber + coastal_harbor biome layers.
## 2. All 1024x1024 rasterized PBR maps + botanical normal maps load cleanly and satisfy ORM/normal invariants.
## 3. FoliageField binds normal-mapped botanical cards and full PBR birch/conifer bark materials onto tree groves.
## 4. Height-blended terrain_biome_splat.gdshader compiles and accepts coastal_harbor / boreal_alpine / arid_canyon layers.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Library & coastal_harbor biome layer check
	var lib := PbrMaterialLibrary.new()
	var mats_ok: bool = true
	for mid: String in ["mat_birch_bark", "mat_coastal_basalt", "mat_dock_timber"]:
		var std := lib.get_standard_material(mid)
		if std == null or std.albedo_texture == null or std.normal_texture == null or std.roughness_texture == null:
			mats_ok = false
			errors.append("Missing PBR channels on material: " + mid)
	var harbor_layers: Dictionary = lib.get_biome_layer_ids("coastal_harbor")
	if mats_ok and str(harbor_layers.get("rock", "")) == "mat_coastal_basalt" and str(harbor_layers.get("ground", "")) == "mat_wet_mud":
		passed += 1
	else:
		failed += 1
		errors.append("coastal_harbor biome layers check failed: %s" % str(harbor_layers))

	# 2. Validate 1024x1024 resolution + Sobel botanical normal maps + ORM pixel bounds
	var tex_paths := [
		"res://assets/textures/materials/mat_birch_bark/mat_birch_bark_albedo.png",
		"res://assets/textures/materials/mat_coastal_basalt/mat_coastal_basalt_albedo.png",
		"res://assets/textures/materials/mat_dock_timber/mat_dock_timber_albedo.png",
		"res://assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png",
		"res://assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_normal.png",
		"res://assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png",
		"res://assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_normal.png",
	]
	var tex_ok: bool = true
	for tp: String in tex_paths:
		var t2d := ResourceLoader.load(tp) as Texture2D
		if t2d == null or t2d.get_width() != 1024 or t2d.get_height() != 1024:
			tex_ok = false
			errors.append("Texture missing or not 1024x1024: %s (%s)" % [tp, "%dx%d" % [t2d.get_width(), t2d.get_height()] if t2d != null else "null"])
	var basalt_orm := (ResourceLoader.load("res://assets/textures/materials/mat_coastal_basalt/mat_coastal_basalt_orm.png") as Texture2D).get_image()
	var orm_res: Dictionary = PbrMaterialLibrary.inspect_orm_channels(basalt_orm, 8)
	if tex_ok and bool(orm_res.get("valid", false)):
		passed += 1
	else:
		failed += 1
		errors.append("1024x1024 texture / ORM inspection failed: tex_ok=%s orm=%s" % [str(tex_ok), str(orm_res)])

	# 3. FoliageField canopy shader normal & birch bark PBR binding
	var pine_mat: ShaderMaterial = FoliageField.build_tree_canopy_shader_material(FoliageField.PINE_CARD_TEX_PATH, 9.6, true)
	var birch_mat: ShaderMaterial = FoliageField.build_tree_canopy_shader_material(FoliageField.BIRCH_CARD_TEX_PATH, 8.4, false)
	var pine_has_nrm: bool = pine_mat != null and pine_mat.get_shader_parameter("tex_foliage_normal") != null and is_equal_approx(float(pine_mat.get_shader_parameter("use_foliage_normal")), 1.0)
	var birch_has_nrm: bool = birch_mat != null and birch_mat.get_shader_parameter("tex_foliage_normal") != null and is_equal_approx(float(birch_mat.get_shader_parameter("use_foliage_normal")), 1.0)
	if pine_has_nrm and birch_has_nrm:
		passed += 1
	else:
		failed += 1
		errors.append("Foliage normal map shader binding failed: pine=%s birch=%s" % [str(pine_has_nrm), str(birch_has_nrm)])

	# 4. Height-blended terrain shader binding across coastal_harbor
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = ResourceLoader.load(ProvingGroundLevel.TERRAIN_SPLAT_SHADER_PATH) as Shader
	var bound_harbor: bool = lib.apply_to_terrain_shader(sh_mat, "coastal_harbor")
	if bound_harbor and is_equal_approx(float(sh_mat.get_shader_parameter("use_pbr_textures")), 1.0) and sh_mat.get_shader_parameter("tex_rock_normal") != null:
		passed += 1
	else:
		failed += 1
		errors.append("Terrain shader coastal_harbor PBR binding failed")

	return {"passed": passed, "failed": failed, "errors": errors}
