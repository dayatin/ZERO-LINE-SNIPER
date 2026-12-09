class_name ProceduralMeshLibrary
extends RefCounted

## Shared ArrayMesh builder library for Zero Line runtime systems.
## Eliminates placeholder primitive classes (BoxMesh, CylinderMesh, PlaneMesh,
## QuadMesh, SphereMesh) with UV-mapped, normal-computed SurfaceTool geometry.


static func create_beveled_box_mesh(size: Vector3, bevel_m: float = 0.0, uv_scale: Vector2 = Vector2.ONE) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var top_hx: float = maxf(hx - bevel_m, hx * 0.35)
	var top_hz: float = maxf(hz - bevel_m, hz * 0.35)

	var b0 := Vector3(-hx, -hy, -hz)
	var b1 := Vector3(hx, -hy, -hz)
	var b2 := Vector3(hx, -hy, hz)
	var b3 := Vector3(-hx, -hy, hz)
	var t0 := Vector3(-top_hx, hy, -top_hz)
	var t1 := Vector3(top_hx, hy, -top_hz)
	var t2 := Vector3(top_hx, hy, top_hz)
	var t3 := Vector3(-top_hx, hy, top_hz)

	_add_quad_cw(st, t0, t1, t2, t3, uv_scale) # Top (+Y)
	_add_quad_cw(st, b3, b2, b1, b0, uv_scale) # Bottom (-Y)
	_add_quad_cw(st, b0, b1, t1, t0, uv_scale) # North (-Z)
	_add_quad_cw(st, b2, b3, t3, t2, uv_scale) # South (+Z)
	_add_quad_cw(st, b3, b0, t0, t3, uv_scale) # West (-X)
	_add_quad_cw(st, b1, b2, t2, t1, uv_scale) # East (+X)

	st.generate_normals()
	return st.commit()


static func create_contoured_terrain_mesh(
	size_xz: Vector2,
	subdiv_x: int,
	subdiv_z: int,
	uv_tile_m: float = 6.0,
	y_profile: Callable = Callable()
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = maxi(subdiv_x, 1)
	var nz: int = maxi(subdiv_z, 1)
	var hx: float = size_xz.x * 0.5
	var hz: float = size_xz.y * 0.5
	var inv_uv: float = 1.0 / maxf(uv_tile_m, 0.25)

	for gz: int in range(nz):
		var tz0: float = float(gz) / float(nz)
		var tz1: float = float(gz + 1) / float(nz)
		var z0: float = lerpf(-hz, hz, tz0)
		var z1: float = lerpf(-hz, hz, tz1)
		for gx: int in range(nx):
			var tx0: float = float(gx) / float(nx)
			var tx1: float = float(gx + 1) / float(nx)
			var x0: float = lerpf(-hx, hx, tx0)
			var x1: float = lerpf(-hx, hx, tx1)

			var y00: float = float(y_profile.call(tx0, tz0)) if y_profile.is_valid() else 0.0
			var y10: float = float(y_profile.call(tx1, tz0)) if y_profile.is_valid() else 0.0
			var y11: float = float(y_profile.call(tx1, tz1)) if y_profile.is_valid() else 0.0
			var y01: float = float(y_profile.call(tx0, tz1)) if y_profile.is_valid() else 0.0

			var p00 := Vector3(x0, y00, z0)
			var p10 := Vector3(x1, y10, z0)
			var p11 := Vector3(x1, y11, z1)
			var p01 := Vector3(x0, y01, z1)

			st.set_uv(Vector2(x0 * inv_uv, z0 * inv_uv)); st.add_vertex(p00)
			st.set_uv(Vector2(x1 * inv_uv, z0 * inv_uv)); st.add_vertex(p10)
			st.set_uv(Vector2(x1 * inv_uv, z1 * inv_uv)); st.add_vertex(p11)

			st.set_uv(Vector2(x0 * inv_uv, z0 * inv_uv)); st.add_vertex(p00)
			st.set_uv(Vector2(x1 * inv_uv, z1 * inv_uv)); st.add_vertex(p11)
			st.set_uv(Vector2(x0 * inv_uv, z1 * inv_uv)); st.add_vertex(p01)

	st.generate_normals()
	return st.commit()


static func create_cartridge_casing_mesh(scale_m: float = 1.0) -> ArrayMesh:
	## 7.62x51mm bottlenecked brass cartridge profile rotated around Y axis.
	var profile: Array[Vector2] = [
		Vector2(0.0, -0.026 * scale_m),
		Vector2(0.0062 * scale_m, -0.026 * scale_m),
		Vector2(0.0062 * scale_m, -0.024 * scale_m),
		Vector2(0.0050 * scale_m, -0.0225 * scale_m),
		Vector2(0.0061 * scale_m, -0.021 * scale_m),
		Vector2(0.0058 * scale_m, 0.011 * scale_m),
		Vector2(0.0044 * scale_m, 0.018 * scale_m),
		Vector2(0.0043 * scale_m, 0.026 * scale_m),
		Vector2(0.0, 0.026 * scale_m),
	]
	return _lathe_profile(profile, 10)


static func create_boot_tread_mesh() -> ArrayMesh:
	## Contoured combat-boot sole tread silhouette lying flat on XZ plane.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = [
		Vector2(-0.048, -0.145), Vector2(0.048, -0.145), Vector2(0.068, -0.065),
		Vector2(0.056, 0.010), Vector2(0.058, 0.078), Vector2(0.046, 0.138),
		Vector2(-0.046, 0.138), Vector2(-0.058, 0.078), Vector2(-0.044, 0.010),
		Vector2(-0.068, -0.065),
	]
	var top_y: float = 0.007
	var center := Vector3(0.0, top_y, 0.0)
	for i: int in range(pts.size()):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
		st.set_uv(Vector2(a.x * 6.0 + 0.5, a.y * 3.0 + 0.5)); st.add_vertex(Vector3(a.x, top_y, a.y))
		st.set_uv(Vector2(b.x * 6.0 + 0.5, b.y * 3.0 + 0.5)); st.add_vertex(Vector3(b.x, top_y, b.y))
	st.generate_normals()
	return st.commit()


static func create_impact_scar_mesh() -> ArrayMesh:
	## Starburst ragged crater decal disc on XY plane for surface bullet impacts.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0.0, 0.0, 0.006)
	var spokes: int = 8
	for i: int in range(spokes):
		var a0: float = (TAU * float(i)) / float(spokes)
		var a1: float = (TAU * float(i + 1)) / float(spokes)
		var r0: float = 0.058 if (i % 2 == 0) else 0.036
		var r1: float = 0.058 if ((i + 1) % 2 == 0) else 0.036
		var p0 := Vector3(cos(a0) * r0, sin(a0) * r0, 0.006)
		var p1 := Vector3(cos(a1) * r1, sin(a1) * r1, 0.006)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
		st.set_uv(Vector2(0.5 + cos(a1) * 0.45, 0.5 + sin(a1) * 0.45)); st.add_vertex(p1)
		st.set_uv(Vector2(0.5 + cos(a0) * 0.45, 0.5 + sin(a0) * 0.45)); st.add_vertex(p0)
	st.generate_normals()
	return st.commit()


static func create_icosphere_mesh(radius: float = 1.0, rings: int = 6, segs: int = 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_cnt: int = maxi(rings, 3)
	var s_cnt: int = maxi(segs, 6)
	for r: int in range(r_cnt):
		var v0: float = float(r) / float(r_cnt)
		var v1: float = float(r + 1) / float(r_cnt)
		var phi0: float = v0 * PI
		var phi1: float = v1 * PI
		for s: int in range(s_cnt):
			var u0: float = float(s) / float(s_cnt)
			var u1: float = float(s + 1) / float(s_cnt)
			var th0: float = u0 * TAU
			var th1: float = u1 * TAU
			var p00 := Vector3(sin(phi0) * cos(th0), cos(phi0), sin(phi0) * sin(th0)) * radius
			var p10 := Vector3(sin(phi0) * cos(th1), cos(phi0), sin(phi0) * sin(th1)) * radius
			var p11 := Vector3(sin(phi1) * cos(th1), cos(phi1), sin(phi1) * sin(th1)) * radius
			var p01 := Vector3(sin(phi1) * cos(th0), cos(phi1), sin(phi1) * sin(th0)) * radius
			if r > 0:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			if r < r_cnt - 1:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


static func create_particle_sprite_mesh(size_xy: Vector2, six_sided: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rx: float = size_xy.x * 0.5
	var ry: float = size_xy.y * 0.5
	var sides: int = 6 if six_sided else 4
	var center := Vector3.ZERO
	for i: int in range(sides):
		var a0: float = (TAU * float(i)) / float(sides) + (PI * 0.25 if not six_sided else 0.0)
		var a1: float = (TAU * float(i + 1)) / float(sides) + (PI * 0.25 if not six_sided else 0.0)
		var p0 := Vector3(cos(a0) * rx, sin(a0) * ry, 0.0)
		var p1 := Vector3(cos(a1) * rx, sin(a1) * ry, 0.0)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
		st.set_uv(Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)); st.add_vertex(p0)
		st.set_uv(Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)); st.add_vertex(p1)
	st.generate_normals()
	return st.commit()


static func create_grass_tuft_fallback_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade: int in range(3):
		var yaw: float = float(blade) * (TAU / 3.0)
		var dx: float = cos(yaw) * 0.06
		var dz: float = sin(yaw) * 0.06
		var tip := Vector3(dx * 0.4, 0.42, dz * 0.4)
		var b0 := Vector3(-dz * 0.6, 0.0, dx * 0.6)
		var b1 := Vector3(dz * 0.6, 0.0, -dx * 0.6)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(b0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b1)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(tip)
	st.generate_normals()
	return st.commit()


static func _add_quad_cw(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv_s: Vector2) -> void:
	st.set_uv(Vector2(0.0, 0.0) * uv_s); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 0.0) * uv_s); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 1.0) * uv_s); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 0.0) * uv_s); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0) * uv_s); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 1.0) * uv_s); st.add_vertex(d)


static func _lathe_profile(profile: Array[Vector2], segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s_cnt: int = maxi(segs, 6)
	for i: int in range(profile.size() - 1):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var v0: float = float(i) / float(profile.size() - 1)
		var v1: float = float(i + 1) / float(profile.size() - 1)
		for s: int in range(s_cnt):
			var th0: float = (TAU * float(s)) / float(s_cnt)
			var th1: float = (TAU * float(s + 1)) / float(s_cnt)
			var u0: float = float(s) / float(s_cnt)
			var u1: float = float(s + 1) / float(s_cnt)
			var a := Vector3(cos(th0) * p0.x, p0.y, sin(th0) * p0.x)
			var b := Vector3(cos(th1) * p0.x, p0.y, sin(th1) * p0.x)
			var c := Vector3(cos(th1) * p1.x, p1.y, sin(th1) * p1.x)
			var d := Vector3(cos(th0) * p1.x, p1.y, sin(th0) * p1.x)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)
	st.generate_normals()
	return st.commit()
