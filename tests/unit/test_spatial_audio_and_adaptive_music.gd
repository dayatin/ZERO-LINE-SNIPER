extends RefCounted

## Unit tests for Stage 7.4 Spatial 3D Audio, Environmental Acoustics & Adaptive Music:
## 1. ProceduralAudioBank builds loop-enabled ambient & music WAVs cleanly.
## 2. SpatialAudioBusManager configures named buses + interior reverb vs. storm LPF + slow-mo pitch.
## 3. AdaptiveMusicDirector enforces de-escalation hysteresis & crossfades across all 4 states.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Procedural ambient/music loop WAV synthesis
	var bank := ProceduralAudioBank.new()
	bank.build_all()
	var wind_wav: AudioStreamWAV = bank.get_stream("amb_wind_alpine")
	var pad_wav: AudioStreamWAV = bank.get_stream("music_stealth_pad")
	var crow_wav: AudioStreamWAV = bank.get_stream("crow_caw")
	if wind_wav != null and wind_wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and pad_wav != null and crow_wav != null:
		passed += 1
	else:
		failed += 1
		errors.append("ProceduralAudioBank ambient/music loop WAV check failed")

	# 2. SpatialAudioBusManager DSP routing (exterior clear vs interior bunker + slow-mo time scale)
	var bus := SpatialAudioBusManager.new()
	bus.set_acoustic_space(false, "clear_day")
	var wet_ext: float = bus.indoor_reverb_wet
	var lpf_clear: float = bus.storm_lpf_cutoff_hz
	bus.set_acoustic_space(true, "alpine_blizzard")
	var wet_int: float = bus.indoor_reverb_wet
	var lpf_storm_in: float = bus.storm_lpf_cutoff_hz
	bus.apply_time_dilation_audio(0.18)
	var lpf_slowmo: float = bus.time_scale_lpf_hz
	bus.apply_time_dilation_audio(1.0)
	if (
		AudioServer.get_bus_index("Music") >= 1
		and AudioServer.get_bus_index("Ambience") >= 1
		and wet_int > wet_ext
		and lpf_storm_in < lpf_clear
		and lpf_slowmo < 2500.0
		and bus.time_scale_lpf_hz > 15000.0
	):
		passed += 1
	else:
		failed += 1
		errors.append("SpatialAudioBusManager DSP check failed: wet %.2f->%.2f lpf %.0f->%.0f slow %.0f" % [
			wet_ext, wet_int, lpf_clear, lpf_storm_in, lpf_slowmo
		])

	# 3. AdaptiveMusicDirector hysteresis & crossfading
	var md := AdaptiveMusicDirector.new()
	md.auto_listen_events = false
	md.request_state(AdaptiveMusicDirector.MusicState.OPEN_COMBAT)
	var blocked_early_drop: bool = not md.request_state(AdaptiveMusicDirector.MusicState.STEALTH_INFIL)
	md.step_music(2.0)
	var combat_high: bool = md.combat_weight > md.stealth_weight
	md.step_music(3.0) # Expires 4.0s hold -> allows smooth de-escalation
	var allowed_drop: bool = md.request_state(AdaptiveMusicDirector.MusicState.STEALTH_INFIL)
	md.step_music(2.5)
	if blocked_early_drop and combat_high and allowed_drop and md.stealth_weight > md.combat_weight:
		passed += 1
	else:
		failed += 1
		errors.append("AdaptiveMusicDirector hysteresis/blend failed (early=%s high=%s drop=%s)" % [
			str(blocked_early_drop), str(combat_high), str(allowed_drop)
		])
	md.free()

	return {"passed": passed, "failed": failed, "errors": errors}
