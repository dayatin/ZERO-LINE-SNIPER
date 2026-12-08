extends RefCounted

## Unit tests for Stage 4.4 AtmosphereController, Day/Night Cycle & Weather Ballistics:
## 1. All 5 weather states load from game/data/weather/weather_states.json.
## 2. 24 h solar cycle shifts phase/elevation cleanly and clamps shadow direction downward at Night.
## 3. Smooth weather blending updates visibility, glint, acoustic masking, wind gusts, and air density.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var ac := AtmosphereController.new()
	var ids: PackedStringArray = ac.list_weather_ids()
	if ids.size() == 5 and ids.has("alpine_blizzard") and ids.has("heavy_rain") and ids.has("desert_haze"):
		passed += 1
	else:
		failed += 1
		errors.append("Expected 5 weather states, got %s" % str(ids))

	var solver := BallisticsSolver.new()
	var biome := TerrainBiomeSpec.load_biome("boreal_alpine")
	var sun := DirectionalLight3D.new()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	we.environment = env

	ac.bind_world(we, sun, solver, biome)

	# 2. Check Dawn, Day, Dusk, and Night phases & safe downward shadows
	ac.set_time_of_day(6.0)
	var dawn_phase: String = ac.current_phase_name
	var dawn_shadow_x: float = sun.rotation_degrees.x
	ac.set_time_of_day(12.0)
	var noon_phase: String = ac.current_phase_name
	var noon_energy: float = sun.light_energy
	var noon_glint: float = ac.solar_glint_multiplier
	ac.set_time_of_day(0.0)
	var night_phase: String = ac.current_phase_name
	var night_energy: float = sun.light_energy
	var night_shadow_x: float = sun.rotation_degrees.x
	var night_glint: float = ac.solar_glint_multiplier

	if (
		dawn_phase == "Dawn"
		and noon_phase == "Day"
		and night_phase == "Night"
		and dawn_shadow_x < 0.0
		and night_shadow_x <= -14.0
		and noon_energy > night_energy * 3.0
		and noon_glint > 0.85
		and is_equal_approx(night_glint, 0.0)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Day/night solar arc mismatch: phases=%s/%s/%s night_x=%.1f energy=%.2f/%.2f glint=%.2f/%.2f" % [
			dawn_phase, noon_phase, night_phase, night_shadow_x, noon_energy, night_energy, noon_glint, night_glint
		])

	# 3. Check desert_haze vs alpine_blizzard temperature/air-density, wind gusts, and gradual transition
	ac.set_time_of_day(12.0)
	ac.transition_weather("desert_haze", 0.0)
	var hot_rho: float = solver.get_air_density()
	var hot_wind: float = solver.wind_field.base_wind_mps.length()

	ac.transition_weather("alpine_blizzard", 2.0)
	ac.step_atmosphere(1.0)
	var mid_blend_wind: float = solver.wind_field.base_wind_mps.length()
	ac.step_atmosphere(1.0)
	var cold_rho: float = solver.get_air_density()
	var cold_wind: float = solver.wind_field.base_wind_mps.length()

	if (
		cold_rho > hot_rho * 1.07
		and cold_wind > mid_blend_wind
		and mid_blend_wind > hot_wind
		and ac.visibility_factor < 0.45
		and ac.acoustic_masking_factor > 1.4
	):
		passed += 1
	else:
		failed += 1
		errors.append("Weather ballistic shift failed: rho=%.3f->%.3f wind=%.2f->%.2f->%.2f vis=%.2f" % [
			hot_rho, cold_rho, hot_wind, mid_blend_wind, cold_wind, ac.visibility_factor
		])

	# 4. Stage 12.2: Volumetric cloud shader binding, PbrMaterialLibrary wetness coupling & InteriorExposureZone
	var pbr := PbrMaterialLibrary.new()
	ac.pbr_library = pbr
	ac.transition_weather("heavy_rain", 0.0)
	var rain_cov: float = ac.cloud_coverage
	var rain_wet: float = pbr.current_wetness
	ac.transition_weather("clear_day", 0.0)
	var clear_cov: float = ac.cloud_coverage
	var clear_wet: float = pbr.current_wetness

	var iz := InteriorExposureZone.new()
	iz.zone_size = Vector3(6.0, 4.0, 6.0)
	iz.transition_margin_m = 2.0
	var blend_in: float = iz.evaluate_blend_at(Vector3.ZERO)
	var blend_edge: float = iz.evaluate_blend_at(Vector3(4.0, 0.0, 0.0))
	var blend_out: float = iz.evaluate_blend_at(Vector3(10.0, 0.0, 0.0))

	if (
		ac.sky_shader_material != null
		and we.environment.sky.sky_material == ac.sky_shader_material
		and rain_cov >= 0.85
		and clear_cov < rain_cov
		and rain_wet >= 0.80
		and is_equal_approx(clear_wet, 0.0)
		and is_equal_approx(blend_in, 1.0)
		and blend_edge > 0.25 and blend_edge < 0.75
		and is_equal_approx(blend_out, 0.0)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 12.2 volumetric sky / wetness / interior zone check failed: wet=%.2f->%.2f blend=%.2f/%.2f/%.2f" % [
			rain_wet, clear_wet, blend_in, blend_edge, blend_out
		])

	iz.free()
	we.free()
	sun.free()
	ac.free()
	return {"passed": passed, "failed": failed, "errors": errors}
