class_name MissionDatabase
extends RefCounted

## Loads and strictly validates schema_version: 1 mission JSON files from res://data/missions/.

const MISSION_DIR := "res://data/missions"

var missions: Dictionary = {}


func load_all() -> Dictionary:
	missions.clear()
	var errors: Array[String] = []
	for path: String in _list_json_files(MISSION_DIR):
		var parsed: Dictionary = _read_json_dict(path)
		if parsed.is_empty():
			errors.append("Malformed JSON in mission file: " + path)
			continue
		var res: Dictionary = load_from_dict(parsed, path)
		if not bool(res.get("ok", false)):
			for err: String in res.get("errors", []):
				errors.append(err)
	return {"ok": errors.is_empty(), "missions": missions.size(), "errors": errors}


func load_from_dict(d: Dictionary, source_label: String = "dict") -> Dictionary:
	var m := MissionSpec.from_dict(d)
	var errs: Array[String] = m.validate()
	if not errs.is_empty():
		return {"ok": false, "mission": null, "errors": errs}
	if missions.has(m.id):
		return {"ok": false, "mission": null, "errors": ["Duplicate mission id '%s' from %s" % [m.id, source_label]]}
	missions[m.id] = m
	return {"ok": true, "mission": m, "errors": []}


func get_mission(mission_id: String) -> MissionSpec:
	return missions.get(mission_id, null) as MissionSpec


func list_mission_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for k: Variant in missions.keys():
		ids.append(str(k))
	ids.sort()
	return ids


static func _list_json_files(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	var da := DirAccess.open(dir_path)
	if da == null:
		return files
	da.list_dir_begin()
	var name := da.get_next()
	while not name.is_empty():
		if not da.current_is_dir() and name.ends_with(".json"):
			files.append(dir_path.path_join(name))
		name = da.get_next()
	da.list_dir_end()
	files.sort()
	return files


static func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parser := JSON.new()
	if parser.parse(txt) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	return parser.data as Dictionary
