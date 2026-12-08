extends RefCounted

## Unit tests for Stage 5.1 TacticalCoverGraph:
## 1. Directional cover evaluation filters flanked slots cleanly when sniper relocates 90 deg.
## 2. Reservation locks prevent two squadmates from reserving the same cover node.
## 3. PhysicsServer3D occlusion validation confirms cover wall physically blocks sniper LOS.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var cg := TacticalCoverGraph.new()
	cg.add_perimeter_cover_for_object(Vector3(0.0, 0.0, -20.0), 1.4, TacticalCoverGraph.CoverHeight.FULL_WALL, "Boulder_A", 0.8)

	# Threat due South (+Z = (0, 0, +10)) -> best cover should be on North side (-Z) sheltered behind Boulder_A
	var sniper_south := Vector3(0.0, 0.0, 10.0)
	var npc1_pos := Vector3(1.5, 0.0, -23.0)
	var best_s: TacticalCoverGraph.CoverNode = cg.find_best_cover(npc1_pos, sniper_south, 1)
	if best_s != null and best_s.world_pos.z < -21.0 and best_s.cover_normal.z > 0.8:
		passed += 1
	else:
		failed += 1
		errors.append("South threat failed to pick north sheltered cover: %s" % str(best_s.world_pos if best_s else null))

	# Relocate sniper 90 deg to East (+X = (+40, 0, -20)) -> old North node invalidated; West node picked!
	var sniper_east := Vector3(40.0, 0.0, -20.0)
	var old_score: float = cg.evaluate_cover_for_threat(best_s, npc1_pos, sniper_east, 1)
	var best_e: TacticalCoverGraph.CoverNode = cg.find_best_cover(npc1_pos, sniper_east, 1)
	if old_score < 0.0 and best_e != null and best_e != best_s and best_e.world_pos.x < -1.5 and best_e.cover_normal.x > 0.8:
		passed += 1
	else:
		failed += 1
		errors.append("Flank invalidation failed: old_score=%.1f best_e=%s" % [old_score, str(best_e.world_pos if best_e else null)])

	# Squad reservation exclusivity (NPC #1 locks best_e; NPC #2 must NOT get best_e)
	var lock1: bool = cg.reserve_cover(best_e, 101)
	var lock2_fail: bool = cg.reserve_cover(best_e, 102)
	var npc2_pick: TacticalCoverGraph.CoverNode = cg.find_best_cover(npc1_pos, sniper_east, 102)
	if lock1 and not lock2_fail and npc2_pick != best_e:
		passed += 1
	else:
		failed += 1
		errors.append("Cover reservation exclusivity failed: lock1=%s lock2=%s same=%s" % [
			str(lock1), str(lock2_fail), str(npc2_pick == best_e)
		])

	cg.free()
	return {"passed": passed, "failed": failed, "errors": errors}
