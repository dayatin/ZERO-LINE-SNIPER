class_name WaterBodyController
extends Node3D

## Manages Physically Plausible Alpine Lakes & River Spline Ribbons (Stage 12.3).
## Generates lake & flowing stream ArrayMeshes shaded by realistic_water.gdshader,
## registers layer-2 ballistic water colliders (penetrable/ricochet without blocking wading),
## and synchronizes wind/reflection uniforms cleanly with AtmosphereController.

const WATER_SHADER_PATH := "res://world/shaders/realistic_water.gdshader"

var water_material: ShaderMaterial = null
var water_meshes: Array[MeshInstance3D] = []
var water_colliders: Array[StaticBody3D] = []
var surface_elevation_m: float = 0.0
var bounds_list: Array[Rect2] = []


func _ready() -> void:
	_ensure_material()
	if EventBus != null and not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)


func _ensure_material() -> void:
	if water_material != null:
		return
	if ResourceLoader.exists(WATER_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(WATER_SHADER_PATH) as Shader
		if sh != null:
			water_material = ShaderMaterial.new()
			water_material.shader = sh
			apply_quality_tier(int(QualityAdapter.Tier.MEDIUM))


func apply_quality_tier(tier_idx: int) -> void:
	if water_material == null:
		return
	var is_mobile_rend: bool = RenderingServer.get_current_rendering_method() == "mobile" if DisplayServer.get_name() != "headless" else false
	var depth_on: bool = (not is_mobile_rend) and tier_idx < int(QualityAdapter.Tier.MOBILE_BATTERY)
	water_material.set_shader_parameter("use_depth_effects", 1.0 if depth_on else 0.0)


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func sync_with_atmosphere(atmo: AtmosphereController) -> void:
	_ensure_material()
	if water_material == null or atmo == null:
		return
	var wind_len: float = atmo.base_wind_mps.length()
	water_material.set_shader_parameter("wind_strength", clampf(wind_len / 3.5, 0.35, 3.5))
	var day_w: float = clampf((atmo.solar_elevation_deg + 4.0) / 28.0, 0.0, 1.0)
	var refl: Color = Color(0.08, 0.12, 0.18).lerp(Color(0.50, 0.64, 0.78) * clampf(atmo.visibility_factor + 0.25, 0.35, 1.0), day_w)
	water_material.set_shader_parameter("sky_reflect_color", Vector3(refl.r, refl.g, refl.b))


func create_lake_basin(
	body_name: String,
	center_pos: Vector3,
	size_xz: Vector2,
	subdiv: Vector2i = Vector2i(24, 24),
	flow_vel: Vector2 = Vector2(0.12, 0.06)
) -> MeshInstance3D:
	_ensure_material()
	surface_elevation_m = center_pos.y
	if water_material != null:
		water_material.set_shader_parameter("flow_velocity", flow_vel)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = maxi(subdiv.x, 2)
	var nz: int = maxi(subdiv.y, 2)
	var dx: float = size_xz.x / float(nx)
	var dz: float = size_xz.y / float(nz)
	var hx: float = size_xz.x * 0.5
	var hz: float = size_xz.y * 0.5

	for gz: int in range(nz):
		for gx: int in range(nx):
			var x0: float = -hx + float(gx) * dx
			var x1: float = x0 + dx
			var z0: float = -hz + float(gz) * dz
			var z1: float = z0 + dz
			var u0: float = float(gx) / float(nx)
			var u1: float = float(gx + 1) / float(nx)
			var v0: float = float(gz) / float(nz)
			var v1: float = float(gz + 1) / float(nz)

			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, 0.0, z0))
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, v0)); st.add_vertex(Vector3(x1, 0.0, z0))
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, 0.0, z1))

			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(x0, 0.0, z0))
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(x1, 0.0, z1))
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, v1)); st.add_vertex(Vector3(x0, 0.0, z1))

	var mi := MeshInstance3D.new()
	mi.name = body_name
	mi.mesh = st.commit()
	mi.position = center_pos
	mi.material_override = water_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	water_meshes.append(mi)

	# Layer-2 ballistic water surface (projectiles hit & splash; players wade on riverbed)
	var body := StaticBody3D.new()
	body.name = "%s_BallisticSurface" % body_name
	body.position = center_pos
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("ballistic_material", "water")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size_xz.x, 0.12, size_xz.y)
	col.shape = box
	col.position = Vector3(0.0, -0.06, 0.0)
	body.add_child(col)
	add_child(body)
	water_colliders.append(body)

	bounds_list.append(Rect2(center_pos.x - hx, center_pos.z - hz, size_xz.x, size_xz.y))
	return mi


func create_river_ribbon(
	ribbon_name: String,
	waypoints: Array[Vector3],
	width_m: float = 7.0,
	flow_vel: Vector2 = Vector2(0.18, 0.35)
) -> MeshInstance3D:
	_ensure_material()
	if waypoints.size() < 2:
		return null
	if water_material != null:
		water_material.set_shader_parameter("flow_velocity", flow_vel)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w: float = width_m * 0.5
	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []

	for i: int in range(waypoints.size()):
		var prev: Vector3 = waypoints[maxi(i - 1, 0)]
		var next: Vector3 = waypoints[mini(i + 1, waypoints.size() - 1)]
		var fwd := (next - prev)
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		left_pts.append(waypoints[i] - right * half_w)
		right_pts.append(waypoints[i] + right * half_w)

	for i: int in range(waypoints.size() - 1):
		var v0: float = float(i)
		var v1: float = float(i + 1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v0)); st.add_vertex(left_pts[i])
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v0)); st.add_vertex(right_pts[i])
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v1)); st.add_vertex(right_pts[i + 1])

		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v0)); st.add_vertex(left_pts[i])
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v1)); st.add_vertex(right_pts[i + 1])
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v1)); st.add_vertex(left_pts[i + 1])

	var mi := MeshInstance3D.new()
	mi.name = ribbon_name
	mi.mesh = st.commit()
	mi.material_override = water_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	water_meshes.append(mi)
	return mi


func is_point_over_water(world_pos: Vector3) -> bool:
	for r: Rect2 in bounds_list:
		if r.has_point(Vector2(world_pos.x, world_pos.z)):
			return true
	return false


func collect_materials() -> Array[Material]:
	_ensure_material()
	var mats: Array[Material] = []
	if water_material != null:
		mats.append(water_material)
	return mats
