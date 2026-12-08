class_name ObjectiveSpec
extends Resource

## Typed Mission Objective Definition Schema (Stage 6.1).
## Parses and validates individual primary, secondary, bonus, and fail-condition objectives.

enum Kind {
	ELIMINATE_TARGET = 0,
	DESTROY_HITZONE = 1,
	INTERACT_OBJECT = 2,
	REACH_EXFIL = 3,
	STEALTH_GHOST = 4,
}

enum Priority {
	PRIMARY = 0,
	SECONDARY = 1,
	BONUS = 2,
	FAIL_IF_TRIGGERED = 3,
}

const KIND_MAP := {
	"eliminate_target": Kind.ELIMINATE_TARGET,
	"destroy_hitzone": Kind.DESTROY_HITZONE,
	"interact_object": Kind.INTERACT_OBJECT,
	"reach_exfil": Kind.REACH_EXFIL,
	"stealth_ghost": Kind.STEALTH_GHOST,
}

const PRIORITY_MAP := {
	"primary": Priority.PRIMARY,
	"secondary": Priority.SECONDARY,
	"bonus": Priority.BONUS,
	"fail_if_triggered": Priority.FAIL_IF_TRIGGERED,
}

var id: String = ""
var title: String = ""
var kind: Kind = Kind.INTERACT_OBJECT
var priority: Priority = Priority.PRIMARY
var target_key: String = ""
var required_count: int = 1
var require_headshot: bool = false
var zone_radius_m: float = 6.0
var world_pos: Vector3 = Vector3.ZERO
var unlocks_on_objectives: Array[String] = []
var consequence_flag: String = ""
var _raw_kind_valid: bool = false
var _raw_priority_valid: bool = false


static func from_dict(d: Dictionary) -> ObjectiveSpec:
	var spec := ObjectiveSpec.new()
	spec.id = str(d.get("id", "")).strip_edges()
	spec.title = str(d.get("title", "")).strip_edges()

	var kind_str: String = str(d.get("kind", "")).strip_edges().to_lower()
	spec._raw_kind_valid = KIND_MAP.has(kind_str)
	if spec._raw_kind_valid:
		spec.kind = KIND_MAP[kind_str]

	var prio_str: String = str(d.get("priority", "primary")).strip_edges().to_lower()
	spec._raw_priority_valid = PRIORITY_MAP.has(prio_str)
	if spec._raw_priority_valid:
		spec.priority = PRIORITY_MAP[prio_str]

	spec.target_key = str(d.get("target_key", "")).strip_edges()
	spec.required_count = maxi(int(d.get("required_count", 1)), 1)
	spec.require_headshot = bool(d.get("require_headshot", false))
	spec.zone_radius_m = maxf(float(d.get("zone_radius_m", 6.0)), 1.0)
	spec.consequence_flag = str(d.get("consequence_flag", "")).strip_edges()

	var wp: Variant = d.get("world_pos", null)
	if wp is Array and (wp as Array).size() == 3:
		var a := wp as Array
		spec.world_pos = Vector3(float(a[0]), float(a[1]), float(a[2]))

	var deps: Variant = d.get("unlocks_on_objectives", [])
	if deps is Array:
		for dep_id: Variant in deps as Array:
			var s_dep: String = str(dep_id).strip_edges()
			if not s_dep.is_empty():
				spec.unlocks_on_objectives.append(s_dep)
	return spec


func is_valid() -> bool:
	if id.is_empty() or title.is_empty() or not _raw_kind_valid or not _raw_priority_valid:
		return false
	if kind != Kind.REACH_EXFIL and target_key.is_empty():
		return false
	return true
