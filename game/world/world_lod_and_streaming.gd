class_name WorldLodAndStreamingController
extends Node3D

## Distance LOD, Colored AABB HLOD Proxies & Bounded Async Chunk Streaming Controller (Stage 4.6 + 13.3).
## Scales LOD thresholds across QualityAdapter tiers, switches .glb LOD0/LOD1/LOD2/LOD3 meshes,
## builds biome-tinted HLOD impostor proxies from real child AABBs, and drains async terrain/detail
## chunk activations within a deterministic per-step budget without frame hitches.

const TIER_LOD_SCALES := [1.35, 1.15, 1.0, 0.70, 0.45] # Ultra..Mobile-Battery

class LodInstanceEntry extends RefCounted:
	var root: Node3D = null
	var lod0: Array[MeshInstance3D] = []
	var lod1: Array[MeshInstance3D] = []
	var lod2: Array[MeshInstance3D] = []
	var lod3: Array[MeshInstance3D] = []
	var d_lod1: float = 28.0
	var d_lod2: float = 75.0
	var d_lod3: float = 135.0
	var active_lod: int = 0

class SectorEntry extends RefCounted:
	var id: String = ""
	var center: Vector3 = Vector3.ZERO
	var load_radius_m: float = 75.0
	var unload_radius_m: float = 95.0
	var detail_nodes: Array[Node3D] = []
	var hlod_proxy: MeshInstance3D = null
	var is_loaded: bool = true

class AsyncChunkEntry extends RefCounted:
	var id: String = ""
	var center: Vector3 = Vector3.ZERO
	var load_radius_m: float = 340.0
	var unload_radius_m: float = 410.0
	var node: Node3D = null
	var hlod_proxy: MeshInstance3D = null
	var is_loaded: bool = true
	var desired_loaded: bool = true

class VisibilityEntry extends RefCounted:
	var node: GeometryInstance3D = null
	var base_end_m: float = 220.0
	var fade_margin_m: float = 16.0

var lod_entries: Array[LodInstanceEntry] = []
var sectors: Array[SectorEntry] = []
var async_chunks: Array[AsyncChunkEntry] = []
var visibility_entries: Array[VisibilityEntry] = []
var _pending_chunk_ids: Array[String] = []

var lod_distance_scale: float = 1.0
var max_async_activations_per_step: int = 2
var lod_switch_count: int = 0
var stream_in_count: int = 0
var stream_out_count: int = 0
var total_async_activations: int = 0
var active_hlod_count: int = 0
var warmup_materials: Array[Material] = []
var viewer_node: Node3D = null

var _hlod_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_hlod_material()
	if EventBus != null and not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)
	_pending_chunk_ids.clear()


func _ensure_hlod_material() -> void:
	if _hlod_mat != null:
		return
	_hlod_mat = StandardMaterial3D.new()
	_hlod_mat.albedo_color = Color.WHITE
	_hlod_mat.vertex_color_use_as_albedo = true
	_hlod_mat.roughness = 0.88
	_hlod_mat.metallic = 0.0
	warmup_materials.append(_hlod_mat)


func apply_quality_tier(tier_idx: int) -> void:
	var idx: int = clampi(tier_idx, 0, TIER_LOD_SCALES.size() - 1)
	lod_distance_scale = float(TIER_LOD_SCALES[idx])
	max_async_activations_per_step = 1 if idx >= int(QualityAdapter.Tier.LOW) else 2
	apply_visibility_ranges(idx)


func register_visibility_node(geo: GeometryInstance3D, base_end_m: float = 220.0, fade_margin_m: float = 16.0) -> void:
	if geo == null:
		return
	var ve := VisibilityEntry.new()
	ve.node = geo
	ve.base_end_m = maxf(base_end_m, 20.0)
	ve.fade_margin_m = clampf(fade_margin_m, 2.0, ve.base_end_m * 0.35)
	visibility_entries.append(ve)
	geo.visibility_range_end = ve.base_end_m * lod_distance_scale
	geo.visibility_range_end_margin = ve.fade_margin_m * lod_distance_scale
	geo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func apply_visibility_ranges(tier_idx: int = -1) -> int:
	if tier_idx >= 0:
		var idx: int = clampi(tier_idx, 0, TIER_LOD_SCALES.size() - 1)
		lod_distance_scale = float(TIER_LOD_SCALES[idx])
	var updated: int = 0
	for ve: VisibilityEntry in visibility_entries:
		if not is_instance_valid(ve.node):
			continue
		ve.node.visibility_range_end = ve.base_end_m * lod_distance_scale
		ve.node.visibility_range_end_margin = ve.fade_margin_m * lod_distance_scale
		ve.node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		updated += 1
	return updated


func get_visibility_telemetry() -> Dictionary:
	return {
		"lod_instances": lod_entries.size(),
		"sectors": sectors.size(),
		"async_chunks": async_chunks.size(),
		"visibility_managed": visibility_entries.size(),
		"active_hlods": active_hlod_count,
		"lod_distance_scale": snappedf(lod_distance_scale, 0.01),
		"lod_switches": lod_switch_count,
	}


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func register_lod_instance(node: Node3D, base_lod1_m: float = 28.0, base_lod2_m: float = 75.0, base_lod3_m: float = -1.0) -> void:
	if node == null:
		return
	var entry := LodInstanceEntry.new()
	entry.root = node
	entry.d_lod1 = base_lod1_m
	entry.d_lod2 = base_lod2_m
	entry.d_lod3 = base_lod3_m if base_lod3_m > base_lod2_m else base_lod2_m * 1.80
	_collect_lod_meshes(node, entry)
	if entry.lod0.is_empty() and entry.lod1.is_empty() and entry.lod2.is_empty() and entry.lod3.is_empty():
		return
	_apply_entry_lod(entry, 0)
	lod_entries.append(entry)


func register_sector(
	sector_id: String,
	center_pos: Vector3,
	load_radius_m: float,
	unload_radius_m: float,
	detail_nodes: Array[Node3D],
	build_hlod: bool = true
) -> SectorEntry:
	_ensure_hlod_material()
	var sec := SectorEntry.new()
	sec.id = sector_id
	sec.center = center_pos
	sec.load_radius_m = minf(load_radius_m, unload_radius_m - 4.0)
	sec.unload_radius_m = maxf(unload_radius_m, sec.load_radius_m + 4.0)
	sec.detail_nodes = detail_nodes.duplicate()
	sec.is_loaded = true
	if build_hlod and not detail_nodes.is_empty():
		sec.hlod_proxy = _build_cluster_hlod_mesh(sector_id + "_HLOD", detail_nodes)
		sec.hlod_proxy.visible = false
		add_child(sec.hlod_proxy)
	sectors.append(sec)
	return sec


func register_async_chunk(
	chunk_id: String,
	center_pos: Vector3,
	load_radius_m: float,
	unload_radius_m: float,
	chunk_node: Node3D,
	initial_loaded: bool = true
) -> AsyncChunkEntry:
	_ensure_hlod_material()
	var c := AsyncChunkEntry.new()
	c.id = chunk_id
	c.center = center_pos
	c.load_radius_m = minf(load_radius_m, unload_radius_m - 8.0)
	c.unload_radius_m = maxf(unload_radius_m, c.load_radius_m + 8.0)
	c.node = chunk_node
	c.is_loaded = initial_loaded
	c.desired_loaded = initial_loaded
	if is_instance_valid(chunk_node):
		chunk_node.visible = initial_loaded
	async_chunks.append(c)
	return c


func async_queue_depth() -> int:
	return _pending_chunk_ids.size()


func update_streaming(camera_pos: Vector3) -> void:
	# 1. Per-object distance LOD switching (LOD0 -> LOD1 -> LOD2 -> LOD3)
	for entry: LodInstanceEntry in lod_entries:
		if not is_instance_valid(entry.root) or not entry.root.visible:
			continue
		var dist: float = entry.root.global_position.distance_to(camera_pos) if entry.root.is_inside_tree() else entry.root.position.distance_to(camera_pos)
		var desired: int = 0
		if dist >= entry.d_lod3 * lod_distance_scale and not entry.lod3.is_empty():
			desired = 3
		elif dist >= entry.d_lod2 * lod_distance_scale:
			desired = 2 if not entry.lod2.is_empty() else (1 if not entry.lod1.is_empty() else 0)
		elif dist >= entry.d_lod1 * lod_distance_scale:
			desired = 1 if not entry.lod1.is_empty() else 0
		if desired != entry.active_lod:
			_apply_entry_lod(entry, desired)
			lod_switch_count += 1

	# 2. Hysteresis sector streaming & single-draw HLOD impostor toggle
	var hlods_active: int = 0
	for sec: SectorEntry in sectors:
		var dist: float = sec.center.distance_to(camera_pos)
		if sec.is_loaded and dist >= sec.unload_radius_m * lod_distance_scale:
			sec.is_loaded = false
			stream_out_count += 1
			for dn: Node3D in sec.detail_nodes:
				if is_instance_valid(dn):
					dn.visible = false
			if is_instance_valid(sec.hlod_proxy):
				sec.hlod_proxy.visible = true
		elif not sec.is_loaded and dist <= sec.load_radius_m * lod_distance_scale:
			sec.is_loaded = true
			stream_in_count += 1
			for dn: Node3D in sec.detail_nodes:
				if is_instance_valid(dn):
					dn.visible = true
			if is_instance_valid(sec.hlod_proxy):
				sec.hlod_proxy.visible = false
		if is_instance_valid(sec.hlod_proxy) and sec.hlod_proxy.visible:
			hlods_active += 1

	# 3. Bounded async chunk queueing & progressive frame-budgeted activation
	for ch: AsyncChunkEntry in async_chunks:
		var cdist: float = Vector2(ch.center.x, ch.center.z).distance_to(Vector2(camera_pos.x, camera_pos.z))
		var next_desired: bool = ch.desired_loaded
		if ch.desired_loaded and cdist >= ch.unload_radius_m * lod_distance_scale:
			next_desired = false
		elif not ch.desired_loaded and cdist <= ch.load_radius_m * lod_distance_scale:
			next_desired = true
		ch.desired_loaded = next_desired
		if ch.desired_loaded != ch.is_loaded:
			if not (ch.id in _pending_chunk_ids):
				_pending_chunk_ids.append(ch.id)
		else:
			var q_idx: int = _pending_chunk_ids.find(ch.id)
			if q_idx >= 0:
				_pending_chunk_ids.remove_at(q_idx)

	var processed: int = 0
	var budget: int = maxi(max_async_activations_per_step, 1)
	while processed < budget and not _pending_chunk_ids.is_empty():
		var target_id: String = _pending_chunk_ids[0]
		_pending_chunk_ids.remove_at(0)
		var chunk_entry: AsyncChunkEntry = _find_async_chunk(target_id)
		if chunk_entry == null or chunk_entry.desired_loaded == chunk_entry.is_loaded:
			continue
		chunk_entry.is_loaded = chunk_entry.desired_loaded
		if is_instance_valid(chunk_entry.node):
			chunk_entry.node.visible = chunk_entry.is_loaded
		if is_instance_valid(chunk_entry.hlod_proxy):
			chunk_entry.hlod_proxy.visible = not chunk_entry.is_loaded
		if chunk_entry.is_loaded:
			stream_in_count += 1
		else:
			stream_out_count += 1
		total_async_activations += 1
		processed += 1

	for ch: AsyncChunkEntry in async_chunks:
		if is_instance_valid(ch.hlod_proxy) and ch.hlod_proxy.visible:
			hlods_active += 1
	active_hlod_count = hlods_active


func _find_async_chunk(chunk_id: String) -> AsyncChunkEntry:
	for ch: AsyncChunkEntry in async_chunks:
		if ch.id == chunk_id:
			return ch
	return null


func _physics_process(_delta: float) -> void:
	if is_instance_valid(viewer_node) and viewer_node.is_inside_tree():
		update_streaming(viewer_node.global_position)
	elif get_viewport() != null and get_viewport().get_camera_3d() != null:
		update_streaming(get_viewport().get_camera_3d().global_position)


func _collect_lod_meshes(node: Node, entry: LodInstanceEntry) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var upper: String = mi.name.to_upper()
		if not ("COL" in upper):
			if "LOD3" in upper:
				entry.lod3.append(mi)
			elif "LOD2" in upper:
				entry.lod2.append(mi)
			elif "LOD1" in upper:
				entry.lod1.append(mi)
			elif "LOD0" in upper:
				entry.lod0.append(mi)
	for ch: Node in node.get_children():
		_collect_lod_meshes(ch, entry)


func _apply_entry_lod(entry: LodInstanceEntry, target_lod: int) -> void:
	entry.active_lod = target_lod
	for m0: MeshInstance3D in entry.lod0:
		if is_instance_valid(m0):
			m0.visible = (target_lod == 0)
	for m1: MeshInstance3D in entry.lod1:
		if is_instance_valid(m1):
			m1.visible = (target_lod == 1)
	for m2: MeshInstance3D in entry.lod2:
		if is_instance_valid(m2):
			m2.visible = (target_lod == 2)
	for m3: MeshInstance3D in entry.lod3:
		if is_instance_valid(m3):
			m3.visible = (target_lod == 3)


func _build_cluster_hlod_mesh(hlod_name: String, nodes: Array[Node3D]) -> MeshInstance3D:
	# Batches far sector props into a single colored AABB-fitted HLOD impostor MeshInstance3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: Node3D in nodes:
		if not is_instance_valid(n):
			continue
		var p: Vector3 = n.position
		var s: Vector3 = n.scale
		var uname: String = n.name.to_upper()
		var col: Color = Color(0.24, 0.26, 0.25)
		var hw_x: float = 1.15 * maxf(s.x, 1.0)
		var hw_z: float = 1.15 * maxf(s.z, 1.0)
		var h: float = 3.6 * maxf(s.y, 1.0)
		if "PINE" in uname or "BIRCH" in uname or "TREE" in uname:
			col = Color(0.14, 0.26, 0.15)
			hw_x = 1.45 * maxf(s.x, 1.0)
			hw_z = 1.45 * maxf(s.z, 1.0)
			h = 5.4 * maxf(s.y, 1.0)
			_append_prism(st, p, hw_x, h, col)
		elif "CLIFF" in uname or "CAVE" in uname or "BOULDER" in uname or "SCREE" in uname:
			col = Color(0.27, 0.28, 0.29) if not ("SCREE" in uname) else Color(0.22, 0.20, 0.18)
			hw_x = (3.4 if ("CLIFF" in uname or "CAVE" in uname) else 1.4) * maxf(s.x, 1.0)
			hw_z = (2.2 if ("CLIFF" in uname or "CAVE" in uname) else 1.2) * maxf(s.z, 1.0)
			h = (4.2 if ("CLIFF" in uname or "CAVE" in uname) else (0.9 if "SCREE" in uname else 1.6)) * maxf(s.y, 1.0)
			_append_tapered_block(st, p, hw_x, hw_z, h, col)
		else:
			col = Color(0.34, 0.35, 0.33)
			_append_tapered_block(st, p, hw_x, hw_z, h, col)
	var mi := MeshInstance3D.new()
	mi.name = hlod_name
	mi.mesh = st.commit()
	mi.material_override = _hlod_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _append_tapered_block(st: SurfaceTool, base: Vector3, hw_x: float, hw_z: float, h: float, col: Color) -> void:
	var a := base + Vector3(-hw_x, 0.0, -hw_z)
	var b := base + Vector3(hw_x, 0.0, -hw_z)
	var c := base + Vector3(hw_x, 0.0, hw_z)
	var d := base + Vector3(-hw_x, 0.0, hw_z)
	var top_scale := 0.68
	var e := base + Vector3(-hw_x * top_scale, h, -hw_z * top_scale)
	var f := base + Vector3(hw_x * top_scale, h, -hw_z * top_scale)
	var g := base + Vector3(hw_x * top_scale, h, hw_z * top_scale)
	var k := base + Vector3(-hw_x * top_scale, h, hw_z * top_scale)
	var quads := [
		[a, b, f, e], [b, c, g, f], [c, d, k, g], [d, a, e, k], [e, f, g, k]
	]
	for q: Array in quads:
		_emit_tri(st, q[0], q[1], q[2], col)
		_emit_tri(st, q[0], q[2], q[3], col)


func _append_prism(st: SurfaceTool, base: Vector3, hw: float, h: float, col: Color) -> void:
	var a := base + Vector3(-hw, 0.0, -hw)
	var b := base + Vector3(hw, 0.0, -hw)
	var c := base + Vector3(hw, 0.0, hw)
	var d := base + Vector3(-hw, 0.0, hw)
	var apex := base + Vector3(0.0, h, 0.0)
	for tri: Array in [[a, b, apex], [b, c, apex], [c, d, apex], [d, a, apex]]:
		_emit_tri(st, tri[0], tri[1], tri[2], col)


func _emit_tri(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, col: Color) -> void:
	var nrm: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
	st.set_color(col); st.set_normal(nrm); st.add_vertex(v0)
	st.set_color(col); st.set_normal(nrm); st.add_vertex(v1)
	st.set_color(col); st.set_normal(nrm); st.add_vertex(v2)
