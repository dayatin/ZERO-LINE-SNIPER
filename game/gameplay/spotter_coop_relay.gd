class_name SpotterCoopRelay
extends Node

## Optional Wingman & Asynchronous Spotter Reconnaissance Relay (Stage 9.4, ADR-008).
## Provides physics/RK4-accurate rangefinding, elevation & crosswind holdover MIL hints,
## and spotter breadcrumb logs embeddable cleanly into asynchronous challenge packets.

var callsign: String = "Kestrel-Two"
var spotter_active: bool = true
var callout_log: Array[Dictionary] = []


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
