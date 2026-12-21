extends RefCounted

## Integration tests for Subphase P32.6:
## Verifies AccessibilityProfile ui_text_scale/reduced_motion persistence & clamping,
## UiDesignTokens.get_scaled_font_size() desktop/touch scaling, and WCAG 2.1 AA >= 4.5:1
## contrast ratio across all 5 palettes.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var ap := AccessibilityProfile.new()
	ap.set_ui_text_scale(2.5) # clamped to 1.35
	ap.reduced_motion = true
	var d: Dictionary = ap.export_dict()
	var ap2 := AccessibilityProfile.new()
	ap2.import_dict(d)
	if is_equal_approx(ap2.ui_text_scale, 1.35) and ap2.reduced_motion and int(d.get("schema_version", 0)) == 2:
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityProfile v2 round-trip failed: %s" % str(d))

	ap2.set_ui_text_scale(0.1) # clamped to 0.85
	if is_equal_approx(ap2.ui_text_scale, 0.85):
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityProfile ui_text_scale lower clamp failed: %.2f" % ap2.ui_text_scale)

	var tokens := UiDesignTokens.new()
	var desk_sz: int = tokens.get_scaled_font_size("body", 1.25, false)
	var touch_sz: int = tokens.get_scaled_font_size("body", 1.25, true)
	var base_sz: int = tokens.get_font_size("body", true)
	if desk_sz > base_sz and touch_sz > desk_sz:
		passed += 1
	else:
		failed += 1
		errors.append("UiDesignTokens.get_scaled_font_size mismatch (base=%d desk=%d touch=%d)" % [base_sz, desk_sz, touch_sz])

	var wcag_ok: bool = true
	for pid: String in AccessibilityProfile.PALETTE_ORDER:
		var fg: Color = tokens.get_palette_color("text_primary", pid)
		var bg: Color = tokens.get_palette_color("bg_panel", pid)
		if tokens.compute_contrast_ratio(fg, bg) < 4.5:
			wcag_ok = false
			errors.append("Palette '%s' failed WCAG AA 4.5:1 contrast" % pid)
	if wcag_ok:
		passed += 1
	else:
		failed += 1

	return {"passed": passed, "failed": failed, "errors": errors}
