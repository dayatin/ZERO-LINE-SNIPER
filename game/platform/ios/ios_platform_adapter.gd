class_name IosPlatformAdapter
extends PlatformAdapterBase


func _init() -> void:
	platform_id = "ios"
	display_form_factor = "mobile"
	supports_touch = true
	supports_gyro = true
	default_renderer = "mobile"
	haptics.supports_touch_haptics = true
	haptics.supports_gamepad_rumble = true
