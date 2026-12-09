class_name ProceduralAudioBank
extends RefCounted

## Synthesizes crisp 16-bit mono 44.1 kHz PCM AudioStreamWAV waveforms for
## suppressed/unsuppressed gunfire, supersonic N-wave cracks, subsonic whiz,
## surface impacts (AR500 steel gong, concrete, wood, soil), and bolt mechanics.

const SAMPLE_RATE := 44100

var streams: Dictionary = {} # clip_id -> AudioStreamWAV


func build_all() -> void:
	if not streams.is_empty():
		return
	streams["gunshot_unsuppressed"] = _synth_gunshot(false, 0.46)
	streams["gunshot_suppressed"] = _synth_gunshot(true, 0.24)
	streams["pistol_suppressed"] = _synth_gunshot(true, 0.16, 1.35)
	streams["supersonic_crack"] = _synth_supersonic_crack(0.11)
	streams["subsonic_whiz"] = _synth_subsonic_whiz(0.15)
	streams["impact_steel"] = _synth_steel_ring(0.62)
	streams["impact_concrete"] = _synth_granular_impact(0.18, 220.0, 0.85)
	streams["impact_wood"] = _synth_granular_impact(0.16, 310.0, 0.55)
	streams["impact_soil"] = _synth_granular_impact(0.15, 115.0, 0.72)
	streams["bolt_action"] = _synth_mechanical_click(0.13, 1450.0)
	streams["reload_click"] = _synth_mechanical_click(0.10, 980.0)
	streams["crow_caw"] = _synth_crow_caw(0.32)
	streams["bird_songbird"] = _synth_songbird_chirp(0.28)
	streams["radar_sabotage_boom"] = _synth_granular_impact(0.42, 75.0, 0.90)
	streams["amb_wind_alpine"] = _synth_ambient_loop(0.8, 130.0, 0.28, true, 7401)
	streams["amb_rain_storm"] = _synth_ambient_loop(0.8, 220.0, 0.62, true, 7402)
	streams["amb_bunker_hum"] = _synth_ambient_loop(0.8, 60.0, 0.08, false, 7403)
	streams["amb_forest_pines"] = _synth_ambient_loop(0.8, 280.0, 0.42, true, 7407)
	streams["amb_river_flow"] = _synth_ambient_loop(0.8, 390.0, 0.72, false, 7408)
	streams["amb_ridge_howl"] = _synth_ambient_loop(0.8, 195.0, 0.35, true, 7409)
	streams["amb_roof_rain"] = _synth_ambient_loop(0.8, 165.0, 0.78, false, 7410)
	streams["music_stealth_pad"] = _synth_music_stem(1.0, 110.0, 0.25, 7404)
	streams["music_tension_pulse"] = _synth_music_stem(1.0, 146.8, 0.52, 7405)
	streams["music_combat_drive"] = _synth_music_stem(1.0, 196.0, 0.85, 7406)
	streams["hit_confirm_tick"] = _synth_hit_confirm(0.045, 2150.0, 1.0)
	streams["hit_confirm_crit"] = _synth_hit_confirm(0.065, 2950.0, 1.35)


func get_stream(clip_id: String) -> AudioStreamWAV:
	build_all()
	return streams.get(clip_id, null) as AudioStreamWAV


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var s: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_gunshot(suppressed: bool, duration_s: float, pitch_scale: float = 1.0) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2601 if suppressed else 2602
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * (22.0 if suppressed else 10.5))
		var snap: float = exp(-t * 180.0) * sin(TAU * (420.0 * pitch_scale) * t)
		var boom: float = exp(-t * 28.0) * sin(TAU * (92.0 * pitch_scale * exp(-t * 4.0)) * t)
		var noise_raw: float = rng.randf_range(-1.0, 1.0)
		var alpha: float = 0.22 if suppressed else 0.45
		lp = lerpf(lp, noise_raw, alpha)
		var mix: float = (snap * 0.45 + boom * (0.35 if suppressed else 0.72) + lp * env * (0.55 if suppressed else 0.85))
		out[i] = clampf(tanh(mix * (1.2 if suppressed else 1.8)) * 0.88, -1.0, 1.0)
	return _make_wav(out)


func _synth_supersonic_crack(duration_s: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2603
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# Dual N-wave bow and tail shocks (~2 ms and ~7 ms)
		var p1: float = exp(-pow((t - 0.002) / 0.0009, 2.0)) * (1.0 if t < 0.002 else -0.85)
		var p2: float = exp(-pow((t - 0.007) / 0.0012, 2.0)) * (0.75 if t < 0.007 else -0.65)
		var whip: float = exp(-t * 68.0) * rng.randf_range(-1.0, 1.0) * 0.52
		out[i] = clampf((p1 * 0.9 + p2 * 0.7 + whip) * 0.88, -1.0, 1.0)
	return _make_wav(out)


func _synth_subsonic_whiz(duration_s: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2604
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / duration_s, 0.0, 1.0)) * 0.42
		var doppler_hz: float = lerpf(640.0, 390.0, t / duration_s)
		var tone: float = sin(TAU * doppler_hz * t) * 0.55 + rng.randf_range(-0.35, 0.35)
		out[i] = clampf(tone * env, -1.0, 1.0)
	return _make_wav(out)


func _synth_steel_ring(duration_s: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2605
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var strike: float = exp(-t * 210.0) * rng.randf_range(-1.0, 1.0) * 0.55
		var p1: float = sin(TAU * 740.0 * t) * exp(-t * 5.2) * 0.45
		var p2: float = sin(TAU * 1185.0 * t) * exp(-t * 7.5) * 0.30
		var p3: float = sin(TAU * 1840.0 * t) * exp(-t * 10.5) * 0.18
		var p4: float = sin(TAU * 2680.0 * t) * exp(-t * 14.0) * 0.10
		out[i] = clampf((strike + p1 + p2 + p3 + p4) * 0.85, -1.0, 1.0)
	return _make_wav(out)


func _synth_granular_impact(duration_s: float, body_hz: float, grit_weight: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(body_hz) + 2606
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var thud: float = sin(TAU * body_hz * t) * exp(-t * 36.0) * 0.60
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 26.0) * grit_weight
		out[i] = clampf((thud + grit) * 0.80, -1.0, 1.0)
	return _make_wav(out)


func _synth_mechanical_click(duration_s: float, center_hz: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var c1: float = sin(TAU * center_hz * t) * exp(-t * 110.0) * 0.65
		var c2: float = sin(TAU * (center_hz * 1.42) * maxf(t - 0.045, 0.0)) * (exp(-(t - 0.045) * 140.0) if t >= 0.045 else 0.0) * 0.55
		out[i] = clampf((c1 + c2) * 0.75, -1.0, 1.0)
	return _make_wav(out)


func _make_loop_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav: AudioStreamWAV = _make_wav(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size()
	return wav


func _synth_crow_caw(duration_s: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array(); out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / duration_s, 0.0, 1.0))
		var carrier: float = sin(TAU * (620.0 - 190.0 * (t / duration_s)) * t)
		var rasp: float = sin(TAU * 48.0 * t)
		out[i] = clampf(carrier * (0.65 + 0.35 * rasp) * env * 0.72, -1.0, 1.0)
	return _make_wav(out)


func _synth_songbird_chirp(duration_s: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array(); out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration_s, 0.0, 1.0)
		var gate: float = sin(PI * fmod(u * 2.0, 1.0))
		var f: float = 2450.0 + 720.0 * sin(TAU * u * 3.0)
		out[i] = clampf(sin(TAU * f * t) * gate * 0.45, -1.0, 1.0)
	return _make_wav(out)


func _synth_ambient_loop(duration_s: float, base_hz: float, noise_mix: float, breeze_mod: bool, seed_val: int) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array(); out.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = seed_val
	var lp: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var swell: float = (0.65 + 0.35 * sin(TAU * u)) if breeze_mod else 1.0
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, 0.08)
		var tone: float = sin(TAU * roundf(base_hz * duration_s) * u) * 0.35
		out[i] = clampf((tone + lp * noise_mix) * swell * 0.55, -1.0, 1.0)
	return _make_loop_wav(out)


func _synth_hit_confirm(duration_s: float, freq_hz: float, harmonic_scale: float) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 78.0)
		var s: float = sin(TAU * freq_hz * t) * 0.65 + sin(TAU * freq_hz * harmonic_scale * t) * 0.35
		out[i] = clampf(s * env * 0.72, -1.0, 1.0)
	return _make_wav(out)


func _synth_music_stem(duration_s: float, root_hz: float, intensity: float, seed_val: int) -> AudioStreamWAV:
	var n: int = int(duration_s * float(SAMPLE_RATE))
	var out := PackedFloat32Array(); out.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = seed_val
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var f1: float = roundf(root_hz * duration_s) / duration_s
		var f2: float = roundf(root_hz * 1.5 * duration_s) / duration_s
		var pulse: float = 0.55 + 0.45 * sin(TAU * 2.0 * intensity * u)
		var pad: float = sin(TAU * f1 * u * duration_s) * 0.45 + sin(TAU * f2 * u * duration_s) * 0.25 * intensity
		var grit: float = rng.randf_range(-0.04, 0.04) * intensity
		out[i] = clampf((pad * pulse + grit) * 0.65, -1.0, 1.0)
	return _make_loop_wav(out)
