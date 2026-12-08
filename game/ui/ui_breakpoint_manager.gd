class_name UIBreakpointManager
extends RefCounted

## Responsive Multi-Device UI Breakpoint & Safe-Area Layout Controller (Stage 8.1).
## Classifies Desktop, Ultrawide, Tablet, and Mobile Phone viewports, enforces safe-area
## and ultrawide pillar margins, scales typography/touch metrics cleanly, and emits layout snapshots.

enum LayoutClass {
	DESKTOP_STANDARD = 0,
	DESKTOP_ULTRAWIDE = 1,
	TABLET_TOUCH = 2,
	MOBILE_COMPACT = 3,
}

const LAYOUT_NAMES := ["DESKTOP_STANDARD", "DESKTOP_ULTRAWIDE", "TABLET_TOUCH", "MOBILE_COMPACT"]

var tokens: UiDesignTokens = UiDesignTokens.new()
var user_scale_override: float = 1.0
var last_snapshot: Dictionary = {}


func _init() -> void:
	tokens.load_tokens()


func evaluate_layout(
	viewport_size: Vector2,
	safe_area: Rect2i,
	dpi_scale: float = 1.0,
	form_factor: String = "desktop",
	supports_touch: bool = false,
	touch_forced: bool = false,
	glyph_family: String = "kb_mouse",
	emit_signal: bool = true
) -> Dictionary:
	var vp: Vector2 = Vector2(maxf(viewport_size.x, 320.0), maxf(viewport_size.y, 240.0))
	var aspect: float = vp.x / vp.y
	var effective_touch: bool = supports_touch or touch_forced or glyph_family == "touch"

	var l_class: LayoutClass = LayoutClass.DESKTOP_STANDARD
	if form_factor == "phone" or (effective_touch and minf(vp.x, vp.y) < 560.0):
		l_class = LayoutClass.MOBILE_COMPACT
	elif form_factor == "tablet" or (effective_touch and minf(vp.x, vp.y) >= 560.0):
		l_class = LayoutClass.TABLET_TOUCH
	elif aspect >= float(tokens.metrics.get("ultrawide_min_aspect", 2.05)):
		l_class = LayoutClass.DESKTOP_ULTRAWIDE

	# Logical base UI scale (DPI normalized + gentle mobile legibility boost)
	var base_scale: float = 1.0
	match l_class:
		LayoutClass.MOBILE_COMPACT:
			base_scale = clampf(vp.y / 420.0, 0.88, 1.12)
		LayoutClass.TABLET_TOUCH:
			base_scale = clampf(vp.y / 768.0, 0.95, 1.20)
		LayoutClass.DESKTOP_ULTRAWIDE:
			base_scale = clampf(vp.y / 1080.0, 1.0, 1.35)
		_:
			base_scale = clampf(vp.y / 720.0, 0.92, 1.35)

	var safe_dpi: float = clampf(dpi_scale, 0.75, 2.5)
	var ui_scale: float = clampf(base_scale * sqrt(safe_dpi) * user_scale_override, 0.80, 1.65)
	tokens.set_ui_scale(ui_scale, false)

	var edge_pad: int = tokens.get_spacing("md", true)
	var sa: Rect2i = safe_area
	if sa.size.x <= 0 or sa.size.y <= 0:
		sa = Rect2i(Vector2i.ZERO, Vector2i(int(vp.x), int(vp.y)))

	var left_in: int = maxi(sa.position.x + edge_pad, edge_pad)
	var top_in: int = maxi(sa.position.y + edge_pad, edge_pad)
	var right_in: int = maxi(int(vp.x) - sa.end.x + edge_pad, edge_pad)
	var bottom_in: int = maxi(int(vp.y) - sa.end.y + edge_pad, edge_pad)

	var ultrawide_pillar_x: int = 0
	if l_class == LayoutClass.DESKTOP_ULTRAWIDE:
		var max_span_px: float = minf(vp.x, vp.y * 1.85)
		ultrawide_pillar_x = maxi(0, roundi((vp.x - max_span_px) * 0.5))
		left_in = maxi(left_in, ultrawide_pillar_x)
		right_in = maxi(right_in, ultrawide_pillar_x)

	var hud_columns: int = 1 if l_class == LayoutClass.MOBILE_COMPACT else (2 if l_class == LayoutClass.TABLET_TOUCH else 3)
	var min_touch_px: int = tokens.get_min_touch_target_px(true) if effective_touch else 36

	var margins := {
		"left": left_in,
		"top": top_in,
		"right": right_in,
		"bottom": bottom_in,
	}
	var content_rect := Rect2(
		float(left_in),
		float(top_in),
		maxf(120.0, vp.x - float(left_in + right_in)),
		maxf(100.0, vp.y - float(top_in + bottom_in))
	)

	last_snapshot = {
		"layout_class": int(l_class),
		"layout_name": LAYOUT_NAMES[int(l_class)],
		"viewport_size": vp,
		"aspect_ratio": aspect,
		"ui_scale": ui_scale,
		"hud_columns": hud_columns,
		"is_touch_layout": effective_touch,
		"min_touch_target_px": min_touch_px,
		"ultrawide_pillar_x": ultrawide_pillar_x,
		"safe_margins": margins,
		"content_rect": content_rect,
		"active_glyph_family": glyph_family,
		"palette_id": tokens.active_palette_id,
	}

	if emit_signal and EventBus != null:
		EventBus.ui_layout_changed.emit(last_snapshot["layout_name"], margins, ui_scale)
	return last_snapshot
