class_name OpenWorldSectorSpec
extends Resource

## Data-Driven Open-World Sector Descriptor & Spatial Manifest Parser (Stage 9.1).
## Defines contiguous sector bounds, biome/weather defaults, Forward Operating Base (FOB)
## safe-house rally points, adjacent sectors, and opportunistic contract archetypes.

const DEFAULT_MANIFEST_PATH := "res://data/world/meridian_sectors.json"

var id: String = ""
var region_id: String = "meridian_north_01"
var display_name: String = ""
var biome_id: String = "boreal_alpine"
var default_weather: String = "clear_day"
var center_pos: Vector3 = Vector3.ZERO
var half_extents_m: Vector2 = Vector2(140.0, 140.0)
var fob_pos: Vector3 = Vector3.ZERO
var adjacent_sectors: PackedStringArray = PackedStringArray()
var contract_archetype: int = 0
var base_heat: float = 0.2


func contains_xz(world_pos: Vector3) -> bool:
	return (
		absf(world_pos.x - center_pos.x) <= half_extents_m.x
		and absf(world_pos.z - center_pos.z) <= half_extents_m.y
	)


static func from_dict(d: Dictionary) -> OpenWorldSectorSpec:
	var s := OpenWorldSectorSpec.new()
	s.id = str(d.get("id", "")).strip_edges()
	s.region_id = str(d.get("region_id", "meridian_north_01")).strip_edges()
	s.display_name = str(d.get("display_name", s.id)).strip_edges()
	s.biome_id = str(d.get("biome_id", "boreal_alpine")).strip_edges()
	s.default_weather = str(d.get("default_weather", "clear_day")).strip_edges()

	var c: Array = d.get("center_pos", [0.0, 0.0, 0.0]) as Array
	if c.size() >= 3:
		s.center_pos = Vector3(float(c[0]), float(c[1]), float(c[2]))
	var he: Array = d.get("half_extents_m", [140.0, 140.0]) as Array
	if he.size() >= 2:
		s.half_extents_m = Vector2(maxf(float(he[0]), 20.0), maxf(float(he[1]), 20.0))
	var f: Array = d.get("fob_pos", [0.0, 0.0, 0.0]) as Array
	if f.size() >= 3:
		s.fob_pos = Vector3(float(f[0]), float(f[1]), float(f[2]))
	for adj: Variant in d.get("adjacent_sectors", []):
		s.adjacent_sectors.append(str(adj))
	s.contract_archetype = int(d.get("contract_archetype", 0))
	s.base_heat = clampf(float(d.get("base_heat", 0.2)), 0.0, 1.0)
	return s


static func load_manifest(path: String = DEFAULT_MANIFEST_PATH) -> Dictionary:
	var result := {}
	if not FileAccess.file_exists(path):
		return result
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return result
	var root := parser.data as Dictionary
	if int(root.get("schema_version", 0)) != 1:
		return result
	for item: Variant in root.get("sectors", []):
		if item is Dictionary:
			var spec := from_dict(item as Dictionary)
			if not spec.id.is_empty():
				result[spec.id] = spec
	return result
