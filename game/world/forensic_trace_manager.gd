class_name ForensicTraceManager
extends Node3D

## Pooled Persistent Forensic Traces Manager (Stage 4.5 / Upgraded Stage 17.2).
## Records weather-decaying PBR footprint decals (snow/mud/soil) synced to footsteps,
## stereo vehicle tire-track decals, ejected rifle brass casings, and surface-matched
## projectile impact scars in bounded PoolManager ring buffers queryable by Stage 5 AI.

const MAX_FOOTPRINTS := 96
const MAX_TIRE_TRACKS := 96
const MAX_CASINGS := 48
const MAX_SCARS := 48


class TraceSlot extends RefCounted:
	var trace_type: String = "" # footprint, tire_track, brass_casing, bullet_scar
	var world_pos: Vector3 = Vector3.ZERO
	var surface_material: String = "soil"
	var age_s: float = 0.0
	var max_age_s: float = 180.0
	var active: bool = false
	var mesh_node: MeshInstance3D = null
	var decal_node: Decal = null


var pool_manager: PoolManager = PoolManager.new()
var active_traces: Array[TraceSlot] = []
var total_footprints: int = 0
var total_tire_tracks: int = 0
var total_casings: int = 0
var total_scars: int = 0
var current_weather_id: String = "clear_day"
var auto_listen_events: bool = true

var _footprint_mesh: ArrayMesh = null
var _tire_track_mesh: ArrayMesh = null
var _casing_mesh: ArrayMesh = null
var _scar_mesh: ArrayMesh = null

var _footprint_mat: StandardMaterial3D = null
var _footprint_snow_mat: StandardMaterial3D = null
var _footprint_mud_mat: StandardMaterial3D = null
var _tire_track_mat: StandardMaterial3D = null
var _casing_mat: StandardMaterial3D = null
var _scar_mats: Dictionary = {}

var _boot_decal_tex: ImageTexture = null
var _tire_decal_tex: ImageTexture = null
var _scar_decal_tex: ImageTexture = null

var _all_meshes: Array[MeshInstance3D] = []
var _all_decals: Array[Decal] = []
var _warmup_mats: Array[Material] = []
var _step_cycle_state: Dictionary = {} # actor_id -> int half-cycle index


func _ready() -> void:
	_ensure_pools()
	if auto_listen_events and EventBus != null:
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)
		if not EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.connect(_on_weather_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_owned_nodes()


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
		if EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.disconnect(_on_weather_changed)
	_cleanup_owned_nodes()


func _cleanup_owned_nodes() -> void:
	for s: TraceSlot in active_traces:
		if s.mesh_node != null and is_instance_valid(s.mesh_node) and s.mesh_node.get_parent() == null:
			s.mesh_node.free()
		if s.decal_node != null and is_instance_valid(s.decal_node) and s.decal_node.get_parent() == null:
			s.decal_node.free()
	active_traces.clear()
	for m: MeshInstance3D in _all_meshes:
		if is_instance_valid(m) and m.get_parent() == null:
			m.free()
	_all_meshes.clear()
	for d: Decal in _all_decals:
		if is_instance_valid(d) and d.get_parent() == null:
			d.free()
	_all_decals.clear()
	_boot_decal_tex = null
	_tire_decal_tex = null
	_scar_decal_tex = null
	_footprint_mesh = null
	_footprint_mat = null
	_footprint_snow_mat = null
	_footprint_mud_mat = null
	_tire_track_mat = null


func _ensure_pools() -> void:
	if _footprint_mesh != null:
		return

	_build_decal_textures()

	_footprint_mesh = ProceduralMeshLibrary.create_boot_tread_mesh()
	_tire_track_mesh = _build_tire_track_ribbon_mesh(1.72)

	_footprint_mat = _make_decal_surf_mat(Color(0.22, 0.18, 0.14, 0.80), _boot_decal_tex, 0.90)
	_footprint_snow_mat = _make_decal_surf_mat(Color(0.54, 0.64, 0.78, 0.86), _boot_decal_tex, 0.78)
	_footprint_mud_mat = _make_decal_surf_mat(Color(0.16, 0.11, 0.07, 0.92), _boot_decal_tex, 0.42)
	_tire_track_mat = _make_decal_surf_mat(Color(0.18, 0.15, 0.12, 0.76), _tire_decal_tex, 0.62)

	_casing_mesh = ProceduralMeshLibrary.create_cartridge_casing_mesh(1.0)
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color(0.76, 0.58, 0.22)
	_casing_mat.metallic = 0.88
	_casing_mat.roughness = 0.26

	_scar_mesh = ProceduralMeshLibrary.create_impact_scar_mesh()
	_scar_mats = {
		"concrete": _make_decal_surf_mat(Color(0.28, 0.27, 0.25, 0.88), _scar_decal_tex, 0.95),
		"wood": _make_decal_surf_mat(Color(0.22, 0.14, 0.08, 0.90), _scar_decal_tex, 0.88),
		"metal": _make_decal_surf_mat(Color(0.42, 0.44, 0.46, 0.86), _scar_decal_tex, 0.36, 0.65),
		"snow": _make_decal_surf_mat(Color(0.48, 0.56, 0.68, 0.82), _scar_decal_tex, 0.82),
	}

	_warmup_mats = [
		_footprint_mat, _footprint_snow_mat, _footprint_mud_mat, _tire_track_mat, _casing_mat,
		_scar_mats["concrete"], _scar_mats["wood"], _scar_mats["metal"], _scar_mats["snow"],
	]

	var max_total: int = MAX_FOOTPRINTS + MAX_TIRE_TRACKS + MAX_CASINGS + MAX_SCARS
	pool_manager.register_pool(&"traces", func() -> TraceSlot:
		var slot := TraceSlot.new()
		var mi := MeshInstance3D.new()
		mi.visible = false
		slot.mesh_node = mi
		_all_meshes.append(mi)

		var dec := Decal.new()
		dec.visible = false
		dec.cull_mask = 1
		slot.decal_node = dec
		_all_decals.append(dec)
		return slot
	, 32, max_total)


func collect_materials() -> Array[Material]:
	_ensure_pools()
	return _warmup_mats.duplicate()


func record_footprint(world_pos: Vector3, yaw_rad: float, surface_mat: String = "soil", is_left: bool = true) -> TraceSlot:
	_ensure_pools()
	if surface_mat == "concrete" or surface_mat == "ar500_steel":
		return null
	_enforce_cap("footprint", MAX_FOOTPRINTS)

	var slot := _acquire_slot("footprint", world_pos, surface_mat, 180.0)
	var lat_off: Vector3 = Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)) * (-0.11 if is_left else 0.11)
	slot.world_pos = world_pos + lat_off + Vector3(0.0, 0.014, 0.0)

	var mat: StandardMaterial3D = _footprint_mat
	var tint := Color(0.24, 0.20, 0.16, 0.85)
	if surface_mat == "snow":
		mat = _footprint_snow_mat
		tint = Color(0.56, 0.66, 0.80, 0.88)
	elif surface_mat == "mud" or surface_mat == "wet_soil":
		mat = _footprint_mud_mat
		tint = Color(0.18, 0.12, 0.08, 0.92)

	slot.mesh_node.mesh = _footprint_mesh
	slot.mesh_node.material_override = mat
	slot.mesh_node.position = slot.world_pos
	slot.mesh_node.rotation = Vector3(0.0, yaw_rad, 0.0)

	slot.decal_node.texture_albedo = _boot_decal_tex
	slot.decal_node.size = Vector3(0.24, 0.35, 0.36)
	slot.decal_node.albedo_mix = 0.86
	slot.decal_node.modulate = tint
	slot.decal_node.position = slot.world_pos
	slot.decal_node.rotation = Vector3(0.0, yaw_rad, 0.0)
	slot.decal_node.visible = true

	total_footprints += 1
	_emit_recorded("footprint", slot.world_pos)
	return slot


func record_footstep_phase(
	actor_id: String,
	world_pos: Vector3,
	yaw_rad: float,
	speed_mps: float,
	step_phase: float,
	surface_mat: String = "soil"
) -> TraceSlot:
	if speed_mps < 0.25:
		return null
	var half_cycle: int = int(floor(step_phase / PI))
	if int(_step_cycle_state.get(actor_id, -99999)) == half_cycle:
		return null
	_step_cycle_state[actor_id] = half_cycle
	var is_left: bool = (abs(half_cycle) % 2 == 0)
	return record_footprint(world_pos, yaw_rad, surface_mat, is_left)


func record_tire_track(world_pos: Vector3, yaw_rad: float, surface_mat: String = "mud") -> TraceSlot:
	_ensure_pools()
	_enforce_cap("tire_track", MAX_TIRE_TRACKS)
	var slot := _acquire_slot("tire_track", world_pos, surface_mat, 140.0)
	slot.world_pos = world_pos + Vector3(0.0, 0.018, 0.0)
	slot.mesh_node.mesh = _tire_track_mesh
	slot.mesh_node.material_override = _tire_track_mat
	slot.mesh_node.position = slot.world_pos
	slot.mesh_node.rotation = Vector3(0.0, yaw_rad, 0.0)

	var tire_tint := Color(0.58, 0.68, 0.82, 0.80) if surface_mat == "snow" else Color(0.18, 0.14, 0.10, 0.85)
	slot.decal_node.texture_albedo = _tire_decal_tex
	slot.decal_node.size = Vector3(2.05, 0.40, 1.35)
	slot.decal_node.albedo_mix = 0.82
	slot.decal_node.modulate = tire_tint
	slot.decal_node.position = slot.world_pos
	slot.decal_node.rotation = Vector3(0.0, yaw_rad, 0.0)
	slot.decal_node.visible = true

	total_tire_tracks += 1
	_emit_recorded("tire_track", slot.world_pos)
	return slot


func record_brass_casing(world_pos: Vector3, yaw_rad: float = 0.0) -> TraceSlot:
	_ensure_pools()
	_enforce_cap("brass_casing", MAX_CASINGS)
	var eject_pos: Vector3 = world_pos + Vector3(cos(yaw_rad) * 0.55, 0.04, -sin(yaw_rad) * 0.55)
	var slot := _acquire_slot("brass_casing", eject_pos, "metal", 99999.0)
	slot.mesh_node.mesh = _casing_mesh
	slot.mesh_node.material_override = _casing_mat
	slot.mesh_node.position = eject_pos
	slot.mesh_node.rotation = Vector3(PI * 0.5, yaw_rad + 0.6, 0.0)
	slot.decal_node.visible = false
	total_casings += 1
	_emit_recorded("brass_casing", eject_pos)
	return slot


func record_impact_scar(hit_pos: Vector3, hit_normal: Vector3, surface_mat: String = "concrete") -> TraceSlot:
	_ensure_pools()
	_enforce_cap("bullet_scar", MAX_SCARS)
	var n: Vector3 = hit_normal.normalized() if hit_normal.length_squared() > 0.001 else Vector3.UP
	var pos: Vector3 = hit_pos + n * 0.012
	var slot := _acquire_slot("bullet_scar", pos, surface_mat, 300.0)

	var key: String = surface_mat.to_lower()
	var mat_key: String = "concrete"
	if key == "wood":
		mat_key = "wood"
	elif key in ["ar500_steel", "armor_plate", "metal"]:
		mat_key = "metal"
	elif key == "snow":
		mat_key = "snow"

	slot.mesh_node.mesh = _scar_mesh
	slot.mesh_node.material_override = _scar_mats.get(mat_key, _scar_mats["concrete"])
	slot.mesh_node.position = pos
	if absf(n.dot(Vector3.UP)) > 0.98:
		slot.mesh_node.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	else:
		slot.mesh_node.look_at_from_position(pos, pos + n, Vector3.UP)

	var scar_tint := Color(0.28, 0.27, 0.25, 0.90)
	if mat_key == "wood":
		scar_tint = Color(0.20, 0.12, 0.07, 0.92)
	elif mat_key == "metal":
		scar_tint = Color(0.55, 0.58, 0.62, 0.88)
	elif mat_key == "snow":
		scar_tint = Color(0.45, 0.56, 0.72, 0.84)

	slot.decal_node.texture_albedo = _scar_decal_tex
	slot.decal_node.size = Vector3(0.26, 0.28, 0.26)
	slot.decal_node.albedo_mix = 0.90
	slot.decal_node.modulate = scar_tint
	slot.decal_node.position = hit_pos + n * 0.02
	if absf(n.dot(Vector3.UP)) > 0.98:
		slot.decal_node.rotation = Vector3.ZERO
	else:
		slot.decal_node.look_at_from_position(hit_pos + n * 0.02, hit_pos + n + Vector3(0.0, 0.001, 0.0), Vector3.UP)
		slot.decal_node.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	slot.decal_node.visible = true

	total_scars += 1
	_emit_recorded("bullet_scar", pos)
	return slot


func query_traces_near(center: Vector3, radius_m: float, trace_type_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r2: float = radius_m * radius_m
	for s: TraceSlot in active_traces:
		if not s.active:
			continue
		if not trace_type_filter.is_empty() and s.trace_type != trace_type_filter:
			continue
		if s.world_pos.distance_squared_to(center) <= r2:
			out.append({
				"trace_type": s.trace_type,
				"world_pos": s.world_pos,
				"surface_material": s.surface_material,
				"age_s": snappedf(s.age_s, 0.1),
			})
	return out


func step_decay(delta_s: float) -> void:
	var decay_rate: float = 1.0
	if current_weather_id == "heavy_rain" or current_weather_id == "alpine_blizzard":
		decay_rate = 4.0

	var i: int = active_traces.size() - 1
	while i >= 0:
		var s: TraceSlot = active_traces[i]
		var mult: float = decay_rate if (s.trace_type == "footprint" or s.trace_type == "tire_track") else 1.0
		s.age_s += delta_s * mult
		if is_instance_valid(s.decal_node) and s.decal_node.visible and s.max_age_s < 9000.0:
			var rem_t: float = clampf(1.0 - (s.age_s / s.max_age_s), 0.0, 1.0)
			s.decal_node.albedo_mix = 0.85 * rem_t
		if s.age_s >= s.max_age_s:
			_release_index(i)
		i -= 1


func _physics_process(delta: float) -> void:
	step_decay(delta)


func _acquire_slot(kind: String, pos: Vector3, surface_mat: String, max_age: float) -> TraceSlot:
	var slot: TraceSlot = pool_manager.acquire(&"traces") as TraceSlot
	slot.trace_type = kind
	slot.world_pos = pos
	slot.surface_material = surface_mat
	slot.age_s = 0.0
	slot.max_age_s = max_age
	slot.active = true
	if slot.mesh_node.get_parent() == null:
		add_child(slot.mesh_node)
	if slot.decal_node != null and slot.decal_node.get_parent() == null:
		add_child(slot.decal_node)
	slot.mesh_node.visible = true
	active_traces.append(slot)
	return slot


func _enforce_cap(kind: String, cap: int) -> void:
	var count: int = 0
	var oldest_idx: int = -1
	for idx: int in range(active_traces.size()):
		if active_traces[idx].trace_type == kind:
			if oldest_idx == -1:
				oldest_idx = idx
			count += 1
	if count >= cap and oldest_idx != -1:
		_release_index(oldest_idx)


func _release_index(idx: int) -> void:
	var s: TraceSlot = active_traces[idx]
	s.active = false
	if is_instance_valid(s.mesh_node):
		s.mesh_node.visible = false
	if is_instance_valid(s.decal_node):
		s.decal_node.visible = false
	active_traces.remove_at(idx)
	pool_manager.release(&"traces", s)


func _emit_recorded(trace_type: String, pos: Vector3) -> void:
	if EventBus != null:
		EventBus.forensic_trace_recorded.emit(trace_type, pos)


func _on_projectile_impacted(impact: Dictionary) -> void:
	var pos: Variant = impact.get("hit_pos", null)
	if pos is Vector3:
		record_impact_scar(pos as Vector3, impact.get("hit_normal", Vector3.UP), str(impact.get("surface_material", "concrete")))


func _on_weather_changed(weather_id: String, _vis: float, _wind_m: float) -> void:
	current_weather_id = weather_id


func _make_decal_surf_mat(col: Color, tex: Texture2D, rough: float, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rough
	m.metallic = met
	return m


func _build_decal_textures() -> void:
	# 1. Boot lug tread texture (48x64)
	var bimg := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	bimg.fill(Color(1.0, 1.0, 1.0, 0.0))
	for y: int in range(64):
		var v: float = float(y) / 63.0
		var half_w: float = 0.34 if v < 0.32 else (0.26 if v < 0.52 else (0.38 * sin(clampf((1.0 - v) / 0.48, 0.0, 1.0) * PI * 0.65 + 0.35)))
		for x: int in range(48):
			var u: float = absf((float(x) / 47.0) - 0.5)
			if u <= half_w:
				var tread: bool = ((y % 7) < 4) or (v >= 0.36 and v <= 0.48 and u > 0.14)
				var alpha: float = (0.90 if tread else 0.35) * clampf((half_w - u) * 8.0, 0.25, 1.0)
				bimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_boot_decal_tex = ImageTexture.create_from_image(bimg)

	# 2. Dual vehicle tire-tread herringbone texture (64x64)
	var timg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	timg.fill(Color(1.0, 1.0, 1.0, 0.0))
	for y: int in range(64):
		for x: int in range(64):
			var in_left: bool = (x >= 4 and x <= 14)
			var in_right: bool = (x >= 49 and x <= 59)
			if in_left or in_right:
				var chev: int = (y + abs(x - (9 if in_left else 54))) % 8
				var alpha: float = 0.88 if chev < 5 else 0.28
				timg.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_tire_decal_tex = ImageTexture.create_from_image(timg)

	# 3. Radial ballistic chip & soot crater texture (64x64)
	var simg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	simg.fill(Color(1.0, 1.0, 1.0, 0.0))
	for y: int in range(64):
		for x: int in range(64):
			var dx: float = (float(x) - 31.5) / 31.5
			var dy: float = (float(y) - 31.5) / 31.5
			var r: float = sqrt(dx * dx + dy * dy)
			if r <= 0.92:
				var ang: float = atan2(dy, dx)
				var rays: float = 0.5 + 0.5 * sin(ang * 7.0)
				var edge: float = smoothstep(0.90, 0.20, r + rays * 0.14)
				var core: float = 1.0 if r < 0.28 else 0.72
				simg.set_pixel(x, y, Color(core, core, core, edge * 0.94))
	_scar_decal_tex = ImageTexture.create_from_image(simg)


static func _build_tire_track_ribbon_mesh(axle_w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = axle_w * 0.5
	var strip_w: float = 0.28
	var len_z: float = 1.15
	for side: float in [-hw, hw]:
		var x0: float = side - strip_w * 0.5
		var x1: float = side + strip_w * 0.5
		var z0: float = -len_z * 0.5
		var z1: float = len_z * 0.5
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(x0, 0.0, z0))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(x0, 0.0, z1))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(x1, 0.0, z1))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(x0, 0.0, z0))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(x1, 0.0, z1))
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(x1, 0.0, z0))
	return st.commit()
