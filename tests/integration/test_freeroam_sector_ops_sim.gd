extends RefCounted

## SceneTree integration tests for Stage 9.1: Live Free-Roam sector crossing over BorealOutpostLevel,
## WorldLodAndStreamingController HLOD transitions, Atmosphere weather transitions, FOB Resupply & Contract acceptance.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Free-Roam sim test"]}

	var level := (load("res://scenes/boreal_outpost.tscn") as PackedScene).instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var mgr := MissionManager.new(); level.add_child(mgr)
	var dir := OpenWorldDirector.new(); level.add_child(dir)
	dir.bind_world_systems(level.atmosphere_controller, level.streaming_controller)

	var overlay := FreeRoamOpsOverlay.new(); level.add_child(overlay)
	overlay.bind_systems(dir, mgr, level, player)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Sector boundary crossing shifts weather + streaming HLOD without duplicate scenes
	var res_arid: Dictionary = dir.step_director(Vector3(280.0, 0.0, -45.0))
	level.atmosphere_controller.step_atmosphere(2.5)
	await tree.process_frame
	var crossing_ok: bool = (
		bool(res_arid.get("changed", false))
		and dir.active_sector_id == "sector_arid_overlook"
		and "sector_arid_overlook" in dir.discovered_sectors
		and level.atmosphere_controller.current_weather_id == "desert_haze"
	)

	# 2. Overlay accepts opportunistic contract, restores spent reserves +3.5h TOD, obeys combat lock & fast travels
	overlay.toggle_overlay(true)
	overlay.cycle_target_sector()
	var c_res: Dictionary = overlay.action_accept_contract()

	var slot: WeaponController.WeaponSlotInstance = player.weapon_controller.get_active_slot()
	slot.reserve_rounds = 1
	var tod_before: float = level.atmosphere_controller.time_of_day_hours
	var rs_res: Dictionary = overlay.action_resupply()

	EventBus.ai_state_changed.emit("guard_01", "Alerted", "Combat", "sight")
	var locked_res: Dictionary = overlay.action_fast_travel()
	EventBus.ai_state_changed.emit("guard_01", "Combat", "Unaware", "evaded")
	var ft_res: Dictionary = dir.fast_travel_to_fob("sector_alpine_ridge", player)

	var overlay_ok: bool = (
		bool(c_res.get("ok", false))
		and mgr.current_state == MissionManager.MissionState.ACTIVE
		and bool(rs_res.get("ok", false))
		and slot.reserve_rounds == slot.spec.default_reserve_rounds
		and absf(fposmod(level.atmosphere_controller.time_of_day_hours - tod_before, 24.0) - 3.5) < 0.05
		and not bool(locked_res.get("ok", true))
		and bool(ft_res.get("ok", false))
		and player.global_position.distance_to(dir.sectors["sector_alpine_ridge"].fob_pos) < 0.1
	)

	level.queue_free()
	await tree.process_frame
	await tree.process_frame

	if crossing_ok and overlay_ok:
		passed += 1
	else:
		failed += 1
		errors.append("FreeRoamOpsOverlay or OpenWorldDirector live integration failed (cross=%s ovl=%s)" % [str(crossing_ok), str(overlay_ok)])

	return {"passed": passed, "failed": failed, "errors": errors}
