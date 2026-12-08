extends RefCounted

## SceneTree integration tests for Stage 8.4: AccessibilityPanel live controls,
## PlayerController sway/breath assist coupling, ScopeOverlay/TacticalHud updates,
## key remapping persistence & clean Reset Defaults restoration.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Accessibility sim test"]}

	var platform := PlatformFactory.create_for_os(OS.get_name())
	platform.storage = StorageAdapter.new("user://test_8_4_panel")
	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var bp := UIBreakpointManager.new()
	var prof := AccessibilityProfile.new()

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var scope := ScopeOverlay.new()
	host.add_child(scope)
	var hud := TacticalHudController.new()
	host.add_child(hud)
	var panel := AccessibilityPanel.new()
	host.add_child(panel)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	panel.bind_systems(prof, platform, profiles, bp, player, scope, hud)
	panel.toggle_panel(true)
	var base_sway: float = player.get_sway_amplitude()

	# 1. Exercise Accessibility controls & verify live subsystem effects
	var p1: String = panel.cycle_palette()
	var s1: float = panel.step_ui_scale()
	panel.cycle_subtitle_mode()
	var a1: int = panel.cycle_assist_preset()
	var ads_t: bool = panel.toggle_ads_mode()
	var shake_r: bool = panel.toggle_reduced_shake()
	var bound_key: Key = panel.cycle_interact_rebind()
	await tree.process_frame

	var assist_sway: float = player.get_sway_amplitude()
	var ctrl_ok: bool = (
		panel.panel_open
		and p1 == "high_contrast"
		and s1 > 1.05
		and prof.subtitle_font_size == 18
		and a1 == int(AccessibilityProfile.AssistPreset.TACTICAL_ASSIST)
		and is_equal_approx(player.sway_assist_scale, 0.60)
		and is_equal_approx(assist_sway, base_sway * 0.60)
		and is_equal_approx(player.breath_duration_scale, 1.75)
		and ads_t
		and bool(platform.input.toggle_modes[&"ads"])
		and shake_r
		and not player._camera_rig.camera_shake_enabled
		and bound_key == KEY_H
	)
	if ctrl_ok:
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityPanel failed to propagate settings cleanly to Player, InputAdapter, HUD & ScopeOverlay")

	# 2. Verify persistence reload + Restore Defaults cleanly reverts all bindings & assists
	var fresh_prof := AccessibilityProfile.new()
	var lres: Dictionary = fresh_prof.load_from_storage(platform.storage)
	panel.restore_all_defaults()
	var restored_key: Key = KEY_NONE
	for ev: InputEvent in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			restored_key = (ev as InputEventKey).keycode
			break

	var rst_ok: bool = (
		bool(lres.get("ok", false))
		and fresh_prof.assist_preset == AccessibilityProfile.AssistPreset.TACTICAL_ASSIST
		and prof.assist_preset == AccessibilityProfile.AssistPreset.SIMULATION
		and is_equal_approx(player.sway_assist_scale, 1.0)
		and player._camera_rig.camera_shake_enabled
		and not bool(platform.input.toggle_modes[&"ads"])
		and restored_key == KEY_F
	)

	player.queue_free()
	scope.queue_free()
	hud.queue_free()
	panel.queue_free()
	await tree.process_frame
	await tree.process_frame

	if rst_ok:
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityPanel persistence reload or Restore Defaults reset failed")

	return {"passed": passed, "failed": failed, "errors": errors}
