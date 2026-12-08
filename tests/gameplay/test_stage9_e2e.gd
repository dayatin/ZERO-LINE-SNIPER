extends RefCounted

## Stage 9 End-to-End Expansion Suite (Subphase 9.4):
##  1. Open-World Sector Crossing + FOB Resupply + Weather Shift over BorealOutpostLevel.
##  2. Sandboxed Mod Scenario Validation + Live ScenarioEditorPanel Playtest Launch.
##  3. Competitive RangeChallengeDirector Drill -> SpotterCoopRelay Callout -> SHA-256 AsyncGhostChallengeSync
##     Packet Export/Import & Rival Comparison on RangeChallengePanel cleanly with zero ObjectDB leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 9 E2E test"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var mgr := MissionManager.new(); level.add_child(mgr)
	var ow_dir := OpenWorldDirector.new(); level.add_child(ow_dir)
	ow_dir.bind_world_systems(level.atmosphere_controller, level.streaming_controller)

	var ed_panel := ScenarioEditorPanel.new(); level.add_child(ed_panel)
	ed_panel.bind_systems(StorageAdapter.new("user://test_9_4_ed"), mgr, level)

	var r_dir := RangeChallengeDirector.new(); level.add_child(r_dir)
	r_dir.bind_storage(StorageAdapter.new("user://test_9_4_rng"))
	var sync := AsyncGhostChallengeSync.new()
	var c_panel := RangeChallengePanel.new(); level.add_child(c_panel)
	c_panel.ghost_sync = sync
	c_panel.bind_director(r_dir)

	var spot := SpotterCoopRelay.new(); level.add_child(spot)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Free-Roam sector crossing & FOB resupply
	var s_res: Dictionary = ow_dir.step_director(Vector3(280.0, 0.0, -45.0))
	var f_res: Dictionary = ow_dir.resupply_at_fob(player, 2.0)
	var sector_ok: bool = bool(s_res.get("changed", false)) and bool(f_res.get("ok", false))

	# 2. Validate sample mod + Launch ScenarioEditor playtest onto MissionManager & BorealOutpostLevel
	var mod_ok: bool = bool(ModScenarioValidator.load_and_validate_file("res://data/mods/sample_night_overwatch.json").get("ok", false))
	var launch_ok: bool = bool(ed_panel.launch_playtest().get("ok", false)) and mgr.current_state == MissionManager.MissionState.ACTIVE

	# 3. Range challenge GOLD -> Spotter callout -> Signed Async Ghost sync & rival comparison
	var wdb := WeaponDatabase.new(); wdb.load_all()
	var callout: Dictionary = spot.request_range_wind_callout(player.global_position, level.radar_hit_zone.global_position, level.projectile_manager.solver, wdb.get_ammo("762_ap"))
	r_dir.start_drill("drill_cold_bore_300m")
	r_dir.step_drill(3.5)
	EventBus.weapon_fired.emit("mr762_talon", "762_match", 1)
	EventBus.projectile_impacted.emit({"collider_name": "SteelTarget_300m", "hit_pos": Vector3.ZERO, "distance_m": 300.0})

	var pkt: String = sync.export_ghost_packet("Meridian-Alpha", r_dir.last_summary, spot.callout_log)
	var imp: Dictionary = sync.verify_and_import_packet(pkt)
	c_panel.toggle_panel(true)
	var cmp: Dictionary = sync.compare_against_top_rival("drill_cold_bore_300m", {"score": float(r_dir.last_summary.get("score", 0.0)) + 25.0})
	var ghost_ok: bool = (
		r_dir.state == RangeChallengeDirector.DrillState.COMPLETED
		and float(callout.get("range_m", 0.0)) > 50.0
		and bool(imp.get("ok", false))
		and bool(cmp.get("beats_rival", false))
		and "Rival Ghost" in c_panel._pb_label.text
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if sector_ok and mod_ok and launch_ok and ghost_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 9 E2E failed (sec=%s mod=%s lnch=%s ghost=%s)" % [
			str(sector_ok), str(mod_ok), str(launch_ok), str(ghost_ok)
		])

	return {"passed": passed, "failed": failed, "errors": errors}
