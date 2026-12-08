class_name TerrainChunkBuilder
extends Node3D

## Deterministic Multi-Biome Heightmap & Physics Terrain Chunk Builder (Stage 4.1).
## Generates seeded FastNoiseLite elevation fields, builds visual ArrayMesh chunks
## shaded by terrain_biome_splat.gdshader, and creates matching StaticBody3D
## HeightMapShape3D colliders tagged with ballistic surface metadata.

@export var biome_id: String = "boreal_alpine"
@export var chunk_size_m: float = 128.0
@export var grid_resolution: int = 65 # vertices per axis (must be >= 3)
@export var noise_seed: int = 20261208
@export var noise_frequency: float = 0.014
@export var world_offset_xz: Vector2 = Vector2.ZERO
@export var enable_collider: bool = true

var biome_spec: TerrainBiomeSpec = null
var height_data: PackedFloat32Array = PackedFloat32Array()
var mesh_instance: MeshInstance3D = null
var collider_body: StaticBody3D = null
var height_shape: HeightMapShape3D = null
var shader_material: ShaderMaterial = null
var flat_pads: Array[Dictionary] = []
var carved_basins: Array[Dictionary] = []

var _built: bool = false


func add_flat_pad(center_xz: Vector2, flat_radius_m: float, blend_radius_m: float) -> void:
	flat_pads.append({
		"center": center_xz,
		"flat_r": maxf(flat_radius_m, 1.0),
		"blend_r": maxf(blend_radius_m, flat_radius_m + 1.0),
	})
	_built = false


func add_water_basin(center_xz: Vector2, flat_radius_m: float, blend_radius_m: float, depth_below_center_m: float = 1.6) -> void:
	carved_basins.append({
		"center": center_xz,
		"flat_r": maxf(flat_radius_m, 2.0),
		"blend_r": maxf(blend_radius_m, flat_radius_m + 3.0),
		"depth": maxf(depth_below_center_m, 0.4),
	})
	_built = false


func _ready() -> void:
	build_chunk()


func build_chunk(p_biome: TerrainBiomeSpec = null) -> void:
	if _built and p_biome == null:
		return
	biome_spec = p_biome if p_biome != null else TerrainBiomeSpec.load_biome(biome_id)
	var res: int = maxi(grid_resolution, 3)
	var cell_m: float = chunk_size_m / float(res - 1)
	var half_m: float = chunk_size_m * 0.5

	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = noise_frequency
	noise.fractal_octaves = 4

	height_data.resize(res * res)
	for gz: int in range(res):
		for gx: int in range(res):
			var wx: float = world_offset_xz.x - half_m + float(gx) * cell_m
			var wz: float = world_offset_xz.y - half_m + float(gz) * cell_m
			var n01: float = clampf((noise.get_noise_2d(wx, wz) + 1.0) * 0.5, 0.0, 1.0)
			# Subtle ridge emphasis for natural sniper overlooks & valley troughs
			var h: float = pow(n01, 1.35) * biome_spec.height_scale_m
			height_data[gz * res + gx] = h

	for pad: Dictionary in flat_pads:
		var c: Vector2 = pad["center"]
		var flat_r: float = pad["flat_r"]
		var blend_r: float = pad["blend_r"]
		var target_h: float = sample_height_at(c.x, c.y)
		for gz: int in range(res):
			for gx: int in range(res):
				var wx: float = -half_m + float(gx) * cell_m
				var wz: float = -half_m + float(gz) * cell_m
				var d: float = Vector2(wx, wz).distance_to(c)
				if d < blend_r:
					var w: float = 1.0 - smoothstep(flat_r, blend_r, d)
					var idx: int = gz * res + gx
					height_data[idx] = lerpf(height_data[idx], target_h, w)

	for basin: Dictionary in carved_basins:
		var bc: Vector2 = basin["center"]
		var bflat_r: float = basin["flat_r"]
		var bblend_r: float = basin["blend_r"]
		var floor_y: float = sample_height_at(bc.x, bc.y) - float(basin["depth"])
		for gz: int in range(res):
			for gx: int in range(res):
				var wx: float = -half_m + float(gx) * cell_m
				var wz: float = -half_m + float(gz) * cell_m
				var d: float = Vector2(wx, wz).distance_to(bc)
				if d < bblend_r:
					var w: float = 1.0 - smoothstep(bflat_r, bblend_r, d)
					var idx: int = gz * res + gx
					height_data[idx] = lerpf(height_data[idx], floor_y, w)

	_build_visual_mesh(res, cell_m, half_m)
	if enable_collider:
		_build_physics_heightmap(res, cell_m)
	_built = true


func _build_visual_mesh(res: int, cell_m: float, half_m: float) -> void:
	if mesh_instance == null:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "TerrainChunkMesh"
		add_child(mesh_instance)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz: int in range(res - 1):
		for gx: int in range(res - 1):
			var p00 := _grid_vertex(gx, gz, res, cell_m, half_m)
			var p10 := _grid_vertex(gx + 1, gz, res, cell_m, half_m)
			var p01 := _grid_vertex(gx, gz + 1, res, cell_m, half_m)
			var p11 := _grid_vertex(gx + 1, gz + 1, res, cell_m, half_m)

			var n00 := _grid_normal(gx, gz, res, cell_m)
			var n10 := _grid_normal(gx + 1, gz, res, cell_m)
			var n01 := _grid_normal(gx, gz + 1, res, cell_m)
			var n11 := _grid_normal(gx + 1, gz + 1, res, cell_m)

			# Tri 1 (CCW upward facing): p00 -> p10 -> p11
			st.set_normal(n00); st.set_uv(Vector2(float(gx), float(gz))); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(Vector2(float(gx + 1), float(gz))); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(Vector2(float(gx + 1), float(gz + 1))); st.add_vertex(p11)

			# Tri 2: p00 -> p11 -> p01
			st.set_normal(n00); st.set_uv(Vector2(float(gx), float(gz))); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(Vector2(float(gx + 1), float(gz + 1))); st.add_vertex(p11)
			st.set_normal(n01); st.set_uv(Vector2(float(gx), float(gz + 1))); st.add_vertex(p01)

	mesh_instance.mesh = st.commit()
	var sh_path := "res://world/shaders/terrain_biome_splat.gdshader"
	if ResourceLoader.exists(sh_path):
		if shader_material == null:
			shader_material = ShaderMaterial.new()
			shader_material.shader = ResourceLoader.load(sh_path) as Shader
		shader_material.set_shader_parameter("color_ground", biome_spec.color_ground)
		shader_material.set_shader_parameter("color_rock", biome_spec.color_rock)
		shader_material.set_shader_parameter("color_peak", biome_spec.color_peak)
		shader_material.set_shader_parameter("cliff_slope_threshold", biome_spec.cliff_slope_threshold)
		shader_material.set_shader_parameter("peak_elevation_m", biome_spec.peak_elevation_m)
		shader_material.set_shader_parameter("roughness_ground", biome_spec.roughness_ground)
		shader_material.set_shader_parameter("roughness_rock", biome_spec.roughness_rock)
		shader_material.set_shader_parameter("uv_world_scale", 0.22)
		shader_material.set_shader_parameter("wetness_01", 0.0)
		shader_material.set_shader_parameter("snow_cover_01", 0.0)
		shader_material.set_shader_parameter("water_level_y", -999.0)
		var pbr_lib := PbrMaterialLibrary.new()
		pbr_lib.apply_to_terrain_shader(shader_material, biome_spec.id)
		mesh_instance.material_override = shader_material


func _build_physics_heightmap(res: int, cell_m: float) -> void:
	if collider_body == null:
		collider_body = StaticBody3D.new()
		collider_body.name = "TerrainChunkCollider"
		add_child(collider_body)
	collider_body.set_meta("ballistic_material", biome_spec.ballistic_material)

	if height_shape == null:
		height_shape = HeightMapShape3D.new()
		var col_shape := CollisionShape3D.new()
		col_shape.name = "HeightMapShape"
		col_shape.shape = height_shape
		col_shape.scale = Vector3(cell_m, 1.0, cell_m)
		collider_body.add_child(col_shape)

	height_shape.map_width = res
	height_shape.map_depth = res
	height_shape.map_data = height_data


func _grid_vertex(gx: int, gz: int, res: int, cell_m: float, half_m: float) -> Vector3:
	return Vector3(-half_m + float(gx) * cell_m, height_data[gz * res + gx], -half_m + float(gz) * cell_m)


func _grid_normal(gx: int, gz: int, res: int, cell_m: float) -> Vector3:
	var h_l: float = height_data[gz * res + maxi(gx - 1, 0)]
	var h_r: float = height_data[gz * res + mini(gx + 1, res - 1)]
	var h_d: float = height_data[maxi(gz - 1, 0) * res + gx]
	var h_u: float = height_data[mini(gz + 1, res - 1) * res + gx]
	return Vector3(h_l - h_r, 2.0 * cell_m, h_d - h_u).normalized()


func sample_height_at(local_x: float, local_z: float) -> float:
	if height_data.is_empty():
		return 0.0
	var res: int = maxi(grid_resolution, 3)
	var cell_m: float = chunk_size_m / float(res - 1)
	var half_m: float = chunk_size_m * 0.5
	var fx: float = clampf((local_x + half_m) / cell_m, 0.0, float(res - 1) - 0.001)
	var fz: float = clampf((local_z + half_m) / cell_m, 0.0, float(res - 1) - 0.001)
	var ix: int = int(floor(fx))
	var iz: int = int(floor(fz))
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var h00: float = height_data[iz * res + ix]
	var h10: float = height_data[iz * res + ix + 1]
	var h01: float = height_data[(iz + 1) * res + ix]
	var h11: float = height_data[(iz + 1) * res + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
