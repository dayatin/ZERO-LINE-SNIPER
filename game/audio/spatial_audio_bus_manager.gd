class_name SpatialAudioBusManager
extends RefCounted

## Named AudioServer Bus Topology & Environmental Acoustic DSP Controller (Stage 7.4).
## Configures Master -> {SFX, Weapons, Ambience, Music, Dialogue} buses cleanly and drives
## interior bunker vs. alpine exterior reverb, storm LPF damping, and time-dilation audio scaling.

const BUS_SPECS := ["SFX", "Weapons", "Ambience", "Music", "Dialogue"]

var is_indoors: bool = false
var current_weather_id: String = "clear_day"
var indoor_reverb_wet: float = 0.08
var storm_lpf_cutoff_hz: float = 16500.0
var time_scale_lpf_hz: float = 18500.0
var time_scale_pitch: float = 1.0

var _initialized: bool = false
var _sfx_reverb: AudioEffectReverb = null
var _amb_lpf: AudioEffectLowPassFilter = null
var _master_lpf: AudioEffectLowPassFilter = null


func ensure_buses() -> void:
	if _initialized:
		return
	for bus_name: String in BUS_SPECS:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx == -1:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")

	var sfx_idx: int = AudioServer.get_bus_index(&"SFX")
	if sfx_idx != -1:
		_sfx_reverb = _get_or_add_effect(sfx_idx, AudioEffectReverb) as AudioEffectReverb
	var amb_idx: int = AudioServer.get_bus_index(&"Ambience")
	if amb_idx != -1:
		_amb_lpf = _get_or_add_effect(amb_idx, AudioEffectLowPassFilter) as AudioEffectLowPassFilter
	_master_lpf = _get_or_add_effect(0, AudioEffectLowPassFilter) as AudioEffectLowPassFilter
	_initialized = true
	set_acoustic_space(is_indoors, current_weather_id)


func set_acoustic_space(p_indoors: bool, p_weather_id: String) -> void:
	ensure_buses()
	is_indoors = p_indoors
	current_weather_id = p_weather_id

	indoor_reverb_wet = 0.42 if is_indoors else 0.08
	if _sfx_reverb != null:
		_sfx_reverb.wet = indoor_reverb_wet
		_sfx_reverb.room_size = 0.68 if is_indoors else 0.34
		_sfx_reverb.damping = 0.38 if is_indoors else 0.72

	var stormy: bool = (p_weather_id == "heavy_rain" or p_weather_id == "alpine_blizzard")
	if is_indoors:
		storm_lpf_cutoff_hz = 2600.0 if stormy else 6400.0
	else:
		storm_lpf_cutoff_hz = 3400.0 if stormy else 16500.0

	if _amb_lpf != null:
		_amb_lpf.cutoff_hz = storm_lpf_cutoff_hz


func apply_time_dilation_audio(time_scale: float) -> void:
	ensure_buses()
	var ts: float = clampf(time_scale, 0.10, 1.0)
	time_scale_pitch = ts
	var u: float = clampf((ts - 0.14) / (1.0 - 0.14), 0.0, 1.0)
	time_scale_lpf_hz = lerpf(1350.0, 18500.0, u)
	if _master_lpf != null:
		_master_lpf.cutoff_hz = time_scale_lpf_hz


func set_bus_volume_db(bus_name: String, db: float) -> bool:
	ensure_buses()
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return false
	AudioServer.set_bus_volume_db(idx, clampf(db, -60.0, 6.0))
	return true


func _get_or_add_effect(bus_idx: int, effect_cls: Variant) -> AudioEffect:
	for ei: int in range(AudioServer.get_bus_effect_count(bus_idx)):
		var fx: AudioEffect = AudioServer.get_bus_effect(bus_idx, ei)
		if is_instance_of(fx, effect_cls):
			return fx
	var created: AudioEffect = effect_cls.new() as AudioEffect
	AudioServer.add_bus_effect(bus_idx, created)
	return created
