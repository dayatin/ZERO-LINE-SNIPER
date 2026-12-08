class_name WindowsPlatformAdapter
extends PlatformAdapterBase


func _init() -> void:
	platform_id = "windows"
	display_form_factor = "desktop"
	supports_touch = false
	supports_gyro = false
	supports_mouse_capture = true
	requires_safe_area = false
	default_renderer = "forward_plus"
	graphics_api = "vulkan_d3d12"
	preferred_orientation = "landscape"
	haptics.supports_touch_haptics = false
	haptics.supports_gamepad_rumble = true
