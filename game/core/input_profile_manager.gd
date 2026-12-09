class_name InputProfileManager
extends RefCounted

## Registers canonical Zero Line actions in Godot InputMap, handles conflict-free
## runtime key/mouse/gamepad remapping, and persists profiles via StorageAdapter.

const PROFILE_SLOT := "input_profile"

const DEFAULT_KEYS := {
	"move_forward": KEY_W,
	"move_backward": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"hold_breath": KEY_SHIFT,
	"sprint": KEY_SHIFT,
	"crouch": KEY_C,
	"prone": KEY_CTRL,
	"lean_left": KEY_Q,
	"lean_right": KEY_E,
	"jump_vault": KEY_SPACE,
	"interact": KEY_F,
	"zoom_in": KEY_Z,
	"zoom_out": KEY_X,
	"zero_up": KEY_PAGEUP,
	"zero_down": KEY_PAGEDOWN,
	"binoculars": KEY_B,
	"reload": KEY_R,
	"toggle_camera_view": KEY_V,
	"camera_reset": KEY_HOME,
	"switch_weapon": KEY_TAB,
	"select_slot_1": KEY_1,
	"select_slot_2": KEY_2,
	"select_slot_3": KEY_3,
	"cycle_ammo": KEY_T,
	"toggle_bipod": KEY_G,
	"toggle_suppressor": KEY_Y,
	"toggle_reticle_illum": KEY_N,
	"windage_left": KEY_BRACKETLEFT,
	"windage_right": KEY_BRACKETRIGHT,
	"toggle_optic_mode": KEY_J,
	"toggle_kestrel": KEY_H,
	"deploy_gadget": KEY_4,
	"cycle_gadget": KEY_5,
}

const DEFAULT_MOUSE_BUTTONS := {
	"fire": MOUSE_BUTTON_LEFT,
	"ads": MOUSE_BUTTON_RIGHT,
}

const DEFAULT_JOY_BUTTONS := {
	"fire": JOY_BUTTON_RIGHT_SHOULDER, # Fallback digital; triggers handled via axis
	"ads": JOY_BUTTON_LEFT_SHOULDER,
	"hold_breath": JOY_BUTTON_LEFT_STICK,
	"crouch": JOY_BUTTON_B,
	"jump_vault": JOY_BUTTON_A,
	"interact": JOY_BUTTON_X,
	"reload": JOY_BUTTON_X,
	"zoom_in": JOY_BUTTON_DPAD_UP,
	"zoom_out": JOY_BUTTON_DPAD_DOWN,
	"binoculars": JOY_BUTTON_DPAD_RIGHT,
	"camera_reset": JOY_BUTTON_RIGHT_STICK,
	"zero_up": JOY_BUTTON_RIGHT_SHOULDER,
	"zero_down": JOY_BUTTON_LEFT_SHOULDER,
}

const DEFAULT_JOY_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	"move_backward": [JOY_AXIS_LEFT_Y, 1.0],
}

# Actions intentionally allowed to share a modifier key (e.g. Shift = Sprint hip / Breath ADS)
const SHARED_MODIFIER_ACTIONS := ["sprint", "hold_breath"]


func get_all_actions() -> Array[String]:
	var names: Array[String] = []
	for k: String in DEFAULT_KEYS.keys():
		if not k in names:
			names.append(k)
	for k: String in DEFAULT_MOUSE_BUTTONS.keys():
		if not k in names:
			names.append(k)
	for k: String in DEFAULT_JOY_BUTTONS.keys():
		if not k in names:
			names.append(k)
	return names


func apply_defaults() -> void:
	for action: String in get_all_actions():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.14)
		else:
			InputMap.action_erase_events(action)

	for action: String in DEFAULT_KEYS.keys():
		var kev := InputEventKey.new()
		kev.keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, kev)

	for action: String in DEFAULT_MOUSE_BUTTONS.keys():
		var mev := InputEventMouseButton.new()
		mev.button_index = DEFAULT_MOUSE_BUTTONS[action]
		InputMap.action_add_event(action, mev)

	for action: String in DEFAULT_JOY_BUTTONS.keys():
		var jev := InputEventJoypadButton.new()
		jev.button_index = DEFAULT_JOY_BUTTONS[action]
		InputMap.action_add_event(action, jev)

	for action: String in DEFAULT_JOY_AXES.keys():
		var spec: Array = DEFAULT_JOY_AXES[action]
		var ax := InputEventJoypadMotion.new()
		ax.axis = int(spec[0])
		ax.axis_value = float(spec[1])
		InputMap.action_add_event(action, ax)


func _clear_keyboard_events(action: String) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)


func _clear_mouse_events(action: String) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventMouseButton:
			InputMap.action_erase_event(action, ev)


func _clear_joy_button_events(action: String) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton:
			InputMap.action_erase_event(action, ev)


func rebind_action_key(action: String, new_keycode: Key) -> bool:
	if not InputMap.has_action(action):
		return false
	# Remove conflicting key bindings on unrelated actions
	if not action in SHARED_MODIFIER_ACTIONS:
		for other: String in get_all_actions():
			if other == action or other in SHARED_MODIFIER_ACTIONS:
				continue
			for ev: InputEvent in InputMap.action_get_events(other):
				if ev is InputEventKey and (ev as InputEventKey).keycode == new_keycode:
					InputMap.action_erase_event(other, ev)

	_clear_keyboard_events(action)
	var kev := InputEventKey.new()
	kev.keycode = new_keycode
	InputMap.action_add_event(action, kev)
	return true


func rebind_action_mouse(action: String, button_index: MouseButton) -> bool:
	if not InputMap.has_action(action):
		return false
	_clear_mouse_events(action)
	var mev := InputEventMouseButton.new()
	mev.button_index = button_index
	InputMap.action_add_event(action, mev)
	return true


func rebind_action_joy_button(action: String, button_index: JoyButton) -> bool:
	if not InputMap.has_action(action):
		return false
	_clear_joy_button_events(action)
	var jev := InputEventJoypadButton.new()
	jev.button_index = button_index
	InputMap.action_add_event(action, jev)
	return true


func serialize_bindings() -> Dictionary:
	var keys_map: Dictionary = {}
	var mouse_map: Dictionary = {}
	var joy_map: Dictionary = {}
	for action: String in get_all_actions():
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey and not keys_map.has(action):
				keys_map[action] = int((ev as InputEventKey).keycode)
			elif ev is InputEventMouseButton and not mouse_map.has(action):
				mouse_map[action] = int((ev as InputEventMouseButton).button_index)
			elif ev is InputEventJoypadButton and not joy_map.has(action):
				joy_map[action] = int((ev as InputEventJoypadButton).button_index)
	return {"keys": keys_map, "mouse": mouse_map, "joy_buttons": joy_map}


func deserialize_bindings(data: Dictionary) -> void:
	apply_defaults()
	var keys_map: Variant = data.get("keys", null)
	if typeof(keys_map) == TYPE_DICTIONARY:
		for action: String in (keys_map as Dictionary).keys():
			rebind_action_key(action, int(keys_map[action]) as Key)
	var mouse_map: Variant = data.get("mouse", null)
	if typeof(mouse_map) == TYPE_DICTIONARY:
		for action: String in (mouse_map as Dictionary).keys():
			rebind_action_mouse(action, int(mouse_map[action]) as MouseButton)
	var joy_map: Variant = data.get("joy_buttons", null)
	if typeof(joy_map) == TYPE_DICTIONARY:
		for action: String in (joy_map as Dictionary).keys():
			rebind_action_joy_button(action, int(joy_map[action]) as JoyButton)


func save_profile(storage: StorageAdapter, adapter: InputAdapter) -> Dictionary:
	var payload := {
		"schema_version": 1,
		"bindings": serialize_bindings(),
		"settings": adapter.export_settings(),
	}
	return storage.save_slot(PROFILE_SLOT, payload)


func load_profile(storage: StorageAdapter, adapter: InputAdapter) -> Dictionary:
	var res: Dictionary = storage.load_slot(PROFILE_SLOT)
	if not res.get("ok", false):
		apply_defaults()
		return {"ok": false, "used_defaults": true}
	var payload: Dictionary = res["data"]
	var bindings: Variant = payload.get("bindings", null)
	if typeof(bindings) == TYPE_DICTIONARY:
		deserialize_bindings(bindings as Dictionary)
	else:
		apply_defaults()
	var settings: Variant = payload.get("settings", null)
	if typeof(settings) == TYPE_DICTIONARY:
		adapter.import_settings(settings as Dictionary)
	return {"ok": true, "used_defaults": false, "recovered_from_backup": res.get("recovered_from_backup", false)}
