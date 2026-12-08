class_name AsyncGhostChallengeSync
extends RefCounted

## Offline-Safe Asynchronous Challenge Ghost Packet Exporter, Integrity Verifier & Leaderboard (Stage 9.4, ADR-008).
## Exchanges portable SHA-256 verified JSON ghost runs (score, MOA spread, elapsed time,
## RK4 shot breadcrumbs, and spotter notes) without external servers or opening network ports.

const MAX_PACKET_BYTES := 65536

var rival_benchmarks: Dictionary = {} # drill_id -> Array[Dictionary]


func _canonical_digest_str(p: Dictionary) -> String:
	return "%s|%s|%s|%.1f|%.2f|%.2f|%d|%d" % [
		str(p.get("callsign", "")),
		str(p.get("drill_id", "")),
		str(p.get("medal", "")),
		float(p.get("score", 0.0)),
		float(p.get("spread_moa", 0.0)),
		float(p.get("elapsed_s", 0.0)),
		int(p.get("hits", 0)),
		int(p.get("spotter_notes_count", 0)),
	]


func _compute_sha256(canonical_str: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(canonical_str.to_utf8_buffer())
	return ctx.finish().hex_encode()


func export_ghost_packet(
	callsign: String,
	drill_summary: Dictionary,
	spotter_callouts: Array[Dictionary] = []
) -> String:
	var safe_callsign: String = callsign.strip_edges().substr(0, 24)
	if safe_callsign.is_empty():
		safe_callsign = "GhostOperator"
	var payload := {
		"callsign": safe_callsign,
		"drill_id": str(drill_summary.get("drill_id", "")),
		"medal": str(drill_summary.get("medal", "PASS")),
		"score": snappedf(float(drill_summary.get("score", 0.0)), 0.1),
		"spread_moa": snappedf(float(drill_summary.get("spread_moa", 0.0)), 0.02),
		"elapsed_s": snappedf(float(drill_summary.get("elapsed_s", 0.0)), 0.05),
		"hits": int(drill_summary.get("hits", 0)),
		"spotter_notes_count": spotter_callouts.size(),
	}
	var envelope := {
		"schema_version": 1,
		"packet_type": "zero_line_async_ghost",
		"sha256": _compute_sha256(_canonical_digest_str(payload)),
		"payload": payload,
	}
	return JSON.stringify(envelope, "  ")


func verify_and_import_packet(raw_json: String) -> Dictionary:
	if raw_json.length() > MAX_PACKET_BYTES:
		return {"ok": false, "reason": "packet_too_large"}
	var parser := JSON.new()
	if parser.parse(raw_json) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "malformed_json"}
	var env := parser.data as Dictionary
	if int(env.get("schema_version", 0)) != 1 or str(env.get("packet_type", "")) != "zero_line_async_ghost":
		return {"ok": false, "reason": "unsupported_schema"}
	if not (env.get("payload", null) is Dictionary):
		return {"ok": false, "reason": "missing_payload"}

	var p := env["payload"] as Dictionary
	var expected_sig: String = _compute_sha256(_canonical_digest_str(p))
	if str(env.get("sha256", "")) != expected_sig:
		return {"ok": false, "reason": "checksum_mismatch"}

	var drill_id: String = str(p.get("drill_id", "")).strip_edges()
	var score: float = float(p.get("score", -1.0))
	var spread_moa: float = float(p.get("spread_moa", -1.0))
	var elapsed_s: float = float(p.get("elapsed_s", -1.0))
	if drill_id.is_empty() or score < 0.0 or score > 2500.0 or spread_moa < 0.0 or elapsed_s < 0.0:
		return {"ok": false, "reason": "plausibility_check_failed"}

	if not rival_benchmarks.has(drill_id):
		rival_benchmarks[drill_id] = []
	var arr := rival_benchmarks[drill_id] as Array
	arr.append(p.duplicate(true))
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return {"ok": true, "entry": p.duplicate(true)}


func get_top_rival(drill_id: String) -> Dictionary:
	var arr: Array = rival_benchmarks.get(drill_id, []) as Array
	if arr.is_empty():
		return {}
	return (arr[0] as Dictionary).duplicate(true)


func compare_against_top_rival(drill_id: String, local_summary: Dictionary) -> Dictionary:
	var top: Dictionary = get_top_rival(drill_id)
	if top.is_empty():
		return {"has_rival": false, "delta_score": 0.0, "beats_rival": true}
	var delta_s: float = float(local_summary.get("score", 0.0)) - float(top.get("score", 0.0))
	return {
		"has_rival": true,
		"rival_callsign": str(top.get("callsign", "")),
		"rival_score": float(top.get("score", 0.0)),
		"rival_moa": float(top.get("spread_moa", 0.0)),
		"delta_score": snappedf(delta_s, 0.1),
		"beats_rival": delta_s >= 0.0,
	}
