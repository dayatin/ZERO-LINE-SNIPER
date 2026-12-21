class_name WildlifeSpeciesRegistry
extends RefCounted

## Data-Driven Multi-Biome Wildlife Species & Trophic Registry (Subphase P29.1).
## Loads and validates wildlife_species.json across boreal, arid, subarctic, and coastal
## biomes and resolves predator-prey, locomotion, and storm-shelter queries.

const DEFAULT_SPECIES_PATH := "res://data/world/wildlife_species.json"
const VALID_ROLES := ["HERBIVORE", "PREDATOR", "AVIAN", "AQUATIC"]
const VALID_LOCOMOTIONS := ["QUADRUPED", "FLYING", "SWIMMING"]

var species_list: Array[Dictionary] = []
var species_map: Dictionary = {}


func _init(path: String = DEFAULT_SPECIES_PATH) -> void:
	load_catalog(path)


func load_catalog(path: String = DEFAULT_SPECIES_PATH) -> bool:
	species_list.clear()
	species_map.clear()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	for raw: Variant in (d.get("species", []) as Array):
		if raw is Dictionary:
			var sp := (raw as Dictionary).duplicate(true)
			var sid: String = str(sp.get("id", "")).strip_edges()
			if not sid.is_empty() and not species_map.has(sid):
				species_list.append(sp)
				species_map[sid] = sp
	return not species_list.is_empty()


func validate() -> Array[String]:
	var errs: Array[String] = []
	if species_list.is_empty():
		errs.append("WildlifeSpeciesRegistry contains zero species")
	for sp: Dictionary in species_list:
		var sid: String = str(sp.get("id", ""))
		if not (str(sp.get("trophic_role", "")) in VALID_ROLES):
			errs.append("Species '%s' invalid trophic_role" % sid)
		if not (str(sp.get("locomotion", "")) in VALID_LOCOMOTIONS):
			errs.append("Species '%s' invalid locomotion" % sid)
		if float(sp.get("sprint_mps", 0.0)) < float(sp.get("walk_mps", 0.0)):
			errs.append("Species '%s' sprint_mps < walk_mps" % sid)
		var biomes: Variant = sp.get("biomes", [])
		if not (biomes is Array) or (biomes as Array).is_empty():
			errs.append("Species '%s' missing biomes list" % sid)
		var hunts: Variant = sp.get("hunts", [])
		if hunts is Array:
			for prey_id: Variant in hunts as Array:
				if not species_map.has(str(prey_id)):
					errs.append("Species '%s' hunts unknown prey '%s'" % [sid, str(prey_id)])
	return errs


func get_species(species_id: String) -> Dictionary:
	return (species_map.get(species_id, {}) as Dictionary).duplicate(true)


func get_species_for_biome(biome_id: String, role_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b_clean: String = biome_id.strip_edges()
	var r_clean: String = role_filter.strip_edges().to_upper()
	for sp: Dictionary in species_list:
		var bs: Array = sp.get("biomes", []) as Array
		if not (b_clean in bs):
			continue
		if not r_clean.is_empty() and str(sp.get("trophic_role", "")) != r_clean:
			continue
		out.append(sp.duplicate(true))
	return out


func is_predator_of(predator_id: String, prey_id: String) -> bool:
	if not species_map.has(predator_id):
		return false
	var hunts: Variant = (species_map[predator_id] as Dictionary).get("hunts", [])
	return hunts is Array and (prey_id in (hunts as Array))
