extends RefCounted

## Unit tests for Stage 7.3 CutsceneDirector & Synchronized VFX:
## 1. Cutscene VFX presets ('signal_flare_ember', 'radar_sabotage_arc', 'dust_shockwave') pooled & warmed.
## 2. Keyframed vfx_events fire strictly once per timestamp without duplicate spam across frames.
## 3. skip_cutscene() restores saved atmosphere & PlayerCameraRig ownership cleanly.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Verify new VFX presets compile & pool cleanly in ImpactVfxManager
	var vfx := ImpactVfxManager.new()
	var mats: Array[Material] = vfx.collect_materials()
	var b1: Dictionary = vfx.spawn_cinematic_vfx("radar_sabotage_arc", Vector3(0.0, 2.0, -5.0))
	var b2: Dictionary = vfx.spawn_cinematic_vfx("signal_flare_ember", Vector3(1.0, 2.0, -5.0))
	if mats.size() >= 8 and str(b1["vfx_preset"]) == "radar_sabotage_arc" and str(b2["vfx_preset"]) == "signal_flare_ember" and vfx.total_vfx_spawned == 2:
		passed += 1
	else:
		failed += 1
		errors.append("Cinematic VFX preset pooling failed: mats=%d b1=%s" % [mats.size(), str(b1)])

	# 2. CutsceneDirector keyframed VFX timing + duplicate prevention
	var cin_rig := CinematicCameraRig.new()
	var p_rig := PlayerCameraRig.new(); p_rig._ensure_nodes()
	var seq := CinematicSequencer.new(); seq.bind_rigs(cin_rig, p_rig)
	var atmo := AtmosphereController.new(); atmo.load_weather_library(); atmo.transition_weather("clear_day", 0.0); atmo.set_time_of_day(11.0)
	var dir := CutsceneDirector.new()
	dir.restore_atmosphere_on_finish = true
	dir.bind_systems(seq, vfx, atmo)

	var started: bool = dir.start_cutscene("cutscene_radar_sabotage", QualityAdapter.Tier.MEDIUM)
	for _s: int in range(18): # 18 * 0.1s = 1.8s -> crosses shot 0 (at 0.15 & 0.65) into shot 1
		dir.step_cutscene(0.1)
	var vfx_mid: int = dir.synced_vfx_fired_count
	if started and vfx_mid == 2 and atmo.current_weather_id == "overcast_mist" and dir.last_actor_pose == "stand_ready":
		passed += 1
	else:
		failed += 1
		errors.append("CutsceneDirector keyframed VFX/atmo sync failed (start=%s vfx=%d w=%s pose=%s)" % [
			str(started), vfx_mid, atmo.current_weather_id, dir.last_actor_pose
		])

	# 3. Skip mid-cutscene restores PlayerCameraRig and saved clear_day atmosphere cleanly
	dir.skip_cutscene()
	if not seq.is_playing and p_rig.camera.current and atmo.current_weather_id == "clear_day" and is_equal_approx(atmo.time_of_day_hours, 11.0):
		passed += 1
	else:
		failed += 1
		errors.append("CutsceneDirector skip cleanup failed")

	dir.free(); seq.free(); cin_rig.free(); p_rig.free(); atmo.free(); vfx.free()
	return {"passed": passed, "failed": failed, "errors": errors}
