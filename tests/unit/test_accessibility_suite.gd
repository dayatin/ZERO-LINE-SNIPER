extends RefCounted

## Unit tests for Stage 8.4: AccessibilityProfile presets, SHA-256 save/load,
## colorblind-safe ScopeOverlay reticle tints, and default 1.0x Simulation preservation.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Assist presets & SHA-256 StorageAdapter save/load round-trip
	var storage := StorageAdapter.new("user://test_8_4_acc")
	var prof := AccessibilityProfile.new()
	var sim_ok: bool = (
		is_equal_approx(prof.sway_reduction_factor, 1.0)
		and is_equal_approx(prof.breath_duration_scale, 1.0)
		and not prof.show_wind_hint
	)
	prof.set_palette_id("colorblind_deuteranopia")
	prof.set_ui_scale(1.25)
	prof.subtitle_font_size = 22
	prof.ads_toggle = true
	prof.reduced_camera_shake = true
	prof.set_assist_preset(AccessibilityProfile.AssistPreset.STORY_FOCUS)
	prof.save_to_storage(storage)

	var reloaded := AccessibilityProfile.new()
	var load_res: Dictionary = reloaded.load_from_storage(storage)
	var persist_ok: bool = (
		sim_ok
		and bool(load_res.get("ok", false))
		and reloaded.palette_id == "colorblind_deuteranopia"
		and is_equal_approx(reloaded.ui_scale, 1.25)
		and reloaded.subtitle_font_size == 22
		and reloaded.ads_toggle
		and reloaded.reduced_camera_shake
		and reloaded.assist_preset == AccessibilityProfile.AssistPreset.STORY_FOCUS
		and is_equal_approx(reloaded.sway_reduction_factor, 0.30)
		and is_equal_approx(reloaded.breath_duration_scale, 2.50)
	)
	if persist_ok:
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityProfile presets or StorageAdapter save/load round-trip failed")

	# 2. Colorblind-safe & High-Contrast ScopeOverlay reticle palettes
	var tokens := UiDesignTokens.new()
	tokens.load_tokens()
	var scope := ScopeOverlay.new()
	scope.apply_accessibility_palette("colorblind_deuteranopia", tokens)
	var deut_col: Color = scope.reticle_illuminated_color
	scope.apply_accessibility_palette("high_contrast", tokens)
	var hc_col: Color = scope.reticle_illuminated_color
	scope.free()

	if deut_col.b > 0.6 and deut_col.r < 0.5 and hc_col.g > 0.8 and hc_col.r > 0.9:
		passed += 1
	else:
		failed += 1
		errors.append("ScopeOverlay colorblind or high-contrast reticle tint verification failed")

	# 3. Reset defaults cleanly restores 1.0x Simulation & standard palette
	reloaded.reset_defaults()
	if (
		reloaded.palette_id == "standard_tactical"
		and is_equal_approx(reloaded.ui_scale, 1.0)
		and is_equal_approx(reloaded.sway_reduction_factor, 1.0)
		and not reloaded.ads_toggle
	):
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityProfile.reset_defaults() did not restore baseline")

	return {"passed": passed, "failed": failed, "errors": errors}
