class_name UiDesignTokens
extends RefCounted

## Tactical UI Design Tokens, WCAG Contrast Validator & Runtime Theme Factory (Stage 8.1).
## Loads schema_version: 1 design tokens from tactical_theme_tokens.json, builds crisp Godot Theme
## StyleBoxFlat presets across Standard, High-Contrast, and colorblind palettes, and maps action glyphs.

const DEFAULT_TOKENS_PATH := "res://data/ui/tactical_theme_tokens.json"

var spacing: Dictionary = {"xs": 4, "sm": 8, "md": 12, "lg": 16, "xl": 24}
var typography: Dictionary = {"caption": 12, "body": 14, "subtitle": 16, "title": 20, "headline": 26, "display": 32}
var metrics: Dictionary = {
	"corner_radius_px": 4,
	"border_width_px": 1,
	"high_contrast_border_width_px": 2,
	"min_touch_target_px": 48,
	"ultrawide_min_aspect": 2.05,
	"max_hud_width_ratio_base": 1920,
}
var palettes: Dictionary = {}
var action_glyphs: Dictionary = {}
var active_palette_id: String = "standard_tactical"
var ui_scale: float = 1.0


func load_tokens(path: String = DEFAULT_TOKENS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var data := parser.data as Dictionary
	if int(data.get("schema_version", 0)) != 1:
		return false
	if data.has("spacing") and data["spacing"] is Dictionary:
		spacing = (data["spacing"] as Dictionary).duplicate(true)
	if data.has("typography") and data["typography"] is Dictionary:
		typography = (data["typography"] as Dictionary).duplicate(true)
	if data.has("metrics") and data["metrics"] is Dictionary:
		metrics = (data["metrics"] as Dictionary).duplicate(true)
	if data.has("palettes") and data["palettes"] is Dictionary:
		palettes = (data["palettes"] as Dictionary).duplicate(true)
	if data.has("action_glyphs") and data["action_glyphs"] is Dictionary:
		action_glyphs = (data["action_glyphs"] as Dictionary).duplicate(true)
	if not palettes.has(active_palette_id) and not palettes.is_empty():
		active_palette_id = str(palettes.keys()[0])
	return not palettes.is_empty()


func set_palette(palette_id: String, emit_signal: bool = true) -> bool:
	if palettes.is_empty():
		load_tokens()
	if not palettes.has(palette_id):
		return false
	active_palette_id = palette_id
	if emit_signal and EventBus != null:
		EventBus.ui_theme_changed.emit(active_palette_id, ui_scale)
	return true


func set_ui_scale(scale_factor: float, emit_signal: bool = true) -> void:
	ui_scale = clampf(scale_factor, 0.75, 1.65)
	if emit_signal and EventBus != null:
		EventBus.ui_theme_changed.emit(active_palette_id, ui_scale)


func get_palette_color(color_key: String, palette_id: String = "") -> Color:
	if palettes.is_empty():
		load_tokens()
	var pid: String = active_palette_id if palette_id.is_empty() else palette_id
	var pal: Dictionary = palettes.get(pid, {}) as Dictionary
	var hex_str: String = str(pal.get(color_key, "#ffffffff"))
	return Color.html(hex_str) if hex_str.begins_with("#") else Color.WHITE


func get_spacing(token_name: String, scaled: bool = true) -> int:
	var base: float = float(spacing.get(token_name, 8))
	return roundi(base * ui_scale) if scaled else int(base)


func get_font_size(role_name: String, scaled: bool = true) -> int:
	var base: float = float(typography.get(role_name, 14))
	return clampi(roundi(base * ui_scale), 10, 48) if scaled else int(base)


func get_min_touch_target_px(scaled: bool = true) -> int:
	var base: float = float(metrics.get("min_touch_target_px", 48))
	return maxi(48, roundi(base * ui_scale)) if scaled else int(base)


func get_action_glyph(action_name: String, glyph_family: String = "kb_mouse") -> String:
	if action_glyphs.is_empty():
		load_tokens()
	var row: Dictionary = action_glyphs.get(action_name, {}) as Dictionary
	if row.is_empty():
		return action_name.to_upper()
	if row.has(glyph_family):
		return str(row[glyph_family])
	return str(row.get("kb_mouse", action_name.to_upper()))


func compute_contrast_ratio(fg: Color, bg: Color) -> float:
	# Composite translucent bg over near-black military slate so contrast reflects real HUD backdrop
	var base := Color(0.04, 0.05, 0.06, 1.0)
	var eff_bg: Color = base.lerp(Color(bg.r, bg.g, bg.b, 1.0), bg.a)
	var eff_fg: Color = eff_bg.lerp(Color(fg.r, fg.g, fg.b, 1.0), fg.a)
	var l1: float = _relative_luminance(eff_fg)
	var l2: float = _relative_luminance(eff_bg)
	var hi: float = maxf(l1, l2)
	var lo: float = minf(l1, l2)
	return (hi + 0.05) / (lo + 0.05)


func _relative_luminance(c: Color) -> float:
	var r: float = _linearize_channel(c.r)
	var g: float = _linearize_channel(c.g)
	var b: float = _linearize_channel(c.b)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


func get_scaled_font_size(role: String, scale_mult: float = 1.0, is_touch: bool = false) -> int:
	var base_sz: int = get_font_size(role, true)
	var touch_boost: float = 1.12 if is_touch else 1.0
	return clampi(int(round(float(base_sz) * clampf(scale_mult, 0.85, 1.35) * touch_boost)), 10, 48)


func _linearize_channel(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


func build_godot_theme(palette_id: String = "") -> Theme:
	if palettes.is_empty():
		load_tokens()
	var pid: String = active_palette_id if palette_id.is_empty() else palette_id
	var high_c: bool = (pid == "high_contrast")
	var bw: int = int(metrics.get("high_contrast_border_width_px" if high_c else "border_width_px", 1))
	var cr: int = int(metrics.get("corner_radius_px", 4))
	var pad_h: int = get_spacing("md", true)
	var pad_v: int = get_spacing("sm", true)

	var bg_panel := get_palette_color("bg_panel", pid)
	var bg_elev := get_palette_color("bg_elevated", pid)
	var bg_btn := get_palette_color("bg_button_normal", pid)
	var bg_btn_hover := get_palette_color("bg_button_hover", pid)
	var bg_btn_press := get_palette_color("bg_button_pressed", pid)
	var bdr_subtle := get_palette_color("border_subtle", pid)
	var bdr_focus := get_palette_color("border_focus", pid)
	var txt_pri := get_palette_color("text_primary", pid)
	var txt_mut := get_palette_color("text_muted", pid)
	var acc_pri := get_palette_color("accent_primary", pid)

	var theme := Theme.new()
	theme.default_font_size = get_font_size("body", true)

	var panel_sb := _make_stylebox(bg_panel, bdr_subtle, bw, cr, pad_h, pad_v)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "PopupPanel", _make_stylebox(bg_elev, bdr_focus, bw, cr, pad_h, pad_v))

	theme.set_color("font_color", "Label", txt_pri)
	theme.set_font_size("font_size", "Label", get_font_size("body", true))

	theme.set_stylebox("normal", "Button", _make_stylebox(bg_btn, bdr_subtle, bw, cr, pad_h, pad_v))
	theme.set_stylebox("hover", "Button", _make_stylebox(bg_btn_hover, acc_pri, bw, cr, pad_h, pad_v))
	theme.set_stylebox("pressed", "Button", _make_stylebox(bg_btn_press, bdr_focus, maxi(bw, 2), cr, pad_h, pad_v))
	theme.set_stylebox("focus", "Button", _make_stylebox(bg_btn_hover, bdr_focus, maxi(bw, 2), cr, pad_h, pad_v))
	theme.set_stylebox("disabled", "Button", _make_stylebox(Color(bg_panel.r, bg_panel.g, bg_panel.b, 0.5), bdr_subtle, 1, cr, pad_h, pad_v))
	theme.set_color("font_color", "Button", txt_pri)
	theme.set_color("font_hover_color", "Button", txt_pri)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", txt_mut)
	theme.set_font_size("font_size", "Button", get_font_size("body", true))

	theme.set_stylebox("background", "ProgressBar", _make_stylebox(bg_elev, bdr_subtle, 1, cr, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", _make_stylebox(acc_pri, acc_pri, 0, cr, 0, 0))

	return theme


func _make_stylebox(
	bg_col: Color,
	border_col: Color,
	border_w: int,
	corner_r: int,
	pad_h: int,
	pad_v: int
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner_r)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	return sb
