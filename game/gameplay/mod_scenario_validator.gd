class_name ModScenarioValidator
extends RefCounted

## Strictly Sandboxed Declarative Scenario & Mod Validator (Stage 9.3 + P35.2 Schema v2).
## Validates schema_version: 1 & 2 mission/weapon/biome content manifests against
## scene/biome/weather/role/weapon/modifier allowlists, bounds, and security rules.

const MAX_PAYLOAD_BYTES := 262144
const MAX_SQUAD_NPCS := 24
const MAX_COORD_EXTENT_M := 1000.0
const ALLOWED_SCENES := [
	"res://scenes/boreal_outpost.tscn",
	"res://scenes/proving_ground.tscn",
	"res://scenes/arid_canyon.tscn",
	"res://scenes/coastal_harbor.tscn",
	"res://scenes/subarctic_fortress.tscn",
]
const ALLOWED_BIOMES := [
	"boreal_alpine",
	"arid_canyon",
	"subarctic_snow",
	"coastal_harbor",
	"proving_ground",
]
const ALLOWED_WEATHERS := ["clear_day", "overcast_mist", "heavy_rain", "alpine_blizzard", "desert_haze"]
const ALLOWED_ROLES := ["PATROL", "RADIO_OPERATOR", "COUNTER_SNIPER"]
const ALLOWED_WEAPONS := ["mr762_talon", "s90_whisper", "p9c_kestrel"]
const ALLOWED_CONTENT_TYPES := ["mission", "weapon", "biome"]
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

	if not spec.biome_id.is_empty() and not (spec.biome_id in ALLOWED_BIOMES):
		errors.append("Unknown biome_id '%s'" % spec.biome_id)

	# Schema v2 optional replay_modifiers allowlist validation
	if d.has("replay_modifiers"):
		var rm: Variant = d.get("replay_modifiers", null)
		if not (rm is Array):
			errors.append("replay_modifiers must be an array of modifier IDs")
		else:
			for m_item: Variant in rm as Array:
				var mid: String = str(m_item).to_upper().strip_edges()
				if not MissionVariationGenerator.is_valid_modifier(mid):
					errors.append("Unknown replay modifier '%s'" % mid)

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"spec": spec if errors.is_empty() else null,
	}


static func validate_content_pack(d: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var schema_ver: int = int(d.get("schema_version", 0))
	var ctype: String = str(d.get("content_type", "mission")).strip_edges().to_lower()
	if schema_ver != 2:
		errors.append("Content pack requires schema_version: 2 (got %d)" % schema_ver)
	if not (ctype in ALLOWED_CONTENT_TYPES):
		errors.append("Unsupported content_type '%s'" % ctype)
		return {"ok": false, "content_type": ctype, "errors": errors}

	# Reject blocked security tokens across serialized payload
	var raw_check: String = JSON.stringify(d).to_lower()
	for tok: String in BLOCKED_TOKENS:
		if tok in raw_check:
			errors.append("Blocked security token '%s' in content pack" % tok)

	if ctype == "mission":
		var m_res: Dictionary = validate_dict(d)
		for me: String in m_res.get("errors", []):
			errors.append(me)
		return {"ok": errors.is_empty(), "content_type": ctype, "errors": errors, "spec": m_res.get("spec", null)}
	elif ctype == "weapon":
		var wid: String = str(d.get("id", "")).strip_edges()
		var dname: String = str(d.get("display_name", "")).strip_edges()
		var mv: float = float(d.get("muzzle_velocity_mps", -1.0))
		var mag_cap: int = int(d.get("magazine_capacity", 0))
		if wid.is_empty() or dname.is_empty():
			errors.append("Weapon pack requires non-empty id and display_name")
		if not is_finite(mv) or mv < 150.0 or mv > 1500.0:
			errors.append("Weapon muzzle_velocity_mps must be within [150, 1500] m/s")
		if mag_cap < 1 or mag_cap > 100:
			errors.append("Weapon magazine_capacity must be within [1, 100]")
		return {"ok": errors.is_empty(), "content_type": ctype, "errors": errors}
	else: # biome
		var bid: String = str(d.get("id", "")).strip_edges()
		var weathers: Variant = d.get("weather_pool", [])
		var temp_c: float = float(d.get("base_temperature_c", 15.0))
		if bid.is_empty():
			errors.append("Biome pack requires non-empty id")
		if not is_finite(temp_c) or temp_c < -60.0 or temp_c > 60.0:
			errors.append("Biome base_temperature_c must be within [-60, 60] C")
		if not (weathers is Array) or (weathers as Array).is_empty():
			errors.append("Biome pack requires non-empty weather_pool array")
		else:
			for w_item: Variant in weathers as Array:
				var ws: String = str(w_item).strip_edges()
				if not (ws in ALLOWED_WEATHERS):
					errors.append("Unknown biome weather_pool entry '%s'" % ws)
		return {"ok": errors.is_empty(), "content_type": ctype, "errors": errors}


static func load_and_validate_file(path: String) -> Dictionary:
	if ".." in path:
		return {"ok": false, "errors": ["Path traversal rejected"], "spec": null}
	if not FileAccess.file_exists(path):
		return {"ok": false, "errors": ["File not found: " + path], "spec": null}
	return validate_json_text(FileAccess.get_file_as_string(path))
