class_name EquipmentEconomyController
extends RefCounted

## Requisition Credit Economy, Armory Purchases, Sellbacks & Loadout Customization (Subphase P27.4).
## Loads equipment_economy.json, enforces rank/credit/ownership invariants on PlayerProfile,
## syncs unlocked gear to ProgressionManager, and validates custom loadout slot assignments.

const DEFAULT_ECONOMY_PATH := "res://data/progression/equipment_economy.json"

var items: Array[Dictionary] = []
var item_map: Dictionary = {}
var starter_items: PackedStringArray = PackedStringArray()


func _init(catalog_path: String = DEFAULT_ECONOMY_PATH) -> void:
	load_catalog(catalog_path)


func load_catalog(path: String = DEFAULT_ECONOMY_PATH) -> bool:
	items.clear()
	item_map.clear()
	starter_items = PackedStringArray()
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var d := parser.data as Dictionary
	if int(d.get("schema_version", 0)) != 1:
		return false
	for s: Variant in (d.get("starter_items", []) as Array):
		starter_items.append(str(s).strip_edges())
	for raw: Variant in (d.get("items", []) as Array):
		if raw is Dictionary:
			var it := (raw as Dictionary).duplicate(true)
			var iid: String = str(it.get("id", "")).strip_edges()
			if not iid.is_empty() and not item_map.has(iid):
				items.append(it)
				item_map[iid] = it
	return not items.is_empty()


func get_item(item_id: String) -> Dictionary:
	return (item_map.get(item_id, {}) as Dictionary).duplicate(true)


func can_purchase(item_id: String, profile: PlayerProfile) -> Dictionary:
	if profile == null:
		return {"ok": false, "reason": "null_profile"}
	if not item_map.has(item_id):
		return {"ok": false, "reason": "unknown_item"}
	var it: Dictionary = item_map[item_id] as Dictionary
	var is_cons: bool = bool(it.get("consumable", false))
	if not is_cons and (item_id in profile.owned_equipment):
		return {"ok": false, "reason": "already_owned"}
	var min_r: int = int(it.get("min_rank", 1))
	if profile.rank_level < min_r:
		return {"ok": false, "reason": "rank_too_low"}
	var cost: int = maxi(int(it.get("cost_credits", 0)), 0)
	if profile.requisition_credits < cost:
		return {"ok": false, "reason": "insufficient_credits"}
	return {"ok": true, "cost_credits": cost, "consumable": is_cons}


func purchase_item(
	item_id: String,
	profile: PlayerProfile,
	prog: ProgressionManager = null
) -> Dictionary:
	var chk: Dictionary = can_purchase(item_id, profile)
	if not bool(chk.get("ok", false)):
		return chk
	var it: Dictionary = item_map[item_id] as Dictionary
	var cost: int = int(chk.get("cost_credits", 0))
	var is_cons: bool = bool(chk.get("consumable", false))
	var cat: String = str(it.get("category", "gear"))

	profile.requisition_credits -= cost
	if is_cons:
		var stock_key: String = "stock_" + item_id
		profile.equipped_loadout[stock_key] = int(profile.equipped_loadout.get(stock_key, 0)) + 1
	else:
		if not (item_id in profile.owned_equipment):
			profile.owned_equipment.append(item_id)
		if prog != null:
			prog.unlocked_items[item_id] = true

	if EventBus != null:
		EventBus.equipment_purchased.emit(item_id, cat, cost, profile.requisition_credits)
	return {
		"ok": true,
		"item_id": item_id,
		"cost_credits": cost,
		"remaining_credits": profile.requisition_credits,
	}


func sell_item(item_id: String, profile: PlayerProfile) -> Dictionary:
	if profile == null:
		return {"ok": false, "reason": "null_profile"}
	if item_id in starter_items:
		return {"ok": false, "reason": "cannot_sell_starter_item"}
	if not item_map.has(item_id):
		return {"ok": false, "reason": "unknown_item"}
	var it: Dictionary = item_map[item_id] as Dictionary
	var is_cons: bool = bool(it.get("consumable", false))
	var refund: int = roundi(float(it.get("cost_credits", 0)) * clampf(float(it.get("sellback_ratio", 0.5)), 0.1, 0.9))

	if is_cons:
		var stock_key: String = "stock_" + item_id
		var cur: int = int(profile.equipped_loadout.get(stock_key, 0))
		if cur <= 0:
			return {"ok": false, "reason": "not_owned"}
		profile.equipped_loadout[stock_key] = cur - 1
	else:
		var idx: int = profile.owned_equipment.find(item_id)
		if idx < 0:
			return {"ok": false, "reason": "not_owned"}
		profile.owned_equipment.remove_at(idx)

	profile.requisition_credits += refund
	return {"ok": true, "item_id": item_id, "refund_credits": refund, "remaining_credits": profile.requisition_credits}


func equip_loadout_slot(slot_key: String, item_id: String, profile: PlayerProfile) -> Dictionary:
	if profile == null:
		return {"ok": false, "reason": "null_profile"}
	if not (item_id in profile.owned_equipment):
		return {"ok": false, "reason": "item_not_owned"}
	profile.equipped_loadout[slot_key] = item_id
	return {"ok": true, "slot_key": slot_key, "item_id": item_id}


func get_consumable_count(item_id: String, profile: PlayerProfile) -> int:
	if profile == null:
		return 0
	return maxi(int(profile.equipped_loadout.get("stock_" + item_id, 0)), 0)
