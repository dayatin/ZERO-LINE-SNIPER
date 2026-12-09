class_name FoliageField
extends Node3D

## Wind-Reactive MultiMesh Grass & Multi-Species Forest Scatter Controller (Stage 4.5 + 14.1).
## Instances Blender prop_grass_clump_v1.glb, prop_pine_tree_v1.glb, prop_birch_tree_v1.glb,
## and prop_fallen_log_v1.glb via MultiMeshInstance3D batches with wind gusting, leaf flutter,
## sunlit BACKLIGHT translucency, and lightweight trunk/log StaticBody3D colliders.

const GRASS_CLUMP_PATH := "res://assets/props/prop_grass_clump_v1.glb"
const FERN_CLUSTER_PATH := "res://assets/props/prop_fern_cluster_v1.glb"
const ALPINE_BUSH_PATH := "res://assets/props/prop_alpine_bush_v1.glb"
const GROUND_DEBRIS_PATH := "res://assets/props/prop_ground_debris_v1.glb"
const PINE_TREE_PATH := "res://assets/props/prop_pine_tree_v1.glb"
const BIRCH_TREE_PATH := "res://assets/props/prop_birch_tree_v1.glb"
const FALLEN_LOG_PATH := "res://assets/props/prop_fallen_log_v1.glb"
const PINE_CARD_TEX_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png"
const PINE_CARD_NRM_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_normal.png"
const BIRCH_CARD_TEX_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png"
const BIRCH_CARD_NRM_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_normal.png"
const BIRCH_BARK_TEX_PATH := "res://assets/textures/materials/mat_birch_bark/mat_birch_bark_albedo.png"
const FOLIAGE_SHADER_PATH := "res://world/shaders/foliage_wind_sway.gdshader"

var multimesh_instance: MultiMeshInstance3D = null
var forest_multimeshes: Array[MultiMeshInstance3D] = []
var undergrowth_multimeshes: Array[MultiMeshInstance3D] = []
var forest_colliders: Array[StaticBody3D] = []
var forest_shader_materials: Array[ShaderMaterial] = []
var undergrowth_shader_materials: Array[ShaderMaterial] = []
var warmup_materials: Array[Material] = []
var shader_material: ShaderMaterial = null
var clump_count: int = 0
var fern_count: int = 0
var bush_count: int = 0
var debris_count: int = 0
var tree_instance_count: int = 0
var fallen_log_count: int = 0
var grass_positions: Array[Vector3] = []
var bush_positions: Array[Vector3] = []
var fern_positions: Array[Vector3] = []
var wind_field: WindField3D = null
var trample_target: Node3D = null
var secondary_trample_target: Node3D = null
var current_wind_mps: Vector3 = Vector3(3.2, 0.0, -1.1)
var current_trample_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var current_trample_radius: float = 1.55
var current_secondary_trample_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var current_trail_trample_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var custom_height_sampler: Callable = Callable()


func _ready() -> void:
	_ensure_setup()
	if EventBus != null and not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)


func apply_quality_tier(tier_idx: int) -> void:
	_ensure_setup()
	var ranges := [120.0, 95.0, 75.0, 48.0, 28.0]
	var r: float = float(ranges[clampi(tier_idx, 0, ranges.size() - 1)])
	multimesh_instance.visibility_range_end = r
	multimesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var tree_ranges := [650.0, 520.0, 380.0, 260.0, 180.0]
	var tr: float = float(tree_ranges[clampi(tier_idx, 0, tree_ranges.size() - 1)])
	for fmm: MultiMeshInstance3D in forest_multimeshes:
		if is_instance_valid(fmm):
			fmm.visibility_range_end = tr
	var scatter_ranges := [105.0, 84.0, 62.0, 40.0, 24.0]
	var sr: float = float(scatter_ranges[clampi(tier_idx, 0, scatter_ranges.size() - 1)])
	for umm: MultiMeshInstance3D in undergrowth_multimeshes:
		if is_instance_valid(umm):
			umm.visibility_range_end = (tr * 0.72) if "Bush" in umm.name else sr
			umm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func _ensure_setup() -> void:
	if multimesh_instance != null:
		return
	multimesh_instance = MultiMeshInstance3D.new()
	multimesh_instance.name = "GrassMultiMesh"
	multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _extract_grass_mesh()
	multimesh_instance.multimesh = mm

	if ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		shader_material = ShaderMaterial.new()
		shader_material.shader = ResourceLoader.load(FOLIAGE_SHADER_PATH) as Shader
		shader_material.set_shader_parameter("base_color", Color(0.11, 0.21, 0.08))
		shader_material.set_shader_parameter("tip_color", Color(0.28, 0.41, 0.14))
		shader_material.set_shader_parameter("backlight_color", Color(0.32, 0.45, 0.16))
		shader_material.set_shader_parameter("sway_strength", 0.075)
		multimesh_instance.material_override = shader_material
		warmup_materials.append(shader_material)

	add_child(multimesh_instance)


func _extract_grass_mesh() -> Mesh:
	if ResourceLoader.exists(GRASS_CLUMP_PATH):
		var scene: PackedScene = ResourceLoader.load(GRASS_CLUMP_PATH) as PackedScene
		if scene != null:
			var temp: Node = scene.instantiate()
			var found: Mesh = _find_lod0_mesh(temp)
			temp.free()
			if found != null:
				return found
	return ProceduralMeshLibrary.create_grass_tuft_fallback_mesh()


func _extract_lod0_mesh(glb_path: String) -> Mesh:
	if not ResourceLoader.exists(glb_path):
		return null
	var scene: PackedScene = ResourceLoader.load(glb_path) as PackedScene
	if scene == null:
		return null
	var temp: Node = scene.instantiate()
	var found: Mesh = _find_lod0_mesh(temp)
	var copy_mesh: Mesh = found.duplicate() if found != null else null
	temp.free()
	return copy_mesh


func _find_lod0_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D:
		var u: String = node.name.to_upper()
		if "LOD0" in u or not ("LOD1" in u or "LOD2" in u or "LOD3" in u or "COL" in u):
			return (node as MeshInstance3D).mesh
	for ch: Node in node.get_children():
		var m: Mesh = _find_lod0_mesh(ch)
		if m != null:
			return m
	return null


static func build_tree_canopy_shader_material(foliage_tex_path: String, height_m: float, is_pine: bool) -> ShaderMaterial:
	if not ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		return null
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("is_tree_mode", 1.0)
	mat.set_shader_parameter("height_scale_m", height_m)
	mat.set_shader_parameter("sway_strength", 0.042 if is_pine else 0.055)
	mat.set_shader_parameter("base_color", Color(0.74, 0.80, 0.72) if is_pine else Color(0.84, 0.90, 0.72))
	mat.set_shader_parameter("tip_color", Color(0.92, 0.98, 0.85) if is_pine else Color(1.00, 1.00, 0.82))
	mat.set_shader_parameter("backlight_color", Color(0.18, 0.30, 0.12) if is_pine else Color(0.28, 0.38, 0.14))
	if ResourceLoader.exists(foliage_tex_path):
		var tex: Texture2D = ResourceLoader.load(foliage_tex_path) as Texture2D
		if tex != null:
			mat.set_shader_parameter("tex_foliage_albedo", tex)
			mat.set_shader_parameter("use_foliage_tex", 1.0)
			mat.set_shader_parameter("alpha_scissor_threshold", 0.38)
	var nrm_path: String = PINE_CARD_NRM_PATH if is_pine else BIRCH_CARD_NRM_PATH
	if ResourceLoader.exists(nrm_path):
		var nrm: Texture2D = ResourceLoader.load(nrm_path) as Texture2D
		if nrm != null:
			mat.set_shader_parameter("tex_foliage_normal", nrm)
			mat.set_shader_parameter("use_foliage_normal", 1.0)
	return mat


static func apply_wind_shader_to_tree_instance(root_node: Node, foliage_mat: ShaderMaterial, bark_mat: Material = null) -> void:
	if root_node == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var u: String = mi.name.to_upper()
			if "COL" in u or mi.mesh == null:
				continue
			if "LOD3" in u:
				if foliage_mat != null and mi.mesh.get_surface_count() >= 1:
					mi.set_surface_override_material(0, foliage_mat)
				continue
			if bark_mat != null and mi.mesh.get_surface_count() >= 1:
				mi.set_surface_override_material(0, bark_mat)
			if foliage_mat != null and mi.mesh.get_surface_count() >= 2:
				mi.set_surface_override_material(1, foliage_mat)


func populate_on_terrain(
	terrain: TerrainChunkBuilder,
	target_count: int = 260,
	exclude_pads: Array[Dictionary] = [],
	area_half_extent_m: float = 95.0,
	seed_val: int = 4501,
	water_floor_y_m: float = -999.0,
	corridor_half_width_m: float = 0.0,
	ground_y_override: float = NAN
) -> int:
	_ensure_setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	grass_positions.clear()
	var patches: Array[Vector2] = []
	for _p: int in range(28):
		var px: float = rng.randf_range(-area_half_extent_m * 0.85, area_half_extent_m * 0.85)
		var pz: float = rng.randf_range(-area_half_extent_m * 0.85, area_half_extent_m * 0.85)
		if (corridor_half_width_m <= 0.0 or absf(px) >= corridor_half_width_m) and not _is_excluded(px, pz, exclude_pads):
			patches.append(Vector2(px, pz))

	var attempts: int = 0
	var max_attempts: int = target_count * 8
	while transforms.size() < target_count and attempts < max_attempts:
		attempts += 1
		var wx: float
		var wz: float
		if not patches.is_empty() and rng.randf() < 0.70:
			var patch: Vector2 = patches[rng.randi_range(0, patches.size() - 1)]
			var rad: float = rng.randf_range(0.6, 8.5)
			var ang: float = rng.randf_range(0.0, TAU)
			wx = clampf(patch.x + cos(ang) * rad, -area_half_extent_m, area_half_extent_m)
			wz = clampf(patch.y + sin(ang) * rad, -area_half_extent_m, area_half_extent_m)
		else:
			wx = rng.randf_range(-area_half_extent_m, area_half_extent_m)
			wz = rng.randf_range(-area_half_extent_m, area_half_extent_m)
		if corridor_half_width_m > 0.0 and absf(wx) < corridor_half_width_m:
			continue
		if _is_excluded(wx, wz, exclude_pads):
			continue
		if terrain != null and _sample_slope_ny(terrain, wx, wz, ground_y_override) < 0.78:
			continue
		var wy: float = _eval_height_at(terrain, wx, wz, ground_y_override)
		if wy <= water_floor_y_m + 0.08:
			continue
		var s: float = rng.randf_range(0.95, 1.55)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot_y).scaled(Vector3(s, s * rng.randf_range(0.88, 1.18), s))
		var gpos := Vector3(wx, wy - 0.02, wz)
		transforms.append(Transform3D(basis, gpos))
		grass_positions.append(gpos)
		tints.append(Color(rng.randf_range(0.84, 1.16), rng.randf_range(0.90, 1.14), rng.randf_range(0.76, 1.04), 1.0))

	var mm: MultiMesh = multimesh_instance.multimesh
	mm.instance_count = transforms.size()
	for idx: int in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])
		mm.set_instance_custom_data(idx, tints[idx])
	clump_count = transforms.size()
	return clump_count


func _eval_height_at(terrain: TerrainChunkBuilder, wx: float, wz: float, ground_y_override: float) -> float:
	if not is_nan(ground_y_override):
		return ground_y_override
	if custom_height_sampler.is_valid():
		return float(custom_height_sampler.call(wx, wz))
	return terrain.sample_height_at(wx, wz) if terrain != null else 0.0


func _sample_slope_ny(terrain: TerrainChunkBuilder, wx: float, wz: float, ground_y_override: float) -> float:
	if not is_nan(ground_y_override):
		return 1.0
	if terrain == null and not custom_height_sampler.is_valid():
		return 1.0
	var h_l: float = _eval_height_at(terrain, wx - 0.8, wz, ground_y_override)
	var h_r: float = _eval_height_at(terrain, wx + 0.8, wz, ground_y_override)
	var h_d: float = _eval_height_at(terrain, wx, wz - 0.8, ground_y_override)
	var h_u: float = _eval_height_at(terrain, wx, wz + 0.8, ground_y_override)
	var n := Vector3(h_l - h_r, 1.6, h_d - h_u).normalized()
	return n.y


func populate_undergrowth(
	terrain: TerrainChunkBuilder,
	fern_target: int = 85,
	bush_target: int = 38,
	debris_target: int = 95,
	exclude_pads: Array[Dictionary] = [],
	water_center_xz: Vector2 = Vector2(-28.0, -34.0),
	water_radius_m: float = 11.0,
	water_y_m: float = -999.0,
	area_x_extent_m: float = 90.0,
	area_z_min_m: float = -108.0,
	area_z_max_m: float = 16.0,
	corridor_half_width_m: float = 0.0,
	ground_y_override: float = NAN,
	seed_val: int = 14250
) -> Dictionary:
	_ensure_setup()
	for old_u: MultiMeshInstance3D in undergrowth_multimeshes:
		if is_instance_valid(old_u):
			old_u.queue_free()
	undergrowth_multimeshes.clear()
	undergrowth_shader_materials.clear()
	bush_positions.clear()
	fern_positions.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Collect shade/timber anchors from forest colliders so ferns cluster naturally beneath canopy & shoreline
	var tree_anchors: Array[Vector2] = []
	for col: StaticBody3D in forest_colliders:
		if is_instance_valid(col):
			tree_anchors.append(Vector2(col.transform.origin.x, col.transform.origin.z))

	var fern_xforms: Array[Transform3D] = []
	var fern_tints: Array[Color] = []
	var attempts: int = 0
	while fern_xforms.size() < fern_target and attempts < fern_target * 14:
		attempts += 1
		var wx: float
		var wz: float
		if not tree_anchors.is_empty() and rng.randf() < 0.72:
			var ta: Vector2 = tree_anchors[rng.randi_range(0, tree_anchors.size() - 1)]
			var ang: float = rng.randf_range(0.0, TAU)
			var dist: float = rng.randf_range(1.4, 5.2)
			wx = clampf(ta.x + cos(ang) * dist, -area_x_extent_m, area_x_extent_m)
			wz = clampf(ta.y + sin(ang) * dist, area_z_min_m, area_z_max_m)
		elif water_y_m > -900.0 and rng.randf() < 0.55:
			var ang_w: float = rng.randf_range(0.0, TAU)
			var dist_w: float = rng.randf_range(water_radius_m + 0.6, water_radius_m + 8.5)
			wx = clampf(water_center_xz.x + cos(ang_w) * dist_w, -area_x_extent_m, area_x_extent_m)
			wz = clampf(water_center_xz.y + sin(ang_w) * dist_w, area_z_min_m, area_z_max_m)
		else:
			wx = rng.randf_range(-area_x_extent_m, area_x_extent_m)
			wz = rng.randf_range(area_z_min_m, area_z_max_m)
		if corridor_half_width_m > 0.0 and absf(wx) < corridor_half_width_m:
			continue
		if _is_excluded(wx, wz, exclude_pads):
			continue
		if _sample_slope_ny(terrain, wx, wz, ground_y_override) < 0.78:
			continue
		var wy: float = _eval_height_at(terrain, wx, wz, ground_y_override)
		if wy <= water_y_m + 0.08:
			continue
		var s: float = rng.randf_range(0.84, 1.32)
		var pos := Vector3(wx, wy - 0.02, wz)
		fern_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), pos))
		fern_tints.append(Color(rng.randf_range(0.86, 1.12), rng.randf_range(0.92, 1.14), rng.randf_range(0.80, 1.02), 1.0))
		fern_positions.append(pos)

	var bush_xforms: Array[Transform3D] = []
	var bush_tints: Array[Color] = []
	attempts = 0
	while bush_xforms.size() < bush_target and attempts < bush_target * 16:
		attempts += 1
		var bx: float = rng.randf_range(-area_x_extent_m, area_x_extent_m)
		var bz: float = rng.randf_range(area_z_min_m, area_z_max_m)
		if corridor_half_width_m > 0.0 and absf(bx) < corridor_half_width_m:
			continue
		if _is_excluded(bx, bz, exclude_pads):
			continue
		if _sample_slope_ny(terrain, bx, bz, ground_y_override) < 0.72:
			continue
		var by: float = _eval_height_at(terrain, bx, bz, ground_y_override)
		if by <= water_y_m + 0.12:
			continue
		var too_close: bool = false
		for prev: Vector3 in bush_positions:
			if Vector2(prev.x, prev.z).distance_to(Vector2(bx, bz)) < 2.4:
				too_close = true
				break
		if too_close:
			continue
		var bs: float = rng.randf_range(0.86, 1.28)
		var bpos := Vector3(bx, by - 0.03, bz)
		bush_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(bs, bs, bs)), bpos))
		bush_tints.append(Color(rng.randf_range(0.88, 1.12), rng.randf_range(0.90, 1.10), rng.randf_range(0.82, 1.02), 1.0))
		bush_positions.append(bpos)

	var debris_xforms: Array[Transform3D] = []
	var debris_tints: Array[Color] = []
	attempts = 0
	while debris_xforms.size() < debris_target and attempts < debris_target * 10:
		attempts += 1
		var dx: float = rng.randf_range(-area_x_extent_m, area_x_extent_m)
		var dz: float = rng.randf_range(area_z_min_m, area_z_max_m)
		if corridor_half_width_m > 0.0 and absf(dx) < corridor_half_width_m:
			continue
		if _is_excluded(dx, dz, exclude_pads):
			continue
		if _sample_slope_ny(terrain, dx, dz, ground_y_override) < 0.76:
			continue
		var dy: float = _eval_height_at(terrain, dx, dz, ground_y_override)
		if dy <= water_y_m + 0.06:
			continue
		var ds: float = rng.randf_range(0.82, 1.30)
		debris_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(ds, ds, ds)), Vector3(dx, dy - 0.015, dz)))
		debris_tints.append(Color(1.0, 1.0, 1.0, 1.0))

	var fern_shader: ShaderMaterial = _build_undergrowth_shader_material("", 0.65, 0.055, Color(0.11, 0.24, 0.08), Color(0.26, 0.42, 0.13), Color(0.28, 0.42, 0.14))
	var bush_leaf_shader: ShaderMaterial = _build_undergrowth_shader_material(BIRCH_CARD_TEX_PATH, 0.95, 0.042, Color(0.54, 0.66, 0.46), Color(0.84, 0.94, 0.64), Color(0.26, 0.36, 0.14))
	var bush_stem_mat := StandardMaterial3D.new()
	bush_stem_mat.albedo_color = Color(0.24, 0.17, 0.12)
	bush_stem_mat.roughness = 0.90
	var bush_bloom_mat := StandardMaterial3D.new()
	bush_bloom_mat.albedo_color = Color(0.42, 0.22, 0.46)
	bush_bloom_mat.roughness = 0.78

	var deb_pebble_mat := StandardMaterial3D.new()
	deb_pebble_mat.albedo_color = Color(0.22, 0.22, 0.21)
	deb_pebble_mat.roughness = 0.90
	var deb_wood_mat := StandardMaterial3D.new()
	deb_wood_mat.albedo_color = Color(0.21, 0.14, 0.09)
	deb_wood_mat.roughness = 0.92
	var deb_stem_mat := StandardMaterial3D.new()
	deb_stem_mat.albedo_color = Color(0.14, 0.27, 0.09)
	deb_stem_mat.roughness = 0.80
	var deb_flower_mat := StandardMaterial3D.new()
	deb_flower_mat.albedo_color = Color(0.74, 0.56, 0.09)
	deb_flower_mat.roughness = 0.76

	_spawn_undergrowth_multimesh("FernClusterMultiMesh", FERN_CLUSTER_PATH, fern_xforms, fern_tints, [fern_shader, fern_shader], true)
	_spawn_undergrowth_multimesh("AlpineBushMultiMesh", ALPINE_BUSH_PATH, bush_xforms, bush_tints, [bush_stem_mat, bush_leaf_shader, bush_bloom_mat], false)
	_spawn_undergrowth_multimesh("GroundDebrisMultiMesh", GROUND_DEBRIS_PATH, debris_xforms, debris_tints, [deb_pebble_mat, deb_wood_mat, deb_stem_mat, deb_flower_mat], true)

	for bi: int in range(bush_xforms.size()):
		var b_body := StaticBody3D.new()
		b_body.name = "AlpineBush_COL_%d" % bi
		b_body.transform = bush_xforms[bi]
		b_body.set_meta("ballistic_material", "wood")
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.16
		cyl.height = 0.36
		cs.shape = cyl
		cs.position = Vector3(0.0, 0.18, 0.0)
		b_body.add_child(cs)
		add_child(b_body)
		forest_colliders.append(b_body)

	fern_count = fern_xforms.size()
	bush_count = bush_xforms.size()
	debris_count = debris_xforms.size()
	return {
		"ferns": fern_count,
		"bushes": bush_count,
		"debris": debris_count,
		"grass": clump_count,
	}


func _build_undergrowth_shader_material(
	tex_path: String,
	height_m: float,
	sway_amp: float,
	base_col: Color,
	tip_col: Color,
	backlight_col: Color
) -> ShaderMaterial:
	if not ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		return null
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("is_tree_mode", 0.0)
	mat.set_shader_parameter("height_scale_m", height_m)
	mat.set_shader_parameter("sway_strength", sway_amp)
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("tip_color", tip_col)
	mat.set_shader_parameter("backlight_color", backlight_col)
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		var tex: Texture2D = ResourceLoader.load(tex_path) as Texture2D
		if tex != null:
			mat.set_shader_parameter("tex_foliage_albedo", tex)
			mat.set_shader_parameter("use_foliage_tex", 1.0)
			mat.set_shader_parameter("alpha_scissor_threshold", 0.38)
		var u_nrm_path: String = BIRCH_CARD_NRM_PATH if tex_path == BIRCH_CARD_TEX_PATH else (PINE_CARD_NRM_PATH if tex_path == PINE_CARD_TEX_PATH else "")
		if not u_nrm_path.is_empty() and ResourceLoader.exists(u_nrm_path):
			var u_nrm: Texture2D = ResourceLoader.load(u_nrm_path) as Texture2D
			if u_nrm != null:
				mat.set_shader_parameter("tex_foliage_normal", u_nrm)
				mat.set_shader_parameter("use_foliage_normal", 1.0)
	undergrowth_shader_materials.append(mat)
	warmup_materials.append(mat)
	return mat


func _spawn_undergrowth_multimesh(
	node_name: String,
	glb_path: String,
	transforms: Array[Transform3D],
	tints: Array[Color],
	surface_mats: Array[Material],
	disable_shadows: bool
) -> void:
	if transforms.is_empty():
		return
	var mesh: Mesh = _extract_lod0_mesh(glb_path)
	if mesh == null:
		return
	for s_idx: int in range(mini(surface_mats.size(), mesh.get_surface_count())):
		if surface_mats[s_idx] != null:
			mesh.surface_set_material(s_idx, surface_mats[s_idx])
			if not warmup_materials.has(surface_mats[s_idx]):
				warmup_materials.append(surface_mats[s_idx])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	if disable_shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, tints[i] if i < tints.size() else Color(1.0, 1.0, 1.0, 1.0))
	mmi.multimesh = mm
	add_child(mmi)
	undergrowth_multimeshes.append(mmi)


func populate_forest_groves(
	terrain: TerrainChunkBuilder,
	pine_count: int = 28,
	birch_count: int = 18,
	log_count: int = 6,
	exclude_pads: Array[Dictionary] = [],
	area_x_extent_m: float = 95.0,
	area_z_min_m: float = -115.0,
	area_z_max_m: float = 18.0,
	seed_val: int = 14100,
	corridor_half_width_m: float = 0.0,
	ground_y_override: float = NAN
) -> Dictionary:
	_ensure_setup()
	for old_mm: MultiMeshInstance3D in forest_multimeshes:
		if is_instance_valid(old_mm):
			old_mm.queue_free()
	forest_multimeshes.clear()
	for old_col: StaticBody3D in forest_colliders:
		if is_instance_valid(old_col):
			old_col.queue_free()
	forest_colliders.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Generate ecological grove seed anchors (organic clumps rather than uniform grid)
	var pine_transforms: Array[Transform3D] = _sample_clustered_transforms(
		rng, terrain, pine_count, 5, 11.5, exclude_pads, area_x_extent_m, area_z_min_m, area_z_max_m,
		corridor_half_width_m, ground_y_override, 0.80, 1.28, -0.18, true
	)
	var birch_transforms: Array[Transform3D] = _sample_clustered_transforms(
		rng, terrain, birch_count, 4, 9.5, exclude_pads, area_x_extent_m, area_z_min_m, area_z_max_m,
		corridor_half_width_m, ground_y_override, 0.78, 1.24, -0.15, true
	)
	var log_transforms: Array[Transform3D] = _sample_clustered_transforms(
		rng, terrain, log_count, log_count, 4.0, exclude_pads, area_x_extent_m, area_z_min_m, area_z_max_m,
		corridor_half_width_m, ground_y_override, 0.88, 1.16, -0.06, false
	)

	var pine_shader := build_tree_canopy_shader_material(PINE_CARD_TEX_PATH, 9.6, true)
	var birch_shader := build_tree_canopy_shader_material(BIRCH_CARD_TEX_PATH, 8.4, false)
	if pine_shader != null:
		forest_shader_materials.append(pine_shader)
		warmup_materials.append(pine_shader)
	if birch_shader != null:
		forest_shader_materials.append(birch_shader)
		warmup_materials.append(birch_shader)

	var pbr_lib := PbrMaterialLibrary.new()
	var conifer_bark: StandardMaterial3D = pbr_lib.get_standard_material("mat_conifer_bark")
	var moss_mat: StandardMaterial3D = pbr_lib.get_standard_material("mat_forest_moss")
	var birch_bark: StandardMaterial3D = pbr_lib.get_standard_material("mat_birch_bark")
	if birch_bark == null:
		birch_bark = StandardMaterial3D.new()
		birch_bark.roughness = 0.84
		birch_bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if ResourceLoader.exists(BIRCH_BARK_TEX_PATH):
			birch_bark.albedo_texture = ResourceLoader.load(BIRCH_BARK_TEX_PATH) as Texture2D
	_spawn_forest_multimesh("PineGroveMultiMesh", PINE_TREE_PATH, pine_transforms, pine_shader, 0.28, 5.0, "wood", Vector3.ZERO, conifer_bark)
	_spawn_forest_multimesh("BirchGroveMultiMesh", BIRCH_TREE_PATH, birch_transforms, birch_shader, 0.22, 4.8, "wood", Vector3.ZERO, birch_bark)
	_spawn_forest_multimesh("FallenLogMultiMesh", FALLEN_LOG_PATH, log_transforms, moss_mat, 0.34, 0.65, "wood", Vector3(5.2, 0.56, 0.70), conifer_bark)

	tree_instance_count = pine_transforms.size() + birch_transforms.size()
	fallen_log_count = log_transforms.size()
	return {
		"pines": pine_transforms.size(),
		"birches": birch_transforms.size(),
		"logs": log_transforms.size(),
		"total_trees": tree_instance_count,
	}


func _sample_clustered_transforms(
	rng: RandomNumberGenerator,
	terrain: TerrainChunkBuilder,
	target_count: int,
	anchor_count: int,
	cluster_sigma_m: float,
	exclude_pads: Array[Dictionary],
	x_ext: float,
	z_min: float,
	z_max: float,
	corridor_hw: float,
	ground_y_override: float,
	min_s: float,
	max_s: float,
	embed_y: float,
	is_tree: bool
) -> Array[Transform3D]:
	var anchors: Array[Vector2] = []
	for _a: int in range(maxi(anchor_count, 1)):
		for _try: int in range(20):
			var ax: float = rng.randf_range(-x_ext * 0.88, x_ext * 0.88)
			var az: float = rng.randf_range(z_min, z_max)
			if corridor_hw > 0.0 and absf(ax) < corridor_hw:
				continue
			if not _is_excluded(ax, az, exclude_pads):
				anchors.append(Vector2(ax, az))
				break

	var out: Array[Transform3D] = []
	var attempts: int = 0
	var max_attempts: int = maxi(target_count * 12, 60)
	while out.size() < target_count and attempts < max_attempts:
		attempts += 1
		var wx: float
		var wz: float
		if not anchors.is_empty():
			var anc: Vector2 = anchors[rng.randi_range(0, anchors.size() - 1)]
			var rad: float = rng.randf_range(1.6, cluster_sigma_m)
			var th: float = rng.randf_range(0.0, TAU)
			wx = clampf(anc.x + cos(th) * rad, -x_ext, x_ext)
			wz = clampf(anc.y + sin(th) * rad, z_min, z_max)
		else:
			wx = rng.randf_range(-x_ext, x_ext)
			wz = rng.randf_range(z_min, z_max)
		if corridor_hw > 0.0 and absf(wx) < corridor_hw:
			continue
		if _is_excluded(wx, wz, exclude_pads):
			continue
		# Avoid overlapping identical trunk coordinates
		var too_close: bool = false
		for prev: Transform3D in out:
			if Vector2(prev.origin.x, prev.origin.z).distance_to(Vector2(wx, wz)) < (3.4 if is_tree else 5.5):
				too_close = true
				break
		if too_close:
			continue
		var wy: float = _eval_height_at(terrain, wx, wz, ground_y_override)
		var sxz: float = rng.randf_range(min_s, max_s)
		var sy: float = sxz * rng.randf_range(0.92, 1.08)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var lean_x: float = deg_to_rad(rng.randf_range(-3.2, 3.2)) if is_tree else deg_to_rad(rng.randf_range(-4.0, 4.0))
		var lean_z: float = deg_to_rad(rng.randf_range(-3.2, 3.2)) if is_tree else deg_to_rad(rng.randf_range(-2.0, 2.0))
		var b := Basis.from_euler(Vector3(lean_x, rot_y, lean_z)).scaled(Vector3(sxz, sy, sxz))
		out.append(Transform3D(b, Vector3(wx, wy + embed_y, wz)))
	return out


func _spawn_forest_multimesh(
	node_name: String,
	glb_path: String,
	transforms: Array[Transform3D],
	canopy_shader: Material,
	col_radius: float,
	col_height: float,
	ballistic_mat: String,
	box_size: Vector3 = Vector3.ZERO,
	bark_mat: Material = null
) -> void:
	if transforms.is_empty():
		return
	var mesh: Mesh = _extract_lod0_mesh(glb_path)
	if mesh == null:
		return
	if bark_mat != null and mesh.get_surface_count() >= 1:
		mesh.surface_set_material(0, bark_mat)
		if not warmup_materials.has(bark_mat):
			warmup_materials.append(bark_mat)
	if canopy_shader != null and mesh.get_surface_count() >= 2:
		var slot_idx: int = 2 if mesh.get_surface_count() >= 3 and canopy_shader is StandardMaterial3D else 1
		mesh.surface_set_material(slot_idx, canopy_shader)
		if not warmup_materials.has(canopy_shader):
			warmup_materials.append(canopy_shader)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	mmi.multimesh = mm
	add_child(mmi)
	forest_multimeshes.append(mmi)

	# Lightweight collision proxies matching trunks/logs without adding visual draw calls
	for i: int in range(transforms.size()):
		var body := StaticBody3D.new()
		body.name = "%s_COL_%d" % [node_name, i]
		body.transform = transforms[i]
		body.set_meta("ballistic_material", ballistic_mat)
		var cs := CollisionShape3D.new()
		if box_size != Vector3.ZERO:
			var bx := BoxShape3D.new()
			bx.size = box_size
			cs.shape = bx
			cs.position = Vector3(0.0, box_size.y * 0.5, 0.0)
		else:
			var cyl := CylinderShape3D.new()
			cyl.radius = col_radius
			cyl.height = col_height
			cs.shape = cyl
			cs.position = Vector3(0.0, col_height * 0.5, 0.0)
		body.add_child(cs)
		add_child(body)
		forest_colliders.append(body)


func _is_excluded(wx: float, wz: float, exclude_pads: Array[Dictionary]) -> bool:
	for pad: Dictionary in exclude_pads:
		var center: Vector2 = pad.get("center", Vector2.ZERO)
		var r: float = float(pad.get("radius", 4.5))
		if Vector2(wx, wz).distance_to(center) < r:
			return true
	return false


func update_environment_inputs(
	wind_mps: Vector3,
	actor_trample_pos: Vector3,
	actor_radius_m: float = 1.55,
	secondary_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0),
	trail_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
) -> void:
	current_wind_mps = wind_mps
	current_trample_pos = actor_trample_pos
	current_trample_radius = actor_radius_m
	current_secondary_trample_pos = secondary_pos
	current_trail_trample_pos = trail_pos
	var push_mats: Array[ShaderMaterial] = []
	if shader_material != null:
		push_mats.append(shader_material)
	for umat: ShaderMaterial in undergrowth_shader_materials:
		if is_instance_valid(umat):
			push_mats.append(umat)
	for gmat: ShaderMaterial in push_mats:
		gmat.set_shader_parameter("wind_velocity", current_wind_mps)
		gmat.set_shader_parameter("trample_pos", current_trample_pos)
		gmat.set_shader_parameter("u_actor_trample_pos", current_trample_pos)
		gmat.set_shader_parameter("u_actor_trample_radius", current_trample_radius)
		gmat.set_shader_parameter("u_secondary_trample_pos", current_secondary_trample_pos)
		gmat.set_shader_parameter("u_trail_trample_pos", current_trail_trample_pos)
	for fmat: ShaderMaterial in forest_shader_materials:
		if is_instance_valid(fmat):
			fmat.set_shader_parameter("wind_velocity", current_wind_mps)


func _physics_process(delta: float) -> void:
	var w: Vector3 = wind_field.sample_wind_at(global_position) if wind_field != null else current_wind_mps
	var t_pos: Vector3 = trample_target.global_position if is_instance_valid(trample_target) else current_trample_pos
	var sec_pos: Vector3 = secondary_trample_target.global_position if is_instance_valid(secondary_trample_target) else current_secondary_trample_pos
	if current_trail_trample_pos.x > 9000.0 and t_pos.x < 9000.0:
		current_trail_trample_pos = t_pos
	elif t_pos.x < 9000.0:
		current_trail_trample_pos = current_trail_trample_pos.lerp(t_pos, minf(delta * 1.4, 1.0))
	var rad_m: float = current_trample_radius
	if is_instance_valid(trample_target) and trample_target.get("stance") != null:
		if int(trample_target.get("stance")) == 2: # Prone crawl widens crush envelope
			rad_m = 2.05
	update_environment_inputs(w, t_pos, rad_m, sec_pos, current_trail_trample_pos)


static func compute_trample_crush(clump_pos: Vector3, actor_pos: Vector3, radius_m: float = 1.45) -> float:
	if absf(clump_pos.y - actor_pos.y) >= 1.8:
		return 0.0
	var d: float = Vector2(clump_pos.x, clump_pos.z).distance_to(Vector2(actor_pos.x, actor_pos.z))
	if d >= radius_m:
		return 0.0
	return clampf(1.0 - (d - 0.25) / maxf(radius_m - 0.25, 0.01), 0.0, 1.0)
