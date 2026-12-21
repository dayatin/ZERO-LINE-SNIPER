extends RefCounted

## Integration tests for Subphase P32.5:
## Verifies MissionPlanningOverlay phase/branch/vantage intel summary and
## MissionDebriefOverlay tiered medals, credits, and career KPI readout.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var plan := MissionPlanningOverlay.new()
	if host != null:
		host.add_child(plan)
	plan.set_tactical_intel_summary(3, 2, ["North Ridge", "Radio Tower"])
	var pt: String = plan.get_tactical_intel_text()
	if "Phases: 3" in pt and "Branches: 2" in pt and "North Ridge" in pt:
		passed += 1
	else:
		failed += 1
		errors.append("MissionPlanningOverlay tactical intel mismatch: '%s'" % pt)

	var deb := MissionDebriefOverlay.new()
	if host != null:
		host.add_child(deb)
	deb.show_outcome({
		"mission_id": "op_iron_blizzard",
		"state": "COMPLETED",
		"grade": "S",
		"elapsed_s": 212.5,
		"shots_fired": 6,
		"headshots": 5,
		"combat_alerts": 0,
		"ghost_bonus": true,
		"xp_earned": 450,
		"credits_earned": 320,
		"medals_earned": ["GOLD_MARKSMAN", "PLATINUM_GHOST"],
		"career_kpis": {"accuracy_pct": 91.2, "longest_kill_m": 468.0},
	})
	var ct: String = deb.get_career_text()
	if "GOLD_MARKSMAN" in ct and "PLATINUM_GHOST" in ct and "Credits: +320" in ct and "91.2%" in ct and "468 m" in ct:
		passed += 1
	else:
		failed += 1
		errors.append("MissionDebriefOverlay medals/credits/KPI mismatch: '%s'" % ct)

	if host != null:
		plan.queue_free()
		deb.queue_free()
		await host.get_tree().process_frame
	else:
		plan.free()
		deb.free()

	return {"passed": passed, "failed": failed, "errors": errors}
