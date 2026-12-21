class_name AtmosphereController
extends Node3D

## Dynamic Weather, 24 h Day/Night Cycle & Atmospheric Ballistics Controller (Stage 4.4).
## Synchronizes DirectionalLight3D solar/lunar arcs, ProceduralSkyMaterial, Environment fog,
## CPU-tiered rain/snow precipitation, BallisticsSolver air density, and WindField3D gusts.

const WEATHER_STATES_PATH := "res://data/weather/weather_states.json"
const SKY_VOLUMETRIC_SHADER_PATH := "res://world/shaders/sky_volumetric_clouds.gdshader"

var weather_states: Dictionary = {}
var current_weather_id: String = "clear_day"
var target_weather_id: String = "clear_day"
var time_of_day_hours: float = 10.5
var day_speed_hours_per_sec: float = 0.0

var base_altitude_m: float = 0.0
var base_temperature_c: float = 15.0
var base_humidity_pct: float = 50.0
var base_wind_mps: Vector3 = Vector3(3.2, 0.0, -1.1)
var base_gust_mps: float = 0.85

var solar_elevation_deg: float = 48.0
var current_phase_name: String = "Day"
var visibility_factor: float = 1.0
var acoustic_masking_factor: float = 1.0
var solar_glint_multiplier: float = 1.0
var effective_fog_density: float = 0.00055
var current_wetness: float = 0.0
var current_snow_cover: float = 0.0
var cloud_coverage: float = 0.44

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var ballistics_solver: BallisticsSolver = null
var precipitation_anchor: Node3D = null
var pbr_library: PbrMaterialLibrary = null
var horizon_vista: HorizonVistaRing = null
var sky_shader_material: ShaderMaterial = null

var _rain_particles: CPUParticles3D = null
var _snow_particles: CPUParticles3D = null
var _precip_materials: Array[Material] = []
var _interior_zones: Array[InteriorExposureZone] = []
var terrain_materials: Array[ShaderMaterial] = []
var _active_interior_blend: float = 0.0
var _cloud_wind_offset: Vector2 = Vector2.ZERO
var _quality_tier_idx: int = int(QualityAdapter.Tier.MEDIUM)

var _from_params: Dictionary = {}
var _to_params: Dictionary = {}
var _current_params: Dictionary = {}
var _blend_t: float = 1.0
var _blend_duration_s: float = 0.0
var _last_emitted_phase: String = ""
var _last_emitted_weather: String = ""
var _quality_precip_scale: float = 1.0


func _init() -> void:
	load_weather_library()
	_from_params = _get_state_dict("clear_day")
	_to_params = _from_params.duplicate(true)
	_current_params = _from_params.duplicate(true)


func _ready() -> void:
	_ensure_precipitation()
	if EventBus != null and not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.connect(_on_quality_tier_changed)
	apply_atmosphere()


func _exit_tree() -> void:
	if EventBus != null and EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
		EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)
	_precip_materials.clear()
	_interior_zones.clear()
	terrain_materials.clear()


func register_interior_zone(zone: InteriorExposureZone) -> void:
	if zone != null and not _interior_zones.has(zone):
		_interior_zones.append(zone)


func register_terrain_material(mat: ShaderMaterial) -> void:
	if mat != null and not terrain_materials.has(mat):
		terrain_materials.append(mat)
		mat.set_shader_parameter("wetness_01", current_wetness)
		mat.set_shader_parameter("snow_cover_01", current_snow_cover)


func apply_quality_tier(tier_idx: int) -> void:
	_quality_tier_idx = clampi(tier_idx, 0, 4)
	var scales := [1.0, 1.0, 0.75, 0.50, 0.25]
	_quality_precip_scale = float(scales[_quality_tier_idx])
	apply_lighting_tier(_quality_tier_idx)
	if pbr_library != null:
		pbr_library.apply_quality_tier(_quality_tier_idx)
	_update_precipitation(base_wind_mps)


func apply_lighting_tier(tier_idx: int) -> Dictionary:
	var idx: int = clampi(tier_idx, 0, 4)
	var shadow_dists := [320.0, 260.0, 190.0, 110.0, 0.0]
	var shadow_modes := [
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_ORTHOGONAL,
		DirectionalLight3D.SHADOW_ORTHOGONAL,
	]
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = (idx < int(QualityAdapter.Tier.MOBILE_BATTERY))
		sun_light.directional_shadow_mode = shadow_modes[idx]
		sun_light.directional_shadow_max_distance = float(shadow_dists[idx])
	var active_method: String = RenderingServer.get_current_rendering_method() if DisplayServer.get_name() != "headless" else str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	var is_fp_rend: bool = (active_method == "forward_plus")
	var vol_fog: bool = is_fp_rend and idx <= int(QualityAdapter.Tier.HIGH)
	var ssao_on: bool = is_fp_rend and idx <= int(QualityAdapter.Tier.MEDIUM)
	var glow_on: bool = idx <= int(QualityAdapter.Tier.MEDIUM)
	var sdfgi_on: bool = is_fp_rend and idx == int(QualityAdapter.Tier.ULTRA)
	if is_instance_valid(world_env) and world_env.environment != null:
		var env: Environment = world_env.environment
		env.volumetric_fog_enabled = vol_fog
		env.ssao_enabled = ssao_on
		env.glow_enabled = glow_on
		env.sdfgi_enabled = sdfgi_on
	return {
		"tier": idx,
		"shadow_enabled": idx < int(QualityAdapter.Tier.MOBILE_BATTERY),
		"shadow_mode": int(shadow_modes[idx]),
		"shadow_max_distance_m": float(shadow_dists[idx]),
		"volumetric_fog": vol_fog,
		"ssao": ssao_on,
		"glow": glow_on,
		"sdfgi": sdfgi_on,
	}


func get_lighting_tier_snapshot() -> Dictionary:
	return apply_lighting_tier(_quality_tier_idx)


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func load_weather_library() -> bool:
	weather_states.clear()
	if not FileAccess.file_exists(WEATHER_STATES_PATH):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(WEATHER_STATES_PATH)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var raw: Variant = (parser.data as Dictionary).get("states", null)
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	weather_states = (raw as Dictionary).duplicate(true)
	return not weather_states.is_empty()


func list_weather_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for k: Variant in weather_states.keys():
		ids.append(str(k))
	ids.sort()
	return ids


func bind_world(
	p_world_env: WorldEnvironment,
	p_sun: DirectionalLight3D,
	p_solver: BallisticsSolver = null,
	p_biome: TerrainBiomeSpec = null,
	p_horizon: HorizonVistaRing = null
) -> void:
	world_env = p_world_env
	sun_light = p_sun
	ballistics_solver = p_solver
	if p_horizon != null:
		horizon_vista = p_horizon
	if p_biome != null:
		base_altitude_m = p_biome.altitude_m
		base_temperature_c = p_biome.temperature_c
		base_humidity_pct = p_biome.humidity_pct
		base_wind_mps = p_biome.base_wind_mps
	elif p_solver != null:
		base_altitude_m = p_solver.altitude_m
		base_temperature_c = p_solver.temperature_c
		base_humidity_pct = p_solver.humidity_pct
		base_wind_mps = p_solver.wind_field.base_wind_mps
		base_gust_mps = p_solver.wind_field.gust_amplitude_mps
	_ensure_sky_shader()
	apply_atmosphere()
	apply_quality_tier(_quality_tier_idx)


func set_time_of_day(hour_24: float) -> void:
	time_of_day_hours = fposmod(hour_24, 24.0)
	apply_atmosphere()


func transition_weather(weather_id: String, duration_s: float = 0.0) -> bool:
	if not weather_states.has(weather_id):
		return false
	_from_params = _current_params.duplicate(true)
	_to_params = _get_state_dict(weather_id)
	target_weather_id = weather_id
	_blend_duration_s = maxf(duration_s, 0.0)
	if _blend_duration_s <= 0.001:
		_blend_t = 1.0
		current_weather_id = weather_id
		_current_params = _to_params.duplicate(true)
	else:
		_blend_t = 0.0
	apply_atmosphere()
	return true


func step_atmosphere(delta_s: float) -> void:
	var dirty: bool = false
	if day_speed_hours_per_sec > 0.0:
		time_of_day_hours = fposmod(time_of_day_hours + delta_s * day_speed_hours_per_sec, 24.0)
		dirty = true
	if _blend_t < 1.0 and _blend_duration_s > 0.001:
		_blend_t = minf(_blend_t + delta_s / _blend_duration_s, 1.0)
		_current_params = _interpolate_params(_from_params, _to_params, _blend_t)
		if _blend_t >= 1.0:
			current_weather_id = target_weather_id
		dirty = true
	if is_instance_valid(precipitation_anchor):
		global_position = precipitation_anchor.global_position
		var best_blend: float = 0.0
		for z: InteriorExposureZone in _interior_zones:
			if is_instance_valid(z):
				best_blend = maxf(best_blend, z.evaluate_blend_at(precipitation_anchor.global_position))
		if absf(best_blend - _active_interior_blend) > 0.01:
			_active_interior_blend = lerpf(_active_interior_blend, best_blend, minf(delta_s * 5.0, 1.0))
			dirty = true
		var indoors_now: bool = _active_interior_blend >= 0.45
		if ServiceRegistry != null:
			var amb_srv: Object = ServiceRegistry.get_service(&"environmental_ambience")
			if amb_srv is EnvironmentalAmbienceController:
				var amb := amb_srv as EnvironmentalAmbienceController
				if amb.is_indoors != indoors_now:
					amb.set_environment_state(current_weather_id, indoors_now)
				amb.update_listener_zone(precipitation_anchor.global_position, {"indoors": indoors_now}, delta_s)
	var wind_mult: float = float(_current_params.get("wind_multiplier", 1.0))
	var wind_xz := Vector2(base_wind_mps.x, base_wind_mps.z) * wind_mult
	_cloud_wind_offset += wind_xz * delta_s * 0.0025
	if sky_shader_material != null:
		sky_shader_material.set_shader_parameter("cloud_wind_offset", _cloud_wind_offset)
	if dirty:
		apply_atmosphere()


func _physics_process(delta: float) -> void:
	step_atmosphere(delta)


func apply_atmosphere() -> void:
	# 1. Solar elevation across 24 h cycle (06:00 sunrise, 12:00 zenith, 18:00 sunset)
	solar_elevation_deg = -64.0 * cos((time_of_day_hours / 24.0) * TAU)
	current_phase_name = _classify_phase(time_of_day_hours)
	var sun_az_deg: float = (time_of_day_hours - 6.0) * 15.0 + 30.0
	var day_factor: float = clampf((solar_elevation_deg + 4.0) / 28.0, 0.0, 1.0)

	var sky_dim: float = float(_current_params.get("sky_dim", 1.0))
	var sun_scale: float = float(_current_params.get("sun_energy_scale", 1.0))
	effective_fog_density = float(_current_params.get("fog_density", 0.00055)) * lerpf(1.25, 1.0, day_factor)
	var fog_tint: Color = _arr_color(_current_params.get("fog_tint", [0.64, 0.72, 0.80]))
	visibility_factor = float(_current_params.get("visibility_factor", 1.0)) * lerpf(0.45, 1.0, day_factor)
	acoustic_masking_factor = float(_current_params.get("acoustic_masking_factor", 1.0))
	solar_glint_multiplier = float(_current_params.get("solar_glint_factor", 1.0)) * clampf(solar_elevation_deg / 30.0, 0.0, 1.0)
	current_wetness = _compute_wetness_factor()
	cloud_coverage = _compute_cloud_coverage()

	# 2. Directional sun / moonlight (always clamps elevation >= 10 deg above horizon for moon so shadows stay downward)
	var sun_dir_vec := Vector3(0.45, 0.55, -0.70).normalized()
	var active_light_col := Color(1.0, 0.96, 0.90)
	var active_light_energy: float = 1.25
	if is_instance_valid(sun_light):
		sun_light.shadow_bias = 0.025
		sun_light.directional_shadow_split_1 = 0.08
		sun_light.directional_shadow_split_2 = 0.25
		sun_light.directional_shadow_split_3 = 0.58
		if solar_elevation_deg >= 2.0:
			var elev: float = maxf(solar_elevation_deg, 4.0)
			var horizon_w: float = clampf((elev - 4.0) / 26.0, 0.0, 1.0)
			var dawn_col := Color(1.0, 0.66, 0.38)
			var noon_col := Color(1.0, 0.97, 0.92)
			sun_light.rotation_degrees = Vector3(-elev, sun_az_deg, 0.0)
			active_light_col = dawn_col.lerp(noon_col, horizon_w)
			active_light_energy = lerpf(0.42, 1.32, horizon_w) * sun_scale
			sun_light.light_color = active_light_col
			sun_light.light_energy = active_light_energy
		else:
			var moon_elev: float = clampf(-solar_elevation_deg * 0.75 + 14.0, 14.0, 52.0)
			sun_light.rotation_degrees = Vector3(-moon_elev, sun_az_deg + 165.0, 0.0)
			active_light_col = Color(0.56, 0.68, 0.90)
			active_light_energy = 0.24 * sky_dim
			sun_light.light_color = active_light_col
			sun_light.light_energy = active_light_energy
		sun_dir_vec = sun_light.global_transform.basis.z.normalized() if sun_light.is_inside_tree() else Vector3(
			sin(deg_to_rad(sun_az_deg)) * cos(deg_to_rad(maxf(solar_elevation_deg, 4.0))),
			sin(deg_to_rad(maxf(solar_elevation_deg, 4.0))),
			cos(deg_to_rad(sun_az_deg)) * cos(deg_to_rad(maxf(solar_elevation_deg, 4.0)))
		).normalized()

	# 3. Physical Volumetric Sky, Aerial Fog & Exposure Adaptation
	var night_top := Color(0.03, 0.05, 0.11)
	var day_top := Color(0.08, 0.21, 0.46)
	var dawn_hor := Color(0.76, 0.44, 0.28)
	var day_hor: Color = fog_tint
	var twilight_w: float = clampf(1.0 - absf(solar_elevation_deg) / 14.0, 0.0, 1.0)
	var comp_top: Color = night_top.lerp(day_top * sky_dim, day_factor)
	var hor_base: Color = Color(0.06, 0.09, 0.16).lerp(day_hor * sky_dim, day_factor)
	var comp_hor: Color = hor_base.lerp(dawn_hor * sky_dim, twilight_w * 0.65)
	var comp_ground: Color = Color(0.03, 0.04, 0.04).lerp(Color(0.12, 0.14, 0.11) * sky_dim, day_factor)

	if is_instance_valid(world_env) and world_env.environment != null:
		var env: Environment = world_env.environment
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = lerpf(1.0, 0.86, _active_interior_blend)
		env.fog_enabled = true
		env.fog_density = effective_fog_density
		env.fog_light_color = fog_tint * lerpf(0.22, 1.0, day_factor)
		env.fog_aerial_perspective = clampf(0.45 + (1.0 - visibility_factor) * 0.40, 0.25, 0.88)
		env.fog_sky_affect = 0.35
		env.volumetric_fog_density = clampf(effective_fog_density * 14.0, 0.004, 0.045)
		env.volumetric_fog_albedo = fog_tint
		env.glow_intensity = 0.25
		env.glow_bloom = 0.08
		env.ambient_light_energy = lerpf(lerpf(0.22, 0.55, day_factor) * sky_dim, 0.38, _active_interior_blend)

		_ensure_sky_shader()
		if sky_shader_material != null:
			sky_shader_material.set_shader_parameter("sun_direction", sun_dir_vec)
			sky_shader_material.set_shader_parameter("sun_color", active_light_col)
			sky_shader_material.set_shader_parameter("sun_energy", active_light_energy)
			sky_shader_material.set_shader_parameter("sky_top_color", comp_top)
			sky_shader_material.set_shader_parameter("sky_horizon_color", comp_hor)
			sky_shader_material.set_shader_parameter("ground_color", comp_ground)
			sky_shader_material.set_shader_parameter("cloud_lit_color", Color(0.96, 0.96, 0.95).lerp(dawn_hor * 1.15, twilight_w * 0.55) * lerpf(0.18, 1.0, day_factor))
			sky_shader_material.set_shader_parameter("cloud_shadow_color", Color(0.32, 0.38, 0.48) * lerpf(0.15, 1.0, day_factor) * sky_dim)
			sky_shader_material.set_shader_parameter("cloud_coverage", cloud_coverage)
			sky_shader_material.set_shader_parameter("cloud_wind_offset", _cloud_wind_offset)
			var haze_v: float = clampf(0.28 + (1.0 - visibility_factor) * 0.65, 0.15, 0.95)
			sky_shader_material.set_shader_parameter("haze_strength", haze_v)
			sky_shader_material.set_shader_parameter("moon_factor", 1.0 - day_factor)
		elif env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = comp_top
			sky_mat.sky_horizon_color = comp_hor
			sky_mat.ground_bottom_color = comp_ground
		if is_instance_valid(horizon_vista):
			horizon_vista.sync_atmosphere(env.fog_light_color, sun_dir_vec, clampf(0.32 + (1.0 - visibility_factor) * 0.58, 0.22, 0.92))

	if pbr_library != null:
		pbr_library.apply_weather_wetness(current_wetness)
	var p_kind: String = str(_to_params.get("precipitation", "none"))
	var p_int: float = clampf(float(_current_params.get("precipitation_intensity", 0.0)), 0.0, 1.0)
	current_snow_cover = p_int if p_kind == "snow" else (0.15 if current_weather_id == "clear_day" else 0.0)
	for tmat: ShaderMaterial in terrain_materials:
		if is_instance_valid(tmat):
			tmat.set_shader_parameter("wetness_01", current_wetness)
			tmat.set_shader_parameter("snow_cover_01", current_snow_cover)

	# 4. Couple Atmosphere -> BallisticsSolver + WindField3D
	var wind_mult: float = float(_current_params.get("wind_multiplier", 1.0))
	var gust_mult: float = float(_current_params.get("gust_multiplier", 1.0))
	var temp_delta: float = float(_current_params.get("temp_delta_c", 0.0))
	var hum_delta: float = float(_current_params.get("humidity_delta_pct", 0.0))
	var diurnal_temp_offset: float = lerpf(-4.5, 1.5, day_factor)
	var live_wind: Vector3 = base_wind_mps * wind_mult

	if ballistics_solver != null:
		ballistics_solver.altitude_m = base_altitude_m
		ballistics_solver.temperature_c = base_temperature_c + temp_delta + diurnal_temp_offset
		ballistics_solver.humidity_pct = clampf(base_humidity_pct + hum_delta, 5.0, 99.0)
		ballistics_solver.wind_field.base_wind_mps = live_wind
		ballistics_solver.wind_field.gust_amplitude_mps = base_gust_mps * gust_mult

	# 5. Precipitation emitters
	_update_precipitation(live_wind)

	# 6. EventBus signals (emit on state change)
	if EventBus != null:
		if target_weather_id != _last_emitted_weather:
			_last_emitted_weather = target_weather_id
			EventBus.weather_changed.emit(target_weather_id, visibility_factor, wind_mult)
		if current_phase_name != _last_emitted_phase:
			_last_emitted_phase = current_phase_name
			EventBus.time_of_day_changed.emit(time_of_day_hours, current_phase_name, solar_elevation_deg)


func _ensure_sky_shader() -> void:
	if is_instance_valid(world_env) and world_env.environment != null and world_env.environment.sky != null:
		if sky_shader_material == null and ResourceLoader.exists(SKY_VOLUMETRIC_SHADER_PATH):
			var sh: Shader = ResourceLoader.load(SKY_VOLUMETRIC_SHADER_PATH) as Shader
			if sh != null:
				sky_shader_material = ShaderMaterial.new()
				sky_shader_material.shader = sh
		if sky_shader_material != null:
			world_env.environment.sky.sky_material = sky_shader_material


func _compute_wetness_factor() -> float:
	var p_kind: String = str(_to_params.get("precipitation", "none"))
	var p_int: float = float(_current_params.get("precipitation_intensity", 0.0))
	if p_kind == "rain":
		return clampf(0.35 + p_int * 0.65, 0.0, 1.0)
	if p_kind == "snow":
		return clampf(p_int * 0.28, 0.0, 0.35)
	if target_weather_id == "overcast_mist":
		return 0.32
	return 0.0


func _compute_cloud_coverage() -> float:
	match target_weather_id:
		"heavy_rain":
			return 0.88
		"alpine_blizzard":
			return 0.92
		"overcast_mist":
			return 0.76
		"desert_haze":
			return 0.20
		_:
			return 0.44


func collect_materials() -> Array[Material]:
	_ensure_precipitation()
	_ensure_sky_shader()
	var mats: Array[Material] = _precip_materials.duplicate()
	if sky_shader_material != null and not mats.has(sky_shader_material):
		mats.append(sky_shader_material)
	return mats


func is_precipitation_active(kind: String = "") -> bool:
	if kind == "rain":
		return is_instance_valid(_rain_particles) and _rain_particles.emitting
	if kind == "snow":
		return is_instance_valid(_snow_particles) and _snow_particles.emitting
	return (is_instance_valid(_rain_particles) and _rain_particles.emitting) or (is_instance_valid(_snow_particles) and _snow_particles.emitting)


func _ensure_precipitation() -> void:
	if _rain_particles != null:
		return

	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "RainPrecipitation"
	_rain_particles.amount = 140
	_rain_particles.lifetime = 1.4
	_rain_particles.emitting = false
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	_rain_particles.position = Vector3(0.0, 14.0, 0.0)
	_rain_particles.gravity = Vector3.ZERO
	_rain_particles.initial_velocity_min = 12.0
	_rain_particles.initial_velocity_max = 16.0
	var rain_mesh := ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.018, 0.42, 0.018), 0.005)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.70, 0.78, 0.86, 0.45)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh.surface_set_material(0, rain_mat)
	_rain_particles.mesh = rain_mesh
	_precip_materials.append(rain_mat)
	add_child(_rain_particles)

	_snow_particles = CPUParticles3D.new()
	_snow_particles.name = "SnowPrecipitation"
	_snow_particles.amount = 120
	_snow_particles.lifetime = 3.8
	_snow_particles.emitting = false
	_snow_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow_particles.emission_box_extents = Vector3(20.0, 1.0, 20.0)
	_snow_particles.position = Vector3(0.0, 11.0, 0.0)
	_snow_particles.gravity = Vector3(0.0, -0.35, 0.0)
	_snow_particles.initial_velocity_min = 2.0
	_snow_particles.initial_velocity_max = 3.6
	var snow_mesh := ProceduralMeshLibrary.create_particle_sprite_mesh(Vector2(0.065, 0.065), true)
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.84, 0.88, 0.92, 0.72)
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_mesh.surface_set_material(0, snow_mat)
	_snow_particles.mesh = snow_mesh
	_precip_materials.append(snow_mat)
	add_child(_snow_particles)


func _update_precipitation(live_wind: Vector3) -> void:
	if _rain_particles == null or _snow_particles == null:
		return
	var p_kind: String = str(_to_params.get("precipitation", "none"))
	var intensity: float = float(_current_params.get("precipitation_intensity", 0.0))
	if _blend_t < 0.05 and intensity <= 0.05:
		p_kind = str(_from_params.get("precipitation", "none"))

	var wind_dir_rain := Vector3(live_wind.x * 0.4, -14.0, live_wind.z * 0.4).normalized()
	_rain_particles.direction = wind_dir_rain
	_rain_particles.spread = 8.0
	var rain_ratio: float = clampf(intensity * _quality_precip_scale, 0.0, 1.0)
	_rain_particles.emitting = (p_kind == "rain" and rain_ratio > 0.05)

	var wind_dir_snow := Vector3(live_wind.x * 0.85, -2.5, live_wind.z * 0.85).normalized()
	_snow_particles.direction = wind_dir_snow
	_snow_particles.spread = 22.0
	var snow_ratio: float = clampf(intensity * _quality_precip_scale, 0.0, 1.0)
	_snow_particles.emitting = (p_kind == "snow" and snow_ratio > 0.05)

	# Note: CPUParticles3D adjusts emitter count cleanly when scale changes while inactive/active
	var target_rain_amt: int = maxi(int(round(140.0 * _quality_precip_scale)), 16)
	if _rain_particles.amount != target_rain_amt:
		_rain_particles.amount = target_rain_amt
	var target_snow_amt: int = maxi(int(round(120.0 * _quality_precip_scale)), 16)
	if _snow_particles.amount != target_snow_amt:
		_snow_particles.amount = target_snow_amt


func _get_state_dict(weather_id: String) -> Dictionary:
	if weather_states.has(weather_id):
		return (weather_states[weather_id] as Dictionary).duplicate(true)
	return {
		"fog_density": 0.00055,
		"fog_tint": [0.64, 0.72, 0.80],
		"sky_dim": 1.0,
		"sun_energy_scale": 1.0,
		"wind_multiplier": 1.0,
		"gust_multiplier": 1.0,
		"temp_delta_c": 0.0,
		"humidity_delta_pct": 0.0,
		"precipitation": "none",
		"precipitation_intensity": 0.0,
		"solar_glint_factor": 1.0,
		"visibility_factor": 1.0,
		"acoustic_masking_factor": 1.0,
	}


func _interpolate_params(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := b.duplicate(true)
	for k: String in [
		"fog_density", "sky_dim", "sun_energy_scale", "wind_multiplier", "gust_multiplier",
		"temp_delta_c", "humidity_delta_pct", "precipitation_intensity",
		"solar_glint_factor", "visibility_factor", "acoustic_masking_factor",
	]:
		out[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), t)
	var ca: Color = _arr_color(a.get("fog_tint", [0.6, 0.7, 0.8]))
	var cb: Color = _arr_color(b.get("fog_tint", [0.6, 0.7, 0.8]))
	var cm: Color = ca.lerp(cb, t)
	out["fog_tint"] = [cm.r, cm.g, cm.b]
	return out


static func _arr_color(v: Variant) -> Color:
	if typeof(v) == TYPE_ARRAY:
		var a: Array = v as Array
		if a.size() >= 3:
			return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
	return Color(0.64, 0.72, 0.80, 1.0)


static func _classify_phase(hour_24: float) -> String:
	if hour_24 >= 5.0 and hour_24 < 7.5:
		return "Dawn"
	if hour_24 >= 7.5 and hour_24 < 17.5:
		return "Day"
	if hour_24 >= 17.5 and hour_24 < 20.0:
		return "Dusk"
	return "Night"
