extends RefCounted

## Unit tests for Stage 8.2: RK4 BallisticDopeCard accuracy, transonic flagging,
## compact mobile formatting, and InputAdapter touch ergonomics persistence.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var wdb := WeaponDatabase.new()
	wdb.load_all()
	var ammo_match: AmmoSpec = wdb.get_ammo("762_match")
	var ammo_sub: AmmoSpec = wdb.get_ammo("762_subsonic")
	var solver := BallisticsSolver.new()

	# 1. RK4 DOPE table accuracy at 300m zero + 5 m/s crosswind deflection
	var card := BallisticDopeCard.new()
	var rows: Array[Dictionary] = card.recompute_table(solver, ammo_match, 300.0, 5.0)
	var r300: Dictionary = rows[2] if rows.size() >= 3 else {}
	var r600: Dictionary = rows[5] if rows.size() >= 6 else {}
	var dope_ok: bool = (
		rows.size() == 10
		and not r300.is_empty()
		and absf(float(r300["drop_cm"])) < 0.5
		and float(r600["drop_cm"]) < -150.0
		and absf(float(r600["wind_mil"])) > absf(float(r300["wind_mil"]))
		and not bool(r300["transonic"])
	)
	if dope_ok:
		passed += 1
	else:
		failed += 1
		errors.append("BallisticDopeCard 300m zero/windage RK4 calculation failed")

	# 2. Subsonic transonic boundary detection & compact mobile DOPE table stride
	var sub_rows: Array[Dictionary] = card.recompute_table(solver, ammo_sub, 100.0, 0.0)
	card.set_compact_mode(true)
	var compact_text_lines: int = card._table_label.text.split("\n").size()
	card.free()
	if not sub_rows.is_empty() and bool(sub_rows[0]["transonic"]) and compact_text_lines <= 7:
		passed += 1
	else:
		failed += 1
		errors.append("BallisticDopeCard transonic warning or compact mode row reduction failed")

	# 3. Touch ergonomics & gyro settings clamp + serialization round-trip
	var a1 := InputAdapter.new()
	a1.gyro_enabled = true
	a1.gyro_sensitivity = 1.45
	a1.touch_opacity = 0.55
	a1.touch_scale = 1.25
	a1.touch_aim_sensitivity = 1.40
	a1.touch_edge_padding_px = 18.0
	a1.touch_button_offsets = {"fire": [-12.0, -8.0]}

	var a2 := InputAdapter.new()
	a2.import_settings(a1.export_settings())
	var touch_ok: bool = (
		a2.gyro_enabled
		and is_equal_approx(a2.gyro_sensitivity, 1.45)
		and is_equal_approx(a2.touch_opacity, 0.55)
		and is_equal_approx(a2.touch_scale, 1.25)
		and is_equal_approx(a2.touch_edge_padding_px, 18.0)
		and a2.touch_button_offsets.has("fire")
	)
	if touch_ok:
		passed += 1
	else:
		failed += 1
		errors.append("InputAdapter touch ergonomics serialization failed")

	return {"passed": passed, "failed": failed, "errors": errors}
