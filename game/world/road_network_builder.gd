class_name RoadNetworkBuilder
extends Node3D

## Stage 15.2 Terrain-Conforming Road, Bridge, Utility Pole & Drainage Network Builder.
## Generates smooth Catmull-Rom asphalt highways & mountain dirt tracks anchored into
## TerrainChunkBuilder heightmaps, instantiates Blender bridges/poles/signs/culverts,
## strings sagging catenary power cables across pole insulators, and emits road exclusions
## so FoliageField leaves travel surfaces completely clear.

const BRIDGE_SCENE_PATH := "res://assets/environments/env_concrete_bridge_v1.glb"
const POLE_SCENE_PATH := "res://assets/props/prop_utility_pole_v1.glb"
const SIGN_SCENE_PATH := "res://assets/props/prop_road_sign_v1.glb"
const CULVERT_SCENE_PATH := "res://assets/props/prop_culvert_drain_v1.glb"

var road_meshes: Array[MeshInstance3D] = []
var road_colliders: Array[StaticBody3D] = []
var placed_bridges: Array[Node3D] = []
var placed_poles: Array[Node3D] = []
var placed_signs: Array[Node3D] = []
var placed_culverts: Array[Node3D] = []
var cable_mesh_instance: MeshInstance3D = null
var road_polylines: Array[Dictionary] = []
var warmup_materials: Array[Material] = []

var _pbr_lib: PbrMaterialLibrary = PbrMaterialLibrary.new()


func build_road_ribbon(
	road_name: String,
	waypoints_xz: Array[Vector2],
	width_m: float,
	road_kind: String,
	terrain: TerrainChunkBuilder,
	bridge_mask_center: Vector2 = Vector2(9999.0, 9999.0),
	bridge_mask_half_len_m: float = 0.0,
	bridge_deck_y_m: float = 0.0
) -> Array[Vector3]:
	if waypoints_xz.size() < 2:
		return []
	var sampled: Array[Vector2] = _sample_catmull_rom(waypoints_xz, 2.0)
	if sampled.size() < 2:
		return []

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w: float = width_m * 0.5
	var shoulder_w: float = half_w + 1.05
	var crown_pts: Array[Vector3] = []
	var arc_len: float = 0.0
	var prev_rows: Array[Dictionary] = []

	for i: int in range(sampled.size()):
		var p: Vector2 = sampled[i]
		if i > 0:
			arc_len += p.distance_to(sampled[i - 1])
		var fwd: Vector2
		if i == 0:
			fwd = (sampled[1] - p).normalized()
		elif i == sampled.size() - 1:
			fwd = (p - sampled[i - 1]).normalized()
		else:
			fwd = (sampled[i + 1] - sampled[i - 1]).normalized()
		var right := Vector2(-fwd.y, fwd.x)

		var p_l2: Vector2 = p - right * shoulder_w
		var p_l1: Vector2 = p - right * half_w
		var p_r1: Vector2 = p + right * half_w
		var p_r2: Vector2 = p + right * shoulder_w

		var h_c: float = terrain.sample_height_at(p.x, p.y) if terrain != null else 0.0
		var h_l: float = terrain.sample_height_at(p_l1.x, p_l1.y) if terrain != null else 0.0
		var h_r: float = terrain.sample_height_at(p_r1.x, p_r1.y) if terrain != null else 0.0
		var surface_y: float = maxf(h_c, maxf(h_l, h_r)) + 0.045

		if bridge_mask_half_len_m > 0.0:
			var dist_b: float = p.distance_to(bridge_mask_center)
			if dist_b < bridge_mask_half_len_m + 9.0:
				var ramp_w: float = 1.0 - smoothstep(bridge_mask_half_len_m - 0.5, bridge_mask_half_len_m + 9.0, dist_b)
				surface_y = lerpf(surface_y, bridge_deck_y_m + 0.015, ramp_w)

		var skip_slice: bool = bridge_mask_half_len_m > 0.0 and p.distance_to(bridge_mask_center) < (bridge_mask_half_len_m - 0.6)
		var v_l2 := Vector3(p_l2.x, (terrain.sample_height_at(p_l2.x, p_l2.y) if terrain != null else surface_y) - 0.14, p_l2.y)
		var v_l1 := Vector3(p_l1.x, surface_y - 0.01, p_l1.y)
		var v_c := Vector3(p.x, surface_y + (0.018 if road_kind == "asphalt" else -0.006), p.y)
		var v_r1 := Vector3(p_r1.x, surface_y - 0.01, p_r1.y)
		var v_r2 := Vector3(p_r2.x, (terrain.sample_height_at(p_r2.x, p_r2.y) if terrain != null else surface_y) - 0.14, p_r2.y)

		crown_pts.append(v_c)
		var dashed: bool = road_kind == "asphalt" and (int(floor(arc_len / 3.2)) % 2 == 0)
		var col_edge := Color(0.72, 0.72, 0.70, 1.0)
		var col_lane := Color(0.92, 0.92, 0.92, 1.0)
		var col_ctr := Color(1.22, 1.12, 0.76, 1.0) if dashed else (Color(0.86, 0.90, 0.78, 1.0) if road_kind == "dirt" else col_lane)

		var row := {
			"pts": [v_l2, v_l1, v_c, v_r1, v_r2],
			"cols": [col_edge, col_lane, col_ctr, col_lane, col_edge],
			"us": [0.0, 0.22, 0.50, 0.78, 1.0],
			"v": arc_len * 0.25,
			"skip": skip_slice,
		}
		if not prev_rows.is_empty():
			var prev: Dictionary = prev_rows[prev_rows.size() - 1]
			if not bool(prev["skip"]) and not skip_slice:
				var p0: Array = prev["pts"]
				var c0: Array = prev["cols"]
				var u0: Array = prev["us"]
				var v0: float = float(prev["v"])
				var p1: Array = row["pts"]
				var c1: Array = row["cols"]
				var u1: Array = row["us"]
				var v1: float = float(row["v"])
				for seg: int in range(4):
					var a: Vector3 = p0[seg]; var b: Vector3 = p0[seg + 1]
					var c: Vector3 = p1[seg + 1]; var d: Vector3 = p1[seg]
					# Front-facing (+Y upward) winding matching TerrainChunkBuilder: a -> d -> c, a -> c -> b
					st.set_color(c0[seg]); st.set_uv(Vector2(u0[seg], v0)); st.set_normal(Vector3.UP); st.add_vertex(a)
					st.set_color(c1[seg]); st.set_uv(Vector2(u1[seg], v1)); st.set_normal(Vector3.UP); st.add_vertex(d)
					st.set_color(c1[seg + 1]); st.set_uv(Vector2(u1[seg + 1], v1)); st.set_normal(Vector3.UP); st.add_vertex(c)

					st.set_color(c0[seg]); st.set_uv(Vector2(u0[seg], v0)); st.set_normal(Vector3.UP); st.add_vertex(a)
					st.set_color(c1[seg + 1]); st.set_uv(Vector2(u1[seg + 1], v1)); st.set_normal(Vector3.UP); st.add_vertex(c)
					st.set_color(c0[seg + 1]); st.set_uv(Vector2(u0[seg + 1], v0)); st.set_normal(Vector3.UP); st.add_vertex(b)
		prev_rows.append(row)

	st.generate_normals()
	var built_mesh: ArrayMesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = road_name
	mi.mesh = built_mesh
	var base_mat: StandardMaterial3D = _pbr_lib.get_standard_material("mat_weathered_asphalt" if road_kind == "asphalt" else "mat_wet_mud")
	var mat: StandardMaterial3D = base_mat.duplicate() if base_mat != null else StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	if road_kind == "asphalt":
		mat.uv1_scale = Vector3(1.5, 1.5, 1.0)
	mi.material_override = mat
	warmup_materials.append(mat)
	add_child(mi)
	road_meshes.append(mi)

	if built_mesh.get_surface_count() > 0:
		var body := StaticBody3D.new()
		body.name = road_name + "_COL"
		body.set_meta("ballistic_material", "asphalt" if road_kind == "asphalt" else "soil")
		var cs := CollisionShape3D.new()
		cs.shape = built_mesh.create_trimesh_shape()
		body.add_child(cs)
		add_child(body)
		road_colliders.append(body)

	road_polylines.append({"name": road_name, "points": crown_pts, "width": width_m})
	return crown_pts


func place_bridge(bridge_name: String, center_pos: Vector3, heading_deg: float) -> Node3D:
	var br: Node3D = _spawn_infra_glb(BRIDGE_SCENE_PATH, bridge_name, center_pos, heading_deg, {
		"MAT_Bridge_CastConcrete": _pbr_lib.get_standard_material("mat_cast_concrete"),
		"MAT_Bridge_WeatheredAsphalt": _pbr_lib.get_standard_material("mat_weathered_asphalt"),
		"MAT_Bridge_GalvanizedSteel": _pbr_lib.get_standard_material("mat_brushed_gunmetal"),
	})
	if br != null:
		br.set_meta("ballistic_material", "concrete")
		placed_bridges.append(br)
	return br


func place_power_line_along_points(pole_positions_xz: Array[Vector2], terrain: TerrainChunkBuilder, substation_target: Vector3 = Vector3.ZERO) -> Array[Node3D]:
	if pole_positions_xz.is_empty():
		return []
	var poles: Array[Node3D] = []
	var pole_mat_map := {
		"MAT_Pole_CreosoteTimber": _pbr_lib.get_standard_material("mat_aged_timber"),
		"MAT_Pole_GalvanizedSteel": _pbr_lib.get_standard_material("mat_brushed_gunmetal"),
	}
	var insulator_local_offsets := [Vector3(-0.86, 7.46, 0.0), Vector3(0.36, 7.46, 0.0), Vector3(0.86, 7.46, 0.0)]
	var insulator_world_chains: Array[Array] = [[], [], []]

	for i: int in range(pole_positions_xz.size()):
		var pxz: Vector2 = pole_positions_xz[i]
		var fwd: Vector2
		if i < pole_positions_xz.size() - 1:
			fwd = (pole_positions_xz[i + 1] - pxz).normalized()
		elif i > 0:
			fwd = (pxz - pole_positions_xz[i - 1]).normalized()
		else:
			fwd = Vector2(0.0, -1.0)
		var heading_rad: float = atan2(fwd.x, fwd.y)
		var py: float = (terrain.sample_height_at(pxz.x, pxz.y) if terrain != null else 0.0) - 0.18
		var pole: Node3D = _spawn_infra_glb(POLE_SCENE_PATH, "UtilityPole_%d" % i, Vector3(pxz.x, py, pxz.y), rad_to_deg(heading_rad), pole_mat_map)
		if pole != null:
			pole.set_meta("ballistic_material", "wood")
			poles.append(pole)
			placed_poles.append(pole)
			var rot_b := Basis(Vector3.UP, heading_rad)
			for s_i: int in range(3):
				insulator_world_chains[s_i].append(Vector3(pxz.x, py, pxz.y) + rot_b * insulator_local_offsets[s_i])

	# Terminate power line spans onto Substation transformer ceramic bushings if given
	if substation_target != Vector3.ZERO and poles.size() >= 1:
		for s_i: int in range(3):
			insulator_world_chains[s_i].append(substation_target + Vector3(0.45 * float(s_i - 1), 2.35, 0.0))

	_build_catenary_cables_mesh(insulator_world_chains)
	return poles


func _build_catenary_cables_mesh(chains: Array[Array]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments: int = 8
	var half_thick: float = 0.022
	for strand: Array in chains:
		for i: int in range(strand.size() - 1):
			var a: Vector3 = strand[i]
			var b: Vector3 = strand[i + 1]
			var span_len: float = a.distance_to(b)
			var sag: float = clampf(span_len * 0.022, 0.16, 0.65)
			var pts: Array[Vector3] = []
			for s: int in range(segments + 1):
				var t: float = float(s) / float(segments)
				var p: Vector3 = a.lerp(b, t)
				p.y -= 4.0 * sag * t * (1.0 - t)
				pts.append(p)
			for s: int in range(segments):
				var p0: Vector3 = pts[s]
				var p1: Vector3 = pts[s + 1]
				var dir: Vector3 = (p1 - p0).normalized()
				var side: Vector3 = dir.cross(Vector3.UP)
				if side.length_squared() < 0.01:
					side = Vector3(1.0, 0.0, 0.0)
				side = side.normalized() * half_thick
				var up_o: Vector3 = Vector3.UP * half_thick
				# Crossed 2-plane quad ribbon visible from both ground sniper view & aerial camera
				for off: Vector3 in [side, up_o]:
					st.set_normal(Vector3.UP); st.add_vertex(p0 - off)
					st.set_normal(Vector3.UP); st.add_vertex(p0 + off)
					st.set_normal(Vector3.UP); st.add_vertex(p1 + off)
					st.set_normal(Vector3.UP); st.add_vertex(p0 - off)
					st.set_normal(Vector3.UP); st.add_vertex(p1 + off)
					st.set_normal(Vector3.UP); st.add_vertex(p1 - off)
	var mesh: ArrayMesh = st.commit()
	if mesh.get_surface_count() > 0:
		cable_mesh_instance = MeshInstance3D.new()
		cable_mesh_instance.name = "PowerLineCatenaryCables"
		cable_mesh_instance.mesh = mesh
		cable_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wire_mat := StandardMaterial3D.new()
		wire_mat.albedo_color = Color(0.06, 0.065, 0.07)
		wire_mat.roughness = 0.62
		wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cable_mesh_instance.material_override = wire_mat
		warmup_materials.append(wire_mat)
		add_child(cable_mesh_instance)


func place_road_sign(sign_name: String, xz: Vector2, yaw_deg: float, terrain: TerrainChunkBuilder) -> Node3D:
	var y: float = (terrain.sample_height_at(xz.x, xz.y) if terrain != null else 0.0) - 0.08
	var sn: Node3D = _spawn_infra_glb(SIGN_SCENE_PATH, sign_name, Vector3(xz.x, y, xz.y), yaw_deg, {
		"MAT_Sign_GalvanizedSteel": _pbr_lib.get_standard_material("mat_brushed_gunmetal"),
		"MAT_Sign_ConcreteFooting": _pbr_lib.get_standard_material("mat_cast_concrete"),
	})
	if sn != null:
		sn.set_meta("ballistic_material", "metal")
		placed_signs.append(sn)
	return sn


func place_culvert_drain(culvert_name: String, xz: Vector2, yaw_deg: float, terrain: TerrainChunkBuilder) -> Node3D:
	var y: float = (terrain.sample_height_at(xz.x, xz.y) if terrain != null else 0.0) - 0.42
	var cv: Node3D = _spawn_infra_glb(CULVERT_SCENE_PATH, culvert_name, Vector3(xz.x, y, xz.y), yaw_deg, {
		"MAT_Culvert_CastConcrete": _pbr_lib.get_standard_material("mat_cast_concrete"),
		"MAT_Culvert_CorrugatedSteel": _pbr_lib.get_standard_material("mat_brushed_gunmetal"),
	})
	if cv != null:
		cv.set_meta("ballistic_material", "concrete")
		placed_culverts.append(cv)
	return cv


func build_foliage_exclude_pads(sample_step_m: float = 3.0) -> Array[Dictionary]:
	var pads: Array[Dictionary] = []
	for rd: Dictionary in road_polylines:
		var pts: Array = rd.get("points", [])
		var rad: float = float(rd.get("width", 4.0)) * 0.72 + 0.65
		var last_kept := Vector2(99999.0, 99999.0)
		for pt: Vector3 in pts:
			var p2 := Vector2(pt.x, pt.z)
			if p2.distance_to(last_kept) >= sample_step_m:
				pads.append({"center": p2, "radius": rad})
				last_kept = p2
	for br: Node3D in placed_bridges:
		if is_instance_valid(br):
			pads.append({"center": Vector2(br.position.x, br.position.z), "radius": 6.2})
	return pads


func _spawn_infra_glb(path: String, node_name: String, pos: Vector3, rot_y_deg: float, slot_map: Dictionary) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps: PackedScene = ResourceLoader.load(path) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	add_child(inst)
	var mats: Array[Material] = GlbColliderHelper.prepare_asset_instance(inst)
	for m: Material in mats:
		if not warmup_materials.has(m):
			warmup_materials.append(m)
	if not slot_map.is_empty():
		for bm: Material in GlbColliderHelper.apply_pbr_material_map(inst, slot_map, false):
			if not warmup_materials.has(bm):
				warmup_materials.append(bm)
	return inst


static func _sample_catmull_rom(pts: Array[Vector2], spacing_m: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n: int = pts.size()
	for seg: int in range(n - 1):
		var p0: Vector2 = pts[maxi(seg - 1, 0)]
		var p1: Vector2 = pts[seg]
		var p2: Vector2 = pts[seg + 1]
		var p3: Vector2 = pts[mini(seg + 2, n - 1)]
		var steps: int = maxi(int(ceil(p1.distance_to(p2) / maxf(spacing_m, 0.5))), 2)
		for s: int in range(steps):
			var t: float = float(s) / float(steps)
			var t2: float = t * t
			var t3: float = t2 * t
			var pos: Vector2 = 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pos)
	out.append(pts[n - 1])
	return out
