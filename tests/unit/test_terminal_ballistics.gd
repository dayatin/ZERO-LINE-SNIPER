extends RefCounted

## Unit tests for Stage 2.4 SurfaceMaterialTable, grazing ricochet angles,
## HitZoneTarget zone multipliers, and AP vs. Subsonic armor penetration.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. SurfaceMaterialTable loads all 9 materials cleanly
	var tbl := SurfaceMaterialTable.new()
	var mats_ok: bool = (
		tbl.materials.size() >= 9
		and float(tbl.get_material_props("wood")["penetration_rha_per_m"]) < float(tbl.get_material_props("ar500_steel")["penetration_rha_per_m"])
		and float(tbl.get_material_props("concrete")["ricochet_max_grazing_deg"]) >= 20.0
	)
	if mats_ok:
		passed += 1
	else:
		failed += 1
		errors.append("SurfaceMaterialTable load/ordering failed")

	# 2. Grazing angle math & shallow concrete ricochet reflection
	var term := TerminalBallistics.new()
	var incoming := Vector3(0.0, -0.1736, -0.9848).normalized() # ~10 deg downward into horizontal concrete
	var normal := Vector3.UP
	var grazing: float = term.compute_grazing_angle_deg(incoming, normal)
	var db := WeaponDatabase.new()
	db.load_all()
	var match_ammo: AmmoSpec = db.get_ammo("762_match")

	var concrete_node := Node.new()
	concrete_node.set_meta("ballistic_material", "concrete")
	var ric_res: Dictionary = term.evaluate_hit(null, Vector3.ZERO, normal, concrete_node, incoming * 860.0, match_ammo, 0, 0)
	concrete_node.free()
	if absf(grazing - 10.0) < 0.5 and int(ric_res["outcome"]) == TerminalBallistics.Outcome.RICOCHET and (ric_res["exit_vel"] as Vector3).y > 0.0:
		passed += 1
	else:
		failed += 1
		errors.append("Grazing ricochet math failed: grazing=%.2f res=%s" % [grazing, str(ric_res)])

	# 3. HitZoneTarget anatomical multipliers (HEAD 3.0x vs LIMB 0.65x)
	var hz := HitZoneTarget.new()
	hz.max_health = 500.0
	hz.health = 500.0
	var head_hit: Dictionary = hz.apply_hit(Vector3(0.0, 1.25, 0.0), 100.0, 6.5)
	var limb_hit: Dictionary = hz.apply_hit(Vector3(0.28, 0.30, 0.0), 100.0, 6.5)
	if head_hit["zone"] == "HEAD" and is_equal_approx(float(head_hit["damage"]), 300.0) and limb_hit["zone"] == "LIMB" and is_equal_approx(float(limb_hit["damage"]), 65.0):
		passed += 1
	else:
		failed += 1
		errors.append("HitZoneTarget multipliers failed: head=%s limb=%s" % [str(head_hit), str(limb_hit)])
	hz.free()

	# 4. Armor plate defeat: 7.62 AP (14.5mm) pierces 10mm armor; 7.62 Subsonic (3.0mm) is stopped
	var armored := HitZoneTarget.new()
	armored.max_health = 200.0
	armored.health = 200.0
	armored.armor_rha_mm = 10.0
	var ap_ammo: AmmoSpec = db.get_ammo("762_ap")
	var sub_ammo: AmmoSpec = db.get_ammo("762_subsonic")
	var sub_hit: Dictionary = armored.apply_hit(Vector3(0.0, 0.90, 0.0), sub_ammo.base_damage, sub_ammo.armor_penetration_mm)
	var ap_hit: Dictionary = armored.apply_hit(Vector3(0.0, 0.90, 0.0), ap_ammo.base_damage, ap_ammo.armor_penetration_mm)
	if not bool(sub_hit["armor_defeated"]) and bool(ap_hit["armor_defeated"]) and float(ap_hit["damage"]) > float(sub_hit["damage"]) * 5.0:
		passed += 1
	else:
		failed += 1
		errors.append("Armor RHA defeat test failed: sub=%s ap=%s" % [str(sub_hit), str(ap_hit)])
	armored.free()

	return {"passed": passed, "failed": failed, "errors": errors}
