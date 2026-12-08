class_name InteriorExposureZone
extends Area3D

## Smooth Interior / Exterior Lighting & Reflection Probe Adapter (Stage 12.2).
## Provides local baked ReflectionProbe reflections + gentle interior fill light
## and reports normalized player containment [0..1] for seamless exposure adaptation.

@export var zone_id: String = "interior_zone"
@export var zone_size: Vector3 = Vector3(8.0, 4.0, 8.0)
@export var transition_margin_m: float = 1.6
@export var interior_ambient_energy: float = 0.38
@export var interior_exposure_bias: float = 0.86

var reflection_probe: ReflectionProbe = null
var fill_light: OmniLight3D = null


func _ready() -> void:
	_ensure_components()


func _ensure_components() -> void:
	if reflection_probe != null:
		return

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = zone_size
	col.shape = box
	add_child(col)

	reflection_probe = ReflectionProbe.new()
	reflection_probe.name = "%s_Probe" % zone_id
	reflection_probe.size = zone_size + Vector3.ONE * 1.5
	reflection_probe.box_projection = true
	reflection_probe.interior = true
	reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	reflection_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	reflection_probe.ambient_color = Color(0.28, 0.30, 0.34)
	reflection_probe.ambient_color_energy = interior_ambient_energy
	add_child(reflection_probe)

	fill_light = OmniLight3D.new()
	fill_light.name = "%s_Fill" % zone_id
	fill_light.light_color = Color(1.0, 0.90, 0.76)
	fill_light.light_energy = 0.55
	fill_light.omni_range = maxf(zone_size.x, zone_size.z) * 0.75
	fill_light.shadow_enabled = false
	fill_light.position = Vector3(0.0, zone_size.y * 0.32, 0.0)
	add_child(fill_light)


func evaluate_blend_at(world_pos: Vector3) -> float:
	var local_p: Vector3 = to_local(world_pos) if is_inside_tree() else (world_pos - position)
	var half: Vector3 = zone_size * 0.5
	var dx: float = maxf(absf(local_p.x) - half.x, 0.0)
	var dy: float = maxf(absf(local_p.y) - half.y, 0.0)
	var dz: float = maxf(absf(local_p.z) - half.z, 0.0)
	var dist_out: float = sqrt(dx * dx + dy * dy + dz * dz)
	if dist_out <= 0.0:
		return 1.0
	var margin: float = maxf(transition_margin_m, 0.25)
	return clampf(1.0 - (dist_out / margin), 0.0, 1.0)
