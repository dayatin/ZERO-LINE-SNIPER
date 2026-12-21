class_name CampaignArcSpec
extends Resource

## Multi-Chapter Campaign Arc Manifest & Chapter Progression Schema (Stage 6.3).
## Links sequential operations across Meridian Corridor and validates references via MissionDatabase.

const DEFAULT_CAMPAIGN_PATH := "res://data/campaigns/campaign_meridian_arc.json"
const EXPECTED_SCHEMA_VERSION := 1
const SUPPORTED_SCHEMA_VERSIONS := [1, 2]

var schema_version: int = 0
var id: String = ""
var title: String = ""
var chapters: Array[Dictionary] = []
var consequence_rules: Array[Dictionary] = []


static func load_arc(path: String = DEFAULT_CAMPAIGN_PATH) -> CampaignArcSpec:
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return null
	return from_dict(parser.data as Dictionary)


static func from_dict(d: Dictionary) -> CampaignArcSpec:
	var arc := CampaignArcSpec.new()
	arc.schema_version = int(d.get("schema_version", 0))
	arc.id = str(d.get("id", "")).strip_edges()
	arc.title = str(d.get("title", "")).strip_edges()
	var chs: Variant = d.get("chapters", [])
	if chs is Array:
		for ch: Variant in chs as Array:
			if ch is Dictionary:
				arc.chapters.append((ch as Dictionary).duplicate(true))
	var rules: Variant = d.get("consequence_rules", [])
	if rules is Array:
		for r: Variant in rules as Array:
			if r is Dictionary:
				arc.consequence_rules.append((r as Dictionary).duplicate(true))
	return arc


func validate_against(db: MissionDatabase) -> Array[String]:
	var errs: Array[String] = []
	if not (schema_version in SUPPORTED_SCHEMA_VERSIONS):
		errs.append("CampaignArc '%s' invalid schema_version %d" % [id, schema_version])
	if id.is_empty() or chapters.is_empty():
		errs.append("CampaignArc '%s' requires id and at least one chapter" % id)
	var seen_missions: Dictionary = {}
	for ch: Dictionary in chapters:
		var mid: String = str(ch.get("mission_id", "")).strip_edges()
		if mid.is_empty():
			errs.append("CampaignArc '%s' chapter missing mission_id" % id)
		elif seen_missions.has(mid):
			errs.append("CampaignArc '%s' duplicate chapter mission_id '%s'" % [id, mid])
		else:
			seen_missions[mid] = true
		if db == null or db.get_mission(mid) == null:
			errs.append("CampaignArc '%s' references missing mission '%s'" % [id, mid])
	for r: Dictionary in consequence_rules:
		var flag_id: String = str(r.get("when_flag", "")).strip_edges()
		if flag_id.is_empty():
			errs.append("CampaignArc '%s' consequence_rule missing when_flag" % id)
	return errs


func get_chapter(mission_id: String) -> Dictionary:
	for ch: Dictionary in chapters:
		if str(ch.get("mission_id", "")).strip_edges() == mission_id:
			return ch
	return {}


func get_unlocked_missions(
	completed_mission_ids: PackedStringArray,
	world_flags: PackedStringArray = PackedStringArray()
) -> PackedStringArray:
	var unlocked := PackedStringArray()
	for ch: Dictionary in chapters:
		var mid: String = str(ch.get("mission_id", "")).strip_edges()
		if mid.is_empty():
			continue
		var req: String = str(ch.get("required_previous", "")).strip_edges()
		if not req.is_empty() and not (req in completed_mission_ids):
			continue
		var req_all: Variant = ch.get("required_all_previous", [])
		var all_prev_ok: bool = true
		if req_all is Array:
			for prev_id: Variant in req_all as Array:
				var ps: String = str(prev_id).strip_edges()
				if not ps.is_empty() and not (ps in completed_mission_ids):
					all_prev_ok = false
					break
		if not all_prev_ok:
			continue
		var req_flags: Variant = ch.get("required_flags", [])
		var flags_ok: bool = true
		if req_flags is Array:
			for f: Variant in req_flags as Array:
				var fs: String = str(f).strip_edges()
				if not fs.is_empty() and not (fs in world_flags):
					flags_ok = false
					break
		if not flags_ok:
			continue
		var forb_flags: Variant = ch.get("forbidden_flags", [])
		var forb_hit: bool = false
		if forb_flags is Array:
			for ff: Variant in forb_flags as Array:
				var ffs: String = str(ff).strip_edges()
				if not ffs.is_empty() and (ffs in world_flags):
					forb_hit = true
					break
		if forb_hit:
			continue
		unlocked.append(mid)
	return unlocked


func get_next_recommended_mission(
	completed_mission_ids: PackedStringArray,
	world_flags: PackedStringArray = PackedStringArray()
) -> String:
	var unlocked: PackedStringArray = get_unlocked_missions(completed_mission_ids, world_flags)
	for mid: String in unlocked:
		if not (mid in completed_mission_ids):
			return mid
	return unlocked[0] if not unlocked.is_empty() else ""
