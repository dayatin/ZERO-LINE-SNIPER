extends RefCounted

## Integration tests for Stage 4.4 Dynamic Weather & Lighting inside BorealOutpostLevel:
## 1. BorealOutpostLevel registers AtmosphereController in ServiceRegistry & binds sun/fog/solver.
## 2. Transitioning clear_day -> heavy_rain -> alpine_blizzard activates rain/snow CPUParticles3D,
##    updates Environment.fog_density, and emits EventBus weather/time_of_day signals.
## 3. Storm crosswind increases lateral projectile deflection at 95 m vs calm clear conditions.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for dynamic weather integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var ac: AtmosphereController = level.atmosphere_controller
	var reg_ac: Variant = ServiceRegistry.get_service(&"atmosphere_controller") if ServiceRegistry != null else null
	if ac != null and reg_ac == ac and ac.world_env == level.world_environment and ac.sun_light == level.sun_light:
		passed += 1
	else:
		failed += 1
		errors.append("BorealOutpostLevel failed to wire/register AtmosphereController")

	# 2. Verify precipitation activation & EventBus signals on weather + time-of-day shifts
	var weather_events: Array[String] = []
	var phase_events: Array[String] = []
	var w_cb := func(wid: String, _vis: float, _wm: float) -> void:
		weather_events.append(wid)
	var t_cb := func(_h: float, pname: String, _el: float) -> void:
		phase_events.append(pname)
	if EventBus != null:
		EventBus.weather_changed.connect(w_cb)
		EventBus.time_of_day_changed.connect(t_cb)

	var clear_fog: float = level.world_environment.environment.fog_density
	ac.transition_weather("heavy_rain", 0.0)
	var rain_on: bool = ac.is_precipitation_active("rain") and not ac.is_precipitation_active("snow")

	ac.transition_weather("alpine_blizzard", 0.0)
	ac.set_time_of_day(18.5) # Dusk
	var snow_on: bool = ac.is_precipitation_active("snow") and not ac.is_precipitation_active("rain")
	var blizzard_fog: float = level.world_environment.environment.fog_density
	await tree.process_frame

	if EventBus != null:
		if EventBus.weather_changed.is_connected(w_cb):
			EventBus.weather_changed.disconnect(w_cb)
		if EventBus.time_of_day_changed.is_connected(t_cb):
			EventBus.time_of_day_changed.disconnect(t_cb)

	if rain_on and snow_on and blizzard_fog > clear_fog * 5.0 and weather_events.has("alpine_blizzard") and phase_events.has("Dusk"):
		passed += 1
	else:
		failed += 1
		errors.append("Dynamic weather transition failed: rain=%s snow=%s fog=%.5f->%.5f ev=%s phase=%s" % [
			str(rain_on), str(snow_on), clear_fog, blizzard_fog, str(weather_events), str(phase_events)
		])

	# 3. Verify RK4 horizontal wind drift increases measurably from clear_day to alpine_blizzard (2.15x wind)
	var db := WeaponDatabase.new()
	db.load_all()
	var ammo: AmmoSpec = db.get_ammo("762_match")
	var solver: BallisticsSolver = level.projectile_manager.solver
	solver.wind_field.gust_amplitude_mps = 0.0

	ac.set_time_of_day(12.0)
	ac.transition_weather("clear_day", 0.0)
	solver.wind_field.gust_amplitude_mps = 0.0
	var p_clear := Vector3(0.0, 10.0, 0.0)
	var v_clear := Vector3(0.0, 0.0, -ammo.muzzle_velocity_mps)
	for _s: int in range(30):
		var step_c: Dictionary = solver.step_rk4(p_clear, v_clear, 0.01, ammo, null, 0.0)
		p_clear = step_c["pos"]
		v_clear = step_c["vel"]

	ac.transition_weather("alpine_blizzard", 0.0)
	solver.wind_field.gust_amplitude_mps = 0.0
	var p_storm := Vector3(0.0, 10.0, 0.0)
	var v_storm := Vector3(0.0, 0.0, -ammo.muzzle_velocity_mps)
	for _s: int in range(30):
		var step_s: Dictionary = solver.step_rk4(p_storm, v_storm, 0.01, ammo, null, 0.0)
		p_storm = step_s["pos"]
		v_storm = step_s["vel"]

	if absf(p_storm.x) > absf(p_clear.x) * 1.8:
		passed += 1
	else:
		failed += 1
		errors.append("Storm wind drift mismatch: clear_x=%.4f storm_x=%.4f" % [p_clear.x, p_storm.x])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
