class_name FoliageField
extends Node3D

## Wind-Reactive & Trample-Responsive MultiMesh Foliage System (Stage 4.5).
## Instances Blender prop_grass_clump_v1.glb across TerrainChunkBuilder terrain,
## driving foliage_wind_sway.gdshader wind direction and actor trample compression.

const GRASS_CLUMP_PATH := "res://assets/props/prop_grass_clump_v1.glb"
const FOLIAGE_SHADER_PATH := "res://world/shaders/foliage_wind_sway.gdshader"

var multimesh_instance: MultiMeshInstance3D = null
var shader_material: ShaderMaterial = null
var clump_count: int = 0
var wind_field: WindField3D = null
var trample_target: Node3D = null
var current_wind_mps: Vector3 = Vector3(3.2, 0.0, -1.1)
var current_trample_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)


func _ready() -> void:
	_ensure_setup()
	if EventBus != null and not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)


func apply_quality_tier(tier_idx: int) -> void:
	_ensure_setup()
	# Cull distant foliage clumps aggressively on Low / Mobile-Battery tiers
	var ranges := [120.0, 95.0, 75.0, 48.0, 28.0]
	var r: float = float(ranges[clampi(tier_idx, 0, ranges.size() - 1)])
	multimesh_instance.visibility_range_end = r
	multimesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func _ensure_setup() -> void:
	if multimesh_instance != null:
		return
	multimesh_instance = MultiMeshInstance3D.new()
	multimesh_instance.name = "GrassMultiMesh"
	multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _extract_grass_mesh()
	multimesh_instance.multimesh = mm

	if ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		shader_material = ShaderMaterial.new()
		shader_material.shader = ResourceLoader.load(FOLIAGE_SHADER_PATH) as Shader
		multimesh_instance.material_override = shader_material

	add_child(multimesh_instance)


func _extract_grass_mesh() -> Mesh:
	if ResourceLoader.exists(GRASS_CLUMP_PATH):
		var scene: PackedScene = ResourceLoader.load(GRASS_CLUMP_PATH) as PackedScene
		if scene != null:
			var temp: Node = scene.instantiate()
			var found: Mesh = _find_lod0_mesh(temp)
			temp.free()
			if found != null:
				return found
	var fallback := BoxMesh.new()
	fallback.size = Vector3(0.15, 0.45, 0.15)
	return fallback


func _find_lod0_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and ("LOD0" in node.name or not ("LOD1" in node.name or "COL" in node.name)):
		return (node as MeshInstance3D).mesh
	for ch: Node in node.get_children():
		var m: Mesh = _find_lod0_mesh(ch)
		if m != null:
			return m
	return null


func populate_on_terrain(
	terrain: TerrainChunkBuilder,
	target_count: int = 260,
	exclude_pads: Array[Dictionary] = [],
	area_half_extent_m: float = 95.0,
	seed_val: int = 4501
) -> int:
	_ensure_setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var transforms: Array[Transform3D] = []
	var attempts: int = 0
	var max_attempts: int = target_count * 6
	while transforms.size() < target_count and attempts < max_attempts:
		attempts += 1
		var wx: float = rng.randf_range(-area_half_extent_m, area_half_extent_m)
		var wz: float = rng.randf_range(-area_half_extent_m, area_half_extent_m)
		var blocked: bool = false
		for pad: Dictionary in exclude_pads:
			var center: Vector2 = pad.get("center", Vector2.ZERO)
			var r: float = float(pad.get("radius", 4.5))
			if Vector2(wx, wz).distance_to(center) < r:
				blocked = true
				break
		if blocked:
			continue

		var wy: float = terrain.sample_height_at(wx, wz) if terrain != null else 0.0
		var s: float = rng.randf_range(0.85, 1.35)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s))
		transforms.append(Transform3D(basis, Vector3(wx, wy - 0.02, wz)))

	var mm: MultiMesh = multimesh_instance.multimesh
	mm.instance_count = transforms.size()
	for idx: int in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])
	clump_count = transforms.size()
	return clump_count


func update_environment_inputs(wind_mps: Vector3, actor_trample_pos: Vector3) -> void:
	current_wind_mps = wind_mps
	current_trample_pos = actor_trample_pos
	if shader_material != null:
		shader_material.set_shader_parameter("wind_velocity", current_wind_mps)
		shader_material.set_shader_parameter("trample_pos", current_trample_pos)


func _physics_process(_delta: float) -> void:
	var w: Vector3 = wind_field.sample_wind_at(global_position) if wind_field != null else current_wind_mps
	var t_pos: Vector3 = trample_target.global_position if is_instance_valid(trample_target) else current_trample_pos
	update_environment_inputs(w, t_pos)


static func compute_trample_crush(clump_pos: Vector3, actor_pos: Vector3, radius_m: float = 1.45) -> float:
	if absf(clump_pos.y - actor_pos.y) >= 1.8:
		return 0.0
	var d: float = Vector2(clump_pos.x, clump_pos.z).distance_to(Vector2(actor_pos.x, actor_pos.z))
	if d >= radius_m:
		return 0.0
	return clampf(1.0 - (d - 0.25) / maxf(radius_m - 0.25, 0.01), 0.0, 1.0)
