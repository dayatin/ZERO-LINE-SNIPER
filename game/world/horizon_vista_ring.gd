class_name HorizonVistaRing
extends Node3D

## Panoramic Distant Mountain & Valley Horizon Ring (Stage 13.1 + Subphase 22.1 Overhaul).
## Generates a continuous multi-layer smooth-normal massif encircling playable sectors in 1 draw
## call with custom granite/snow/forest-skirt/aerial-perspective PBR shader stratification.

const HORIZON_SHADER_PATH := "res://world/shaders/horizon_mountain.gdshader"

@export var inner_radius_m: float = 520.0
@export var outer_radius_m: float = 3500.0
@export var base_elevation_m: float = -18.0
@export var max_ridge_height_m: float = 470.0
@export var snowline_m: float = 215.0
@export var theta_segments: int = 256
@export var radial_rings: int = 24
@export var noise_seed: int = 20261301

var ridge_mesh: MeshInstance3D = null
var ridge_material: Material = null
var ridge_shader_material: ShaderMaterial = null
var _is_arid_biome: bool = false


func _ready() -> void:
	build_vista()


func build_vista() -> void:
	if ridge_mesh == null:
		ridge_mesh = MeshInstance3D.new()
		ridge_mesh.name = "DistantHorizonMassif"
		ridge_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ridge_mesh)

	_ensure_material()

	var noise_macro := FastNoiseLite.new()
	noise_macro.seed = noise_seed
	noise_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_macro.frequency = 0.00085
	noise_macro.fractal_octaves = 4

	var noise_ridge := FastNoiseLite.new()
	noise_ridge.seed = noise_seed + 77
	noise_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_ridge.frequency = 0.0024
	noise_ridge.fractal_octaves = 4

	var noise_spur := FastNoiseLite.new()
	noise_spur.seed = noise_seed + 193
	noise_spur.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_spur.frequency = 0.0052
	noise_spur.fractal_octaves = 3

	var segs: int = maxi(theta_segments, 48)
	var rings: int = maxi(radial_rings, 8)
	var ring_stride: int = segs + 1

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize((rings + 1) * ring_stride)
	uvs.resize((rings + 1) * ring_stride)

	for r: int in range(rings + 1):
		var rt: float = float(r) / float(rings)
		# Cluster rings closer toward mid/foothill silhouettes for sharper peak crests
		var rad_warp: float = pow(rt, 1.12)
		var rad: float = lerpf(inner_radius_m, outer_radius_m, rad_warp)
		# Multi-band mountain silhouette envelope: inner foothills -> mid peaks -> far towering massif
		var foothill_band: float = sin(clampf(rt * 2.4, 0.0, PI)) * 0.24
		var mid_band: float = pow(sin(clampf((rt - 0.12) / 0.72, 0.0, 1.0) * PI), 1.3) * 0.56
		var far_band: float = smoothstep(0.38, 0.86, rt) * (1.0 - smoothstep(0.88, 1.0, rt) * 0.35) * 0.98
		var env_h: float = foothill_band + mid_band + far_band

		for s: int in range(segs + 1):
			var ang: float = (float(s % segs) / float(segs)) * TAU
			var dir_x: float = cos(ang)
			var dir_z: float = sin(ang)
			var wx: float = dir_x * rad
			var wz: float = dir_z * rad

			var n_m: float = clampf((noise_macro.get_noise_2d(wx, wz) + 1.0) * 0.5, 0.0, 1.0)
			var r_main: float = 1.0 - absf(noise_ridge.get_noise_2d(wx, wz))
			var r_spur: float = 1.0 - absf(noise_spur.get_noise_2d(wx, wz))
			var mountain_profile: float = pow(n_m, 1.15) * 0.42 + pow(r_main, 1.65) * 0.44 + pow(r_spur, 1.9) * 0.22
			var h_val: float = base_elevation_m + mountain_profile * max_ridge_height_m * env_h

			var idx: int = r * ring_stride + s
			verts[idx] = Vector3(wx, h_val, wz)
			uvs[idx] = Vector2(float(s) / float(segs), rt)

	# Seamlessly wrap seam normals along s == segs to match s == 0
	for r: int in range(rings + 1):
		verts[r * ring_stride + segs].y = verts[r * ring_stride].y

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(verts.size()):
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])

	for r: int in range(rings):
		for s: int in range(segs):
			var i00: int = r * ring_stride + s
			var i10: int = i00 + 1
			var i01: int = (r + 1) * ring_stride + s
			var i11: int = i01 + 1
			st.add_index(i00)
			st.add_index(i11)
			st.add_index(i01)
			st.add_index(i00)
			st.add_index(i10)
			st.add_index(i11)

	st.generate_normals()
	ridge_mesh.mesh = st.commit()
	_sync_shader_params()


func _ensure_material() -> void:
	if ridge_shader_material == null and ResourceLoader.exists(HORIZON_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(HORIZON_SHADER_PATH) as Shader
		if sh != null:
			ridge_shader_material = ShaderMaterial.new()
			ridge_shader_material.shader = sh
	if ridge_shader_material != null:
		ridge_material = ridge_shader_material
		if ridge_mesh != null:
			ridge_mesh.material_override = ridge_shader_material
	elif ridge_material == null:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = false
		std.albedo_color = Color(0.26, 0.30, 0.34)
		std.roughness = 0.94
		ridge_material = std
		if ridge_mesh != null:
			ridge_mesh.material_override = std


func _sync_shader_params() -> void:
	if ridge_shader_material == null:
		return
	ridge_shader_material.set_shader_parameter("snowline_y", snowline_m)
	ridge_shader_material.set_shader_parameter("haze_start_m", inner_radius_m)
	ridge_shader_material.set_shader_parameter("haze_end_m", outer_radius_m)
	ridge_shader_material.set_shader_parameter("is_arid", 1.0 if _is_arid_biome else 0.0)
	if _is_arid_biome:
		ridge_shader_material.set_shader_parameter("col_forest", Color(0.28, 0.25, 0.16))
		ridge_shader_material.set_shader_parameter("col_granite", Color(0.56, 0.38, 0.26))
		ridge_shader_material.set_shader_parameter("col_granite_dark", Color(0.32, 0.20, 0.14))
		ridge_shader_material.set_shader_parameter("col_haze", Color(0.76, 0.68, 0.58))
	else:
		ridge_shader_material.set_shader_parameter("col_forest", Color(0.11, 0.16, 0.11))
		ridge_shader_material.set_shader_parameter("col_granite", Color(0.24, 0.26, 0.28))
		ridge_shader_material.set_shader_parameter("col_granite_dark", Color(0.12, 0.14, 0.16))
		ridge_shader_material.set_shader_parameter("col_snow", Color(0.84, 0.88, 0.92))
		ridge_shader_material.set_shader_parameter("col_haze", Color(0.58, 0.67, 0.77))


func sync_atmosphere(fog_color: Color, sun_dir: Vector3, haze: float) -> void:
	if ridge_shader_material == null:
		return
	ridge_shader_material.set_shader_parameter("col_haze", fog_color)
	if sun_dir.length_squared() > 0.001:
		ridge_shader_material.set_shader_parameter("sun_direction", sun_dir.normalized())
	ridge_shader_material.set_shader_parameter("haze_strength", clampf(haze, 0.15, 0.95))


func configure_for_biome(biome: TerrainBiomeSpec) -> void:
	if biome == null:
		return
	if ridge_material == null:
		build_vista()
	_is_arid_biome = (biome.id == "arid_canyon")
	if biome.id == "arid_canyon":
		max_ridge_height_m = 410.0
		snowline_m = 520.0
	elif biome.id == "coastal_wetland" or biome.id == "coastal_harbor":
		max_ridge_height_m = 280.0
		snowline_m = 380.0
	elif biome.id == "subarctic_snow":
		max_ridge_height_m = 520.0
		snowline_m = 95.0
	else:
		max_ridge_height_m = 470.0
		snowline_m = 215.0
	build_vista()
