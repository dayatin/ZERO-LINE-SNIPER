extends RefCounted

## Subphase P29.2 Integration & Unit Suite — Realistic Wildlife Locomotion & Animation.
## Verifies:
##   1. Quadruped gait transitions (IDLE -> WALK -> TROT -> GALLOP) & terrain-slope pitch/roll alignment.
##   2. Avian aerodynamic banking on turns, climb FLAP vs. level SOAR cadence, and altitude clamping.
##   3. Aquatic subsurface depth clamping strictly below water_surface_y - 0.35 m and dart acceleration.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	var reg := WildlifeSpeciesRegistry.new()
	var deer_spec: Dictionary = reg.get_species("boreal_red_deer")
	var eagle_spec: Dictionary = reg.get_species("canyon_eagle")
	var trout_spec: Dictionary = reg.get_species("tarn_trout")

	# 1. Quadruped gaits & terrain slope alignment
	var q_st := WildlifeLocomotionController.LocomotionState.new()
	q_st.position = Vector3.ZERO
	var slope_n := Vector3(0.0, 0.866, 0.5).normalized()
	var walk_r: Dictionary = WildlifeLocomotionController.step_quadruped(q_st, deer_spec, Vector3(0, 0, 20), 0.15, 0.4, 2.5, slope_n)
	_check(str(walk_r.get("gait", "")) == "WALK" and is_equal_approx(q_st.position.y, 2.5), "Low-urgency quadruped selects WALK gait and snaps to ground_y")
	var aligned_b: Basis = walk_r.get("basis", Basis.IDENTITY) as Basis
	_check(aligned_b.y.dot(slope_n) > 0.99, "Quadruped basis up-vector aligns to sloped terrain normal")

	var gal_r: Dictionary = {}
	for _i: int in range(6):
		gal_r = WildlifeLocomotionController.step_quadruped(q_st, deer_spec, Vector3(0, 0, 80), 0.95, 0.25, 2.5, slope_n)
	_check(str(gal_r.get("gait", "")) == "GALLOP" and str(gal_r.get("anim_clip", "")) == "Flee_Gallop", "High-urgency quadruped accelerates into GALLOP / Flee_Gallop")

	# 2. Avian banking, climb FLAP vs level SOAR, and altitude clamp
	var a_st := WildlifeLocomotionController.LocomotionState.new()
	a_st.position = Vector3(0.0, 12.0, 0.0)
	var climb_r: Dictionary = WildlifeLocomotionController.step_avian(a_st, eagle_spec, Vector3(30.0, 28.0, 10.0), 0.3, 0.25, 4.0, 50.0)
	_check(str(climb_r.get("gait", "")) == "FLAP" and absf(float(climb_r.get("bank_rad", 0.0))) > 0.05, "Turning climbing eagle flaps wings and banks aerodynamically")
	var soar_r: Dictionary = WildlifeLocomotionController.step_avian(a_st, eagle_spec, a_st.position + Vector3(0, 0, 40), 0.1, 0.25, 4.0, 50.0)
	_check(str(soar_r.get("gait", "")) == "SOAR" and str(soar_r.get("anim_clip", "")) == "Thermal_Glide", "Level low-urgency eagle transitions to SOAR / Thermal_Glide")
	var clamp_r: Dictionary = WildlifeLocomotionController.step_avian(a_st, eagle_spec, Vector3(0, 200, 0), 0.8, 10.0, 4.0, 50.0)
	_check((clamp_r.get("position", Vector3.ZERO) as Vector3).y <= 50.01, "Avian altitude clamped cleanly to max_alt_y (50m)")

	# 3. Aquatic subsurface depth clamping & dart speed
	var s_st := WildlifeLocomotionController.LocomotionState.new()
	s_st.position = Vector3(0.0, -1.0, 0.0)
	var swim_r: Dictionary = WildlifeLocomotionController.step_aquatic(s_st, trout_spec, Vector3(10.0, 5.0, 0.0), 0.85, 0.5, -0.45, -8.0)
	_check((swim_r.get("position", Vector3.ZERO) as Vector3).y <= -0.80 + 0.01, "Aquatic species strictly clamped below water_surface_y - 0.35m")
	_check(str(swim_r.get("gait", "")) == "DART", "High-urgency trout enters DART gait")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
