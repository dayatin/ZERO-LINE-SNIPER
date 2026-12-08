class_name ModScenarioValidator
extends RefCounted

## Strictly Sandboxed Declarative Scenario & Mod Validator (Stage 9.3).
## Validates schema_version: 1 scenario JSON files against MissionSpec.validate(),
## scene/weather/role/weapon allowlists, coordinate/squad limits, and security rules.

const MAX_PAYLOAD_BYTES := 262144
const MAX_SQUAD_NPCS := 24
const MAX_COORD_EXTENT_M := 1000.0
const ALLOWED_SCENES := ["res://scenes/boreal_outpost.tscn", "res://scenes/proving_ground.tscn"]
const ALLOWED_WEATHERS := ["clear_day", "overcast_mist", "heavy_rain", "alpine_blizzard", "desert_haze"]
const ALLOWED_ROLES := ["PATROL", "RADIO_OPERATOR", "COUNTER_SNIPER"]
const ALLOWED_WEAPONS := ["mr762_talon", "s90_whisper", "p9c_kestrel"]
const BLOCKED_TOKENS := ["..", ".gd", ".gdc", ".pck", ".exe", ".dll", "gdscript", "os.execute", "fileaccess"]


static func validate_json_text(raw_json: String) -> Dictionary:
	var errors: Array[String] = []
	if raw_json.length() > MAX_PAYLOAD_BYTES:
		errors.append("Scenario payload exceeds max size (%d bytes)" % MAX_PAYLOAD_BYTES)
		return {"ok": false, "errors": errors, "spec": null}

	var lower_raw: String = raw_json.to_lower()
	for tok: String in BLOCKED_TOKENS:
		if tok in lower_raw:
			errors.append("Blocked security token or traversal sequence '%s' rejected" % tok)

	var parser := JSON.new()
	if parser.parse(raw_json) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		errors.append("Malformed JSON dictionary")
		return {"ok": false, "errors": errors, "spec": null}

	var res: Dictionary = validate_dict(parser.data as Dictionary)
	for e: String in res.get("errors", []):
		errors.append(e)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"spec": res.get("spec", null) if errors.is_empty() else null,
	}


static func validate_dict(d: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var spec: MissionSpec = MissionSpec.from_dict(d)
	for me: String in spec.validate():
		errors.append(me)

	if not (spec.scene_path in ALLOWED_SCENES):
		errors.append("Disallowed scene_path '%s'" % spec.scene_path)
	if not (spec.weather_id in ALLOWED_WEATHERS):
		errors.append("Unknown weather_id '%s'" % spec.weather_id)

	if spec.squad_spawns.is_empty() or spec.squad_spawns.size() > MAX_SQUAD_NPCS:
		errors.append("squad_spawns must contain 1..%d agents (got %d)" % [MAX_SQUAD_NPCS, spec.squad_spawns.size()])

	for raw_sp: Dictionary in spec.squad_spawns:
		var role: String = str(raw_sp.get("role", "PATROL"))
		if not (role in ALLOWED_ROLES):
			errors.append("Disallowed squad role '%s'" % role)
		var pos_v: Variant = raw_sp.get("pos", null)
		if not (pos_v is Array) or (pos_v as Array).size() != 3:
			errors.append("Squad spawn missing 3D pos array")
		else:
			var arr := pos_v as Array
			for idx: int in range(3):
				if absf(float(arr[idx])) > MAX_COORD_EXTENT_M:
					errors.append("Squad spawn coordinate exceeds +/-%.0fm bound" % MAX_COORD_EXTENT_M)
					break

	for w_id: String in spec.recommended_weapons:
		if not (w_id in ALLOWED_WEAPONS):
			errors.append("Disallowed weapon ID '%s'" % w_id)

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"spec": spec if errors.is_empty() else null,
	}


static func load_and_validate_file(path: String) -> Dictionary:
	if ".." in path:
		return {"ok": false, "errors": ["Path traversal rejected"], "spec": null}
	if not FileAccess.file_exists(path):
		return {"ok": false, "errors": ["File not found: " + path], "spec": null}
	return validate_json_text(FileAccess.get_file_as_string(path))
