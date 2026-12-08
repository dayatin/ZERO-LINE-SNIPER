class_name FoliageField
extends Node3D

## Wind-Reactive MultiMesh Grass & Multi-Species Forest Scatter Controller (Stage 4.5 + 14.1).
## Instances Blender prop_grass_clump_v1.glb, prop_pine_tree_v1.glb, prop_birch_tree_v1.glb,
## and prop_fallen_log_v1.glb via MultiMeshInstance3D batches with wind gusting, leaf flutter,
## sunlit BACKLIGHT translucency, and lightweight trunk/log StaticBody3D colliders.

const GRASS_CLUMP_PATH := "res://assets/props/prop_grass_clump_v1.glb"
const PINE_TREE_PATH := "res://assets/props/prop_pine_tree_v1.glb"
const BIRCH_TREE_PATH := "res://assets/props/prop_birch_tree_v1.glb"
const FALLEN_LOG_PATH := "res://assets/props/prop_fallen_log_v1.glb"
const PINE_CARD_TEX_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png"
const BIRCH_CARD_TEX_PATH := "res://assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png"
const BIRCH_BARK_TEX_PATH := "res://assets/textures/materials/mat_conifer_bark/mat_birch_bark_albedo.png"
const FOLIAGE_SHADER_PATH := "res://world/shaders/foliage_wind_sway.gdshader"

var multimesh_instance: MultiMeshInstance3D = null
var forest_multimeshes: Array[MultiMeshInstance3D] = []
var forest_colliders: Array[StaticBody3D] = []
var forest_shader_materials: Array[ShaderMaterial] = []
var warmup_materials: Array[Material] = []
var shader_material: ShaderMaterial = null
var clump_count: int = 0
var tree_instance_count: int = 0
var fallen_log_count: int = 0
var wind_field: WindField3D = null
var trample_target: Node3D = null
var current_wind_mps: Vector3 = Vector3(3.2, 0.0, -1.1)
var current_trample_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)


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
	mm.mesh = _extract_grass_mesh()
	multimesh_instance.multimesh = mm

	if ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		shader_material = ShaderMaterial.new()
		shader_material.shader = ResourceLoader.load(FOLIAGE_SHADER_PATH) as Shader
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
	var fallback := BoxMesh.new()
	fallback.size = Vector3(0.15, 0.45, 0.15)
	return fallback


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
	seed_val: int = 4501
) -> int:
	_ensure_setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var transforms: Array[Transform3D] = []
	var attempts: int = 0
	var max_attempts: int = target_count * 6
	while transforms.size() < target_count and attempts < max_attempts:
		attempts += 1
		var wx: float = rng.randf_range(-area_half_extent_m, area_half_extent_m)
		var wz: float = rng.randf_range(-area_half_extent_m, area_half_extent_m)
		if _is_excluded(wx, wz, exclude_pads):
			continue
		var wy: float = terrain.sample_height_at(wx, wz) if terrain != null else 0.0
		var s: float = rng.randf_range(0.85, 1.35)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s))
		transforms.append(Transform3D(basis, Vector3(wx, wy - 0.02, wz)))

	var mm: MultiMesh = multimesh_instance.multimesh
	mm.instance_count = transforms.size()
	for idx: int in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])
	clump_count = transforms.size()
	return clump_count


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
	var birch_bark := StandardMaterial3D.new()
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
		var wy: float = ground_y_override if not is_nan(ground_y_override) else (terrain.sample_height_at(wx, wz) if terrain != null else 0.0)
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


func update_environment_inputs(wind_mps: Vector3, actor_trample_pos: Vector3) -> void:
	current_wind_mps = wind_mps
	current_trample_pos = actor_trample_pos
	if shader_material != null:
		shader_material.set_shader_parameter("wind_velocity", current_wind_mps)
		shader_material.set_shader_parameter("trample_pos", current_trample_pos)
	for fmat: ShaderMaterial in forest_shader_materials:
		if is_instance_valid(fmat):
			fmat.set_shader_parameter("wind_velocity", current_wind_mps)


func _physics_process(_delta: float) -> void:
	var w: Vector3 = wind_field.sample_wind_at(global_position) if wind_field != null else current_wind_mps
	var t_pos: Vector3 = trample_target.global_position if is_instance_valid(trample_target) else current_trample_pos
	update_environment_inputs(w, t_pos)


static func compute_trample_crush(clump_pos: Vector3, actor_pos: Vector3, radius_m: float = 1.45) -> float:
	if absf(clump_pos.y - actor_pos.y) >= 1.8:
		return 0.0
	var d: float = Vector2(clump_pos.x, clump_pos.z).distance_to(Vector2(actor_pos.x, actor_pos.z))
	if d >= radius_m:
		return 0.0
	return clampf(1.0 - (d - 0.25) / maxf(radius_m - 0.25, 0.01), 0.0, 1.0)
