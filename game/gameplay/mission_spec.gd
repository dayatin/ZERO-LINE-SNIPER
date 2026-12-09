class_name MissionSpec
extends Resource

## Data-Driven Mission Contract Schema (Stage 6.1 / ARCHITECTURE.md §5.2).
## Encapsulates schema_version: 1 validation, biome/weather schedule, spawn/exfil anchors,
## tactical loadouts, patrol squad definitions, and branching ObjectiveSpec entries.

const EXPECTED_SCHEMA_VERSION := 1

var schema_version: int = 0
var id: String = ""
var title: String = ""
var mission_kind: String = "campaign"
var region_id: String = ""
var biome_id: String = ""
var scene_path: String = ""
var weather_id: String = "clear_day"
var time_of_day_hours: float = 12.0
var time_limit_s: float = 0.0
var wind_speed_override_mps: float = -1.0

var insertion_pos: Vector3 = Vector3.ZERO
var exfil_pos: Vector3 = Vector3.ZERO
var exfil_radius_m: float = 6.0

var recommended_weapons: Array[String] = []
var squad_spawns: Array[Dictionary] = []
var objectives: Array[ObjectiveSpec] = []


static func _parse_vec3(raw: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if raw is Array and (raw as Array).size() == 3:
		var arr := raw as Array
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


static func from_dict(d: Dictionary) -> MissionSpec:
	var m := MissionSpec.new()
	m.schema_version = int(d.get("schema_version", 0))
	m.id = str(d.get("id", "")).strip_edges()
	m.title = str(d.get("title", "")).strip_edges()
	m.mission_kind = str(d.get("mission_kind", "campaign")).strip_edges().to_lower()
	m.region_id = str(d.get("region_id", "")).strip_edges()
	m.biome_id = str(d.get("biome_id", "")).strip_edges()
	m.scene_path = str(d.get("scene_path", "")).strip_edges()
	m.weather_id = str(d.get("weather_id", "clear_day")).strip_edges()
	m.time_of_day_hours = fposmod(float(d.get("time_of_day_hours", 12.0)), 24.0)
	m.time_limit_s = maxf(float(d.get("time_limit_s", 0.0)), 0.0)
	m.wind_speed_override_mps = float(d.get("wind_speed_override_mps", -1.0))
	m.insertion_pos = _parse_vec3(d.get("insertion_pos", null), Vector3.ZERO)
	m.exfil_pos = _parse_vec3(d.get("exfil_pos", null), Vector3(-18.0, 0.0, -8.0))
	m.exfil_radius_m = maxf(float(d.get("exfil_radius_m", 6.0)), 1.5)

	var r_weaps: Variant = d.get("recommended_weapons", [])
	if r_weaps is Array:
		for w: Variant in r_weaps as Array:
			var ws: String = str(w).strip_edges()
			if not ws.is_empty():
				m.recommended_weapons.append(ws)

	var spawns: Variant = d.get("squad_spawns", [])
	if spawns is Array:
		for s: Variant in spawns as Array:
			if s is Dictionary:
				m.squad_spawns.append((s as Dictionary).duplicate(true))

	var objs: Variant = d.get("objectives", [])
	if objs is Array:
		for o: Variant in objs as Array:
			if o is Dictionary:
				m.objectives.append(ObjectiveSpec.from_dict(o as Dictionary))
	return m


func validate() -> Array[String]:
	var errs: Array[String] = []
	if schema_version != EXPECTED_SCHEMA_VERSION:
		errs.append("Mission '%s' unsupported schema_version %d (expected %d)" % [id, schema_version, EXPECTED_SCHEMA_VERSION])
	if id.is_empty():
		errs.append("Mission id must not be empty")
	if title.is_empty():
		errs.append("Mission '%s' title must not be empty" % id)
	if biome_id.is_empty():
		errs.append("Mission '%s' biome_id must not be empty" % id)
	if objectives.is_empty():
		errs.append("Mission '%s' must define at least one objective" % id)

	var seen_ids: Dictionary = {}
	var primary_count: int = 0
	for o: ObjectiveSpec in objectives:
		if not o.is_valid():
			errs.append("Mission '%s' invalid objective '%s'" % [id, o.id])
		if seen_ids.has(o.id):
			errs.append("Mission '%s' duplicate objective id '%s'" % [id, o.id])
		seen_ids[o.id] = true
		if o.priority == ObjectiveSpec.Priority.PRIMARY:
			primary_count += 1
	if primary_count == 0:
		errs.append("Mission '%s' requires at least one primary objective" % id)

	for o: ObjectiveSpec in objectives:
		for dep_id: String in o.unlocks_on_objectives:
			if not seen_ids.has(dep_id) or dep_id == o.id:
				errs.append("Mission '%s' objective '%s' invalid dependency '%s'" % [id, o.id, dep_id])
	return errs
