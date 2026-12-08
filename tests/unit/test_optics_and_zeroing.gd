extends RefCounted

## Unit tests for Stage 2.2 OpticSpec JSON loading, FFP vs SFP reticle subtensions,
## 0.1 MIL / 0.25 MOA turret clicks, cartridge-aware zero pitch, eye-box, and glint.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var db := WeaponDatabase.new()
	var load_res: Dictionary = db.load_all()
	if (
		load_res.get("ok", false)
		and int(load_res.get("optics", 0)) >= 4
		and db.get_optic("optic_ffp_4_16") != null
		and db.get_optic("optic_sfp_6_24") != null
		and db.get_optic("iron_sights") != null
	):
		passed += 1
	else:
		failed += 1
		errors.append("WeaponDatabase failed to load optic JSONs: %s" % str(load_res))

	# 1. FFP reticle scales proportionally with zoom; SFP stays constant on screen
	var ffp := OpticController.new(db.get_optic("optic_ffp_4_16"))
	var px_4x: float = ffp.get_pixels_per_reticle_unit(720.0, 70.0)
	for _z in range(3):
		ffp.cycle_zoom(1) # -> 16.0x
	var px_16x: float = ffp.get_pixels_per_reticle_unit(720.0, 70.0)
	var ffp_ok: bool = is_equal_approx(ffp.get_magnification(), 16.0) and px_16x > px_4x * 3.8

	var sfp := OpticController.new(db.get_optic("optic_sfp_6_24"))
	var sfp_px_6x: float = sfp.get_pixels_per_reticle_unit(720.0, 70.0)
	for _z in range(3):
		sfp.cycle_zoom(1) # -> 24.0x
	var sfp_px_24x: float = sfp.get_pixels_per_reticle_unit(720.0, 70.0)
	var sfp_ok: bool = is_equal_approx(sfp.get_magnification(), 24.0) and is_equal_approx(sfp_px_6x, sfp_px_24x)

	if ffp_ok and sfp_ok:
		passed += 1
	else:
		failed += 1
		errors.append("FFP/SFP scaling failed: FFP(4x=%.2f,16x=%.2f) SFP(6x=%.2f,24x=%.2f)" % [
			px_4x, px_16x, sfp_px_6x, sfp_px_24x
		])

	# 2. 0.1 MIL vs 0.25 MOA windage click math & clamping
	ffp.adjust_windage_clicks(10) # 10 * 0.1 MIL = 1.0 MIL = 0.001 rad
	sfp.adjust_windage_clicks(4)  # 4 * 0.25 MOA = 1.0 MOA = 0.0002908882 rad
	if is_equal_approx(ffp.get_windage_offset_rad(), 0.001) and is_equal_approx(sfp.get_windage_offset_rad(), OpticController.RAD_PER_MOA):
		passed += 1
	else:
		failed += 1
		errors.append("Turret click radian math failed")

	# 3. Subsonic ammo requires significantly higher elevation zero pitch than 7.62 Match at 300m
	var match_ammo: AmmoSpec = db.get_ammo("762_match")
	var sub_ammo: AmmoSpec = db.get_ammo("762_subsonic")
	var pitch_match: float = ffp.compute_zero_pitch_rad(match_ammo)
	var pitch_sub: float = ffp.compute_zero_pitch_rad(sub_ammo)
	if pitch_match > 0.001 and pitch_sub > pitch_match * 4.0:
		passed += 1
	else:
		failed += 1
		errors.append("Cartridge zero-pitch scaling failed: match=%.5f sub=%.5f" % [pitch_match, pitch_sub])

	# 4. Eye-box shadow increases during sprinting & scope glint peaks when facing sun while ADS
	ffp.update_eye_box(0.5, 6.2, 0.02)
	var eye_penalty: float = ffp.eye_box_shadow
	var glint_sun_ads: float = ffp.get_glint_intensity(Vector3(0, 0, -1), Vector3(0, 0.2, -1), true)
	var glint_hip: float = ffp.get_glint_intensity(Vector3(0, 0, -1), Vector3(0, 0.2, -1), false)
	if eye_penalty > 0.30 and glint_sun_ads > 0.50 and is_equal_approx(glint_hip, 0.0):
		passed += 1
	else:
		failed += 1
		errors.append("Eye-box/glint check failed: eye=%.2f glint_ads=%.2f" % [eye_penalty, glint_sun_ads])

	return {"passed": passed, "failed": failed, "errors": errors}
