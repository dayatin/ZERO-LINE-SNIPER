class_name HapticsAdapter
extends RefCounted

## Unified cross-platform haptics / controller rumble abstraction (REQ-XPL-003).

var enabled: bool = true
var supports_touch_haptics: bool = false
var supports_gamepad_rumble: bool = true


func trigger_shot_impulse(intensity: float = 0.75, duration_ms: int = 90) -> bool:
	if not enabled:
		return false
	var clamped_intensity: float = clampf(intensity, 0.0, 1.0)
	var clamped_ms: int = clampi(duration_ms, 10, 500)
	if supports_touch_haptics and DisplayServer.get_name() != "headless":
		Input.vibrate_handheld(clamped_ms, clamped_intensity)
		return true
	if supports_gamepad_rumble and not Input.get_connected_joypads().is_empty():
		var joy_id: int = Input.get_connected_joypads()[0]
		Input.start_joy_vibration(joy_id, clamped_intensity * 0.6, clamped_intensity, float(clamped_ms) / 1000.0)
		return true
	return false
