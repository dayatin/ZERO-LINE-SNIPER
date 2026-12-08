class_name SurfaceMaterialTable
extends RefCounted

## Loads and queries physical ballistic surface properties (penetration RHA,
## grazing ricochet angle, velocity retention, and scatter) from JSON (Stage 2.4).

const TABLE_PATH := "res://data/ballistics/surface_materials.json"

var materials: Dictionary = {}


func _init() -> void:
	load_table()


func load_table() -> bool:
	materials.clear()
	if not FileAccess.file_exists(TABLE_PATH):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(TABLE_PATH)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var raw_mats: Variant = (parser.data as Dictionary).get("materials", null)
	if typeof(raw_mats) != TYPE_DICTIONARY:
		return false
	materials = (raw_mats as Dictionary).duplicate(true)
	return not materials.is_empty()


func get_material_props(mat_id: String) -> Dictionary:
	if materials.has(mat_id):
		return materials[mat_id] as Dictionary
	return materials.get("concrete", {
		"penetration_rha_per_m": 260.0,
		"ricochet_max_grazing_deg": 22.0,
		"ricochet_velocity_retain": 0.62,
		"penetration_velocity_retain_min": 0.30,
		"exit_scatter_deg": 3.8,
	}) as Dictionary


static func resolve_surface_id(collider: Object) -> String:
	if collider == null:
		return "concrete"
	if collider is Node:
		var cur: Node = collider as Node
		while cur != null:
			if cur.has_meta("ballistic_material"):
				return str(cur.get_meta("ballistic_material"))
			var lower: String = cur.name.to_lower()
			if "steeltarget" in lower or "ar500" in lower:
				return "ar500_steel"
			if "barrier" in lower or "concrete" in lower:
				return "concrete"
			if "bench" in lower or "wood" in lower or "plank" in lower:
				return "wood"
			if "terrain" in lower or "berm" in lower or "ground" in lower:
				return "soil"
			if "glass" in lower:
				return "glass"
			cur = cur.get_parent()
	return "concrete"
