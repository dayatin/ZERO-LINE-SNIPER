class_name EnvironmentalAmbienceController
extends Node3D

## Spatial Environmental Ambience, Indoor/Outdoor Acoustic Transition & Alarm SFX (Stage 7.4).
## Drives weather-reactive wind/storm/bunker ambient loops and 3D spatialized cues cleanly.

const SPATIAL_POOL_SIZE := 8

var bus_manager: SpatialAudioBusManager = SpatialAudioBusManager.new()
var audio_bank: ProceduralAudioBank = ProceduralAudioBank.new()
var auto_listen_events: bool = true

var current_weather_id: String = "clear_day"
var is_indoors: bool = false
var spatial_cues_played: int = 0
var wind_volume_db: float = -14.0
var storm_volume_db: float = -60.0
var bunker_volume_db: float = -60.0
var forest_volume_db: float = -60.0
var river_volume_db: float = -60.0
var ridge_volume_db: float = -60.0
var roof_rain_volume_db: float = -60.0

var zone_forest_01: float = 0.0
var zone_water_01: float = 0.0
var zone_ridge_01: float = 0.0
var zone_roof_rain_01: float = 0.0

var _wind_player: AudioStreamPlayer = null
var _storm_player: AudioStreamPlayer = null
var _bunker_player: AudioStreamPlayer = null
var _forest_player: AudioStreamPlayer = null
var _river_player: AudioStreamPlayer = null
var _ridge_player: AudioStreamPlayer = null
var _roof_rain_player: AudioStreamPlayer = null
var _spatial_voices: Array[AudioStreamPlayer3D] = []
var _next_spatial_idx: int = 0
var _bird_cooldown_s: float = 1.2


func _ready() -> void:
	bus_manager.ensure_buses()
	audio_bank.build_all()
	_ensure_players()
	if auto_listen_events and EventBus != null:
		if not EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.connect(_on_weather_changed)
		if not EventBus.wildlife_alarm_triggered.is_connected(_on_wildlife_alarm_triggered):
			EventBus.wildlife_alarm_triggered.connect(_on_wildlife_alarm_triggered)
		if not EventBus.cutscene_vfx_triggered.is_connected(_on_cutscene_vfx_triggered):
			EventBus.cutscene_vfx_triggered.connect(_on_cutscene_vfx_triggered)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_owned()


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.disconnect(_on_weather_changed)
		if EventBus.wildlife_alarm_triggered.is_connected(_on_wildlife_alarm_triggered):
			EventBus.wildlife_alarm_triggered.disconnect(_on_wildlife_alarm_triggered)
		if EventBus.cutscene_vfx_triggered.is_connected(_on_cutscene_vfx_triggered):
			EventBus.cutscene_vfx_triggered.disconnect(_on_cutscene_vfx_triggered)
	_cleanup_owned()


func _cleanup_owned() -> void:
	for p: AudioStreamPlayer in [_wind_player, _storm_player, _bunker_player, _forest_player, _river_player, _ridge_player, _roof_rain_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			if p.get_parent() == null:
				p.free()
	_wind_player = null
	_storm_player = null
	_bunker_player = null
	_forest_player = null
	_river_player = null
	_ridge_player = null
	_roof_rain_player = null
	for v: AudioStreamPlayer3D in _spatial_voices:
		if is_instance_valid(v):
			v.stop()
			v.stream = null
			if v.get_parent() == null:
				v.free()
	_spatial_voices.clear()


func _ensure_players() -> void:
	if _wind_player != null:
		return
	bus_manager.ensure_buses()
	audio_bank.build_all()
	_wind_player = _create_bed_player("AmbWindPlayer", "amb_wind_alpine")
	_storm_player = _create_bed_player("AmbStormPlayer", "amb_rain_storm")
	_bunker_player = _create_bed_player("AmbBunkerPlayer", "amb_bunker_hum")
	_forest_player = _create_bed_player("AmbForestPinesPlayer", "amb_forest_pines")
	_river_player = _create_bed_player("AmbRiverFlowPlayer", "amb_river_flow")
	_ridge_player = _create_bed_player("AmbRidgeHowlPlayer", "amb_ridge_howl")
	_roof_rain_player = _create_bed_player("AmbRoofRainPlayer", "amb_roof_rain")
	for i: int in range(SPATIAL_POOL_SIZE):
		var s3 := AudioStreamPlayer3D.new()
		s3.name = "EnvSpatial3D_%d" % i
		s3.bus = &"SFX"
		s3.max_distance = 450.0
		if is_inside_tree():
			add_child(s3)
		_spatial_voices.append(s3)
	set_environment_state(current_weather_id, is_indoors)


func _create_bed_player(node_name: String, clip_id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = &"Ambience"
	p.stream = audio_bank.get_stream(clip_id)
	p.volume_db = -60.0
	if is_inside_tree():
		add_child(p)
	return p


func set_environment_state(weather_id: String, p_indoors: bool) -> void:
	_ensure_players()
	current_weather_id = weather_id
	is_indoors = p_indoors
	bus_manager.set_acoustic_space(p_indoors, weather_id)

	var stormy: bool = (weather_id == "heavy_rain" or weather_id == "alpine_blizzard")
	wind_volume_db = -24.0 if p_indoors else (-10.0 if stormy else -15.0)
	storm_volume_db = (-26.0 if p_indoors else -8.0) if stormy else -60.0
	bunker_volume_db = -14.0 if p_indoors else -60.0

	_wind_player.volume_db = wind_volume_db
	_storm_player.volume_db = storm_volume_db
	_bunker_player.volume_db = bunker_volume_db

	if EventBus != null:
		EventBus.audio_environment_changed.emit(weather_id, p_indoors, bus_manager.indoor_reverb_wet)


func update_listener_zone(listener_pos: Vector3, zone_hints: Dictionary = {}, delta_s: float = 0.1) -> Dictionary:
	_ensure_players()
	var t_forest: float = clampf(float(zone_hints.get("forest", 0.0)), 0.0, 1.0)
	var t_water: float = clampf(float(zone_hints.get("water", 0.0)), 0.0, 1.0)
	if not zone_hints.has("water") and zone_hints.has("water_pos") and zone_hints["water_pos"] is Vector3:
		var wpos: Vector3 = zone_hints["water_pos"] as Vector3
		t_water = clampf(1.0 - (listener_pos.distance_to(wpos) / 28.0), 0.0, 1.0)
	var t_ridge: float = clampf(float(zone_hints.get("ridge", clampf((listener_pos.y - 8.0) / 14.0, 0.0, 1.0))), 0.0, 1.0)
	var ind: bool = bool(zone_hints.get("indoors", is_indoors))
	var wet_roof: bool = ind and (current_weather_id in ["heavy_rain", "overcast_mist", "alpine_blizzard"])
	var t_roof: float = 1.0 if wet_roof else 0.0

	if ind:
		t_forest *= 0.25
		t_water *= 0.20
		t_ridge *= 0.15

	var rate: float = maxf(delta_s, 0.01) * 2.2
	zone_forest_01 = move_toward(zone_forest_01, t_forest, rate)
	zone_water_01 = move_toward(zone_water_01, t_water, rate)
	zone_ridge_01 = move_toward(zone_ridge_01, t_ridge, rate)
	zone_roof_rain_01 = move_toward(zone_roof_rain_01, t_roof, rate)

	forest_volume_db = lerpf(-60.0, -14.0, zone_forest_01)
	river_volume_db = lerpf(-60.0, -12.0, zone_water_01)
	ridge_volume_db = lerpf(-60.0, -11.0, zone_ridge_01)
	roof_rain_volume_db = lerpf(-60.0, -15.0, zone_roof_rain_01)

	_forest_player.volume_db = forest_volume_db
	_river_player.volume_db = river_volume_db
	_ridge_player.volume_db = ridge_volume_db
	_roof_rain_player.volume_db = roof_rain_volume_db

	if not ind and current_weather_id == "clear_day" and zone_forest_01 > 0.35:
		_bird_cooldown_s -= delta_s
		if _bird_cooldown_s <= 0.0:
			_bird_cooldown_s = 6.5
			play_distant_wildlife_cue(listener_pos + Vector3(14.0, 4.5, -18.0))

	return {
		"forest_01": zone_forest_01,
		"water_01": zone_water_01,
		"ridge_01": zone_ridge_01,
		"roof_rain_01": zone_roof_rain_01,
	}


func play_distant_wildlife_cue(world_pos: Vector3) -> bool:
	return play_spatial_sfx("bird_songbird", world_pos, -12.0)


func play_spatial_sfx(clip_id: String, world_pos: Vector3, volume_db: float = -4.0) -> bool:
	_ensure_players()
	var st: AudioStreamWAV = audio_bank.get_stream(clip_id)
	if st == null or _spatial_voices.is_empty():
		return false
	var player: AudioStreamPlayer3D = _spatial_voices[_next_spatial_idx % _spatial_voices.size()]
	_next_spatial_idx += 1
	if player.is_inside_tree():
		player.global_position = world_pos
	else:
		player.position = world_pos
	player.stream = st
	player.volume_db = volume_db
	if player.is_inside_tree() and DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy":
		player.play()
	spatial_cues_played += 1
	return true


func _on_weather_changed(weather_id: String, _vis: float, _wind_m: float) -> void:
	set_environment_state(weather_id, is_indoors)


func _on_wildlife_alarm_triggered(_flock_id: String, origin: Vector3, _cause: String) -> void:
	play_spatial_sfx("crow_caw", origin, -2.0)


func _on_cutscene_vfx_triggered(_seq_id: String, preset: String, world_pos: Vector3) -> void:
	if preset == "radar_sabotage_arc" or preset == "dust_shockwave":
		play_spatial_sfx("radar_sabotage_boom", world_pos, -1.0)
