class_name CampaignArcSpec
extends Resource

## Multi-Chapter Campaign Arc Manifest & Chapter Progression Schema (Stage 6.3).
## Links sequential operations across Meridian Corridor and validates references via MissionDatabase.

const DEFAULT_CAMPAIGN_PATH := "res://data/campaigns/campaign_meridian_arc.json"
const EXPECTED_SCHEMA_VERSION := 1

var schema_version: int = 0
var id: String = ""
var title: String = ""
var chapters: Array[Dictionary] = []


static func load_arc(path: String = DEFAULT_CAMPAIGN_PATH) -> CampaignArcSpec:
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return null
	var d := parser.data as Dictionary
	var arc := CampaignArcSpec.new()
	arc.schema_version = int(d.get("schema_version", 0))
	arc.id = str(d.get("id", "")).strip_edges()
	arc.title = str(d.get("title", "")).strip_edges()
	var chs: Variant = d.get("chapters", [])
	if chs is Array:
		for ch: Variant in chs as Array:
			if ch is Dictionary:
				arc.chapters.append((ch as Dictionary).duplicate(true))
	return arc


func validate_against(db: MissionDatabase) -> Array[String]:
	var errs: Array[String] = []
	if schema_version != EXPECTED_SCHEMA_VERSION:
		errs.append("CampaignArc '%s' invalid schema_version %d" % [id, schema_version])
	if id.is_empty() or chapters.is_empty():
		errs.append("CampaignArc '%s' requires id and at least one chapter" % id)
	for ch: Dictionary in chapters:
		var mid: String = str(ch.get("mission_id", ""))
		if db == null or db.get_mission(mid) == null:
			errs.append("CampaignArc '%s' references missing mission '%s'" % [id, mid])
	return errs


func get_unlocked_missions(completed_mission_ids: PackedStringArray) -> PackedStringArray:
	var unlocked := PackedStringArray()
	for ch: Dictionary in chapters:
		var mid: String = str(ch.get("mission_id", ""))
		var req: String = str(ch.get("required_previous", ""))
		if req.is_empty() or (req in completed_mission_ids):
			unlocked.append(mid)
	return unlocked
