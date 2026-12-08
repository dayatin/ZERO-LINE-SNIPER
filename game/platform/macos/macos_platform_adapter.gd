class_name MacosPlatformAdapter
extends PlatformAdapterBase


func _init() -> void:
	platform_id = "macos"
	display_form_factor = "desktop"
	supports_touch = false
	supports_gyro = false
	default_renderer = "forward_plus"
	haptics.supports_touch_haptics = false
	haptics.supports_gamepad_rumble = true
