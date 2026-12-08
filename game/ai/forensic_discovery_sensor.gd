class_name ForensicDiscoverySensor
extends RefCounted

## Deduplicated Forensic Trace & Downed-Ally Discovery Sensor (Stage 5.5).
## Scans ForensicTraceManager slots (footprints, ejected brass casings, bullet scars)
## and nearby downed squadmates within weather-scaled detection range, extrapolating
## footprint trail direction and emitting typed alerts without per-frame re-triggers.

const BASE_SCAN_RADIUS_M := 11.0
const BODY_DISCOVERY_RADIUS_M := 16.0
const MAX_SEEN_CACHE := 128

var discovered_count: int = 0
var footprints_found: int = 0
var casings_found: int = 0
var scars_found: int = 0
var bodies_found: int = 0

var _seen_trace_keys: Dictionary = {}
var _seen_body_ids: Dictionary = {}
var _recent_footprints: Array[Vector3] = []


func reset() -> void:
	discovered_count = 0
	footprints_found = 0
	casings_found = 0
	scars_found = 0
	bodies_found = 0
	_seen_trace_keys.clear()
	_seen_body_ids.clear()
	_recent_footprints.clear()


func scan_environment(
	npc_pos: Vector3,
	npc_eye: Vector3,
	trace_mgr: ForensicTraceManager,
	peers: Array = [],
	self_agent: TacticalNpcAgent = null,
	visibility_factor: float = 1.0,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = []
) -> Array[Dictionary]:
	var findings: Array[Dictionary] = []
	var vis_scale: float = clampf(lerpf(0.45, 1.0, clampf(visibility_factor, 0.0, 1.0)), 0.45, 1.0)
	var trace_radius: float = BASE_SCAN_RADIUS_M * vis_scale
	var body_radius: float = BODY_DISCOVERY_RADIUS_M * vis_scale

	if trace_mgr != null:
		var nearby: Array[Dictionary] = trace_mgr.query_traces_near(npc_pos, trace_radius)
		for tr: Dictionary in nearby:
			var kind: String = str(tr.get("trace_type", ""))
			var wpos: Vector3 = tr.get("world_pos", Vector3.ZERO)
			var key: String = "%s_%d_%d_%d" % [kind, roundi(wpos.x * 2.0), roundi(wpos.y * 2.0), roundi(wpos.z * 2.0)]
			if _seen_trace_keys.has(key):
				continue
			if _seen_trace_keys.size() >= MAX_SEEN_CACHE:
				_seen_trace_keys.clear()
			_seen_trace_keys[key] = true

			var inferred_tgt: Vector3 = wpos
			var suspicion_boost: float = 0.55
			var morale_hit: float = 0.06
			if kind == "footprint":
				footprints_found += 1
				_recent_footprints.append(wpos)
				if _recent_footprints.size() > 8:
					_recent_footprints.remove_at(0)
				if _recent_footprints.size() >= 2:
					var p0: Vector3 = _recent_footprints[_recent_footprints.size() - 2]
					var step_dir := Vector3(wpos.x - p0.x, 0.0, wpos.z - p0.z)
					if step_dir.length_squared() > 0.04:
						inferred_tgt = wpos + step_dir.normalized() * 10.0
				suspicion_boost = 0.52
				morale_hit = 0.05
			elif kind == "brass_casing":
				casings_found += 1
				suspicion_boost = 0.78
				morale_hit = 0.11
			elif kind == "bullet_scar":
				scars_found += 1
				suspicion_boost = 0.64
				morale_hit = 0.08

			discovered_count += 1
			var finding := {
				"clue_kind": kind,
				"world_pos": wpos,
				"inferred_target": inferred_tgt,
				"suspicion_boost": suspicion_boost,
				"morale_hit": morale_hit,
				"surface_material": str(tr.get("surface_material", "")),
			}
			findings.append(finding)
			if EventBus != null and self_agent != null:
				EventBus.ai_forensic_discovered.emit(self_agent.npc_id, kind, wpos, inferred_tgt)

	for peer_item: Variant in peers:
		var other: TacticalNpcAgent = peer_item as TacticalNpcAgent
		if other == null or not is_instance_valid(other) or other == self_agent:
			continue
		if other.visual_rig == null or not other.visual_rig.damage_reactor.is_dead:
			continue
		if _seen_body_ids.has(other.npc_id):
			continue
		var body_pos: Vector3 = other.global_position if other.is_inside_tree() else other.position
		if npc_pos.distance_to(body_pos) > body_radius:
			continue
		if space_state != null:
			var q := PhysicsRayQueryParameters3D.create(npc_eye, body_pos + Vector3(0.0, 0.35, 0.0))
			q.exclude = exclude_rids
			var hit: Dictionary = space_state.intersect_ray(q)
			if not hit.is_empty():
				var hp: Vector3 = hit.get("position", body_pos)
				if hp.distance_to(body_pos + Vector3(0.0, 0.35, 0.0)) > 1.2:
					continue

		_seen_body_ids[other.npc_id] = true
		bodies_found += 1
		discovered_count += 1
		var b_finding := {
			"clue_kind": "downed_ally",
			"ally_id": other.npc_id,
			"world_pos": body_pos,
			"inferred_target": body_pos,
			"suspicion_boost": 0.90,
			"morale_hit": 0.32,
		}
		findings.append(b_finding)
		if EventBus != null and self_agent != null:
			EventBus.ai_forensic_discovered.emit(self_agent.npc_id, "downed_ally", body_pos, body_pos)

	return findings
