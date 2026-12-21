class_name PbrMaterialLibrary
extends RefCounted

## ACES-Calibrated ORM-Packed PBR Material Library Loader & Validator (Stage 4.3).
## Loads tileable Albedo / ORM (R=AO, G=Roughness, B=Metallic) / OpenGL Normal maps
## baked from editable Blender 4.5.10 LTS node graphs under art-source/materials/.

const LIBRARY_PATH := "res://data/materials/pbr_library.json"

var materials_data: Dictionary = {}
var biome_layers: Dictionary = {}
var _cached_materials: Dictionary = {}
var _texture_cache: Dictionary = {}
var _base_albedos: Dictionary = {}
var current_wetness: float = 0.0
var active_quality_tier: int = int(QualityAdapter.Tier.MEDIUM)
var active_texture_filter: BaseMaterial3D.TextureFilter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _init() -> void:
	load_library()


func load_library() -> bool:
	materials_data.clear()
	biome_layers.clear()
	_cached_materials.clear()
	_base_albedos.clear()
	current_wetness = 0.0
	if not FileAccess.file_exists(LIBRARY_PATH):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(LIBRARY_PATH)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var root: Dictionary = parser.data as Dictionary
	var raw_mats: Variant = root.get("materials", null)
	var raw_biomes: Variant = root.get("biome_layers", null)
	if typeof(raw_mats) == TYPE_DICTIONARY:
		materials_data = (raw_mats as Dictionary).duplicate(true)
	if typeof(raw_biomes) == TYPE_DICTIONARY:
		biome_layers = (raw_biomes as Dictionary).duplicate(true)
	return not materials_data.is_empty()


func list_material_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for k: Variant in materials_data.keys():
		ids.append(str(k))
	ids.sort()
	return ids


func get_spec(mat_id: String) -> Dictionary:
	return (materials_data.get(mat_id, {}) as Dictionary).duplicate(true)


func get_biome_layer_ids(biome_id: String) -> Dictionary:
	if biome_layers.has(biome_id):
		return (biome_layers[biome_id] as Dictionary).duplicate(true)
	return {
		"ground": "mat_boreal_soil",
		"rock": "mat_granite_rock",
		"peak": "mat_alpine_snow",
	}


func load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex != null:
		_texture_cache[path] = tex
	return tex


func apply_quality_tier(tier_idx: int) -> void:
	active_quality_tier = clampi(tier_idx, 0, int(QualityAdapter.Tier.MOBILE_BATTERY))
	active_texture_filter = (
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if active_quality_tier >= int(QualityAdapter.Tier.LOW)
		else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	)
	for mat: Variant in _cached_materials.values():
		if mat is StandardMaterial3D:
			(mat as StandardMaterial3D).texture_filter = active_texture_filter


func evict_unused_materials(keep_ids: Array[String]) -> int:
	var to_remove: Array[String] = []
	for k: Variant in _cached_materials.keys():
		var mid: String = str(k)
		if not keep_ids.has(mid):
			to_remove.append(mid)
	for mid: String in to_remove:
		_cached_materials.erase(mid)
		_base_albedos.erase(mid)
	# Drop unreferenced textures not belonging to retained materials
	var keep_tex_paths: Dictionary = {}
	for mid: String in keep_ids:
		var spec: Dictionary = materials_data.get(mid, {}) as Dictionary
		for key_name: String in ["albedo_path", "orm_path", "normal_path"]:
			var tp: String = str(spec.get(key_name, ""))
			if not tp.is_empty():
				keep_tex_paths[tp] = true
	var tex_remove: Array[String] = []
	for tk: Variant in _texture_cache.keys():
		var tps: String = str(tk)
		if not keep_tex_paths.has(tps):
			tex_remove.append(tps)
	for tps: String in tex_remove:
		_texture_cache.erase(tps)
	return to_remove.size()


func clear_cache() -> void:
	_cached_materials.clear()
	_texture_cache.clear()
	_base_albedos.clear()


func get_cache_stats() -> Dictionary:
	return {
		"cached_materials": _cached_materials.size(),
		"cached_textures": _texture_cache.size(),
		"quality_tier": active_quality_tier,
		"anisotropic_enabled": active_texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
		"video_mem_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
	}


func get_standard_material(mat_id: String) -> StandardMaterial3D:
	if _cached_materials.has(mat_id):
		return _cached_materials[mat_id] as StandardMaterial3D
	var spec: Dictionary = get_spec(mat_id)
	if spec.is_empty():
		return null

	var mat := StandardMaterial3D.new()
	mat.resource_name = mat_id
	mat.texture_filter = active_texture_filter
	var uv_s: float = float(spec.get("uv_scale", 1.0))
	mat.uv1_scale = Vector3(uv_s, uv_s, 1.0)
	mat.metallic = float(spec.get("metallic", 0.0))

	var alb_tex: Texture2D = load_texture(str(spec.get("albedo_path", "")))
	if alb_tex != null:
		mat.albedo_texture = alb_tex

	var orm_tex: Texture2D = load_texture(str(spec.get("orm_path", "")))
	if orm_tex != null:
		mat.ao_enabled = true
		mat.ao_texture = orm_tex
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = orm_tex
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = orm_tex
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.roughness = 1.0

	var nrm_tex: Texture2D = load_texture(str(spec.get("normal_path", "")))
	if nrm_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm_tex
		mat.normal_scale = 1.0

	var sss_scale: float = float(spec.get("subsurface_scale", 0.0))
	if sss_scale > 0.0 and RenderingServer.get_current_rendering_method() == "forward_plus":
		mat.subsurf_scatter_enabled = true
		mat.subsurf_scatter_strength = clampf(sss_scale, 0.0, 0.5)

	_base_albedos[mat_id] = mat.albedo_color
	_apply_wetness_to_material(mat_id, mat, current_wetness)
	_cached_materials[mat_id] = mat
	return mat


func _apply_wetness_to_material(mat_id: String, mat: StandardMaterial3D, wetness_01: float) -> void:
	if mat == null:
		return
	var spec: Dictionary = materials_data.get(mat_id, {}) as Dictionary
	var is_metal: bool = float(spec.get("metallic", 0.0)) > 0.5
	var default_porosity: float = 0.12 if is_metal else 0.75
	var porosity: float = clampf(float(spec.get("porosity", default_porosity)), 0.0, 1.0)
	var base_col: Color = _base_albedos.get(mat_id, Color.WHITE)
	var dark_factor: float = lerpf(1.0, 0.58, porosity * wetness_01)
	mat.albedo_color = Color(base_col.r * dark_factor, base_col.g * dark_factor, base_col.b * dark_factor, base_col.a)
	mat.roughness = lerpf(1.0, 0.34, porosity * wetness_01)


func apply_weather_wetness(wetness_01: float) -> void:
	current_wetness = clampf(wetness_01, 0.0, 1.0)
	for mat_id: Variant in _cached_materials.keys():
		var mid: String = str(mat_id)
		var mat: StandardMaterial3D = _cached_materials[mat_id] as StandardMaterial3D
		_apply_wetness_to_material(mid, mat, current_wetness)


func apply_to_terrain_shader(shader_mat: ShaderMaterial, biome_id: String) -> bool:
	if shader_mat == null:
		return false
	var layers: Dictionary = get_biome_layer_ids(biome_id)
	var all_bound: bool = true
	for slot: String in ["ground", "rock", "peak"]:
		var mat_id: String = str(layers.get(slot, ""))
		var spec: Dictionary = get_spec(mat_id)
		var alb: Texture2D = load_texture(str(spec.get("albedo_path", "")))
		var orm: Texture2D = load_texture(str(spec.get("orm_path", "")))
		var nrm: Texture2D = load_texture(str(spec.get("normal_path", "")))
		if alb == null or orm == null or nrm == null:
			all_bound = false
			continue
		shader_mat.set_shader_parameter("tex_%s_albedo" % slot, alb)
		shader_mat.set_shader_parameter("tex_%s_orm" % slot, orm)
		shader_mat.set_shader_parameter("tex_%s_normal" % slot, nrm)
	shader_mat.set_shader_parameter("use_pbr_textures", 1.0 if all_bound else 0.0)
	return all_bound


static func inspect_albedo_srgb_bounds(img: Image, stride: int = 4) -> Dictionary:
	if img == null or img.is_empty():
		return {"valid": false, "min_u8": 0, "max_u8": 255}
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_u8: int = 255
	var max_u8: int = 0
	var step: int = maxi(stride, 1)
	for y: int in range(0, h, step):
		for x: int in range(0, w, step):
			var c: Color = img.get_pixel(x, y)
			for ch: float in [c.r, c.g, c.b]:
				var u8: int = int(round(clampf(ch, 0.0, 1.0) * 255.0))
				min_u8 = mini(min_u8, u8)
				max_u8 = maxi(max_u8, u8)
	return {
		"valid": min_u8 >= 28 and max_u8 <= 236,
		"min_u8": min_u8,
		"max_u8": max_u8,
	}


static func inspect_orm_channels(img: Image, stride: int = 4) -> Dictionary:
	if img == null or img.is_empty():
		return {"valid": false, "ao_min": 0.0, "rough_min": 0.0, "rough_max": 1.0, "metal_mean": 0.0}
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ao_min: float = 1.0
	var r_min: float = 1.0
	var r_max: float = 0.0
	var m_sum: float = 0.0
	var cnt: int = 0
	var step: int = maxi(stride, 1)
	for y: int in range(0, h, step):
		for x: int in range(0, w, step):
			var c: Color = img.get_pixel(x, y)
			ao_min = minf(ao_min, c.r)
			r_min = minf(r_min, c.g)
			r_max = maxf(r_max, c.g)
			m_sum += c.b
			cnt += 1
	return {
		"valid": cnt > 0 and r_min >= 0.05 and r_max <= 1.0,
		"ao_min": snappedf(ao_min, 0.001),
		"rough_min": snappedf(r_min, 0.001),
		"rough_max": snappedf(r_max, 0.001),
		"metal_mean": snappedf(m_sum / float(maxi(cnt, 1)), 0.001),
	}
