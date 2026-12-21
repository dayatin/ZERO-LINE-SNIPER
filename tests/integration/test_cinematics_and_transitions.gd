extends RefCounted

## Integration tests for Subphase P32.4:
## Verifies TransitionCinematicController FADE_IN/HOLD/FADE_OUT lifecycle,
## reduced-motion bypass, and establishing_subarctic_fortress.json schema validity.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var tcc := TransitionCinematicController.new()
	if host != null:
		host.add_child(tcc)
	tcc.begin_transition("OP IRON BLIZZARD", "SUB-ARCTIC TUNDRA — 21:00Z", 0.4, 0.5, 0.4)
	tcc.step_transition(0.2)
	var mid_in: Dictionary = tcc.get_state_snapshot()
	tcc.step_transition(0.3)
	var in_hold: Dictionary = tcc.get_state_snapshot()
	tcc.step_transition(0.6)
	var in_out: Dictionary = tcc.get_state_snapshot()
	tcc.step_transition(0.6)
	var done: Dictionary = tcc.get_state_snapshot()

	if (
		int(mid_in["phase"]) == int(TransitionCinematicController.Phase.FADE_IN)
		and float(mid_in["alpha"]) > 0.3
		and int(in_hold["phase"]) == int(TransitionCinematicController.Phase.HOLD)
		and int(in_out["phase"]) == int(TransitionCinematicController.Phase.FADE_OUT)
		and int(done["phase"]) == int(TransitionCinematicController.Phase.IDLE)
		and is_equal_approx(float(done["alpha"]), 0.0)
	):
		passed += 1
	else:
		failed += 1
		errors.append("TransitionCinematicController envelope mismatch: %s / %s / %s / %s" % [str(mid_in), str(in_hold), str(in_out), str(done)])

	# Reduced-motion bypass jumps immediately to IDLE with alpha 0
	tcc.reduced_motion = true
	tcc.begin_transition("EXFIL", "EXTRACTION READY", 0.5, 1.0, 0.5)
	if tcc.phase == TransitionCinematicController.Phase.IDLE and is_equal_approx(tcc.overlay_alpha, 0.0):
		passed += 1
	else:
		failed += 1
		errors.append("TransitionCinematicController reduced_motion bypass failed")

	if host != null:
		tcc.queue_free()
		await host.get_tree().process_frame
	else:
		tcc.free()

	# Chapter III establishing shot JSON parses cleanly with >= 2 shots
	var path := "res://data/cinematics/establishing_subarctic_fortress.json"
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and (parsed as Dictionary).get("shots", []).size() >= 2 and str((parsed as Dictionary).get("id", "")) == "establishing_subarctic_fortress":
			passed += 1
		else:
			failed += 1
			errors.append("establishing_subarctic_fortress.json schema invalid")
	else:
		failed += 1
		errors.append("Missing establishing_subarctic_fortress.json")

	return {"passed": passed, "failed": failed, "errors": errors}
