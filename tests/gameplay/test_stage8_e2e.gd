extends RefCounted

## Stage 8 End-to-End UI/UX, Accessibility, Planning, Telemetry & Photo Mode Suite (Subphase 8.5):
##  1. Responsive SafeContainer + AccessibilityProfile High-Contrast ScopeOverlay & HUD scaling.
##  2. MissionPlanningOverlay deployment on op_frostline_relay + DOPE Card + live AP shot through glass.
##  3. ShotTelemetryRecorder capture + Debrief + bounded PhotoModeController HUD suppression & restore.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 8 E2E test"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var mgr := MissionManager.new(); level.add_child(mgr)
	var platform := PlatformFactory.create_for_os(OS.get_name())
	platform.storage = StorageAdapter.new("user://test_8_5_e2e")
	var bp := UIBreakpointManager.new()
	var safe := ResponsiveSafeContainer.new(); level.add_child(safe)
	var hud := TacticalHudController.new(); safe.add_child(hud)
	var scope := ScopeOverlay.new(); level.add_child(scope)
	var board := MissionPlanningOverlay.new(); level.add_child(board)
	var rec := ShotTelemetryRecorder.new(); level.add_child(rec)
	var photo := PhotoModeController.new(); level.add_child(photo)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Responsive mobile safe-area + Accessibility High-Contrast & Tactical Assist
	var snap: Dictionary = bp.evaluate_layout(Vector2(844, 390), Rect2i(48, 0, 760, 362), 2.0, "phone", true, false, "touch", false)
	safe.apply_layout_snapshot(snap, bp.tokens)
	hud.apply_responsive_layout(snap, bp.tokens)

	var prof := AccessibilityProfile.new()
	prof.set_palette_id("high_contrast")
	prof.set_assist_preset(AccessibilityProfile.AssistPreset.TACTICAL_ASSIST)
	prof.apply_to_systems(bp.tokens, bp, platform.input, player, scope, hud)
	var acc_ok: bool = (
		int(safe.current_margins.get("left", 0)) >= 48
		and is_equal_approx(player.sway_assist_scale, 0.60)
		and scope.reticle_illuminated_color.r > 0.9
	)

	# 2. Planning deployment -> live DOPE Card -> live AP sniper shot captured by ShotTelemetryRecorder
	board.initialize_board("op_frostline_relay", mgr, level, player)
	board.toggle_primary_poi()
	var dep_ok: bool = bool(board.confirm_deployment().get("ok", false))
	var wdb := WeaponDatabase.new(); wdb.load_all()
	rec.bind_ballistics(level.projectile_manager.solver, wdb)
	hud.update_state(player, level.projectile_manager.solver, level.projectile_manager.solver.wind_field, snap, "Medium", "OP FROSTLINE")
	hud.toggle_dope_card(true)

	var muzzle_p: Vector3 = level.get_outpost_interior_center_pos() + Vector3(0.0, 1.56, 0.0)
	var radar_p: Vector3 = level.radar_hit_zone.global_position + Vector3(0.0, 1.35, 0.0)
	var shot_dir: Vector3 = (radar_p - muzzle_p).normalized()
	var ammo: AmmoSpec = wdb.get_ammo("762_ap")
	level.projectile_manager.spawn_projectile(muzzle_p, shot_dir, ammo, "mr762_talon")
	for _i: int in range(12):
		level.projectile_manager.step_projectiles(0.025)

	rec.toggle_debrief(true)
	var rec_cnt: int = rec.records.size()
	var arc_pts: int = (rec.records[0]["arc_points"] as Array).size() if rec_cnt > 0 else 0
	var shot_dist: float = float(rec.records[0]["distance_m"]) if rec_cnt > 0 else 0.0
	rec.toggle_debrief(false)

	# 3. Photo mode activation, bounded freecam ray-check, lens tuning & clean PlayerCameraRig restoration
	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	photo.enter_photo_mode(player._camera_rig, hud, player.global_position)
	var cam_moved: Vector3 = photo.move_freecam(Vector3(4.0, 1.2, -3.0), sp)
	photo.set_lens_controls(36.0, 6.0, true, 18.0)
	var photo_on_ok: bool = photo.active and hud.is_cutscene_hidden and not hud.dope_card.visible and photo.camera.current
	photo.exit_photo_mode()
	var photo_off_ok: bool = (
		not photo.active
		and not hud.is_cutscene_hidden
		and hud.dope_card.visible
		and player._camera_rig.camera.current
		and not photo.camera.current
		and cam_moved.distance_to(player.global_position) <= PhotoModeController.MAX_TETHER_RADIUS_M
	)

	var dope_rows: int = hud.dope_card.rows.size()

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if acc_ok and dep_ok and rec_cnt == 1 and arc_pts >= 16 and shot_dist > 30.0 and photo_on_ok and photo_off_ok and dope_rows == 10:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 8 E2E failed (acc=%s dep=%s rec=%d arc=%d dist=%.1f p_on=%s p_off=%s)" % [
			str(acc_ok), str(dep_ok), rec_cnt, arc_pts, shot_dist, str(photo_on_ok), str(photo_off_ok)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
