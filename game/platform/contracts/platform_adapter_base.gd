class_name PlatformAdapterBase
extends RefCounted

## Base contract bundling platform metadata and adapter services for one OS target.

var platform_id: String = "unknown"
var display_form_factor: String = "desktop"
var supports_touch: bool = false
var supports_gyro: bool = false
var default_renderer: String = "forward_plus"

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


func get_capabilities() -> Dictionary:
	return {
		"platform_id": platform_id,
		"form_factor": display_form_factor,
		"supports_touch": supports_touch,
		"supports_gyro": supports_gyro,
		"default_renderer": default_renderer,
		"dpi_scale": get_dpi_scale(),
		"safe_area": get_safe_area_insets(),
	}
