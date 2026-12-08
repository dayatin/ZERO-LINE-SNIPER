extends RefCounted

## Unit tests for Stage 8.1: UiDesignTokens, WCAG contrast, Theme generation,
## UIBreakpointManager (Desktop / Ultrawide / Tablet / Mobile Phone safe areas) & Glyphs.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Design tokens load, WCAG contrast verification, and Godot Theme build
	var tokens := UiDesignTokens.new()
	var loaded: bool = tokens.load_tokens()
	var contrast_ok: bool = loaded
	for pal_id: String in ["standard_tactical", "high_contrast", "colorblind_deuteranopia", "colorblind_protanopia", "colorblind_tritanopia"]:
		var fg: Color = tokens.get_palette_color("text_primary", pal_id)
		var bg: Color = tokens.get_palette_color("bg_panel", pal_id)
		if tokens.compute_contrast_ratio(fg, bg) < 7.0:
			contrast_ok = false
	var theme_std: Theme = tokens.build_godot_theme("standard_tactical")
	var theme_hc: Theme = tokens.build_godot_theme("high_contrast")
	var sb_hc := theme_hc.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	if contrast_ok and theme_std != null and sb_hc != null and sb_hc.border_width_left == 2:
		passed += 1
	else:
		failed += 1
		errors.append("UiDesignTokens failed palette contrast or Theme StyleBoxFlat verification")

	# 2. Breakpoint classification across Desktop, Ultrawide, Tablet, and Mobile notch phone
	var bp := UIBreakpointManager.new()
	var desk: Dictionary = bp.evaluate_layout(Vector2(1920, 1080), Rect2i(0, 0, 1920, 1080), 1.0, "desktop", false, false, "kb_mouse", false)
	var ultra: Dictionary = bp.evaluate_layout(Vector2(3440, 1440), Rect2i(0, 0, 3440, 1440), 1.0, "desktop", false, false, "kb_mouse", false)
	var tab: Dictionary = bp.evaluate_layout(Vector2(1024, 768), Rect2i(0, 0, 1024, 768), 1.5, "tablet", true, false, "touch", false)
	var mob: Dictionary = bp.evaluate_layout(Vector2(844, 390), Rect2i(48, 0, 760, 366), 2.0, "phone", true, false, "touch", false)

	var mob_m: Dictionary = mob["safe_margins"]
	var bp_ok: bool = (
		int(desk["layout_class"]) == UIBreakpointManager.LayoutClass.DESKTOP_STANDARD
		and int(desk["hud_columns"]) == 3
		and int(ultra["layout_class"]) == UIBreakpointManager.LayoutClass.DESKTOP_ULTRAWIDE
		and int(ultra["ultrawide_pillar_x"]) > 300
		and int(tab["layout_class"]) == UIBreakpointManager.LayoutClass.TABLET_TOUCH
		and int(tab["hud_columns"]) == 2
		and int(tab["min_touch_target_px"]) >= 48
		and int(mob["layout_class"]) == UIBreakpointManager.LayoutClass.MOBILE_COMPACT
		and int(mob["hud_columns"]) == 1
		and int(mob_m["left"]) >= 48
		and int(mob_m["bottom"]) >= 24
	)
	if bp_ok:
		passed += 1
	else:
		failed += 1
		errors.append("UIBreakpointManager failed multi-device classification or safe-area insets")

	# 3. Multi-device action glyph lookup & clamped UI scale metrics
	tokens.set_ui_scale(1.4, false)
	var g_ok: bool = (
		tokens.get_action_glyph("interact", "kb_mouse") == "F"
		and tokens.get_action_glyph("interact", "xbox") == "X"
		and tokens.get_action_glyph("interact", "playstation") == "SQUARE"
		and tokens.get_action_glyph("interact", "switch") == "Y"
		and tokens.get_action_glyph("interact", "touch") == "USE"
		and tokens.get_min_touch_target_px(true) >= 60
		and tokens.get_font_size("body", true) >= 18
	)
	if g_ok:
		passed += 1
	else:
		failed += 1
		errors.append("UiDesignTokens glyph resolution or scaled sizing failed")

	return {"passed": passed, "failed": failed, "errors": errors}
