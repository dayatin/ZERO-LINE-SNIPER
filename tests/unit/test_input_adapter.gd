extends RefCounted

## Unit tests for Stage 1.2 InputAdapter, InputProfileManager, radial deadzone,
## Hold/Toggle accessibility modes, touch/pinch gestures, and ADS gyroscope gating.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var adapter := InputAdapter.new()

	# 1. All canonical actions registered in InputMap
	var required_actions := [
		"move_forward", "move_backward", "move_left", "move_right",
		"ads", "fire", "hold_breath", "sprint", "crouch", "prone",
		"lean_left", "lean_right", "jump_vault", "interact",
		"zoom_in", "zoom_out", "zero_up", "zero_down", "binoculars", "reload",
	]
	var all_present: bool = true
	for act: String in required_actions:
		if not InputMap.has_action(act):
			all_present = false
			errors.append("Missing canonical InputMap action: " + act)
	if all_present:
		passed += 1
	else:
		failed += 1

	# 2. Radial stick deadzone & curve shaping
	var inside_dz: Vector2 = adapter.compute_radial_stick(Vector2(0.08, 0.08), 0.14, 1.65)
	var outside_dz: Vector2 = adapter.compute_radial_stick(Vector2(1.0, 0.0), 0.14, 1.65)
	if inside_dz == Vector2.ZERO and is_equal_approx(outside_dz.x, 1.0):
		passed += 1
	else:
		failed += 1
		errors.append("Radial stick deadzone math failed: in=%s out=%s" % [str(inside_dz), str(outside_dz)])

	# 3. Hold vs Toggle mode state machine for ADS & Crouch
	adapter.set_toggle_mode(&"ads", false)
	adapter.set_toggle_mode(&"crouch", true)

	var rmb_down := InputEventMouseButton.new()
	rmb_down.button_index = MOUSE_BUTTON_RIGHT
	rmb_down.pressed = true
	adapter.process_input_event(rmb_down)
	var ads_held_on: bool = adapter.is_action_active(&"ads")

	var rmb_up := InputEventMouseButton.new()
	rmb_up.button_index = MOUSE_BUTTON_RIGHT
	rmb_up.pressed = false
	adapter.process_input_event(rmb_up)
	var ads_held_off: bool = not adapter.is_action_active(&"ads")

	var c_down := InputEventKey.new()
	c_down.keycode = KEY_C
	c_down.pressed = true
	adapter.process_input_event(c_down)
	var crouch_toggled_on: bool = adapter.is_action_active(&"crouch")
	var c_up := InputEventKey.new()
	c_up.keycode = KEY_C
	c_up.pressed = false
	adapter.process_input_event(c_up)
	var crouch_stays_on: bool = adapter.is_action_active(&"crouch")
	adapter.process_input_event(c_down)
	var crouch_toggled_off: bool = not adapter.is_action_active(&"crouch")

	if ads_held_on and ads_held_off and crouch_toggled_on and crouch_stays_on and crouch_toggled_off:
		passed += 1
	else:
		failed += 1
		errors.append("Hold/Toggle state machine failed")

	# 4. ADS mouse sensitivity scaling & Y-axis inversion
	adapter.mouse_sensitivity = 0.01
	adapter.ads_sensitivity_multiplier = 0.5
	adapter.invert_y = true
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(10.0, 10.0)
	adapter.process_input_event(mm)
	var hip_delta: Vector2 = adapter.consume_aim_delta(0.016)
	adapter.process_input_event(rmb_down)
	adapter.process_input_event(mm)
	var ads_delta: Vector2 = adapter.consume_aim_delta(0.016)
	adapter.process_input_event(rmb_up)
	adapter.invert_y = false
	if is_equal_approx(hip_delta.x, 0.1) and is_equal_approx(hip_delta.y, -0.1) and is_equal_approx(ads_delta.x, 0.05):
		passed += 1
	else:
		failed += 1
		errors.append("ADS sensitivity/invert_y failed: hip=%s ads=%s" % [str(hip_delta), str(ads_delta)])

	# 5. Gyroscope ADS gating (ignored when not ADS, applied when ADS)
	adapter.gyro_enabled = true
	adapter.gyro_ads_only = true
	adapter.gyro_sensitivity = 1.0
	adapter.feed_gyro_sample(Vector3(0.0, 1.0, 0.0), 1.0)
	var gyro_hip: Vector2 = adapter.consume_aim_delta(0.016)
	adapter.process_input_event(rmb_down)
	adapter.feed_gyro_sample(Vector3(0.0, 1.0, 0.0), 1.0)
	var gyro_ads: Vector2 = adapter.consume_aim_delta(0.016)
	adapter.process_input_event(rmb_up)
	if gyro_hip == Vector2.ZERO and gyro_ads.x < -0.1:
		passed += 1
	else:
		failed += 1
		errors.append("Gyro ADS gating failed: hip=%s ads=%s" % [str(gyro_hip), str(gyro_ads)])

	# 6. Touch virtual stick, pinch-to-zoom & active device auto-switching
	adapter.set_touch_move_vector(Vector2(0.6, -0.8))
	adapter.feed_pinch_delta(1.12)
	var mv: Vector2 = adapter.get_move_vector()
	var zoomed_in: bool = adapter.consume_just_pressed(&"zoom_in")
	var dev_is_touch: bool = (adapter.active_device == InputAdapter.DeviceType.TOUCH and adapter.active_glyph_family == "touch")
	adapter.set_touch_move_vector(Vector2.ZERO)
	if mv.length() > 0.99 and zoomed_in and dev_is_touch:
		passed += 1
	else:
		failed += 1
		errors.append("Touch stick / pinch / device switch failed")

	# 7. Conflict-free runtime key rebinding + reset to defaults
	var rebound: bool = profiles.rebind_action_key("interact", KEY_G)
	var events: Array[InputEvent] = InputMap.action_get_events("interact")
	var has_g: bool = false
	for ev: InputEvent in events:
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_G:
			has_g = true
	profiles.apply_defaults()
	var restored_f: bool = false
	for ev: InputEvent in InputMap.action_get_events("interact"):
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_F:
			restored_f = true
	if rebound and has_g and restored_f:
		passed += 1
	else:
		failed += 1
		errors.append("Runtime rebind & default reset failed")

	return {"passed": passed, "failed": failed, "errors": errors}
