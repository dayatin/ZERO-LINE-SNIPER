extends RefCounted

## Unit tests for Stage 9.4: AsyncGhostChallengeSync SHA-256 integrity checks,
## tamper rejection, rival comparison leaderboard, and SpotterCoopRelay ballistic callouts.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Signed packet export/import vs tamper & plausibility rejection
	var sync := AsyncGhostChallengeSync.new()
	var summary := {
		"drill_id": "drill_cold_bore_300m",
		"medal": "GOLD",
		"score": 942.5,
		"spread_moa": 0.85,
		"elapsed_s": 6.2,
		"hits": 1,
	}
	var pkt_json: String = sync.export_ghost_packet("GhostRival", summary, [])
	var imp_ok: Dictionary = sync.verify_and_import_packet(pkt_json)
	var tampered: String = pkt_json.replace("942.5", "1999.0")
	var imp_bad: Dictionary = sync.verify_and_import_packet(tampered)
	var cmp: Dictionary = sync.compare_against_top_rival("drill_cold_bore_300m", {"score": 980.0})

	if (
		bool(imp_ok.get("ok", false))
		and not bool(imp_bad.get("ok", true))
		and str(imp_bad.get("reason", "")) == "checksum_mismatch"
		and bool(cmp.get("has_rival", false))
		and bool(cmp.get("beats_rival", false))
	):
		passed += 1
	else:
		failed += 1
		errors.append("AsyncGhostChallengeSync signed packet verification or tamper detection failed")

	# 2. SpotterCoopRelay range/wind MIL callout
	var solver := BallisticsSolver.new()
	solver.wind_field.base_wind_mps = Vector3(5.0, 0.0, 0.0)
	var wdb := WeaponDatabase.new(); wdb.load_all()
	var spot := SpotterCoopRelay.new()
	var res: Dictionary = spot.request_range_wind_callout(Vector3.ZERO, Vector3(0.0, 0.0, -300.0), solver, wdb.get_ammo("762_match"))
	spot.free()

	if float(res.get("elev_mil", 0.0)) > 0.8 and absf(float(res.get("wind_mil", 0.0))) > 0.1 and float(res.get("range_m", 0.0)) > 299.0:
		passed += 1
	else:
		failed += 1
		errors.append("SpotterCoopRelay RK4 elevation/wind MIL calculation failed")

	return {"passed": passed, "failed": failed, "errors": errors}
