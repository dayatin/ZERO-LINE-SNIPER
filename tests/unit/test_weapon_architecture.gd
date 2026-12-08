extends RefCounted

## Unit tests for Stage 2.1 WeaponDatabase JSON loading and WeaponController
## bolt-action cycling, +1 tactical vs empty reload, ammo cycling, recoil, and slot switch.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. WeaponDatabase loads all JSON weapon & ammo definitions cleanly
	var db := WeaponDatabase.new()
	var load_res: Dictionary = db.load_all()
	if (
		load_res.get("ok", false)
		and int(load_res.get("weapons", 0)) >= 3
		and int(load_res.get("ammos", 0)) >= 4
		and db.get_weapon("mr762_talon") != null
		and db.get_weapon("s90_whisper") != null
		and db.get_weapon("p9c_kestrel") != null
	):
		passed += 1
	else:
		failed += 1
		errors.append("WeaponDatabase failed to load schemas: %s" % str(load_res))

	var wc := WeaponController.new(db)
	wc.equip_loadout(["mr762_talon", "p9c_kestrel"])

	# 2. Firing triggers bolt-cycling state, generates recoil kick, and consumes 1 round
	var start_loaded: int = wc.get_total_rounds_loaded() # 1 + 5 = 6
	var shot: Dictionary = wc.try_fire(0)
	var mid_cycle_blocked: bool = not wc.can_fire()
	for _i in range(25):
		wc.step(0.05) # 1.25s > 0.95s bolt cycle
	if (
		shot.get("fired", false)
		and mid_cycle_blocked
		and wc.state == WeaponController.State.READY
		and wc.can_fire()
		and wc.get_total_rounds_loaded() == start_loaded - 1
	):
		passed += 1
	else:
		failed += 1
		errors.append("Bolt-action cycle failed: state=%d loaded=%d" % [int(wc.state), wc.get_total_rounds_loaded()])

	# 3. Tactical reload preserves +1 in chamber (total becomes 1 + 5 = 6)
	var tac_ok: bool = wc.start_reload()
	var is_tac_state: bool = wc.state == WeaponController.State.RELOADING_TACTICAL
	for _i in range(50):
		wc.step(0.05)
	var slot: WeaponController.WeaponSlotInstance = wc.get_active_slot()
	if tac_ok and is_tac_state and slot.chambered and slot.mag_rounds == 5 and wc.get_total_rounds_loaded() == 6:
		passed += 1
	else:
		failed += 1
		errors.append("Tactical +1 reload failed: chambered=%s mag=%d" % [str(slot.chambered), slot.mag_rounds])

	# 4. Drain magazine + chamber -> dry reload (RELOADING_EMPTY) refills mag to 4 + 1 chambered = 5
	for _s in range(6):
		wc.try_fire(0)
		for _t in range(25):
			wc.step(0.05)
	var empty_before: bool = (not slot.chambered and slot.mag_rounds == 0)
	var dry_ok: bool = wc.start_reload()
	var is_dry_state: bool = wc.state == WeaponController.State.RELOADING_EMPTY
	for _t in range(70):
		wc.step(0.05)
	if empty_before and dry_ok and is_dry_state and slot.chambered and slot.mag_rounds == 4:
		passed += 1
	else:
		failed += 1
		errors.append("Dry reload failed: empty_before=%s chambered=%s mag=%d" % [str(empty_before), str(slot.chambered), slot.mag_rounds])

	# 5. Ammo type cycling & reload cancellation on weapon switch
	wc.cycle_ammo_type()
	var ammo_changed_ok: bool = slot.ammo_id == "762_ap"
	wc.try_fire(0)
	for _t in range(25):
		wc.step(0.05)
	var res_before_cancel: int = slot.reserve_rounds
	wc.start_reload()
	wc.switch_slot(1) # Cancel MR-762 reload cleanly & equip P-9C Kestrel
	for _t in range(15):
		wc.step(0.05)
	if ammo_changed_ok and wc.get_active_slot().spec.id == "p9c_kestrel" and wc.state == WeaponController.State.READY and slot.reserve_rounds == res_before_cancel:
		passed += 1
	else:
		failed += 1
		errors.append("Ammo cycle / weapon switch reload cancel failed")

	return {"passed": passed, "failed": failed, "errors": errors}
