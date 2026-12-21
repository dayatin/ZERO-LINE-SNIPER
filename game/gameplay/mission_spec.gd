class_name MissionSpec
extends Resource

## Data-Driven Mission Contract Schema (Stage 6.1 / ARCHITECTURE.md §5.2).
## Encapsulates schema_version: 1 validation, biome/weather schedule, spawn/exfil anchors,
## tactical loadouts, patrol squad definitions, and branching ObjectiveSpec entries.

const EXPECTED_SCHEMA_VERSION := 1
const SUPPORTED_SCHEMA_VERSIONS := [1, 2]
const VALID_BRANCH_TRIGGERS := [
	"on_combat_alert",
	"on_objective_completed",
	"on_objective_failed",
	"on_phase_entered",
]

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
var phases: Array[Dictionary] = []
var branches: Array[Dictionary] = []
var vantage_points: Array[Dictionary] = []
var checkpoints: Array[Dictionary] = []


static func _parse_vec3(raw: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if raw is Array and (raw as Array).size() == 3:
		var arr := raw as Array
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


static func _parse_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item: Variant in raw as Array:
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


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

	m.squad_spawns = _parse_dict_array(d.get("squad_spawns", []))
	m.phases = _parse_dict_array(d.get("phases", []))
	m.branches = _parse_dict_array(d.get("branches", []))
	m.vantage_points = _parse_dict_array(d.get("vantage_points", []))
	m.checkpoints = _parse_dict_array(d.get("checkpoints", []))

	var objs: Variant = d.get("objectives", [])
	if objs is Array:
		for o: Variant in objs as Array:
			if o is Dictionary:
				m.objectives.append(ObjectiveSpec.from_dict(o as Dictionary))
	return m


func validate() -> Array[String]:
	var errs: Array[String] = []
	if not (schema_version in SUPPORTED_SCHEMA_VERSIONS):
		errs.append("Mission '%s' unsupported schema_version %d (expected %s)" % [id, schema_version, str(SUPPORTED_SCHEMA_VERSIONS)])
	if id.is_empty():
		errs.append("Mission id must not be empty")
	if title.is_empty():
		errs.append("Mission '%s' title must not be empty" % id)
	if biome_id.is_empty():
		errs.append("Mission '%s' biome_id must not be empty" % id)
	if objectives.is_empty():
		errs.append("Mission '%s' must define at least one objective" % id)

	var phase_ids: Dictionary = {}
	for ph: Dictionary in phases:
		var pid: String = str(ph.get("id", "")).strip_edges()
		if pid.is_empty():
			errs.append("Mission '%s' phase entry missing id" % id)
		elif phase_ids.has(pid):
			errs.append("Mission '%s' duplicate phase id '%s'" % [id, pid])
		else:
			phase_ids[pid] = true

	var branch_ids: Dictionary = {}
	for br: Dictionary in branches:
		var bid: String = str(br.get("id", "")).strip_edges()
		var tkind: String = str(br.get("trigger_kind", "")).strip_edges().to_lower()
		if bid.is_empty():
			errs.append("Mission '%s' branch entry missing id" % id)
		elif branch_ids.has(bid):
			errs.append("Mission '%s' duplicate branch id '%s'" % [id, bid])
		else:
			branch_ids[bid] = true
		if not (tkind in VALID_BRANCH_TRIGGERS):
			errs.append("Mission '%s' branch '%s' invalid trigger_kind '%s'" % [id, bid, tkind])

	var vantage_ids: Dictionary = {}
	for vp: Dictionary in vantage_points:
		var vid: String = str(vp.get("id", "")).strip_edges()
		if vid.is_empty() or vantage_ids.has(vid):
			errs.append("Mission '%s' invalid or duplicate vantage_point id '%s'" % [id, vid])
		else:
			vantage_ids[vid] = true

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
		if not o.phase_id.is_empty() and not phase_ids.has(o.phase_id):
			errs.append("Mission '%s' objective '%s' references unknown phase_id '%s'" % [id, o.id, o.phase_id])
		if not o.branch_id.is_empty() and not branch_ids.has(o.branch_id):
			errs.append("Mission '%s' objective '%s' references unknown branch_id '%s'" % [id, o.id, o.branch_id])
	if primary_count == 0:
		errs.append("Mission '%s' requires at least one primary objective" % id)

	for o: ObjectiveSpec in objectives:
		for dep_id: String in o.unlocks_on_objectives:
			if not seen_ids.has(dep_id) or dep_id == o.id:
				errs.append("Mission '%s' objective '%s' invalid dependency '%s'" % [id, o.id, dep_id])

	for br: Dictionary in branches:
		var bid: String = str(br.get("id", "")).strip_edges()
		var cancels: Variant = br.get("cancel_objectives", [])
		if cancels is Array:
			for cid: Variant in cancels as Array:
				var c_str: String = str(cid).strip_edges()
				if not c_str.is_empty() and not seen_ids.has(c_str):
					errs.append("Mission '%s' branch '%s' cancels unknown objective '%s'" % [id, bid, c_str])

	var cp_ids: Dictionary = {}
	for cp: Dictionary in checkpoints:
		var cpid: String = str(cp.get("id", "")).strip_edges()
		if cpid.is_empty() or cp_ids.has(cpid):
			errs.append("Mission '%s' invalid or duplicate checkpoint id '%s'" % [id, cpid])
		else:
			cp_ids[cpid] = true
		var cp_phase: String = str(cp.get("phase_id", "")).strip_edges()
		if not cp_phase.is_empty() and not phase_ids.has(cp_phase):
			errs.append("Mission '%s' checkpoint '%s' references unknown phase_id '%s'" % [id, cpid, cp_phase])
		var cp_obj: String = str(cp.get("trigger_on_objective", "")).strip_edges()
		if not cp_obj.is_empty() and not seen_ids.has(cp_obj):
			errs.append("Mission '%s' checkpoint '%s' references unknown trigger_on_objective '%s'" % [id, cpid, cp_obj])
	return errs
