extends RefCounted

## Unit tests for Stage 2.6 Impact VFX & Acoustic Ballistics:
## 1. ProceduralAudioBank synthesizes 16-bit 44.1 kHz AudioStreamWAV clips cleanly.
## 2. Speed-of-sound propagation delay (distance / 343 m/s) & supersonic crack precedes report.
## 3. Subsonic projectile suppresses crack and attenuates suppressed report (~14 dB).
## 4. ImpactVfxManager routes surface materials to expected presets and recycles pooled bursts.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Procedural PCM AudioBank synthesis check
	var bank := ProceduralAudioBank.new()
	bank.build_all()
	var required_clips := [
		"gunshot_unsuppressed", "gunshot_suppressed", "pistol_suppressed",
		"supersonic_crack", "subsonic_whiz", "impact_steel",
		"impact_concrete", "impact_wood", "impact_soil", "bolt_action", "reload_click"
	]
	var clips_ok: bool = true
	for cid: String in required_clips:
		var wav: AudioStreamWAV = bank.get_stream(cid)
		if wav == null or wav.mix_rate != 44100 or wav.data.size() < 1024:
			clips_ok = false
			errors.append("Missing or invalid synthesized WAV clip: " + cid)
	if clips_ok:
		passed += 1
	else:
		failed += 1

	# 2. Supersonic crack arrives BEFORE speed-of-sound delayed gunshot report
	var ac := AcousticBallisticsController.new()
	ac.listener_pos_override = Vector3.ZERO
	var sup_res: Dictionary = ac.queue_shot_acoustics(
		Vector3(0.0, 1.5, -343.0),
		Vector3(0.0, 0.0, 860.0),
		false,
		"mr762_talon",
		Vector3.ZERO
	)
	var report_d: float = float(sup_res.get("report_delay_s", 0.0))
	var crack_d: float = float(sup_res.get("crack_delay_s", -1.0))
	if sup_res.get("supersonic", false) and absf(report_d - 1.0) < 0.01 and crack_d >= 0.0 and crack_d < report_d:
		passed += 1
	else:
		failed += 1
		errors.append("Supersonic timing failed: %s" % str(sup_res))

	# Step time sequentially: crack dispatches early (~0.40s), report waits until >= 1.00s
	ac.step_acoustics(0.45)
	var crack_dispatched_early: bool = ac.dispatched_events.size() == 1 and ac.dispatched_events[0]["clip_id"] == "supersonic_crack"
	ac.step_acoustics(0.60)
	var report_dispatched_after: bool = ac.dispatched_events.size() == 2 and ac.dispatched_events[1]["clip_id"] == "gunshot_unsuppressed"
	if crack_dispatched_early and report_dispatched_after:
		passed += 1
	else:
		failed += 1
		errors.append("Sequential crack-before-report dispatch failed: events=%s" % str(ac.dispatched_events))

	# 3. Subsonic shot (305 m/s) has NO supersonic crack & lower suppressed dB level
	var sub_res: Dictionary = ac.queue_shot_acoustics(
		Vector3(0.0, 1.5, -200.0),
		Vector3(0.0, 0.0, 305.0),
		true,
		"mr762_talon",
		Vector3.ZERO
	)
	var db_loud: float = AcousticBallisticsController.compute_attenuation_db(200.0, false)
	var db_supp: float = AcousticBallisticsController.compute_attenuation_db(200.0, true)
	if (not sub_res.get("supersonic", true)) and sub_res.get("report_clip", "") == "gunshot_suppressed" and (db_loud - db_supp) >= 13.5:
		passed += 1
	else:
		failed += 1
		errors.append("Subsonic/suppressed acoustic signature check failed: %s" % str(sub_res))

	# 4. ImpactVfxManager preset mapping + pool recycle
	var vfx := ImpactVfxManager.new()
	var steel_info: Dictionary = vfx.spawn_impact_vfx({"surface_material": "ar500_steel", "outcome": "STOP", "hit_pos": Vector3(0, 1, -100)})
	var conc_info: Dictionary = vfx.spawn_impact_vfx({"surface_material": "concrete", "outcome": "RICOCHET", "hit_pos": Vector3(0, 1, -12)})
	var wood_info: Dictionary = vfx.spawn_impact_vfx({"surface_material": "wood", "outcome": "PENETRATE", "hit_pos": Vector3(0, 1, -20)})
	var soil_info: Dictionary = vfx.spawn_impact_vfx({"surface_material": "soil", "outcome": "STOP", "hit_pos": Vector3(0, 0, -50)})
	var mapping_ok: bool = (
		steel_info["vfx_preset"] == "metal_sparks"
		and conc_info["vfx_preset"] == "concrete_dust"
		and wood_info["vfx_preset"] == "wood_splinters"
		and soil_info["vfx_preset"] == "soil_plume"
		and vfx.active_slots.size() == 4
	)
	vfx.step_vfx(1.2)
	if mapping_ok and vfx.active_slots.is_empty():
		passed += 1
	else:
		failed += 1
		errors.append("ImpactVfxManager surface mapping or pool release failed: active=%d" % vfx.active_slots.size())

	vfx.free()
	ac.free()
	return {"passed": passed, "failed": failed, "errors": errors}
