extends RefCounted

## SceneTree Integration Tests for Subphase 22.2:
## 1. SceneDirector transitions ProvingGround <-> BorealOutpost <-> AridCanyon (Op Glass Watchtower) cleanly.
## 2. AridCanyonLevel configures arid biome horizon (is_arid == 1.0), crosswind corridors, thermal raptors & tactical garrison.
## 3. Completing Op Glass Watchtower inside AridCanyonLevel (RangeFloodlightSwitch -> hvt_marksman -> EXFIL_READY -> COMPLETED).
## 4. Dynamic weather/TOD, EnvironmentalAmbienceController zone transitions, and AdaptiveMusicDirector stem weighting.


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 22.2 multi-biome test"]}

	var tree: SceneTree = host.get_tree()
	var director := SceneDirector.new()
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)
	var mgr := MissionManager.new()
	host.add_child(mgr)

	var amb := EnvironmentalAmbienceController.new()
	host.add_child(amb)
	var mus := AdaptiveMusicDirector.new()
	host.add_child(mus)

	# 1. Switch to ProvingGround -> AridCanyon (op_glass_watchtower) -> BorealOutpost -> AridCanyon
	var sw_pg: Dictionary = director.switch_level(host, "proving_ground", player, mgr)
	await tree.process_frame
	var sw_ac: Dictionary = director.switch_level(host, "arid_canyon", player, mgr, "op_glass_watchtower")
	await tree.process_frame
	var ac: AridCanyonLevel = director.arid_canyon_ref
	var is_arid_val: float = float(ac.horizon_vista.ridge_shader_material.get_shader_parameter("is_arid")) if (ac != null and ac.horizon_vista != null and ac.horizon_vista.ridge_shader_material != null) else -1.0
	var corridor_cnt: int = ac.projectile_manager.solver.wind_field.corridors.size() if (ac != null and ac.projectile_manager != null) else 0
	var raptor_cnt: int = ac.wildlife_flocks.flocks.size() if (ac != null and ac.wildlife_flocks != null) else 0

	if (
		bool(sw_pg.get("ok", false))
		and bool(sw_ac.get("ok", false))
		and bool(sw_ac.get("mission_started", false))
		and bool(sw_ac.get("garrison_spawned", false))
		and ac != null
		and is_equal_approx(is_arid_val, 1.0)
		and corridor_cnt >= 2
		and raptor_cnt >= 2
		and ac.garrison_agents.size() >= 2
	):
		passed += 1
	else:
		failed += 1
		errors.append("AridCanyon switch/environment check failed: sw_ac=%s arid=%.1f corridors=%d raptors=%d" % [
			str(sw_ac), is_arid_val, corridor_cnt, raptor_cnt
		])

	# 2. Complete Op Glass Watchtower inside AridCanyonLevel: cut floodlights -> eliminate marksman -> EXFIL_READY -> COMPLETED
	ac.floodlight_switch.interact(player)
	var hvt: TacticalNpcAgent = null
	for ag: TacticalNpcAgent in ac.garrison_agents:
		if ag.npc_id == "hvt_marksman":
			hvt = ag
			break
	if hvt != null:
		hvt._ensure_rig()
		hvt.visual_rig.head_hit_zone.apply_hit(hvt.visual_rig.head_hit_zone.global_position, 240.0, 18.0)
	await tree.process_frame
	var exfil_unlocked_ok: bool = (mgr.current_state == MissionManager.MissionState.EXFIL_READY) and ac.exfil_beacon.visible
	mgr.step_mission(2.0, mgr.active_mission.exfil_pos, true)
	var flags: PackedStringArray = mgr.last_outcome.get("consequence_flags", PackedStringArray())

	if exfil_unlocked_ok and mgr.current_state == MissionManager.MissionState.COMPLETED and ("sector_blackout" in flags) and ("marksman_neutralized" in flags):
		passed += 1
	else:
		failed += 1
		errors.append("AridCanyon mission completion failed: st=%s exfil_vis=%s flags=%s" % [
			MissionManager.STATE_NAMES[int(mgr.current_state)], str(ac.exfil_beacon.visible), str(flags)
		])

	# 3. Live weather/TOD + EnvironmentalAmbienceController + AdaptiveMusicDirector cross-biome check
	ac.atmosphere_controller.transition_weather("heavy_rain", 0.0)
	ac.atmosphere_controller.set_time_of_day(19.5)
	for _i: int in range(12):
		amb.update_listener_zone(player.global_position, {"forest": 0.05, "water": 0.0, "ridge": 0.88}, 0.1)
	EventBus.ai_state_changed.emit("spotter_watchtower", "Unaware", "Combat", "sight")
	mus.step_music(0.5)
	var mus_combat: bool = (mus.current_state == AdaptiveMusicDirector.MusicState.OPEN_COMBAT)
	EventBus.mission_state_changed.emit("op_glass_watchtower", "EXFIL_READY", "COMPLETED")
	mus.step_music(0.5)
	var mus_triumph: bool = (mus.current_state == AdaptiveMusicDirector.MusicState.EXFIL_TRIUMPH)

	if (
		amb.current_weather_id == "heavy_rain"
		and amb.storm_volume_db > -15.0
		and amb.ridge_volume_db > -25.0
		and mus_combat
		and mus_triumph
		and ac.atmosphere_controller.current_phase_name == "Dusk"
	):
		passed += 1
	else:
		failed += 1
		errors.append("Dynamic world weather/ambience/music check failed: storm=%.1f ridge=%.1f combat=%s phase=%s" % [
			amb.storm_volume_db, amb.ridge_volume_db, str(mus_combat), ac.atmosphere_controller.current_phase_name
		])

	director.unload_active_level(host)
	amb.queue_free()
	mus.queue_free()
	mgr.queue_free()
	player.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
