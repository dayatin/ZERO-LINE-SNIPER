class_name ScopeOverlay
extends Control

## Optical Scope Renderer & FFP/SFP MIL/MOA Reticle Overlay (Stage 2.2).
## Supports:
##  - Medium/Low/Mobile-Battery: Hardware-scaled FOV zoom + scope_lens.gdshader
##  - Ultra/High (when QualityAdapter.pip_scope_enabled): Optional SubViewport PiP lens feed

const LENS_SHADER_PATH := "res://world/shaders/scope_lens.gdshader"

var optic_controller: OpticController
var weapon_controller: WeaponController
var pip_mode_enabled: bool = false
var is_ads_active: bool = false
var optic_mode: int = 0
var reticle_line_color: Color = Color(0.06, 0.06, 0.06, 0.90)
var reticle_illuminated_color: Color = Color(0.95, 0.18, 0.14, 0.95)
var thermal_signatures: Array[Dictionary] = []

var _lens_rect: ColorRect
var _lens_mat: ShaderMaterial
var _reticle_layer: Control
var _turret_label: Label
var _pip_viewport: SubViewport
var _pip_camera: Camera3D
var _pip_display: TextureRect
var _shader_time_s: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_layers()


func _build_layers() -> void:
	if _lens_rect != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_pip_display = TextureRect.new()
	_pip_display.name = "PiPLensDisplay"
	_pip_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pip_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pip_display.visible = false
	_pip_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pip_display)

	_lens_rect = ColorRect.new()
	_lens_rect.name = "ScopeLensShaderRect"
	_lens_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lens_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = load(LENS_SHADER_PATH) as Shader
	if shader != null:
		_lens_mat = ShaderMaterial.new()
		_lens_mat.shader = shader
		_lens_rect.material = _lens_mat
	add_child(_lens_rect)

	_reticle_layer = Control.new()
	_reticle_layer.name = "ReticleVectorLayer"
	_reticle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reticle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle_layer.draw.connect(_draw_reticle)
	add_child(_reticle_layer)

	_turret_label = Label.new()
	_turret_label.name = "TurretReadoutLabel"
	_turret_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_turret_label.offset_top = 66.0
	_turret_label.offset_bottom = 92.0
	_turret_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turret_label.add_theme_font_size_override("font_size", 15)
	_turret_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_turret_label.add_theme_constant_override("outline_size", 3)
	add_child(_turret_label)


func get_shader_material() -> ShaderMaterial:
	_build_layers()
	return _lens_mat


func configure_pip_mode(enabled: bool, world_parent: Node3D = null) -> void:
	_build_layers()
	var non_headless: bool = DisplayServer.get_name() != "headless"
	pip_mode_enabled = enabled and non_headless and world_parent != null
	if pip_mode_enabled and _pip_viewport == null:
		_pip_viewport = SubViewport.new()
		_pip_viewport.name = "PiPScopeSubViewport"
		_pip_viewport.size = Vector2i(512, 512)
		_pip_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		_pip_camera = Camera3D.new()
		_pip_camera.far = 1800.0
		_pip_viewport.add_child(_pip_camera)
		world_parent.add_child(_pip_viewport)
		_pip_display.texture = _pip_viewport.get_texture()
	elif not pip_mode_enabled and _pip_display != null:
		_pip_display.visible = false


func apply_quality_tier(tier_idx: int) -> Dictionary:
	_build_layers()
	var idx: int = clampi(tier_idx, 0, int(QualityAdapter.Tier.MOBILE_BATTERY))
	var pip_sizes := [512, 384, 256, 0, 0]
	var pip_dim: int = int(pip_sizes[idx])
	var grain_on: bool = idx <= int(QualityAdapter.Tier.MEDIUM)
	if _lens_mat != null:
		_lens_mat.set_shader_parameter("enable_grain", 1.0 if grain_on else 0.0)
	if _pip_viewport != null and pip_dim > 0:
		_pip_viewport.size = Vector2i(pip_dim, pip_dim)
	if pip_dim == 0 and _pip_display != null:
		_pip_display.visible = false
	return {
		"tier": idx,
		"pip_resolution": pip_dim,
		"grain_enabled": grain_on,
	}


func set_optic_mode(mode: int) -> void:
	optic_mode = posmod(mode, 3)
	_build_layers()
	if _lens_mat != null:
		_lens_mat.set_shader_parameter("optic_mode", optic_mode)
	if _reticle_layer != null:
		_reticle_layer.queue_redraw()


func update_overlay(
	ads_active: bool,
	opt_ctrl: OpticController,
	weap_ctrl: WeaponController,
	main_camera: Camera3D = null,
	base_fov_deg: float = 70.0,
	opt_mode_override: int = -1
) -> void:
	_build_layers()
	optic_controller = opt_ctrl
	weapon_controller = weap_ctrl
	is_ads_active = ads_active
	if opt_mode_override >= 0:
		optic_mode = posmod(opt_mode_override, 3)
	elif ServiceRegistry != null and ServiceRegistry.has_service(&"tactical_gear"):
		var tg := ServiceRegistry.get_service(&"tactical_gear") as TacticalGearController
		if tg != null:
			optic_mode = tg.optic_mode

	var show_scope: bool = ads_active and opt_ctrl != null and opt_ctrl.is_magnified_scope()
	visible = show_scope
	if not show_scope:
		thermal_signatures.clear()
		if _pip_display != null:
			_pip_display.visible = false
		return

	_shader_time_s += 0.016
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	if size.x < 10.0 or size.y < 10.0:
		position = Vector2.ZERO
		size = vp_size
	if _lens_rect != null and _lens_rect.size.x < 10.0:
		_lens_rect.position = Vector2.ZERO
		_lens_rect.size = vp_size
	if _reticle_layer != null and _reticle_layer.size.x < 10.0:
		_reticle_layer.position = Vector2.ZERO
		_reticle_layer.size = vp_size

	if _lens_mat != null:
		_lens_mat.set_shader_parameter("aspect_scale", Vector2(vp_size.x / vp_size.y, 1.0))
		_lens_mat.set_shader_parameter("eye_box_shadow", opt_ctrl.eye_box_shadow)
		_lens_mat.set_shader_parameter("optic_mode", optic_mode)
		_lens_mat.set_shader_parameter("time_s", _shader_time_s)

	_refresh_thermal_signatures(main_camera, vp_size)

	if pip_mode_enabled and _pip_viewport != null and _pip_camera != null and main_camera != null:
		_pip_camera.global_transform = main_camera.global_transform
		_pip_camera.fov = opt_ctrl.compute_optical_fov_deg(base_fov_deg)
		var lens_px: float = minf(vp_size.x, vp_size.y) * 0.84
		_pip_display.size = Vector2(lens_px, lens_px)
		_pip_display.position = (vp_size - _pip_display.size) * 0.5
		_pip_display.visible = true
	else:
		_pip_display.visible = false

	var wind_sign: String = "+" if opt_ctrl.windage_clicks >= 0 else ""
	var wind_val: float = float(opt_ctrl.windage_clicks) * (opt_ctrl.spec.click_value if opt_ctrl.spec != null else 0.1)
	var unit_str: String = opt_ctrl.spec.reticle_unit if opt_ctrl.spec != null else "MIL"
	var mode_tag: String = TacticalGearController.OPTIC_MODE_NAMES[clampi(optic_mode, 0, 2)]
	_turret_label.text = "%s (%s) | %.1fx | Zero: %.0fm | Wind: %s%.2f %s | %s [J] | %s" % [
		opt_ctrl.spec.display_name if opt_ctrl.spec != null else "Optic",
		opt_ctrl.spec.focal_plane if opt_ctrl.spec != null else "FFP",
		opt_ctrl.get_magnification(),
		opt_ctrl.get_zero_distance_m(),
		wind_sign,
		wind_val,
		unit_str,
		mode_tag,
		"PiP" if pip_mode_enabled else "FOV+Shader",
	]
	_reticle_layer.queue_redraw()


func _refresh_thermal_signatures(main_camera: Camera3D, vp_size: Vector2) -> void:
	thermal_signatures.clear()
	if optic_mode != TacticalGearController.OpticMode.THERMAL_WH or main_camera == null:
		return
	if ServiceRegistry == null or not ServiceRegistry.has_service(&"squad_coordinator"):
		return
	var sq := ServiceRegistry.get_service(&"squad_coordinator") as SquadCoordinator
	if sq == null:
		return
	var center: Vector2 = vp_size * 0.5
	var radius: float = vp_size.y * 0.40
	var cam_pos: Vector3 = main_camera.global_position
	var cam_fwd: Vector3 = -main_camera.global_transform.basis.z
	for ag: TacticalNpcAgent in sq.get_all_agents():
		if ag == null or not is_instance_valid(ag):
			continue
		if ag.visual_rig != null and ag.visual_rig.damage_reactor.is_dead:
			continue
		var wpos: Vector3 = (ag.global_position if ag.is_inside_tree() else ag.position) + Vector3(0.0, 1.15, 0.0)
		var to_t: Vector3 = wpos - cam_pos
		if to_t.dot(cam_fwd) <= 1.0:
			continue
		if main_camera.is_position_behind(wpos):
			continue
		var screen_pt: Vector2 = main_camera.unproject_position(wpos)
		if screen_pt.distance_to(center) > radius:
			continue
		var dist_m: float = clampf(to_t.length(), 8.0, 900.0)
		var app_r: float = clampf(1400.0 / dist_m, 4.5, 22.0)
		thermal_signatures.append({
			"screen_pos": screen_pt,
			"radius_px": app_r,
			"distance_m": snappedf(dist_m, 1.0),
		})


func apply_accessibility_palette(palette_id: String, tokens: UiDesignTokens = null) -> void:
	if palette_id == "high_contrast":
		reticle_line_color = Color(0.02, 0.02, 0.02, 0.98)
		reticle_illuminated_color = Color(0.99, 0.88, 0.28, 1.0)
	elif palette_id.begins_with("colorblind_") and tokens != null:
		reticle_line_color = Color(0.05, 0.06, 0.08, 0.92)
		reticle_illuminated_color = tokens.get_palette_color("accent_primary", palette_id)
	else:
		reticle_line_color = Color(0.06, 0.06, 0.06, 0.90)
		reticle_illuminated_color = Color(0.95, 0.18, 0.14, 0.95)
	if _reticle_layer != null:
		_reticle_layer.queue_redraw()


func _draw_reticle() -> void:
	if not visible or optic_controller == null:
		return
	var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else _reticle_layer.get_viewport_rect().size
	if vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var center: Vector2 = vp_size * 0.5
	var radius: float = vp_size.y * 0.42

	var line_col := reticle_line_color
	var center_col := reticle_illuminated_color if optic_controller.reticle_illuminated else line_col
	if optic_mode == TacticalGearController.OpticMode.THERMAL_WH:
		line_col = Color(0.08, 0.09, 0.12, 0.94)
		center_col = Color(1.0, 0.42, 0.18, 0.98) if optic_controller.reticle_illuminated else Color(0.95, 0.98, 1.0, 0.95)
	elif optic_mode == TacticalGearController.OpticMode.NVG_GREEN:
		line_col = Color(0.05, 0.25, 0.08, 0.94)
		center_col = Color(0.55, 1.0, 0.62, 0.98)

	# FLIR White-Hot IR target signatures inside thermal FOV
	if optic_mode == TacticalGearController.OpticMode.THERMAL_WH:
		for sig: Dictionary in thermal_signatures:
			var sp: Vector2 = sig.get("screen_pos", Vector2.ZERO)
			var r_px: float = float(sig.get("radius_px", 8.0))
			_reticle_layer.draw_circle(sp, r_px * 1.25, Color(0.88, 0.93, 0.98, 0.34))
			_reticle_layer.draw_circle(sp, r_px * 0.72, Color(0.99, 0.99, 1.0, 0.88))
			_reticle_layer.draw_circle(sp + Vector2(0.0, -r_px * 0.85), r_px * 0.34, Color(1.0, 1.0, 1.0, 0.95))

	# Outer bezel crisp stroke
	_reticle_layer.draw_arc(center, radius, 0.0, TAU, 96, Color(0.02, 0.02, 0.02, 0.95), 3.0)

	# Heavy outer stadia posts + fine inner crosshairs
	var inner_gap: float = radius * 0.55
	_reticle_layer.draw_line(center + Vector2(-radius, 0), center + Vector2(-inner_gap, 0), line_col, 3.0)
	_reticle_layer.draw_line(center + Vector2(inner_gap, 0), center + Vector2(radius, 0), line_col, 3.0)
	_reticle_layer.draw_line(center + Vector2(0, inner_gap), center + Vector2(0, radius), line_col, 3.0)

	_reticle_layer.draw_line(center + Vector2(-inner_gap, 0), center + Vector2(inner_gap, 0), line_col, 1.2)
	_reticle_layer.draw_line(center + Vector2(0, -radius * 0.85), center + Vector2(0, inner_gap), line_col, 1.2)

	# Center illuminated aiming dot / cross
	_reticle_layer.draw_line(center + Vector2(-6, 0), center + Vector2(6, 0), center_col, 1.8)
	_reticle_layer.draw_line(center + Vector2(0, -6), center + Vector2(0, 6), center_col, 1.8)

	# FFP / SFP MIL or MOA subtension hash marks
	var px_per_unit: float = optic_controller.get_pixels_per_reticle_unit(vp_size.y)
	for i: int in range(1, 9):
		var off: float = px_per_unit * float(i)
		if off >= radius * 0.88:
			break
		var tick_half: float = 7.0 if (i % 2 == 0) else 4.0
		# Holdover elevation hashes
		_reticle_layer.draw_line(center + Vector2(-tick_half, off), center + Vector2(tick_half, off), line_col, 1.3)
		# Windage hashes
		_reticle_layer.draw_line(center + Vector2(off, -tick_half), center + Vector2(off, tick_half), line_col, 1.3)
		_reticle_layer.draw_line(center + Vector2(-off, -tick_half), center + Vector2(-off, tick_half), line_col, 1.3)
