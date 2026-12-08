class_name OpticController
extends RefCounted

## Controls variable scope magnification, FFP vs SFP reticle angular subtensions,
## cartridge-aware elevation zeroing, MIL/MOA turret clicks, eye-box parallax, and glint.

const ZERO_DISTANCES_M := [100.0, 200.0, 300.0, 400.0, 500.0, 600.0, 800.0, 1000.0]
const GRAVITY := 9.80665
const RAD_PER_MIL := 0.001
const RAD_PER_MOA := 0.0002908882

var spec: OpticSpec
var zoom_step_idx: int = 0
var zero_distance_idx: int = 2 # Default 300m zero
var windage_clicks: int = 0
var elevation_trim_clicks: int = 0
var reticle_illuminated: bool = false
var eye_box_shadow: float = 0.0 # 0 = crystal clear, 1 = severe parallax darkening


func _init(initial_spec: OpticSpec = null) -> void:
	if initial_spec != null:
		equip_optic(initial_spec)


func equip_optic(new_spec: OpticSpec) -> void:
	spec = new_spec
	zoom_step_idx = 0
	windage_clicks = 0
	elevation_trim_clicks = 0
	reticle_illuminated = false
	eye_box_shadow = 0.0


func is_magnified_scope() -> bool:
	return spec != null and spec.max_magnification > 1.05


func get_magnification() -> float:
	if spec == null or spec.zoom_steps.is_empty():
		return 1.0
	return spec.zoom_steps[clampi(zoom_step_idx, 0, spec.zoom_steps.size() - 1)]


func get_zero_distance_m() -> float:
	return ZERO_DISTANCES_M[clampi(zero_distance_idx, 0, ZERO_DISTANCES_M.size() - 1)]


func cycle_zoom(direction: int) -> float:
	if spec == null or spec.zoom_steps.size() <= 1:
		return get_magnification()
	zoom_step_idx = clampi(zoom_step_idx + signi(direction), 0, spec.zoom_steps.size() - 1)
	if EventBus != null:
		EventBus.optic_state_changed.emit(get_magnification(), get_zero_distance_m(), windage_clicks, reticle_illuminated)
	return get_magnification()


func cycle_zero_distance(direction: int) -> float:
	zero_distance_idx = clampi(zero_distance_idx + signi(direction), 0, ZERO_DISTANCES_M.size() - 1)
	if EventBus != null:
		EventBus.optic_state_changed.emit(get_magnification(), get_zero_distance_m(), windage_clicks, reticle_illuminated)
	return get_zero_distance_m()


func adjust_windage_clicks(delta_clicks: int) -> int:
	if spec == null:
		return 0
	windage_clicks = clampi(windage_clicks + delta_clicks, -spec.max_windage_clicks, spec.max_windage_clicks)
	if EventBus != null:
		EventBus.optic_state_changed.emit(get_magnification(), get_zero_distance_m(), windage_clicks, reticle_illuminated)
	return windage_clicks


func toggle_illumination() -> bool:
	if spec == null or not spec.supports_illumination:
		reticle_illuminated = false
		return false
	reticle_illuminated = not reticle_illuminated
	if EventBus != null:
		EventBus.optic_state_changed.emit(get_magnification(), get_zero_distance_m(), windage_clicks, reticle_illuminated)
	return reticle_illuminated


func compute_optical_fov_deg(base_fov_deg: float = 70.0) -> float:
	var mag: float = maxf(get_magnification(), 1.0)
	if not is_magnified_scope():
		return 56.0 # Crisp iron-sight cheek-weld FOV
	var half_rad: float = atan(tan(deg_to_rad(base_fov_deg * 0.5)) / mag)
	return clampf(rad_to_deg(half_rad * 2.0), 1.5, base_fov_deg)


func get_aim_sensitivity_scale() -> float:
	# Smooth zoom-compensated sensitivity so 16x-24x holds feel steady
	var mag: float = maxf(get_magnification(), 1.0)
	return 1.0 / sqrt(mag)


func get_click_angle_rad() -> float:
	if spec == null:
		return RAD_PER_MIL * 0.1
	var unit_rad: float = RAD_PER_MOA if spec.reticle_unit == "MOA" else RAD_PER_MIL
	return spec.click_value * unit_rad


func get_windage_offset_rad() -> float:
	return float(windage_clicks) * get_click_angle_rad()


func compute_zero_pitch_rad(ammo: AmmoSpec) -> float:
	# Computes ballistic elevation angle for active zero distance & cartridge profile
	var dist: float = get_zero_distance_m()
	var v0: float = ammo.muzzle_velocity_mps if ammo != null else 860.0
	var mass: float = ammo.bullet_mass_kg if ammo != null else 0.01134
	var cd: float = ammo.ballistic_coefficient_g7 if ammo != null else 0.245
	var area: float = ammo.cross_section_m2 if ammo != null else 0.000048
	var k_drag: float = (0.5 * 1.225 * cd * area) / maxf(mass, 0.001)

	# Analytic-corrected time of flight under quadratic drag: t = (exp(k*d) - 1) / (k*v0)
	var kd: float = clampf(k_drag * dist, 0.0001, 4.0)
	var tof: float = (exp(kd) - 1.0) / maxf(k_drag * v0, 0.0001)
	var drop_m: float = 0.5 * GRAVITY * tof * tof
	var pitch_rad: float = atan2(drop_m, dist) + float(elevation_trim_clicks) * get_click_angle_rad()
	return pitch_rad


func get_pixels_per_reticle_unit(viewport_height_px: float, base_fov_deg: float = 70.0) -> float:
	# Returns screen pixels corresponding to 1 MIL (or 1 MOA) on the reticle.
	# FFP: scales accurately with magnification so subtensions are true at every zoom.
	# SFP: remains fixed on screen based on reference_magnification.
	if spec == null:
		return 12.0
	var unit_rad: float = RAD_PER_MOA if spec.reticle_unit == "MOA" else RAD_PER_MIL
	var active_fov_deg: float = compute_optical_fov_deg(base_fov_deg)
	var px_per_rad_current: float = (viewport_height_px * 0.5) / maxf(tan(deg_to_rad(active_fov_deg * 0.5)), 0.001)
	if spec.focal_plane == "FFP":
		return px_per_rad_current * unit_rad
	# SFP: screen subtension fixed at reference_magnification
	var ref_mag: float = maxf(spec.reference_magnification, 1.0)
	var ref_fov_rad: float = 2.0 * atan(tan(deg_to_rad(base_fov_deg * 0.5)) / ref_mag)
	var px_per_rad_ref: float = (viewport_height_px * 0.5) / maxf(tan(ref_fov_rad * 0.5), 0.001)
	return px_per_rad_ref * unit_rad


func update_eye_box(delta_s: float, speed_mps: float, recoil_mag_rad: float) -> void:
	var tol: float = spec.eye_relief_tolerance if spec != null else 0.85
	var penalty: float = clampf((speed_mps * 0.14 + recoil_mag_rad * 14.0) / maxf(tol, 0.25), 0.0, 0.85)
	eye_box_shadow = move_toward(eye_box_shadow, penalty, delta_s * 6.0)


func get_glint_intensity(look_dir: Vector3, sun_dir_toward_sun: Vector3, ads_active: bool) -> float:
	if not ads_active or spec == null or spec.glint_factor <= 0.0:
		return 0.0
	var alignment: float = clampf(look_dir.normalized().dot(sun_dir_toward_sun.normalized()), 0.0, 1.0)
	return pow(alignment, 2.0) * spec.glint_factor
