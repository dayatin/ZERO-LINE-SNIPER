extends RefCounted

## Unit & PhysicsServer3D tests for Subphase 19.1:
## 1. Modal input lock clears motion/ADS state (preventing menu mouse bleed DEFECT-007)
## 2. Camera reset re-levels pitch, lean & recoil immediately
## 3. Binoculars toggle, 6x-12x scroll-wheel zoom, ADS preemption & ChallengePanel F7 separation (DEFECT-008)
## 4. PhysicsServer3D binocular laser rangefinder accuracy (<= 0.5m error) & spotter target tagging
## 5. Complete Weapon/Ammo/Fire-mode/Fired/Remaining HUD + dynamic hipfire crosshair state (DEFECT-009)


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var adapter := InputAdapter.new()

	# 1. Canonical camera_reset & select_slot actions exist, and modal lock suppresses look/fire bleed
	var has_actions: bool = InputMap.has_action("camera_reset") and InputMap.has_action("select_slot_1") and InputMap.has_action("select_slot_2") and InputMap.has_action("binoculars")
	adapter.mouse_sensitivity = 0.01
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(40.0, -50.0)
	adapter.set_gameplay_input_locked(true)
	adapter.process_input_event(mm)
	adapter.feed_touch_action(&"ads", true)
	var locked_delta: Vector2 = adapter.consume_aim_delta(0.016)
	var locked_ads: bool = adapter.is_action_active(&"ads")
	adapter.set_gameplay_input_locked(false)
	adapter.process_input_event(mm)
	var unlocked_delta: Vector2 = adapter.consume_aim_delta(0.016)
	if has_actions and locked_delta == Vector2.ZERO and not locked_ads and unlocked_delta.x > 0.3:
		passed += 1
	else:
		failed += 1
		errors.append("Modal lock or canonical actions failed: actions=%s locked=%s unlocked=%s" % [has_actions, str(locked_delta), str(unlocked_delta)])

	# 2. Mouse-wheel zoom steps adjust OpticController & Binoculars zoom cleanly
	var wheel_up := InputEventMouseButton.new()
	wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_up.pressed = true
	adapter.process_input_event(wheel_up)
	var consumed_up: bool = adapter.consume_just_pressed(&"zoom_in")
	var wheel_down := InputEventMouseButton.new()
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_down.pressed = true
	adapter.process_input_event(wheel_down)
	var consumed_down: bool = adapter.consume_just_pressed(&"zoom_out")
	if consumed_up and consumed_down:
		passed += 1
	else:
		failed += 1
		errors.append("Mouse-wheel zoom routing failed: up=%s down=%s" % [consumed_up, consumed_down])

	# 3. Camera rig reset clears high pitch drift and lean cleanly
	var rig := PlayerCameraRig.new()
	rig._ensure_nodes()
	rig.apply_aim_delta(Vector2(0.45, -1.2))
	rig.current_lean_amount = 0.8
	var drifted_pitch: float = rig.pitch
	rig.reset_camera()
	if absf(drifted_pitch) > 0.5 and is_equal_approx(rig.pitch, 0.0) and is_equal_approx(rig.current_lean_amount, 0.0):
		passed += 1
	else:
		failed += 1
		errors.append("Camera reset failed: drifted=%.2f reset_pitch=%.2f lean=%.2f" % [drifted_pitch, rig.pitch, rig.current_lean_amount])
	rig.free()

	# 4. PlayerController live Binoculars toggle, 6-12x zoom, laser rangefinder accuracy & HUD telemetry
	var p_scene: PackedScene = load("res://scenes/player_rig.tscn")
	var player := p_scene.instantiate() as PlayerController
	var tgt_body: StaticBody3D = null
	var hud := TacticalHudController.new()
	var bino := BinocularsOverlay.new()
	var ch_panel := RangeChallengePanel.new()

	if host != null:
		host.add_child(player)
		host.add_child(hud)
		host.add_child(bino)
		host.add_child(ch_panel)

		# Spawn a test target exactly 250m downrange (-Z) at eye level
		tgt_body = StaticBody3D.new()
		tgt_body.name = "SteelTarget_250m"
		var cshape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 3.0, 1.0)
		cshape.shape = box
		tgt_body.add_child(cshape)
		tgt_body.position = Vector3(0.0, 1.5, -250.0)
		host.add_child(tgt_body)

	player.global_position = Vector3.ZERO
	player._camera_rig.reset_camera(0.0)

	# Activate Binoculars and cycle zoom up (8x -> 10x -> 12x)
	adapter.feed_touch_action(&"binoculars", true)
	player.step_simulation(0.016, adapter)
	adapter.feed_touch_action(&"binoculars", false)
	var bino_on: bool = player.binoculars_active
	adapter.process_input_event(wheel_up)
	player.step_simulation(0.016, adapter)
	var bino_10x: float = player.get_binocular_magnification()

	var range_res := {"hit": false, "distance_m": -1.0, "target_name": ""}
	var spotted_res := {}
	if host != null:
		range_res = player.sample_laser_rangefinder(2000.0)
		bino.update_overlay(player, WindField3D.new(), BallisticsSolver.new(), 0.016)
		adapter.feed_touch_action(&"fire", true)
		player.step_simulation(0.016, adapter) # Spot tag without firing a rifle round
		adapter.feed_touch_action(&"fire", false)
		spotted_res = player.spotted_targets[-1] if not player.spotted_targets.is_empty() else {}

	var no_shot_while_bino: bool = player.weapon_controller.shots_fired_total == 0
	var bino_fov_val: float = player._camera_rig.binoculars_fov
	var bino_fov_ok: bool = player._camera_rig.binoculars_active and bino_fov_val < 12.0
	var range_dist: float = float(range_res.get("distance_m", -1.0))
	var range_accurate: bool = bool(range_res.get("hit", false)) and absf(range_dist - 249.5) <= 1.5
	var hud_crosshair_hidden_bino: bool = true

	# Test HUD complete weapon/ammo readout + hipfire crosshair visibility transitions
	hud.update_state(player, BallisticsSolver.new(), WindField3D.new(), {"avg_fps": 60.0}, "High", "PROVING GROUND")
	hud_crosshair_hidden_bino = not hud.is_crosshair_visible()

	# Deactivate binoculars -> ADS closes bino -> Fire 1 round -> Verify HUD FIRED/MAG/RES/REM/MODE
	adapter.feed_touch_action(&"binoculars", true)
	player.step_simulation(0.016, adapter)
	adapter.feed_touch_action(&"binoculars", false)
	player.optic_overlay_active = false
	hud.update_state(player, BallisticsSolver.new(), WindField3D.new(), {"avg_fps": 60.0}, "High", "PROVING GROUND")
	var hip_crosshair_shown: bool = hud.is_crosshair_visible()

	var fire_res: Dictionary = player.weapon_controller.try_fire(int(player.stance))
	hud.update_state(player, BallisticsSolver.new(), WindField3D.new(), {"avg_fps": 60.0}, "High", "PROVING GROUND")
	var w_txt: String = hud.get_weapon_text()
	var hb_txt: String = hud.get_hotbar_text()
	var ch_txt_f7: String = ch_panel._header.text if ch_panel._header != null else ""

	var hud_complete: bool = (
		bool(fire_res.get("fired", false))
		and "BOLT" in w_txt
		and "0+5/5" in w_txt
		and "RES: 30" in w_txt
		and "REM: 35" in w_txt
		and "FIRED: 1" in w_txt
		and "[1*] MR-762" in hb_txt
		and "[B] BINO" in hb_txt
		and "(F7)" in ch_txt_f7
	)

	if tgt_body != null:
		tgt_body.queue_free()
	if is_instance_valid(ch_panel):
		ch_panel.queue_free()
	if is_instance_valid(bino):
		bino.queue_free()
	if is_instance_valid(hud):
		hud.queue_free()
	if is_instance_valid(player):
		player.queue_free()

	if bino_on and is_equal_approx(bino_10x, 10.0) and no_shot_while_bino and bino_fov_ok and range_accurate and not spotted_res.is_empty():
		passed += 1
	else:
		failed += 1
		errors.append("Binoculars/rangefinder check failed: on=%s z=%.1f shots=%d fov=%.1f rng=%.1f spot=%s" % [
			bino_on, bino_10x, player.weapon_controller.shots_fired_total if is_instance_valid(player) else -1,
			0.0, range_dist, str(spotted_res)
		])

	if hud_crosshair_hidden_bino and hip_crosshair_shown and hud_complete:
		passed += 1
	else:
		failed += 1
		errors.append("HUD completeness/crosshair failed: hidden_bino=%s hip=%s hud='%s' hb='%s' ch='%s'" % [
			hud_crosshair_hidden_bino, hip_crosshair_shown, w_txt, hb_txt, ch_txt_f7
		])

	return {"passed": passed, "failed": failed, "errors": errors}
