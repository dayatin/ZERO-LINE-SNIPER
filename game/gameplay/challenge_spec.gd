class_name ChallengeSpec
extends Resource

## Data-Driven Proving Ground Challenge Specification (Stage 9.2).
## Parses schema_version: 1 drill configurations defining target sequence, par time,
## ammunition limit, and Gold/Silver/Bronze extreme-spread MOA thresholds.

const DEFAULT_DRILLS_PATH := "res://data/challenges/proving_ground_drills.json"

var id: String = ""
var title: String = ""
var description: String = ""
var mode: String = "cold_bore"
var target_sequence: PackedStringArray = PackedStringArray()
var max_ammo: int = 1
var par_time_s: float = 20.0
var gold_moa: float = 1.5
var silver_moa: float = 3.0
var bronze_moa: float = 5.0


static func from_dict(d: Dictionary) -> ChallengeSpec:
	var c := ChallengeSpec.new()
	c.id = str(d.get("id", "")).strip_edges()
	c.title = str(d.get("title", c.id)).strip_edges()
	c.description = str(d.get("description", "")).strip_edges()
	c.mode = str(d.get("mode", "cold_bore")).strip_edges()
	for t: Variant in d.get("target_sequence", []):
		c.target_sequence.append(str(t))
	c.max_ammo = maxi(int(d.get("max_ammo", 1)), c.target_sequence.size())
	c.par_time_s = maxf(float(d.get("par_time_s", 20.0)), 3.0)
	c.gold_moa = maxf(float(d.get("gold_moa", 1.5)), 0.1)
	c.silver_moa = maxf(float(d.get("silver_moa", 3.0)), c.gold_moa)
	c.bronze_moa = maxf(float(d.get("bronze_moa", 5.0)), c.silver_moa)
	return c


static func load_drills(path: String = DEFAULT_DRILLS_PATH) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return out
	var root := parser.data as Dictionary
	if int(root.get("schema_version", 0)) != 1:
		return out
	for item: Variant in root.get("drills", []):
		if item is Dictionary:
			var spec := from_dict(item as Dictionary)
			if not spec.id.is_empty():
				out[spec.id] = spec
	return out
