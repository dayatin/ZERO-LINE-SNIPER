class_name InputAdapter
extends RefCounted

## Unified platform-agnostic input abstraction (IInputAdapter) across KB+M,
## Gamepad (Xbox/PS/Switch), Touch + Pinch Gestures, and ADS Gyroscope (ADR-007, REQ-XPL-003).

enum DeviceType {
	KEYBOARD_MOUSE = 0,
	GAMEPAD = 1,
	TOUCH = 2,
}

const DEVICE_NAMES := ["kb_mouse", "gamepad", "touch"]
const TOGGLEABLE_ACTIONS := [&"ads", &"crouch", &"prone", &"hold_breath"]

var active_device: DeviceType = DeviceType.KEYBOARD_MOUSE
var active_glyph_family: String = "kb_mouse"

# Sensitivity & ergonomics profile
var mouse_sensitivity: float = 0.0022
var ads_sensitivity_multiplier: float = 0.50
var gamepad_look_sensitivity: float = 2.6
var gamepad_deadzone: float = 0.14
var gamepad_curve_power: float = 1.65
var invert_y: bool = false

var gyro_enabled: bool = false
var gyro_ads_only: bool = true
var gyro_sensitivity: float = 1.15

# Touch HUD ergonomics & customization (Stage 8.2)
var touch_opacity: float = 0.85
var touch_scale: float = 1.0
var touch_aim_sensitivity: float = 1.0
var touch_edge_padding_px: float = 0.0
var touch_button_offsets: Dictionary = {}

# Accessibility: Hold vs Toggle modes
var toggle_modes: Dictionary = {
	&"ads": false,
	&"crouch": true,
	&"prone": true,
	&"hold_breath": false,
}

var _toggle_states: Dictionary = {
	&"ads": false,
	&"crouch": false,
	&"prone": false,
	&"hold_breath": false,
}

# Frame accumulators (cleared each consume_aim_delta / end_frame)
var _mouse_aim_accum: Vector2 = Vector2.ZERO
var _touch_aim_accum: Vector2 = Vector2.ZERO
var _gyro_aim_accum: Vector2 = Vector2.ZERO
var _touch_move_vec: Vector2 = Vector2.ZERO
var _touch_held_actions: Dictionary = {}
var _touch_just_pressed: Dictionary = {}
var _pinch_zoom_steps: int = 0
var _scroll_zoom_steps: int = 0
var gameplay_input_locked: bool = false


func detect_glyph_family(joy_id: int) -> String:
	var jname: String = Input.get_joy_name(joy_id).to_lower()
	if "dualsense" in jname or "dualshock" in jname or "playstation" in jname or "ps4" in jname or "ps5" in jname:
		return "playstation"
	if "nintendo" in jname or "switch" in jname or "pro controller" in jname:
		return "switch"
	return "xbox"


func _set_active_device(dev: DeviceType, glyph: String) -> void:
	if active_device != dev or active_glyph_family != glyph:
		active_device = dev
		active_glyph_family = glyph
		if EventBus != null:
			EventBus.input_device_changed.emit(DEVICE_NAMES[int(dev)], glyph)


func set_gameplay_input_locked(locked: bool) -> void:
	gameplay_input_locked = locked
	if locked:
		_mouse_aim_accum = Vector2.ZERO
		_touch_aim_accum = Vector2.ZERO
		_gyro_aim_accum = Vector2.ZERO
		_touch_move_vec = Vector2.ZERO
		_pinch_zoom_steps = 0
		_scroll_zoom_steps = 0
		_touch_held_actions.clear()
		_touch_just_pressed.clear()
		_toggle_states[&"ads"] = false
		_toggle_states[&"hold_breath"] = false


func process_input_event(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo:
			_set_active_device(DeviceType.KEYBOARD_MOUSE, "kb_mouse")
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed:
			_set_active_device(DeviceType.KEYBOARD_MOUSE, "kb_mouse")
			if not gameplay_input_locked:
				if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					_scroll_zoom_steps += 1
				elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_scroll_zoom_steps -= 1
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_set_active_device(DeviceType.KEYBOARD_MOUSE, "kb_mouse")
		if not gameplay_input_locked:
			_mouse_aim_accum += mm.relative
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event
		if jb.pressed:
			_set_active_device(DeviceType.GAMEPAD, detect_glyph_family(jb.device))
	elif event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event
		if absf(jm.axis_value) > gamepad_deadzone:
			_set_active_device(DeviceType.GAMEPAD, detect_glyph_family(jm.device))
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_active_device(DeviceType.TOUCH, "touch")

	if gameplay_input_locked:
		return

	# Handle Hold vs Toggle state transitions for configured actions
	for action: StringName in TOGGLEABLE_ACTIONS:
		if event.is_action_pressed(String(action), false, true):
			if bool(toggle_modes.get(action, false)):
				_toggle_states[action] = not bool(_toggle_states.get(action, false))
			else:
				_toggle_states[action] = true
		elif event.is_action_released(String(action), true):
			if not bool(toggle_modes.get(action, false)):
				_toggle_states[action] = false


func set_touch_move_vector(vec: Vector2) -> void:
	if gameplay_input_locked:
		_touch_move_vec = Vector2.ZERO
		return
	_touch_move_vec = vec.limit_length(1.0)
	if vec.length_squared() > 0.01:
		_set_active_device(DeviceType.TOUCH, "touch")


func feed_touch_aim_delta(delta_px: Vector2) -> void:
	if gameplay_input_locked:
		return
	_touch_aim_accum += delta_px
	if delta_px.length_squared() > 0.01:
		_set_active_device(DeviceType.TOUCH, "touch")


func feed_touch_action(action: StringName, pressed: bool) -> void:
	if gameplay_input_locked:
		return
	_set_active_device(DeviceType.TOUCH, "touch")
	var was_held: bool = bool(_touch_held_actions.get(action, false))
	_touch_held_actions[action] = pressed
	if pressed and not was_held:
		_touch_just_pressed[action] = true
		if action in TOGGLEABLE_ACTIONS:
			if bool(toggle_modes.get(action, false)):
				_toggle_states[action] = not bool(_toggle_states.get(action, false))
			else:
				_toggle_states[action] = true
	elif not pressed and was_held and action in TOGGLEABLE_ACTIONS:
		if not bool(toggle_modes.get(action, false)):
			_toggle_states[action] = false


func feed_pinch_delta(magnify_factor: float) -> void:
	if gameplay_input_locked:
		return
	_set_active_device(DeviceType.TOUCH, "touch")
	if magnify_factor > 1.03:
		_pinch_zoom_steps += 1
	elif magnify_factor < 0.97:
		_pinch_zoom_steps -= 1


func feed_gyro_sample(gyro_rad_per_sec: Vector3, delta_s: float) -> void:
	if gameplay_input_locked or not gyro_enabled:
		return
	if gyro_ads_only and not is_action_active(&"ads"):
		return
	# Map yaw (-Y gyro) and pitch (-X gyro) angular velocity into aim radians
	var scale: float = gyro_sensitivity * delta_s
	_gyro_aim_accum += Vector2(-gyro_rad_per_sec.y * scale, -gyro_rad_per_sec.x * scale)


func compute_radial_stick(raw: Vector2, deadzone: float = -1.0, power: float = -1.0) -> Vector2:
	var dz: float = deadzone if deadzone >= 0.0 else gamepad_deadzone
	var pw: float = power if power > 0.0 else gamepad_curve_power
	var mag: float = raw.length()
	if mag <= dz:
		return Vector2.ZERO
	var norm_mag: float = clampf((mag - dz) / maxf(1.0 - dz, 0.001), 0.0, 1.0)
	var shaped: float = pow(norm_mag, pw)
	return raw.normalized() * shaped


func get_move_vector() -> Vector2:
	if gameplay_input_locked:
		return Vector2.ZERO
	var kb := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	)
	var combined: Vector2 = kb + _touch_move_vec
	if combined.length_squared() > 1.0:
		combined = combined.normalized()
	return combined


func consume_aim_delta(delta_s: float) -> Vector2:
	if gameplay_input_locked:
		_mouse_aim_accum = Vector2.ZERO
		_touch_aim_accum = Vector2.ZERO
		_gyro_aim_accum = Vector2.ZERO
		return Vector2.ZERO
	var ads_mult: float = ads_sensitivity_multiplier if is_action_active(&"ads") else 1.0
	var mouse_delta: Vector2 = _mouse_aim_accum * mouse_sensitivity * ads_mult
	var touch_delta: Vector2 = _touch_aim_accum * (mouse_sensitivity * 1.45) * ads_mult
	_mouse_aim_accum = Vector2.ZERO
	_touch_aim_accum = Vector2.ZERO

	var joy_raw := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	var joy_shaped: Vector2 = compute_radial_stick(joy_raw)
	var joy_delta: Vector2 = joy_shaped * gamepad_look_sensitivity * ads_mult * delta_s

	var gyro_delta: Vector2 = _gyro_aim_accum * ads_mult
	_gyro_aim_accum = Vector2.ZERO

	var total: Vector2 = mouse_delta + touch_delta + joy_delta + gyro_delta
	if invert_y:
		total.y = -total.y
	return total


func is_action_active(action: StringName) -> bool:
	if gameplay_input_locked:
		return false
	if action in TOGGLEABLE_ACTIONS:
		return bool(_toggle_states.get(action, false))
	return Input.is_action_pressed(String(action)) or bool(_touch_held_actions.get(action, false))


func consume_just_pressed(action: StringName) -> bool:
	if gameplay_input_locked:
		return false
	if bool(_touch_just_pressed.get(action, false)):
		_touch_just_pressed[action] = false
		return true
	if action == &"zoom_in":
		if _pinch_zoom_steps > 0:
			_pinch_zoom_steps -= 1
			return true
		if _scroll_zoom_steps > 0:
			_scroll_zoom_steps -= 1
			return true
	if action == &"zoom_out":
		if _pinch_zoom_steps < 0:
			_pinch_zoom_steps += 1
			return true
		if _scroll_zoom_steps < 0:
			_scroll_zoom_steps += 1
			return true
	return Input.is_action_just_pressed(String(action))


func set_toggle_mode(action: StringName, use_toggle: bool) -> void:
	if action in TOGGLEABLE_ACTIONS:
		toggle_modes[action] = use_toggle
		_toggle_states[action] = false


func export_settings() -> Dictionary:
	return {
		"mouse_sensitivity": mouse_sensitivity,
		"ads_sensitivity_multiplier": ads_sensitivity_multiplier,
		"gamepad_look_sensitivity": gamepad_look_sensitivity,
		"gamepad_deadzone": gamepad_deadzone,
		"gamepad_curve_power": gamepad_curve_power,
		"invert_y": invert_y,
		"gyro_enabled": gyro_enabled,
		"gyro_ads_only": gyro_ads_only,
		"gyro_sensitivity": gyro_sensitivity,
		"touch_opacity": touch_opacity,
		"touch_scale": touch_scale,
		"touch_aim_sensitivity": touch_aim_sensitivity,
		"touch_edge_padding_px": touch_edge_padding_px,
		"touch_button_offsets": touch_button_offsets.duplicate(true),
		"toggle_modes": {
			"ads": bool(toggle_modes.get(&"ads", false)),
			"crouch": bool(toggle_modes.get(&"crouch", true)),
			"prone": bool(toggle_modes.get(&"prone", true)),
			"hold_breath": bool(toggle_modes.get(&"hold_breath", false)),
		},
	}


func import_settings(data: Dictionary) -> void:
	mouse_sensitivity = float(data.get("mouse_sensitivity", mouse_sensitivity))
	ads_sensitivity_multiplier = float(data.get("ads_sensitivity_multiplier", ads_sensitivity_multiplier))
	gamepad_look_sensitivity = float(data.get("gamepad_look_sensitivity", gamepad_look_sensitivity))
	gamepad_deadzone = float(data.get("gamepad_deadzone", gamepad_deadzone))
	gamepad_curve_power = float(data.get("gamepad_curve_power", gamepad_curve_power))
	invert_y = bool(data.get("invert_y", invert_y))
	gyro_enabled = bool(data.get("gyro_enabled", gyro_enabled))
	gyro_ads_only = bool(data.get("gyro_ads_only", gyro_ads_only))
	gyro_sensitivity = float(data.get("gyro_sensitivity", gyro_sensitivity))
	touch_opacity = clampf(float(data.get("touch_opacity", touch_opacity)), 0.25, 1.0)
	touch_scale = clampf(float(data.get("touch_scale", touch_scale)), 0.85, 1.35)
	touch_aim_sensitivity = clampf(float(data.get("touch_aim_sensitivity", touch_aim_sensitivity)), 0.4, 2.5)
	touch_edge_padding_px = clampf(float(data.get("touch_edge_padding_px", touch_edge_padding_px)), 0.0, 48.0)
	var tbo: Variant = data.get("touch_button_offsets", null)
	if typeof(tbo) == TYPE_DICTIONARY:
		touch_button_offsets = (tbo as Dictionary).duplicate(true)
	var tm: Variant = data.get("toggle_modes", null)
	if typeof(tm) == TYPE_DICTIONARY:
		var tm_dict: Dictionary = tm
		for k: StringName in TOGGLEABLE_ACTIONS:
			var sk: String = String(k)
			if tm_dict.has(sk):
				toggle_modes[k] = bool(tm_dict[sk])
