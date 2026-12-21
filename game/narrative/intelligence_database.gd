class_name IntelligenceDatabase
extends RefCounted

## Persistent Surveillance & Mission Intelligence Database (Subphase P26.8).
## Records discovered target dossiers, surveillance sources, extracted intel artifacts,
## elimination confirmations, and mission operational summaries with full serialization.

var target_dossiers: Dictionary = {}
var extracted_intel: Dictionary = {}
var mission_intel_log: Array[Dictionary] = []


func clear() -> void:
	target_dossiers.clear()
	extracted_intel.clear()
	mission_intel_log.clear()


func record_surveillance(
	target_id: String,
	source: String,
	world_pos: Vector3,
	role: String = "UNKNOWN",
	biome_id: String = ""
) -> Dictionary:
	var tid: String = target_id.strip_edges()
	if tid.is_empty():
		return {}
	if not target_dossiers.has(tid):
		target_dossiers[tid] = {
			"target_id": tid,
			"role": role,
			"biome_id": biome_id,
			"first_source": source,
			"last_source": source,
			"last_seen_pos": [snappedf(world_pos.x, 0.1), snappedf(world_pos.y, 0.1), snappedf(world_pos.z, 0.1)],
			"times_spotted": 1,
			"eliminated": false,
		}
	else:
		var d: Dictionary = target_dossiers[tid] as Dictionary
		d["last_source"] = source
		d["last_seen_pos"] = [snappedf(world_pos.x, 0.1), snappedf(world_pos.y, 0.1), snappedf(world_pos.z, 0.1)]
		d["times_spotted"] = int(d.get("times_spotted", 0)) + 1
		if role != "UNKNOWN" and not role.is_empty():
			d["role"] = role
		if not biome_id.is_empty():
			d["biome_id"] = biome_id
	return (target_dossiers[tid] as Dictionary).duplicate(true)


func mark_target_eliminated(target_id: String) -> bool:
	var tid: String = target_id.strip_edges()
	if not target_dossiers.has(tid):
		return false
	(target_dossiers[tid] as Dictionary)["eliminated"] = true
	return true


func record_extracted_intel(
	intel_key: String,
	title: String,
	mission_id: String,
	world_pos: Vector3 = Vector3.ZERO
) -> Dictionary:
	var ik: String = intel_key.strip_edges()
	if ik.is_empty():
		return {}
	extracted_intel[ik] = {
		"intel_key": ik,
		"title": title,
		"mission_id": mission_id,
		"world_pos": [snappedf(world_pos.x, 0.1), snappedf(world_pos.y, 0.1), snappedf(world_pos.z, 0.1)],
	}
	if EventBus != null:
		EventBus.intel_extracted.emit(ik, world_pos)
	return (extracted_intel[ik] as Dictionary).duplicate(true)


func record_mission_summary(outcome: Dictionary) -> void:
	mission_intel_log.append({
		"mission_id": str(outcome.get("mission_id", "")),
		"status": str(outcome.get("status", "")),
		"grade": str(outcome.get("grade", "F")),
		"stealth_ghost": bool(outcome.get("stealth_ghost", false)),
		"consequence_flags": Array(outcome.get("consequence_flags", PackedStringArray())),
	})


func get_dossier(target_id: String) -> Dictionary:
	if not target_dossiers.has(target_id):
		return {}
	return (target_dossiers[target_id] as Dictionary).duplicate(true)


func get_summary() -> Dictionary:
	var elim_count: int = 0
	for k: Variant in target_dossiers.keys():
		if bool((target_dossiers[k] as Dictionary).get("eliminated", false)):
			elim_count += 1
	return {
		"dossiers_count": target_dossiers.size(),
		"eliminated_dossiers": elim_count,
		"extracted_intel_count": extracted_intel.size(),
		"mission_records": mission_intel_log.size(),
	}


func to_dict() -> Dictionary:
	return {
		"target_dossiers": target_dossiers.duplicate(true),
		"extracted_intel": extracted_intel.duplicate(true),
		"mission_intel_log": mission_intel_log.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	clear()
	if d.get("target_dossiers", null) is Dictionary:
		target_dossiers = (d["target_dossiers"] as Dictionary).duplicate(true)
	if d.get("extracted_intel", null) is Dictionary:
		extracted_intel = (d["extracted_intel"] as Dictionary).duplicate(true)
	var log_arr: Variant = d.get("mission_intel_log", [])
	if log_arr is Array:
		for item: Variant in log_arr as Array:
			if item is Dictionary:
				mission_intel_log.append((item as Dictionary).duplicate(true))
