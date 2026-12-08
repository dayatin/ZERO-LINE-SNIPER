class_name IosPlatformAdapter
extends PlatformAdapterBase


func _init() -> void:
	platform_id = "ios"
	display_form_factor = "mobile"
	supports_touch = true
	supports_gyro = true
	supports_mouse_capture = false
	requires_safe_area = true
	default_renderer = "mobile"
	graphics_api = "metal_mobile"
	preferred_orientation = "landscape"
	haptics.supports_touch_haptics = true
	haptics.supports_gamepad_rumble = true
