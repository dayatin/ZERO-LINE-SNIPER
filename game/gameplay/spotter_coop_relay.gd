class_name SpotterCoopRelay
extends Node

## Optional Wingman & Asynchronous Spotter Reconnaissance Relay (Stage 9.4, ADR-008).
## Provides physics/RK4-accurate rangefinding, elevation & crosswind holdover MIL hints,
## and spotter breadcrumb logs embeddable cleanly into asynchronous challenge packets.

var callsign: String = "Kestrel-Two"
var spotter_active: bool = true
var callout_log: Array[Dictionary] = []
var coop_session: SpotterCoopSession = null
var assist_awards_total: int = 0


func broadcast_target_pin(
	target_name: String,
	world_pos: Vector3,
	distance_m: float,
	solver: BallisticsSolver = null,
	ammo: AmmoSpec = null,
	origin_pos: Vector3 = Vector3.ZERO
) -> Dictionary:
	var pin_res: Dictionary = {}
	if coop_session != null and coop_session.is_connected_to_peer():
		pin_res = coop_session.send_target_pin(target_name, world_pos, distance_m)
		if solver != null and ammo != null:
			var callout: Dictionary = request_range_wind_callout(origin_pos, world_pos, solver, ammo)
			if not callout.is_empty():
				coop_session.send_dope_callout(callout)
	return pin_res


func check_spotter_assist(impact: Dictionary, progression: ProgressionManager = null) -> Dictionary:
	if coop_session == null or coop_session.active_peer_pins.is_empty():
		return {}
	if not bool(impact.get("is_target_hit", false)):
		return {}
	var hit_pos: Vector3 = impact.get("hit_pos", Vector3.ZERO)
	var tgt_name: String = str(impact.get("target_name", impact.get("collider_name", "")))
	var dist_m: float = float(impact.get("distance_m", 0.0))

	var matched_idx: int = -1
	for i: int in range(coop_session.active_peer_pins.size()):
		var pin: Dictionary = coop_session.active_peer_pins[i]
		var p_pos: Vector3 = pin.get("world_pos", Vector3.ZERO)
		var p_name: String = str(pin.get("target_name", ""))
		if p_pos.distance_to(hit_pos) <= 6.0 or (not tgt_name.is_empty() and p_name == tgt_name):
			matched_idx = i
			break
	if matched_idx < 0:
		return {}

	var pin_hit: Dictionary = coop_session.active_peer_pins[matched_idx]
	coop_session.active_peer_pins.remove_at(matched_idx)
	assist_awards_total += 1
	var xp_bonus: int = 65 + (25 if dist_m >= 300.0 else 0)
	var prog_res: Dictionary = {}
	if progression != null:
		prog_res = progression.record_spotter_assist(tgt_name, dist_m, xp_bonus)
	if coop_session.is_connected_to_peer():
		coop_session.send_assist_claim(tgt_name, hit_pos, dist_m, xp_bonus)
	return {
		"awarded": true,
		"target_name": tgt_name,
		"spotter_callsign": str(pin_hit.get("callsign", callsign)),
		"distance_m": dist_m,
		"xp_bonus": xp_bonus,
		"progression": prog_res,
	}


func request_range_wind_callout(
	origin_pos: Vector3,
	target_pos: Vector3,
	solver: BallisticsSolver,
	ammo: AmmoSpec
) -> Dictionary:
	if not spotter_active:
		return {"ok": false, "reason": "spotter_disabled"}
	var diff: Vector3 = target_pos - origin_pos
	var range_m: float = maxf(diff.length(), 1.0)
	var wind_vec: Vector3 = solver.wind_field.sample_wind_at(origin_pos.lerp(target_pos, 0.5), true) if (solver != null and solver.wind_field != null) else Vector3.ZERO
	var elev_mil: float = 0.0
	var wind_mil: float = 0.0

	if solver != null and ammo != null:
		var flat_dir: Vector3 = Vector3(diff.x, 0.0, diff.z).normalized()
		if flat_dir.length_squared() < 0.01:
			flat_dir = Vector3.FORWARD
		var sim: Dictionary = solver.simulate_to_distance(origin_pos, flat_dir, range_m, ammo, wind_vec, 0.005)
		if bool(sim.get("reached", false)):
			elev_mil = snappedf((-float(sim.get("drop_m", 0.0)) / range_m) * 1000.0, 0.05)
			wind_mil = snappedf((-float(sim.get("drift_m", 0.0)) / range_m) * 1000.0, 0.05)

	var note: String = "Range %.0fm | Hold UP %.2f MIL, Wind %+.2f MIL" % [range_m, elev_mil, wind_mil]
	var entry := {
		"callsign": callsign,
		"range_m": snappedf(range_m, 0.5),
		"elev_mil": elev_mil,
		"wind_mil": wind_mil,
		"wind_mps": snappedf(wind_vec.length(), 0.1),
		"note": note,
	}
	callout_log.append(entry)
	if EventBus != null:
		EventBus.spotter_callout_received.emit(callsign, range_m, elev_mil, wind_mil, note)
	return entry
