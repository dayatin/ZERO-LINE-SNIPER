class_name RegionalPersistence
extends RefCounted

## Cross-Mission Regional Persistence State Engine (Stage 6.4 / GDD Pillar 4).
## Stores durable regional consequence flags (e.g. radar_destroyed, sector_blackout) and
## garrison alert heat across campaign operations and dynamic contracts.

var regions: Dictionary = {}


func reset() -> void:
	regions.clear()


func apply_outcome(outcome: Dictionary) -> PackedStringArray:
	var reg_id: String = str(outcome.get("region_id", "meridian_north_01")).strip_edges()
	if reg_id.is_empty():
		reg_id = "meridian_north_01"
	var entry: Dictionary = _ensure_region(reg_id)

	var flags: Array = entry["flags"]
	var raw_flags: Variant = outcome.get("consequence_flags", [])
	if raw_flags is PackedStringArray or raw_flags is Array:
		for f: Variant in raw_flags:
			var fs: String = str(f).strip_edges()
			if not fs.is_empty() and not (fs in flags):
				flags.append(fs)

	var heat: float = float(entry.get("alert_heat", 0.0))
	var alerts: int = int(outcome.get("combat_alerts", 0))
	if bool(outcome.get("stealth_ghost", false)):
		heat = maxf(heat - 0.15, 0.0)
	elif alerts > 0:
		heat = minf(heat + float(alerts) * 0.22, 1.0)

	entry["alert_heat"] = snappedf(heat, 0.01)
	if str(outcome.get("status", "")) == "COMPLETED":
		entry["sorties_completed"] = int(entry.get("sorties_completed", 0)) + 1
	entry["last_mission_id"] = str(outcome.get("mission_id", ""))

	var out_flags := get_region_flags(reg_id)
	if EventBus != null:
		EventBus.regional_state_updated.emit(reg_id, out_flags, float(entry["alert_heat"]))
	return out_flags


func get_region_flags(region_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not regions.has(region_id):
		return out
	for f: Variant in (regions[region_id] as Dictionary).get("flags", []):
		out.append(str(f))
	return out


func get_alert_heat(region_id: String) -> float:
	if not regions.has(region_id):
		return 0.0
	return float((regions[region_id] as Dictionary).get("alert_heat", 0.0))


func to_dict() -> Dictionary:
	return regions.duplicate(true)


func from_dict(d: Dictionary) -> void:
	regions = d.duplicate(true)


func _ensure_region(reg_id: String) -> Dictionary:
	if not regions.has(reg_id):
		regions[reg_id] = {
			"flags": [],
			"alert_heat": 0.0,
			"sorties_completed": 0,
			"last_mission_id": "",
		}
	return regions[reg_id] as Dictionary
