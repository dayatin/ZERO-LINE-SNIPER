class_name BriefingSpec
extends Resource

## Structured Mission Briefing, Recon POI & Insertion Window Schema (Stage 6.2).
## Parses versioned narrative JSON under res://data/narrative/ and resolves regional persistence intel.

const EXPECTED_SCHEMA_VERSION := 1
const NARRATIVE_DIR := "res://data/narrative"

var schema_version: int = 0
var id: String = ""
var mission_id: String = ""
var operation_codename: String = ""
var handler_callsign: String = "Overwatch-One"
var briefing_summary: String = ""
var weather_advisory: String = ""
var ballistic_advisory: String = ""

var insertion_windows: Array[Dictionary] = []
var recon_pois: Array[Dictionary] = []
var conditional_intels: Array[Dictionary] = []


static func load_for_mission(p_mission_id: String) -> BriefingSpec:
	var path: String = NARRATIVE_DIR.path_join("briefing_%s.json" % p_mission_id)
	if not FileAccess.file_exists(path):
		path = NARRATIVE_DIR.path_join("%s_briefing.json" % p_mission_id)
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return null
	return from_dict(parser.data as Dictionary)


static func from_dict(d: Dictionary) -> BriefingSpec:
	var b := BriefingSpec.new()
	b.schema_version = int(d.get("schema_version", 0))
	b.id = str(d.get("id", "")).strip_edges()
	b.mission_id = str(d.get("mission_id", "")).strip_edges()
	b.operation_codename = str(d.get("operation_codename", "")).strip_edges()
	b.handler_callsign = str(d.get("handler_callsign", "Overwatch-One")).strip_edges()
	b.briefing_summary = str(d.get("briefing_summary", "")).strip_edges()
	b.weather_advisory = str(d.get("weather_advisory", "")).strip_edges()
	b.ballistic_advisory = str(d.get("ballistic_advisory", "")).strip_edges()

	var wins: Variant = d.get("insertion_windows", [])
	if wins is Array:
		for w: Variant in wins as Array:
			if w is Dictionary:
				b.insertion_windows.append((w as Dictionary).duplicate(true))

	var pois: Variant = d.get("recon_pois", [])
	if pois is Array:
		for p: Variant in pois as Array:
			if p is Dictionary:
				var pd: Dictionary = (p as Dictionary).duplicate(true)
				var raw_wp: Variant = pd.get("world_pos", null)
				if raw_wp is Array and (raw_wp as Array).size() == 3:
					var arr := raw_wp as Array
					pd["world_pos_vec3"] = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
				b.recon_pois.append(pd)

	var c_intels: Variant = d.get("conditional_intels", [])
	if c_intels is Array:
		for c: Variant in c_intels as Array:
			if c is Dictionary:
				b.conditional_intels.append((c as Dictionary).duplicate(true))
	return b


func validate() -> Array[String]:
	var errs: Array[String] = []
	if schema_version != EXPECTED_SCHEMA_VERSION:
		errs.append("Briefing '%s' invalid schema_version %d" % [id, schema_version])
	if id.is_empty() or mission_id.is_empty() or briefing_summary.is_empty():
		errs.append("Briefing '%s' missing required fields (id/mission_id/briefing_summary)" % id)
	if insertion_windows.is_empty():
		errs.append("Briefing '%s' requires at least one insertion_window" % id)
	if recon_pois.is_empty():
		errs.append("Briefing '%s' requires at least one recon_poi" % id)
	return errs


func get_insertion_window(window_id: String) -> Dictionary:
	for w: Dictionary in insertion_windows:
		if str(w.get("id", "")) == window_id:
			return w
	return {}


func resolve_dynamic_intel(known_flags: PackedStringArray) -> Array[String]:
	var notes: Array[String] = []
	for c: Dictionary in conditional_intels:
		var req: String = str(c.get("requires_flag", ""))
		if not req.is_empty() and (req in known_flags):
			notes.append(str(c.get("unlocked_note", "")))
	return notes
