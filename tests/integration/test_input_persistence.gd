extends RefCounted

## Integration tests for Stage 1.2 InputProfileManager + StorageAdapter atomic
## persistence and TouchControlsOverlay safe-area instantiation.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var temp_dir: String = OS.get_temp_dir().path_join("zeroline_input_test_%d" % Time.get_ticks_usec())
	var store := StorageAdapter.new(temp_dir)
	var profiles := InputProfileManager.new()
	var adapter := InputAdapter.new()

	# 1. Customize bindings & sensitivity, save atomically, reset, and restore
	profiles.apply_defaults()
	profiles.rebind_action_key("binoculars", KEY_V)
	adapter.mouse_sensitivity = 0.0045
	adapter.invert_y = true
	adapter.gyro_enabled = true
	adapter.set_toggle_mode(&"ads", true)

	var save_res: Dictionary = profiles.save_profile(store, adapter)

	# Wipe live state to defaults before reload
	profiles.apply_defaults()
	var restored_adapter := InputAdapter.new()
	var load_res: Dictionary = profiles.load_profile(store, restored_adapter)

	var has_v: bool = false
	for ev: InputEvent in InputMap.action_get_events("binoculars"):
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_V:
			has_v = true

	if (
		save_res.get("ok", false)
		and load_res.get("ok", false)
		and has_v
		and is_equal_approx(restored_adapter.mouse_sensitivity, 0.0045)
		and restored_adapter.invert_y
		and restored_adapter.gyro_enabled
		and bool(restored_adapter.toggle_modes.get(&"ads", false))
	):
		passed += 1
	else:
		failed += 1
		errors.append("InputProfile persistence roundtrip failed: save=%s load=%s" % [str(save_res), str(load_res)])

	# Reset InputMap defaults after test
	profiles.apply_defaults()
	for ext: String in [".dat", ".bak", ".tmp"]:
		var p: String = temp_dir.path_join(InputProfileManager.PROFILE_SLOT + ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(temp_dir)

	# 2. TouchControlsOverlay safe-area configuration & action button feed
	var overlay := TouchControlsOverlay.new()
	var safe := Rect2i(Vector2i(48, 20), Vector2i(1184, 660))
	overlay.configure(adapter, safe, Vector2(1280.0, 720.0))
	var children_ok: bool = overlay.get_child_count() == 1 and overlay.get_child(0).get_child_count() == TouchControlsOverlay.BUTTON_DEFINITIONS.size()
	overlay.free()
	if children_ok:
		passed += 1
	else:
		failed += 1
		errors.append("TouchControlsOverlay safe-area layout construction failed")

	return {"passed": passed, "failed": failed, "errors": errors}
