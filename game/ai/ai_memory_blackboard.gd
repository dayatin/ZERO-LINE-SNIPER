class_name AiMemoryBlackboard
extends RefCounted

## Non-Omniscient Decaying Episodic Memory & Threat Blackboard (Stage 5.3 / GDD §3.4).
## Stores last-known player beliefs, acoustic sectors, discovered forensic clues,
## suppression pressure, and morale without instant X-ray target tracking.

const MEMORY_EXPIRY_S := 75.0
const SEARCH_EXPIRY_S := 45.0

var last_known_player_pos: Vector3 = Vector3.ZERO
var has_known_player_pos: bool = false
var belief_confidence: float = 0.0 # Decays to 0 when sniper stays hidden
var time_since_contact_s: float = 999.0

var investigate_target: Vector3 = Vector3.ZERO
var has_investigate_target: bool = false
var last_bearing_cone_deg: float = 90.0

var suspicion: float = 0.0 # [0..1]
var suppression_level: float = 0.0 # [0..1]
var morale: float = 1.0 # [0..1]

var heard_shots: Array[Dictionary] = []
var discovered_traces: Array[Dictionary] = []
var missing_allies: Array[String] = []


func reset() -> void:
	last_known_player_pos = Vector3.ZERO
	has_known_player_pos = false
	belief_confidence = 0.0
	time_since_contact_s = 999.0
	investigate_target = Vector3.ZERO
	has_investigate_target = false
	last_bearing_cone_deg = 90.0
	suspicion = 0.0
	suppression_level = 0.0
	morale = 1.0
	heard_shots.clear()
	discovered_traces.clear()
	missing_allies.clear()


func record_visual_contact(pos: Vector3, awareness: float, glint: bool = false) -> void:
	last_known_player_pos = pos
	has_known_player_pos = true
	investigate_target = pos
	has_investigate_target = true
	time_since_contact_s = 0.0
	belief_confidence = maxf(belief_confidence, clampf(awareness, 0.35, 1.0))
	last_bearing_cone_deg = 4.0 if not glint else 12.0
	suspicion = maxf(suspicion, clampf(awareness, 0.30, 1.0))


func record_acoustic_stimulus(ev: Dictionary) -> void:
	var kind: String = str(ev.get("kind", ""))
	var origin: Vector3 = ev.get("origin", Vector3.ZERO)
	var cone_deg: float = float(ev.get("bearing_cone_deg", 45.0))
	var suppressed: bool = bool(ev.get("suppressed", false))

	heard_shots.append({
		"kind": kind,
		"origin": origin,
		"cone_deg": cone_deg,
		"age_s": 0.0,
	})
	if heard_shots.size() > 16:
		heard_shots.remove_at(0)

	investigate_target = origin
	has_investigate_target = true
	last_bearing_cone_deg = cone_deg
	time_since_contact_s = 0.0

	if kind == "supersonic_crack":
		suspicion = clampf(suspicion + 0.55, 0.0, 1.0)
		suppression_level = clampf(suppression_level + 0.45, 0.0, 1.0)
		morale = maxf(morale - 0.08, 0.0)
	elif kind == "muzzle_report":
		if not suppressed:
			last_known_player_pos = origin
			has_known_player_pos = true
			belief_confidence = maxf(belief_confidence, clampf(1.0 - cone_deg / 90.0, 0.40, 0.95))
			suspicion = clampf(suspicion + 0.75, 0.0, 1.0)
			suppression_level = clampf(suppression_level + 0.30, 0.0, 1.0)
		else:
			suspicion = clampf(suspicion + 0.42, 0.0, 1.0)
	elif kind == "wildlife_alarm":
		suspicion = clampf(suspicion + 0.38, 0.0, 1.0)
	elif kind == "decoy_lure":
		suspicion = clampf(suspicion + 0.56, 0.0, 1.0)
	elif kind == "tripwire_blast":
		suspicion = clampf(suspicion + 0.85, 0.0, 1.0)
		suppression_level = clampf(suppression_level + 0.35, 0.0, 1.0)
		morale = maxf(morale - 0.12, 0.0)
	elif kind == "footstep":
		suspicion = clampf(suspicion + 0.50, 0.0, 1.0)
	elif kind == "drone_noise":
		suspicion = clampf(suspicion + 0.48, 0.0, 1.0)


func record_forensic_trace(trace_info: Dictionary) -> void:
	discovered_traces.append(trace_info.duplicate(true))
	if discovered_traces.size() > 24:
		discovered_traces.remove_at(0)
	var tgt: Vector3 = trace_info.get("inferred_target", trace_info.get("world_pos", investigate_target))
	investigate_target = tgt
	has_investigate_target = true
	time_since_contact_s = 0.0
	var boost: float = float(trace_info.get("suspicion_boost", 0.62))
	var morale_hit: float = float(trace_info.get("morale_hit", 0.12))
	suspicion = clampf(suspicion + boost, 0.0, 1.0)
	if str(trace_info.get("clue_kind", trace_info.get("trace_type", ""))) == "brass_casing":
		last_known_player_pos = trace_info.get("world_pos", tgt)
		has_known_player_pos = true
		belief_confidence = maxf(belief_confidence, 0.65)
	morale = maxf(morale - morale_hit, 0.0)


func record_body_discovered(ally_id: String, body_pos: Vector3, shock_penalty: float = 0.32) -> bool:
	var already_seen: bool = ally_id in missing_allies
	if not already_seen:
		missing_allies.append(ally_id)
		morale = maxf(morale - shock_penalty, 0.0)
	investigate_target = body_pos
	has_investigate_target = true
	time_since_contact_s = 0.0
	suspicion = clampf(suspicion + 0.85, 0.0, 1.0)
	return not already_seen


func record_missing_ally(ally_id: String, last_pos: Vector3) -> void:
	if not (ally_id in missing_allies):
		missing_allies.append(ally_id)
		morale = maxf(morale - 0.28, 0.0)
	investigate_target = last_pos
	has_investigate_target = true
	suspicion = clampf(suspicion + 0.70, 0.0, 1.0)


func step_morale_recovery(delta_s: float, has_active_officer_rally: bool, in_immediate_danger: bool) -> void:
	if in_immediate_danger or suppression_level >= 0.45:
		return
	if time_since_contact_s < 4.0 and not has_active_officer_rally:
		return
	var rate: float = 0.035 * (2.4 if has_active_officer_rally else 1.0)
	morale = minf(morale + delta_s * rate, 1.0)


func step_decay(delta_s: float) -> void:
	time_since_contact_s += delta_s
	suppression_level = maxf(suppression_level - delta_s * 0.14, 0.0)

	# Memory confidence cools smoothly when sniper breaks contact or relocates quietly
	if time_since_contact_s > 4.0:
		belief_confidence = maxf(belief_confidence - delta_s * (1.0 / SEARCH_EXPIRY_S), 0.0)
		suspicion = maxf(suspicion - delta_s * 0.045, 0.0)

	if time_since_contact_s >= MEMORY_EXPIRY_S:
		has_known_player_pos = false
		has_investigate_target = false
		belief_confidence = 0.0

	var i: int = heard_shots.size() - 1
	while i >= 0:
		heard_shots[i]["age_s"] = float(heard_shots[i]["age_s"]) + delta_s
		if float(heard_shots[i]["age_s"]) >= MEMORY_EXPIRY_S:
			heard_shots.remove_at(i)
		i -= 1
