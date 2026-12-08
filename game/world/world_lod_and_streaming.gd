class_name WorldLodAndStreamingController
extends Node3D

## Distance LOD, Batched HLOD Cluster Proxy & Hysteresis Sector Streaming Controller (Stage 4.6).
## Scales LOD thresholds across QualityAdapter tiers, switches .glb LOD0/LOD1/LOD2 meshes,
## and merges distant environment clusters into single-draw HLOD proxies when streamed out.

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

var lod_entries: Array[LodInstanceEntry] = []
var sectors: Array[SectorEntry] = []
var lod_distance_scale: float = 1.0
var lod_switch_count: int = 0
var stream_in_count: int = 0
var stream_out_count: int = 0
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


func _ensure_hlod_material() -> void:
	if _hlod_mat != null:
		return
	_hlod_mat = StandardMaterial3D.new()
	_hlod_mat.albedo_color = Color(0.20, 0.25, 0.20)
	_hlod_mat.roughness = 0.88
	_hlod_mat.metallic = 0.0
	warmup_materials.append(_hlod_mat)


func apply_quality_tier(tier_idx: int) -> void:
	var idx: int = clampi(tier_idx, 0, TIER_LOD_SCALES.size() - 1)
	lod_distance_scale = float(TIER_LOD_SCALES[idx])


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


func update_streaming(camera_pos: Vector3) -> void:
	# 1. Per-object distance LOD switching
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

	# 2. Hysteresis sector streaming & single-draw HLOD proxy toggle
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
	active_hlod_count = hlods_active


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
	# Batches far sector props into a single static draw-call MeshInstance3D proxy
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: Node3D in nodes:
		if not is_instance_valid(n):
			continue
		var p: Vector3 = n.position
		var s: float = maxf(n.scale.y, 1.0)
		var half_w: float = 1.2 * s
		var h: float = 4.0 * s
		_append_prism(st, p, half_w, h)
	var mi := MeshInstance3D.new()
	mi.name = hlod_name
	mi.mesh = st.commit()
	mi.material_override = _hlod_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _append_prism(st: SurfaceTool, base: Vector3, hw: float, h: float) -> void:
	var a := base + Vector3(-hw, 0.0, -hw)
	var b := base + Vector3(hw, 0.0, -hw)
	var c := base + Vector3(hw, 0.0, hw)
	var d := base + Vector3(-hw, 0.0, hw)
	var apex := base + Vector3(0.0, h, 0.0)
	for tri: Array in [[a, b, apex], [b, c, apex], [c, d, apex], [d, a, apex]]:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		var nrm: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
		st.set_normal(nrm); st.add_vertex(v0)
		st.set_normal(nrm); st.add_vertex(v1)
		st.set_normal(nrm); st.add_vertex(v2)
