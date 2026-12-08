class_name ProgressionManager
extends RefCounted

## Player Career XP, Operator Rank, Equipment Unlocks & Medal Progression (Stage 6.4).
## Evaluates versioned unlock_catalog.json gates strictly from completed mission outcomes.

const DEFAULT_CATALOG_PATH := "res://data/progression/unlock_catalog.json"
const XP_PER_RANK := 250

var xp: int = 0
var rank: int = 1
var missions_completed: int = 0
var ghost_missions: int = 0
var headshots_total: int = 0
var completed_mission_ids: PackedStringArray = PackedStringArray()
var best_grades: Dictionary = {}
var unlocked_items: Dictionary = {}
var catalog_entries: Array[Dictionary] = []


func _init(catalog_path: String = DEFAULT_CATALOG_PATH) -> void:
	load_catalog(catalog_path)


func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	catalog_entries.clear()
	unlocked_items.clear()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	for item: Variant in d.get("entries", []):
		if item is Dictionary:
			var ed := (item as Dictionary).duplicate(true)
			catalog_entries.append(ed)
			if bool(ed.get("unlocked_by_default", false)):
				unlocked_items[str(ed.get("item_id", ""))] = true
	return not catalog_entries.is_empty()


func is_unlocked(item_id: String) -> bool:
	return bool(unlocked_items.get(item_id, false))


func record_mission_outcome(outcome: Dictionary, regional_flags: PackedStringArray = PackedStringArray()) -> Dictionary:
	var st: String = str(outcome.get("status", ""))
	if st != "COMPLETED":
		return {"xp_earned": 0, "new_rank": rank, "newly_unlocked": []}

	var mid: String = str(outcome.get("mission_id", ""))
	var grade: String = str(outcome.get("grade", "B"))
	var sec_done: int = int(outcome.get("secondary_completed", 0))
	var hs: int = int(outcome.get("headshots", 0))
	var ghost: bool = bool(outcome.get("stealth_ghost", false))

	var grade_bonus: int = 200 if grade == "S" else (120 if grade == "A" else 60)
	var earned: int = 200 + grade_bonus + sec_done * 50 + hs * 20 + (100 if ghost else 0)
	xp += earned
	rank = 1 + int(xp / XP_PER_RANK)
	missions_completed += 1
	headshots_total += hs
	if ghost:
		ghost_missions += 1
	if not mid.is_empty() and not (mid in completed_mission_ids):
		completed_mission_ids.append(mid)
	best_grades[mid] = _higher_grade(str(best_grades.get(mid, "")), grade)

	var newly_unlocked: PackedStringArray = evaluate_unlocks(regional_flags)
	if EventBus != null:
		EventBus.progression_updated.emit(xp, rank, unlocked_items.size())
	return {"xp_earned": earned, "new_rank": rank, "newly_unlocked": newly_unlocked}


func evaluate_unlocks(regional_flags: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var added := PackedStringArray()
	for entry: Dictionary in catalog_entries:
		var item_id: String = str(entry.get("item_id", ""))
		if item_id.is_empty() or unlocked_items.has(item_id):
			continue
		var qualifies: bool = false
		if entry.has("min_xp") and xp >= int(entry["min_xp"]):
			qualifies = true
		if entry.has("min_rank") and rank >= int(entry["min_rank"]):
			qualifies = true
		if entry.has("min_ghost_missions") and ghost_missions >= int(entry["min_ghost_missions"]):
			qualifies = true
		if entry.has("min_headshots") and headshots_total >= int(entry["min_headshots"]):
			qualifies = true
		if entry.has("requires_flag"):
			var req_f: String = str(entry["requires_flag"])
			if req_f in regional_flags:
				qualifies = true
		if qualifies:
			unlocked_items[item_id] = true
			added.append(item_id)
	return added


func to_dict() -> Dictionary:
	var unlocked_list: Array[String] = []
	for k: Variant in unlocked_items.keys():
		if bool(unlocked_items[k]):
			unlocked_list.append(str(k))
	unlocked_list.sort()
	var completed_arr: Array[String] = []
	for m: String in completed_mission_ids:
		completed_arr.append(m)
	return {
		"xp": xp,
		"rank": rank,
		"missions_completed": missions_completed,
		"ghost_missions": ghost_missions,
		"headshots_total": headshots_total,
		"completed_mission_ids": completed_arr,
		"best_grades": best_grades.duplicate(true),
		"unlocked_items": unlocked_list,
	}


func from_dict(d: Dictionary) -> void:
	xp = int(d.get("xp", 0))
	rank = maxi(int(d.get("rank", 1)), 1)
	missions_completed = int(d.get("missions_completed", 0))
	ghost_missions = int(d.get("ghost_missions", 0))
	headshots_total = int(d.get("headshots_total", 0))
	completed_mission_ids = PackedStringArray()
	for m: Variant in d.get("completed_mission_ids", []):
		completed_mission_ids.append(str(m))
	best_grades = (d.get("best_grades", {}) as Dictionary).duplicate(true)
	unlocked_items.clear()
	for ed: Dictionary in catalog_entries:
		if bool(ed.get("unlocked_by_default", false)):
			unlocked_items[str(ed.get("item_id", ""))] = true
	for u: Variant in d.get("unlocked_items", []):
		unlocked_items[str(u)] = true


static func _higher_grade(prev_g: String, new_g: String) -> String:
	const ORDER := {"": 0, "F": 1, "C": 2, "B": 3, "A": 4, "S": 5}
	return new_g if int(ORDER.get(new_g, 0)) >= int(ORDER.get(prev_g, 0)) else prev_g
