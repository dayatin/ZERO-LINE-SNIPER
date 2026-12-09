class_name BinocularsOverlay
extends Control

## Tactical Field Binoculars & Integrated Laser Rangefinder Overlay (Subphase 19.1).
## Renders realistic dual-barrel aperture mask, MIL stadia reticle, bearing/elevation,
## laser rangefinder distance readout, ballistic drop estimate, and spot-tag confirmation.

const SHADER_EDGE_COLOR := Color(0.02, 0.025, 0.03, 0.94)
const RETICLE_COLOR := Color(0.76, 0.94, 0.80, 0.88)
const TAG_COLOR := Color(0.98, 0.80, 0.25, 0.96)

var magnification: float = 8.0
var range_result: Dictionary = {}
var last_spotted_note: String = ""
var _spotted_timer_s: float = 0.0

var _mask_rect: ColorRect
var _mask_mat: ShaderMaterial
var _reticle_layer: Control
var _top_readout: Label
var _bottom_readout: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_layers()


func _build_layers() -> void:
	if _reticle_layer != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_mask_rect = ColorRect.new()
	_mask_rect.name = "BinocularMaskRect"
	_mask_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mask_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec2 aspect_scale = vec2(1.777, 1.0);
uniform float lens_radius = 0.43;
uniform float eye_offset = 0.19;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * aspect_scale;
	float dl = length(p - vec2(-eye_offset, 0.0));
	float dr = length(p - vec2(eye_offset, 0.0));
	float d = min(dl, dr);
	float vignette = smoothstep(lens_radius * 0.72, lens_radius, d);
	float rim = smoothstep(lens_radius - 0.008, lens_radius + 0.004, d);
	vec3 tint = mix(vec3(0.0, 0.03, 0.02), vec3(0.015, 0.018, 0.02), rim);
	float alpha = clamp(vignette * 0.34 + rim * 0.96, 0.0, 0.96);
	COLOR = vec4(tint, alpha);
}
"""
	_mask_mat.shader = sh
	_mask_rect.material = _mask_mat
	add_child(_mask_rect)

	_reticle_layer = Control.new()
	_reticle_layer.name = "BinocularReticleLayer"
	_reticle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reticle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle_layer.draw.connect(_draw_binoculars)
	add_child(_reticle_layer)

	_top_readout = Label.new()
	_top_readout.name = "BinocularTopReadout"
	_top_readout.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_readout.offset_top = 74.0
	_top_readout.offset_bottom = 102.0
	_top_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_readout.add_theme_font_size_override("font_size", 15)
	_top_readout.add_theme_color_override("font_color", RETICLE_COLOR)
	_top_readout.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_top_readout.add_theme_constant_override("outline_size", 3)
	add_child(_top_readout)

	_bottom_readout = Label.new()
	_bottom_readout.name = "BinocularBottomReadout"
	_bottom_readout.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_readout.offset_top = -126.0
	_bottom_readout.offset_bottom = -64.0
	_bottom_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bottom_readout.add_theme_font_size_override("font_size", 15)
	_bottom_readout.add_theme_color_override("font_color", RETICLE_COLOR)
	_bottom_readout.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_bottom_readout.add_theme_constant_override("outline_size", 3)
	add_child(_bottom_readout)


func notify_target_spotted(target_name: String, distance_m: float) -> void:
	last_spotted_note = "TAGGED: %s @ %.1f m" % [target_name, distance_m]
	_spotted_timer_s = 3.0


func update_overlay(
	player: PlayerController,
	wind_field: WindField3D,
	solver: BallisticsSolver,
	delta: float = 0.0
) -> void:
	_build_layers()
	if _spotted_timer_s > 0.0:
		_spotted_timer_s = maxf(0.0, _spotted_timer_s - delta)
		if _spotted_timer_s <= 0.0:
			last_spotted_note = ""

	var is_active: bool = player != null and player.binoculars_active and not player.optic_overlay_active
	visible = is_active
	if not is_active:
		return

	magnification = player.get_binocular_magnification()
	range_result = player.sample_laser_rangefinder(2000.0)

	var yaw_rad: float = player._camera_rig.yaw if player._camera_rig != null else player.rotation.y
	var pitch_rad: float = player._camera_rig.pitch if player._camera_rig != null else 0.0
	var bearing_deg: int = posmod(roundi(-rad_to_deg(yaw_rad)), 360)
	var elev_deg: float = rad_to_deg(pitch_rad)

	var w_vec := Vector3.ZERO
	if wind_field != null:
		w_vec = wind_field.sample_wind_at(player.global_position, true)

	_top_readout.text = "BINOCULARS  %.0fx  |  BRG %03d°  |  ELV %+.1f°  |  WIND (%.1f, %.1f) m/s" % [
		magnification, bearing_deg, elev_deg, w_vec.x, w_vec.z
	]

	var rng_line: String = "LASER RNG: ----.- m  |  NO SOLID RETURN"
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	if size.x < 10.0 or size.y < 10.0:
		position = Vector2.ZERO
		size = vp_size
	if _mask_rect != null and _mask_rect.size.x < 10.0:
		_mask_rect.position = Vector2.ZERO
		_mask_rect.size = vp_size
	if _reticle_layer != null and _reticle_layer.size.x < 10.0:
		_reticle_layer.position = Vector2.ZERO
		_reticle_layer.size = vp_size
	if _mask_mat != null:
		_mask_mat.set_shader_parameter("aspect_scale", Vector2(vp_size.x / vp_size.y, 1.0))
	if bool(range_result.get("hit", false)):
		var dist_m: float = float(range_result.get("distance_m", 0.0))
		var tgt_name: String = str(range_result.get("target_name", "Surface"))
		var drop_str: String = ""
		if solver != null and player.weapon_controller != null:
			var ammo: AmmoSpec = player.weapon_controller.get_active_ammo()
			if ammo != null and dist_m > 10.0:
				var sim: Dictionary = solver.simulate_to_distance(Vector3.ZERO, Vector3.FORWARD, dist_m, ammo, Vector3(w_vec.x, 0.0, 0.0), 0.008)
				if bool(sim.get("reached", false)):
					var drop_mil: float = (-float(sim.get("drop_m", 0.0)) / dist_m) * 1000.0
					var wind_mil: float = (-float(sim.get("drift_m", 0.0)) / dist_m) * 1000.0
					drop_str = "  |  DROP %.1f MIL  WIND %+.1f MIL" % [drop_mil, wind_mil]
		rng_line = "LASER RNG: %.1f m  [%s]%s" % [dist_m, tgt_name, drop_str]

	var hint_line: String = last_spotted_note if not last_spotted_note.is_empty() else "[WHEEL / Z-X] ZOOM (6-12x)   |   [LMB / F] SPOT TAG   |   [B] STOW"
	_bottom_readout.text = "%s\n%s" % [rng_line, hint_line]
	_reticle_layer.queue_redraw()


func _draw_binoculars() -> void:
	if not visible:
		return
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else _reticle_layer.get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)

	var center: Vector2 = vp_size * 0.5

	# Center laser-rangefinder bracket + MIL stadia ladder
	var gap: float = 12.0
	var span: float = 120.0
	_reticle_layer.draw_line(center + Vector2(-span, 0.0), center + Vector2(-gap, 0.0), RETICLE_COLOR, 1.4)
	_reticle_layer.draw_line(center + Vector2(gap, 0.0), center + Vector2(span, 0.0), RETICLE_COLOR, 1.4)
	_reticle_layer.draw_line(center + Vector2(0.0, gap), center + Vector2(0.0, span * 0.75), RETICLE_COLOR, 1.4)
	_reticle_layer.draw_rect(Rect2(center - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), TAG_COLOR if not last_spotted_note.is_empty() else RETICLE_COLOR, false, 1.5)

	for i: int in range(1, 6):
		var step_px: float = float(i) * 20.0
		var tick: float = 6.0 if i % 2 == 0 else 3.5
		_reticle_layer.draw_line(center + Vector2(-step_px, -tick), center + Vector2(-step_px, tick), RETICLE_COLOR, 1.1)
		_reticle_layer.draw_line(center + Vector2(step_px, -tick), center + Vector2(step_px, tick), RETICLE_COLOR, 1.1)
		_reticle_layer.draw_line(center + Vector2(-tick, step_px), center + Vector2(tick, step_px), RETICLE_COLOR, 1.1)
