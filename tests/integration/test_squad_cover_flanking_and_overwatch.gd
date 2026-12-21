extends RefCounted

## Subphase P28.4 Integration Suite — Cover-Scored Flanking, Bounding Overwatch & Smoke Pushes.
## Verifies:
##   1. TacticalCoverGraph.find_flank_cover() selects threat-shielded laterally offset cover nodes.
##   2. SquadCoordinator.coordinate_bounding_overwatch() splits squad into Base-of-Fire (SUPPRESS/OVERWATCH)
##      and non-overlapping cover-reserved FLANK maneuver units.
##   3. SquadCoordinator.rotate_bounding_roles() alternates suppressors and flankers cleanly.
##   4. When no shielded flank cover is available, SquadCoordinator deploys tactical smoke along exposed advance lane.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var threat_pos := Vector3(0.0, 0.0, 0.0)
	var cg := TacticalCoverGraph.new()
	host.add_child(cg)
	# Add two threat-shielded flank cover nodes facing +Z toward threat at origin (agents at z=-40)
	cg.add_cover_node(Vector3(-14.0, 0.0, -28.0), Vector3(0.0, 0.0, 1.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "left_flank")
	cg.add_cover_node(Vector3(14.0, 0.0, -28.0), Vector3(0.0, 0.0, 1.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "right_flank")
	# Add an exposed node facing away from threat (must be rejected)
	cg.add_cover_node(Vector3(0.0, 0.0, -30.0), Vector3(0.0, 0.0, -1.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "exposed_back")

	var sq := SquadCoordinator.new()
	sq.auto_listen_world_events = false
	host.add_child(sq)

	var agents: Array[TacticalNpcAgent] = []
	for i: int in range(4):
		var ag := TacticalNpcAgent.new()
		ag.npc_id = "sq_rifle_%d" % i
		ag.numeric_id = 500 + i
		ag.position = Vector3(-6.0 + float(i) * 4.0, 0.0, -40.0)
		host.add_child(ag)
		sq.register_member(ag, SquadCoordinator.Role.PATROL, "alpha")
		agents.append(ag)

	# 1. Bounding overwatch phase 0: 2 suppressors, 2 flankers reserving 2 distinct shielded cover nodes
	var res0: Dictionary = sq.coordinate_bounding_overwatch(threat_pos, cg, true)
	var sup0: Array = res0.get("suppressors", [])
	var flk0: Array = res0.get("flankers", [])
	_check(sup0.size() == 2 and flk0.size() == 2, "4-man squad splits evenly into 2 suppressors and 2 flankers")
	_check(int(res0.get("cover_reserved_count", 0)) == 2, "Both flankers reserve distinct threat-shielded flank cover nodes")
	_check(not bool(res0.get("smoke_deployed", true)), "No emergency smoke needed when flank cover is available")
	_check(agents[1].tactical_goal_pos != agents[3].tactical_goal_pos, "Flankers receive non-overlapping cover positions")

	# 2. Rotate bounding roles -> previous suppressors become flankers & vice versa
	cg.release_npc_reservations(agents[1].numeric_id)
	cg.release_npc_reservations(agents[3].numeric_id)
	var res1: Dictionary = sq.rotate_bounding_roles(threat_pos, cg)
	var flk1: Array = res1.get("flankers", [])
	_check(agents[0].npc_id in flk1 and agents[2].npc_id in flk1, "rotate_bounding_roles alternates suppressors into flankers")
	_check(int(res1.get("bounding_phase", 0)) == 1, "Bounding phase toggled cleanly to 1")

	# 3. Exposed lane with empty cover graph -> triggers tactical smoke deployment
	var empty_cg := TacticalCoverGraph.new()
	host.add_child(empty_cg)
	var res_smoke: Dictionary = sq.coordinate_bounding_overwatch(threat_pos, empty_cg, true)
	_check(bool(res_smoke.get("smoke_deployed", false)) and sq.active_smokes.size() >= 1, "Exposed flank advance automatically deploys tactical smoke screen")

	for ag: TacticalNpcAgent in agents:
		ag.queue_free()
	empty_cg.queue_free()
	cg.queue_free()
	sq.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
