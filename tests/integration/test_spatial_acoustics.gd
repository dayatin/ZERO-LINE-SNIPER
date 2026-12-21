extends RefCounted

## Integration tests for Subphase P32.3:
## Verifies SpatialAcousticsController biome slapback echo profiles (arid_canyon vs
## subarctic_snow), bunker interior reverb blending, distance air-absorption LPF rolloff,
## solid-cover occlusion muffling, and directional azimuth calculation.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var sac := SpatialAcousticsController.new()

	# 1. Arid canyon has longer & stronger slapback echo than snow-damped subarctic tundra
	sac.configure_environment("arid_canyon", "", 0.0, 0.0)
	var arid_r: Dictionary = sac.evaluate_sound_path(Vector3(0.0, 0.0, -120.0), Vector3.ZERO, Vector3.FORWARD, false, 0.0)
	sac.configure_environment("subarctic_snow", "", 0.0, 0.25)
	var snow_r: Dictionary = sac.evaluate_sound_path(Vector3(0.0, 0.0, -120.0), Vector3.ZERO, Vector3.FORWARD, false, 0.0)
	if float(arid_r["echo_delay_ms"]) > float(snow_r["echo_delay_ms"]) and float(arid_r["echo_feedback"]) > float(snow_r["echo_feedback"]) and float(arid_r["lpf_cutoff_hz"]) > float(snow_r["lpf_cutoff_hz"]):
		passed += 1
	else:
		failed += 1
		errors.append("Biome acoustic profile divergence failed (arid=%s snow=%s)" % [str(arid_r), str(snow_r)])

	# 2. Subarctic concrete bunker interior increases reverb wet & shortens echo delay
	sac.configure_environment("subarctic_snow", "subarctic_command_bunker", 1.0, 0.0)
	var bunker_r: Dictionary = sac.evaluate_sound_path(Vector3(0.0, 0.0, -8.0), Vector3.ZERO, Vector3.FORWARD, false, 0.0)
	if float(bunker_r["reverb_wet"]) > 0.55 and float(bunker_r["echo_delay_ms"]) < float(snow_r["echo_delay_ms"]):
		passed += 1
	else:
		failed += 1
		errors.append("Bunker interior reverb preset mismatch: %s" % str(bunker_r))

	# 3. Solid-cover occlusion attenuates dB and drops LPF cutoff sharply
	sac.configure_environment("boreal_alpine", "", 0.0, 0.0)
	var clear_r: Dictionary = sac.evaluate_sound_path(Vector3(40.0, 0.0, 0.0), Vector3.ZERO, Vector3.FORWARD, false, 0.0)
	var occ_r: Dictionary = sac.evaluate_sound_path(Vector3(40.0, 0.0, 0.0), Vector3.ZERO, Vector3.FORWARD, true, 1.2)
	if float(occ_r["attenuation_db"]) < float(clear_r["attenuation_db"]) - 8.0 and float(occ_r["lpf_cutoff_hz"]) < 2300.0:
		passed += 1
	else:
		failed += 1
		errors.append("Acoustic occlusion attenuation/LPF mismatch (clear=%s occ=%s)" % [str(clear_r), str(occ_r)])

	# 4. Directional azimuth: sound to listener's right (+X when facing -Z) yields positive +90 deg
	if absf(float(clear_r["azimuth_deg"]) - 90.0) < 1.0:
		passed += 1
	else:
		failed += 1
		errors.append("Directional azimuth mismatch: expected ~90.0 got %.1f" % float(clear_r["azimuth_deg"]))

	return {"passed": passed, "failed": failed, "errors": errors}
