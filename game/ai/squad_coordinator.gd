class_name SquadCoordinator
extends Node3D

## Squad Coordination, Radio Relay Disruption, Bounding Overwatch, Flanking & Smoke AI (Stage 5.4).
## Couples GDD §3.4 squad behaviors: vocal callouts (<= 28m) vs radio relays (disrupted when
## radio operator or relay console is eliminated), casualty alerts, flanking, and smoke LOS cover.

enum Role {
	PATROL = 0,
	RADIO_OPERATOR = 1,
	COUNTER_SNIPER = 2,
}

const VOCAL_RADIUS_M := 28.0
const RADIO_RADIUS_M := 220.0

class SquadMemberEntry extends RefCounted:
	var agent: TacticalNpcAgent = null
	var role: Role = Role.PATROL
	var squad_id: String = "alpha"
	var alive_last_tick: bool = true

class SmokeCloud extends RefCounted:
	var origin: Vector3 = Vector3.ZERO
	var radius_m: float = 6.5
	var remaining_s: float = 16.0
	var visual_node: MeshInstance3D = null

var squad_id: String = "alpha"
var members: Array[SquadMemberEntry] = []
var active_smokes: Array[SmokeCloud] = []
var radio_relay_intact: bool = true
var casualties_discovered: int = 0
var orders_issued_count: int = 0

var _smoke_mesh: SphereMesh = null
var _smoke_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_smoke_res()


func _exit_tree() -> void:
	for s: SmokeCloud in active_smokes:
		if is_instance_valid(s.visual_node) and s.visual_node.get_parent() == null:
			s.visual_node.free()
	active_smokes.clear()


func _ensure_smoke_res() -> void:
	if _smoke_mesh != null:
		return
	_smoke_mesh = SphereMesh.new()
	_smoke_mesh.radius = 4.2
	_smoke_mesh.height = 5.0
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.albedo_color = Color(0.74, 0.76, 0.78, 0.42)
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.roughness = 0.95


func register_member(agent: TacticalNpcAgent, role: Role = Role.PATROL, p_squad_id: String = "alpha") -> void:
	if agent == null:
		return
	var entry := SquadMemberEntry.new()
	entry.agent = agent
	entry.role = role
	entry.squad_id = p_squad_id
	entry.alive_last_tick = not _is_agent_dead(agent)
	members.append(entry)


func is_radio_network_active(target_squad_id: String = "") -> bool:
	if not radio_relay_intact:
		return false
	for m: SquadMemberEntry in members:
		if not target_squad_id.is_empty() and m.squad_id != target_squad_id:
			continue
		if m.role == Role.RADIO_OPERATOR and is_instance_valid(m.agent) and not _is_agent_dead(m.agent):
			return true
	return false


func broadcast_threat_intel(source_agent: TacticalNpcAgent, threat_pos: Vector3, confidence: float = 0.85) -> int:
	if source_agent == null:
		return 0
	var src_pos: Vector3 = source_agent.position
	var radio_on: bool = is_radio_network_active()
	var reached: int = 0

	for m: SquadMemberEntry in members:
		var a: TacticalNpcAgent = m.agent
		if not is_instance_valid(a) or a == source_agent or _is_agent_dead(a):
			continue
		var dist: float = src_pos.distance_to(a.position)
		var can_hear_vocal: bool = dist <= VOCAL_RADIUS_M
		var can_hear_radio: bool = radio_on and dist <= RADIO_RADIUS_M
		if can_hear_vocal or can_hear_radio:
			a.memory.record_visual_contact(threat_pos, confidence, false)
			if a.fsm.current_state == AiCognitiveStateMachine.State.UNAWARE or a.fsm.current_state == AiCognitiveStateMachine.State.CURIOUS:
				a.fsm.force_state(AiCognitiveStateMachine.State.ALERTED_SEARCHING, "radio_alert" if can_hear_radio and not can_hear_vocal else "vocal_callout")
			reached += 1
	return reached


func check_casualties() -> int:
	var newly_found: int = 0
	for m: SquadMemberEntry in members:
		if not is_instance_valid(m.agent):
			continue
		var dead_now: bool = _is_agent_dead(m.agent)
		if m.alive_last_tick and dead_now:
			m.alive_last_tick = false
			casualties_discovered += 1
			newly_found += 1
			var dead_pos: Vector3 = m.agent.position
			var radio_on: bool = is_radio_network_active()
			for other: SquadMemberEntry in members:
				var oa: TacticalNpcAgent = other.agent
				if not is_instance_valid(oa) or oa == m.agent or _is_agent_dead(oa):
					continue
				if oa.position.distance_to(dead_pos) <= VOCAL_RADIUS_M or (radio_on and oa.position.distance_to(dead_pos) <= RADIO_RADIUS_M):
					oa.memory.record_missing_ally(m.agent.npc_id, dead_pos)
	return newly_found


func assign_squad_tactics(threat_pos: Vector3) -> Dictionary:
	var alive_flankers: Array[TacticalNpcAgent] = []
	var overwatch_count: int = 0
	var flank_count: int = 0

	for m: SquadMemberEntry in members:
		var a: TacticalNpcAgent = m.agent
		if not is_instance_valid(a) or _is_agent_dead(a):
			continue
		if m.role == Role.COUNTER_SNIPER:
			a.tactical_order = "OVERWATCH"
			overwatch_count += 1
			orders_issued_count += 1
			_emit_order(m.squad_id, "OVERWATCH", a.npc_id, threat_pos)
		else:
			alive_flankers.append(a)

	# Split riflemen/patrols between Suppressing Overwatch and Alternating Left/Right Flanks
	for idx: int in range(alive_flankers.size()):
		var ag: TacticalNpcAgent = alive_flankers[idx]
		if idx == 0 and overwatch_count == 0:
			ag.tactical_order = "SUPPRESS"
			ag.tactical_goal_pos = threat_pos
			ag.has_tactical_goal = false
			overwatch_count += 1
			orders_issued_count += 1
			_emit_order(squad_id, "SUPPRESS", ag.npc_id, threat_pos)
		else:
			var side_sign: float = -1.0 if (idx % 2 == 1) else 1.0
			var to_threat: Vector3 = Vector3(threat_pos.x - ag.position.x, 0.0, threat_pos.z - ag.position.z)
			var fwd: Vector3 = to_threat.normalized() if to_threat.length_squared() > 0.01 else Vector3.BACK
			var perp := Vector3(-fwd.z, 0.0, fwd.x)
			var flank_pt: Vector3 = threat_pos + perp * (22.0 * side_sign) - fwd * 14.0
			ag.tactical_order = "FLANK"
			ag.tactical_goal_pos = flank_pt
			ag.has_tactical_goal = true
			ag.set_move_target(flank_pt)
			flank_count += 1
			orders_issued_count += 1
			_emit_order(squad_id, "FLANK", ag.npc_id, flank_pt)

	return {"overwatch": overwatch_count, "flank": flank_count}


func deploy_smoke_screen(origin: Vector3, radius_m: float = 6.5, duration_s: float = 16.0) -> SmokeCloud:
	_ensure_smoke_res()
	var sc := SmokeCloud.new()
	sc.origin = origin
	sc.radius_m = maxf(radius_m, 2.0)
	sc.remaining_s = duration_s
	var mi := MeshInstance3D.new()
	mi.mesh = _smoke_mesh
	mi.material_override = _smoke_mat
	mi.position = origin + Vector3(0.0, 2.0, 0.0)
	mi.scale = Vector3.ONE * (sc.radius_m / 4.2)
	add_child(mi)
	sc.visual_node = mi
	active_smokes.append(sc)
	if EventBus != null:
		EventBus.smoke_screen_deployed.emit(origin, sc.radius_m)
	return sc


func step_coordinator(delta_s: float) -> void:
	check_casualties()
	var i: int = active_smokes.size() - 1
	while i >= 0:
		var sc: SmokeCloud = active_smokes[i]
		sc.remaining_s -= delta_s
		if sc.remaining_s <= 0.0:
			if is_instance_valid(sc.visual_node):
				sc.visual_node.queue_free()
			active_smokes.remove_at(i)
		i -= 1


func get_smoke_volumes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sc: SmokeCloud in active_smokes:
		out.append({"origin": sc.origin, "radius_m": sc.radius_m})
	return out


func _emit_order(sq_id: String, o_type: String, m_id: String, tgt: Vector3) -> void:
	if EventBus != null:
		EventBus.squad_order_issued.emit(sq_id, o_type, m_id, tgt)


static func _is_agent_dead(a: TacticalNpcAgent) -> bool:
	return a.visual_rig != null and a.visual_rig.damage_reactor.is_dead
