class_name SkillPerkController
extends RefCounted

## Data-Driven Sniper Skill & Perk Tree Controller (Subphase P27.3).
## Loads and validates perks_catalog.json, enforces skill-point/rank/prerequisite gates
## on PlayerProfile, supports clean respec refunds, and computes clamped realistic modifiers.

const DEFAULT_CATALOG_PATH := "res://data/progression/perks_catalog.json"

var perks: Array[Dictionary] = []
var perk_map: Dictionary = {}
var branches: PackedStringArray = PackedStringArray()


func _init(catalog_path: String = DEFAULT_CATALOG_PATH) -> void:
	load_catalog(catalog_path)


func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	perks.clear()
	perk_map.clear()
	branches = PackedStringArray()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	for b: Variant in (d.get("branches", []) as Array):
		branches.append(str(b).strip_edges())
	for item: Variant in (d.get("perks", []) as Array):
		if item is Dictionary:
			var pd := (item as Dictionary).duplicate(true)
			var pid: String = str(pd.get("id", "")).strip_edges()
			if not pid.is_empty() and not perk_map.has(pid):
				perks.append(pd)
				perk_map[pid] = pd
	return not perks.is_empty()


func get_perk(perk_id: String) -> Dictionary:
	return (perk_map.get(perk_id, {}) as Dictionary).duplicate(true)


func can_unlock(perk_id: String, profile: PlayerProfile) -> Dictionary:
	if profile == null:
		return {"ok": false, "reason": "null_profile"}
	if not perk_map.has(perk_id):
		return {"ok": false, "reason": "unknown_perk"}
	if perk_id in profile.unlocked_perks:
		return {"ok": false, "reason": "already_unlocked"}
	var p: Dictionary = perk_map[perk_id] as Dictionary
	var min_rank: int = int(p.get("min_rank", 1))
	if profile.rank_level < min_rank:
		return {"ok": false, "reason": "rank_too_low"}
	var cost: int = maxi(int(p.get("cost_sp", 1)), 1)
	if profile.skill_points < cost:
		return {"ok": false, "reason": "insufficient_skill_points"}
	var req: String = str(p.get("requires_perk", "")).strip_edges()
	if not req.is_empty() and not (req in profile.unlocked_perks):
		return {"ok": false, "reason": "missing_prerequisite:" + req}
	return {"ok": true, "cost_sp": cost}


func unlock_perk(perk_id: String, profile: PlayerProfile) -> Dictionary:
	var chk: Dictionary = can_unlock(perk_id, profile)
	if not bool(chk.get("ok", false)):
		return chk
	var cost: int = int(chk.get("cost_sp", 1))
	var p: Dictionary = perk_map[perk_id] as Dictionary
	profile.skill_points -= cost
	profile.unlocked_perks.append(perk_id)
	if EventBus != null:
		EventBus.perk_unlocked.emit(perk_id, str(p.get("branch", "")), profile.skill_points)
	return {"ok": true, "perk_id": perk_id, "remaining_sp": profile.skill_points}


func respec_all(profile: PlayerProfile) -> int:
	if profile == null:
		return 0
	var refunded: int = 0
	for pid: String in profile.unlocked_perks:
		if perk_map.has(pid):
			refunded += maxi(int((perk_map[pid] as Dictionary).get("cost_sp", 1)), 1)
	profile.unlocked_perks = PackedStringArray()
	profile.skill_points += refunded
	return refunded


func compute_modifiers(profile: PlayerProfile) -> Dictionary:
	var out := {
		"breath_hold_multiplier": 1.0,
		"ads_sway_multiplier": 1.0,
		"reload_speed_multiplier": 1.0,
		"footstep_noise_multiplier": 1.0,
		"stealth_visibility_multiplier": 1.0,
		"vantage_heat_decay_multiplier": 1.0,
		"medkit_speed_multiplier": 1.0,
		"bleed_rate_multiplier": 1.0,
		"drone_battery_multiplier": 1.0,
		"drone_range_bonus_m": 0.0,
		"extra_gadget_charges": 0,
	}
	if profile == null:
		return out
	for pid: String in profile.unlocked_perks:
		if not perk_map.has(pid):
			continue
		var mods: Variant = (perk_map[pid] as Dictionary).get("modifiers", {})
		if not (mods is Dictionary):
			continue
		var md := mods as Dictionary
		for mk: Variant in md.keys():
			var key: String = str(mk)
			if not out.has(key):
				continue
			if key.ends_with("_multiplier"):
				out[key] = float(out[key]) * float(md[mk])
			elif key == "extra_gadget_charges":
				out[key] = int(out[key]) + int(md[mk])
			else:
				out[key] = float(out[key]) + float(md[mk])

	# Realistic tactical clamps so stacked perks never break simulation authenticity
	out["breath_hold_multiplier"] = snappedf(clampf(float(out["breath_hold_multiplier"]), 1.0, 1.60), 0.001)
	out["ads_sway_multiplier"] = snappedf(clampf(float(out["ads_sway_multiplier"]), 0.72, 1.0), 0.001)
	out["reload_speed_multiplier"] = snappedf(clampf(float(out["reload_speed_multiplier"]), 1.0, 1.35), 0.001)
	out["footstep_noise_multiplier"] = snappedf(clampf(float(out["footstep_noise_multiplier"]), 0.70, 1.0), 0.001)
	out["stealth_visibility_multiplier"] = snappedf(clampf(float(out["stealth_visibility_multiplier"]), 0.78, 1.0), 0.001)
	out["vantage_heat_decay_multiplier"] = snappedf(clampf(float(out["vantage_heat_decay_multiplier"]), 1.0, 1.45), 0.001)
	out["medkit_speed_multiplier"] = snappedf(clampf(float(out["medkit_speed_multiplier"]), 1.0, 1.50), 0.001)
	out["bleed_rate_multiplier"] = snappedf(clampf(float(out["bleed_rate_multiplier"]), 0.65, 1.0), 0.001)
	out["drone_battery_multiplier"] = snappedf(clampf(float(out["drone_battery_multiplier"]), 1.0, 1.50), 0.001)
	out["drone_range_bonus_m"] = snappedf(clampf(float(out["drone_range_bonus_m"]), 0.0, 80.0), 0.1)
	out["extra_gadget_charges"] = clampi(int(out["extra_gadget_charges"]), 0, 2)
	return out
