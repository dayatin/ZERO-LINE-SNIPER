extends RefCounted

## Subphase P27.4 Integration & Unit Suite — Equipment Economy, Customization & Unlocks.
## Verifies:
##   1. equipment_economy.json loads 9 purchasable items + 6 starter items cleanly.
##   2. Rank gating, credit gating, duplicate protection, and consumable stacking invariants.
##   3. ProgressionManager unlock sync, EventBus.equipment_purchased emission, and sellback rules (blocking starter items).
##   4. Ownership-validated loadout slot customization.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	var econ := EquipmentEconomyController.new()
	_check(econ.items.size() == 9 and econ.starter_items.size() == 6, "equipment_economy.json loads 9 items and 6 starter items")

	var prof := PlayerProfile.new()
	prof.rank_level = 1
	prof.requisition_credits = 300
	var prog := ProgressionManager.new()

	var purchase_log: Array[String] = []
	var on_buy := func(iid: String, _cat: String, _cost: int, _rem: int) -> void: purchase_log.append(iid)
	EventBus.equipment_purchased.connect(on_buy)

	# 1. Rank gate blocks Rank 2 s90_whisper at Rank 1
	var r_low: Dictionary = econ.purchase_item("s90_whisper", prof, prog)
	_check(not bool(r_low.get("ok", false)) and str(r_low.get("reason", "")) == "rank_too_low", "Rank 2 s90_whisper blocked at Rank 1")

	# 2. Purchase 762_ap (180 credits) -> succeeds, deducts credits, syncs ProgressionManager
	var buy_ap: Dictionary = econ.purchase_item("762_ap", prof, prog)
	_check(bool(buy_ap.get("ok", false)) and prof.requisition_credits == 120, "762_ap purchase deducts 180 credits (120 remaining)")
	_check("762_ap" in prof.owned_equipment and prog.is_unlocked("762_ap"), "Purchased item owned in PlayerProfile & unlocked in ProgressionManager")
	_check("762_ap" in purchase_log, "EventBus.equipment_purchased emitted")

	# 3. Duplicate non-consumable blocked; insufficient credits blocked
	var dup_ap: Dictionary = econ.purchase_item("762_ap", prof, prog)
	_check(not bool(dup_ap.get("ok", false)) and str(dup_ap.get("reason", "")) == "already_owned", "Duplicate non-consumable purchase rejected")
	prof.rank_level = 3
	var low_cr: Dictionary = econ.purchase_item("s90_whisper", prof, prog)
	_check(not bool(low_cr.get("ok", false)) and str(low_cr.get("reason", "")) == "insufficient_credits", "Insufficient credits rejected")

	# 4. Consumables stack cleanly (2x hemostatic_bandage @ 45cr = 90cr)
	_check(bool(econ.purchase_item("hemostatic_bandage", prof).get("ok", false)), "First consumable bandage purchase succeeds")
	_check(bool(econ.purchase_item("hemostatic_bandage", prof).get("ok", false)), "Second consumable bandage stacks cleanly")
	_check(econ.get_consumable_count("hemostatic_bandage", prof) == 2 and prof.requisition_credits == 30, "Consumable stock is 2 with 30 credits left")

	# 5. Loadout customization enforces ownership
	var bad_eq: Dictionary = econ.equip_loadout_slot("primary_weapon", "s90_whisper", prof)
	_check(not bool(bad_eq.get("ok", false)) and str(bad_eq.get("reason", "")) == "item_not_owned", "Equipping unowned weapon rejected")
	var good_eq: Dictionary = econ.equip_loadout_slot("primary_ammo", "762_ap", prof)
	_check(bool(good_eq.get("ok", false)) and str(prof.equipped_loadout.get("primary_ammo", "")) == "762_ap", "Equipping owned 762_ap succeeds")

	# 6. Sellback blocks starter items and refunds non-starter items cleanly
	var sell_starter: Dictionary = econ.sell_item("mr762_talon", prof)
	_check(not bool(sell_starter.get("ok", false)) and str(sell_starter.get("reason", "")) == "cannot_sell_starter_item", "Selling starter item blocked")
	var sell_ap: Dictionary = econ.sell_item("762_ap", prof)
	_check(bool(sell_ap.get("ok", false)) and int(sell_ap.get("refund_credits", 0)) == 108 and not ("762_ap" in prof.owned_equipment), "Selling 762_ap refunds 108 credits (60%) and removes ownership")

	EventBus.equipment_purchased.disconnect(on_buy)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
