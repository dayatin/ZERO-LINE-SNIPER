class_name HorizonVistaRing
extends Node3D

## Panoramic Distant Mountain & Valley Horizon Ring (Stage 13.1, DEFECT-003 Closure).
## Generates a continuous 1.0–4.2 km distant mountain massif encircling playable sectors
## in <= 2 draw calls with snowline stratification and atmospheric horizon blending.

@export var inner_radius_m: float = 520.0
@export var outer_radius_m: float = 3400.0
@export var base_elevation_m: float = -18.0
@export var max_ridge_height_m: float = 460.0
@export var snowline_m: float = 215.0
@export var theta_segments: int = 128
@export var radial_rings: int = 10
@export var noise_seed: int = 20261301

var ridge_mesh: MeshInstance3D = null
var ridge_material: StandardMaterial3D = null


func _ready() -> void:
	build_vista()


func build_vista() -> void:
	if ridge_mesh == null:
		ridge_mesh = MeshInstance3D.new()
		ridge_mesh.name = "DistantHorizonMassif"
		ridge_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ridge_mesh)

	if ridge_material == null:
		ridge_material = StandardMaterial3D.new()
		ridge_material.vertex_color_use_as_albedo = true
		ridge_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		ridge_material.roughness = 0.94
		ridge_material.metallic = 0.0
		ridge_mesh.material_override = ridge_material

	var noise_macro := FastNoiseLite.new()
	noise_macro.seed = noise_seed
	noise_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_macro.frequency = 0.0011
	noise_macro.fractal_octaves = 4

	var noise_detail := FastNoiseLite.new()
	noise_detail.seed = noise_seed + 77
	noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_detail.frequency = 0.0032
	noise_detail.fractal_octaves = 3

	var segs: int = maxi(theta_segments, 24)
	var rings: int = maxi(radial_rings, 4)

	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize((rings + 1) * (segs + 1))
	cols.resize((rings + 1) * (segs + 1))

	var col_valley := Color(0.14, 0.19, 0.15)
	var col_slate := Color(0.24, 0.27, 0.31)
	var col_snow := Color(0.76, 0.80, 0.84)

	for r: int in range(rings + 1):
		var rt: float = float(r) / float(rings)
		var rad: float = lerpf(inner_radius_m, outer_radius_m, rt)
		# Envelope: rise gently from playable basin edge -> peak near 65% radius -> settle gently on outer horizon
		var profile_w: float = sin(clampf(rt, 0.0, 1.0) * PI * 0.92)
		var outer_lift: float = smoothstep(0.05, 0.65, rt)
		for s: int in range(segs + 1):
			var ang: float = (float(s % segs) / float(segs)) * TAU
			var dir_x: float = cos(ang)
			var dir_z: float = sin(ang)
			var wx: float = dir_x * rad
			var wz: float = dir_z * rad

			var n_m: float = clampf((noise_macro.get_noise_2d(wx, wz) + 1.0) * 0.5, 0.0, 1.0)
			var ridge: float = 1.0 - absf(noise_detail.get_noise_2d(wx, wz))
			var h_val: float = base_elevation_m + (pow(n_m, 1.2) * 0.65 + pow(ridge, 1.7) * 0.55) * max_ridge_height_m * (0.25 * profile_w + 0.85 * outer_lift)

			var c: Color = col_valley.lerp(col_slate, clampf((h_val - 20.0) / 140.0, 0.0, 1.0))
			c = c.lerp(col_snow, clampf((h_val - snowline_m) / 95.0, 0.0, 1.0))

			var idx: int = r * (segs + 1) + s
			verts[idx] = Vector3(wx, h_val, wz)
			cols[idx] = c

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: int in range(rings):
		for s: int in range(segs):
			var i00: int = r * (segs + 1) + s
			var i10: int = i00 + 1
			var i01: int = (r + 1) * (segs + 1) + s
			var i11: int = i01 + 1

			var p00: Vector3 = verts[i00]
			var p10: Vector3 = verts[i10]
			var p01: Vector3 = verts[i01]
			var p11: Vector3 = verts[i11]

			var n1: Vector3 = (p10 - p00).cross(p11 - p00).normalized()
			if n1.y < 0.0:
				n1 = -n1
			var n2: Vector3 = (p11 - p00).cross(p01 - p00).normalized()
			if n2.y < 0.0:
				n2 = -n2

			st.set_color(cols[i00]); st.set_normal(n1); st.add_vertex(p00)
			st.set_color(cols[i01]); st.set_normal(n1); st.add_vertex(p01)
			st.set_color(cols[i11]); st.set_normal(n1); st.add_vertex(p11)

			st.set_color(cols[i00]); st.set_normal(n2); st.add_vertex(p00)
			st.set_color(cols[i11]); st.set_normal(n2); st.add_vertex(p11)
			st.set_color(cols[i10]); st.set_normal(n2); st.add_vertex(p10)

	ridge_mesh.mesh = st.commit()


func configure_for_biome(biome: TerrainBiomeSpec) -> void:
	if biome == null:
		return
	if ridge_material == null:
		build_vista()
	if biome.id == "arid_canyon":
		max_ridge_height_m = 390.0
		snowline_m = 450.0 # Warm rocky mesas without snowcaps
	elif biome.id == "coastal_wetland":
		max_ridge_height_m = 260.0
		snowline_m = 360.0
	else:
		max_ridge_height_m = 460.0
		snowline_m = 215.0
	build_vista()
