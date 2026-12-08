class_name PlatformAdapterBase
extends RefCounted

## Base contract bundling platform metadata and adapter services for one OS target.

var platform_id: String = "unknown"
var display_form_factor: String = "desktop"
var supports_touch: bool = false
var supports_gyro: bool = false
var supports_mouse_capture: bool = true
var requires_safe_area: bool = false
var default_renderer: String = "forward_plus"
var graphics_api: String = "vulkan"
var preferred_orientation: String = "landscape"

var quality: QualityAdapter = QualityAdapter.new()
var power_governor: ThermalAndPowerGovernor = ThermalAndPowerGovernor.new()
var storage: StorageAdapter = StorageAdapter.new()
var lifecycle: LifecycleAdapter = LifecycleAdapter.new()
var haptics: HapticsAdapter = HapticsAdapter.new()
var input: InputAdapter = InputAdapter.new()


func get_safe_area_insets() -> Rect2i:
	if DisplayServer.get_name() == "headless":
		return Rect2i(Vector2i.ZERO, Vector2i(1280, 720))
	return DisplayServer.get_display_safe_area()


func get_dpi_scale() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	return DisplayServer.screen_get_scale()


func validate_profile() -> Dictionary:
	var errors: Array[String] = []
	if platform_id not in ["windows", "linux", "macos", "android", "ios"]:
		errors.append("Unsupported platform_id: %s" % platform_id)
	if display_form_factor == "mobile":
		if not supports_touch:
			errors.append("%s mobile adapter must enable supports_touch" % platform_id)
		if default_renderer != "mobile":
			errors.append("%s mobile adapter must default to 'mobile' renderer" % platform_id)
		if not requires_safe_area:
			errors.append("%s mobile adapter must require safe_area insets" % platform_id)
	else:
		if not supports_mouse_capture:
			errors.append("%s desktop adapter must support mouse capture" % platform_id)
		if default_renderer != "forward_plus":
			errors.append("%s desktop adapter must default to 'forward_plus'" % platform_id)
	if preferred_orientation != "landscape":
		errors.append("%s preferred_orientation must be 'landscape'" % platform_id)
	return {"ok": errors.is_empty(), "errors": errors, "platform_id": platform_id}


func get_capabilities() -> Dictionary:
	return {
		"platform_id": platform_id,
		"form_factor": display_form_factor,
		"supports_touch": supports_touch,
		"supports_gyro": supports_gyro,
		"supports_mouse_capture": supports_mouse_capture,
		"requires_safe_area": requires_safe_area,
		"default_renderer": default_renderer,
		"graphics_api": graphics_api,
		"preferred_orientation": preferred_orientation,
		"dpi_scale": get_dpi_scale(),
		"safe_area": get_safe_area_insets(),
		"thermal_state": ThermalAndPowerGovernor.STATE_NAMES[int(power_governor.thermal_state)],
		"target_fps_cap": power_governor.target_fps_cap,
	}
