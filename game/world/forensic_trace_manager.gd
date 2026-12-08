class_name ForensicTraceManager
extends Node3D

## Pooled Persistent Forensic Traces Manager (Stage 4.5 / GDD Pillar 3).
## Records weather-decaying footprints (mud/snow/soil), ejected rifle brass casings,
## and projectile impact scars in bounded PoolManager ring buffers queryable by Stage 5 AI.

const MAX_FOOTPRINTS := 96
const MAX_CASINGS := 48
const MAX_SCARS := 48

class TraceSlot extends RefCounted:
	var trace_type: String = "" # footprint, brass_casing, bullet_scar
	var world_pos: Vector3 = Vector3.ZERO
	var surface_material: String = "soil"
	var age_s: float = 0.0
	var max_age_s: float = 180.0
	var active: bool = false
	var mesh_node: MeshInstance3D = null

var pool_manager: PoolManager = PoolManager.new()
var active_traces: Array[TraceSlot] = []
var total_footprints: int = 0
var total_casings: int = 0
var total_scars: int = 0
var current_weather_id: String = "clear_day"
var auto_listen_events: bool = true

var _footprint_mesh: BoxMesh = null
var _casing_mesh: CylinderMesh = null
var _scar_mesh: BoxMesh = null
var _footprint_mat: StandardMaterial3D = null
var _casing_mat: StandardMaterial3D = null
var _scar_mat: StandardMaterial3D = null
var _all_meshes: Array[MeshInstance3D] = []
var _warmup_mats: Array[Material] = []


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
	active_traces.clear()
	for m: MeshInstance3D in _all_meshes:
		if is_instance_valid(m) and m.get_parent() == null:
			m.free()
	_all_meshes.clear()


func _ensure_pools() -> void:
	if _footprint_mesh != null:
		return

	_footprint_mesh = BoxMesh.new()
	_footprint_mesh.size = Vector3(0.14, 0.015, 0.28)
	_footprint_mat = StandardMaterial3D.new()
	_footprint_mat.albedo_color = Color(0.16, 0.14, 0.12, 0.78)
	_footprint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_footprint_mat.roughness = 0.92

	_casing_mesh = CylinderMesh.new()
	_casing_mesh.top_radius = 0.008
	_casing_mesh.bottom_radius = 0.009
	_casing_mesh.height = 0.055
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color(0.74, 0.56, 0.22)
	_casing_mat.metallic = 0.88
	_casing_mat.roughness = 0.28

	_scar_mesh = BoxMesh.new()
	_scar_mesh.size = Vector3(0.11, 0.11, 0.014)
	_scar_mat = StandardMaterial3D.new()
	_scar_mat.albedo_color = Color(0.14, 0.13, 0.12, 0.85)
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scar_mat.roughness = 0.95

	_warmup_mats = [_footprint_mat, _casing_mat, _scar_mat]

	pool_manager.register_pool(&"traces", func() -> TraceSlot:
		var slot := TraceSlot.new()
		var mi := MeshInstance3D.new()
		mi.visible = false
		slot.mesh_node = mi
		_all_meshes.append(mi)
		return slot
	, 32, MAX_FOOTPRINTS + MAX_CASINGS + MAX_SCARS)


func collect_materials() -> Array[Material]:
	_ensure_pools()
	return _warmup_mats.duplicate()


func record_footprint(world_pos: Vector3, yaw_rad: float, surface_mat: String = "soil", is_left: bool = true) -> TraceSlot:
	_ensure_pools()
	if surface_mat == "concrete" or surface_mat == "ar500_steel":
		return null # Hard non-deformable surfaces leave negligible muddy boot prints
	_enforce_cap("footprint", MAX_FOOTPRINTS)

	var slot := _acquire_slot("footprint", world_pos, surface_mat, 180.0)
	var lat_off: Vector3 = Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)) * (-0.11 if is_left else 0.11)
	slot.world_pos = world_pos + lat_off + Vector3(0.0, 0.015, 0.0)
	slot.mesh_node.mesh = _footprint_mesh
	slot.mesh_node.material_override = _footprint_mat
	slot.mesh_node.position = slot.world_pos
	slot.mesh_node.rotation = Vector3(0.0, yaw_rad, 0.0)
	total_footprints += 1
	_emit_recorded("footprint", slot.world_pos)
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
	total_casings += 1
	_emit_recorded("brass_casing", eject_pos)
	return slot


func record_impact_scar(hit_pos: Vector3, hit_normal: Vector3, surface_mat: String = "concrete") -> TraceSlot:
	_ensure_pools()
	_enforce_cap("bullet_scar", MAX_SCARS)
	var n: Vector3 = hit_normal.normalized() if hit_normal.length_squared() > 0.001 else Vector3.UP
	var pos: Vector3 = hit_pos + n * 0.012
	var slot := _acquire_slot("bullet_scar", pos, surface_mat, 300.0)
	slot.mesh_node.mesh = _scar_mesh
	slot.mesh_node.material_override = _scar_mat
	slot.mesh_node.position = pos
	if absf(n.dot(Vector3.UP)) > 0.98:
		slot.mesh_node.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	else:
		slot.mesh_node.look_at_from_position(pos, pos + n, Vector3.UP)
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
		decay_rate = 4.0 # Rain/blizzard snow rapidly washes out or buries soft footprints

	var i: int = active_traces.size() - 1
	while i >= 0:
		var s: TraceSlot = active_traces[i]
		s.age_s += delta_s * (decay_rate if s.trace_type == "footprint" else 1.0)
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
