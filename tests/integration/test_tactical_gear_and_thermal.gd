extends RefCounted

## Integration Tests for Subphase 25.2 — Tactical Gear Controller, Ghillie Stealth,
## Thermal/NVG Optic Modes, Kestrel 5700 Weather Meter, Field Gadgets & Save Persistence.


func _assert(cond: bool, msg: String, fails: Array[String]) -> void:
	if not cond:
		fails.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var fails: Array[String] = []

	var t1 := _test_catalog_and_progression_gating()
	passed += int(t1["passed"])
	fails.append_array(t1["fails"])

	var t2 := _test_ghillie_stealth_perception()
	passed += int(t2["passed"])
	fails.append_array(t2["fails"])

	var t3 := _test_kestrel_and_dope_hud()
	passed += int(t3["passed"])
	fails.append_array(t3["fails"])

	var t4 := await _test_thermal_optic_and_gadgets(host)
	passed += int(t4["passed"])
	fails.append_array(t4["fails"])

	var t5 := _test_armory_and_save_persistence()
	passed += int(t5["passed"])
	fails.append_array(t5["fails"])

	return {"passed": passed, "failed": fails.size(), "errors": fails}


func _test_catalog_and_progression_gating() -> Dictionary:
	var p := 0
	var f: Array[String] = []
	var gear := TacticalGearController.new()
	_assert(gear.catalog_loaded, "TacticalGearController failed to load tactical_gear_catalog.json", f)
	_assert(gear.ghillie_order.size() >= 5, "Expected >= 5 ghillie suits in catalog", f)
	_assert(gear.gadget_specs.has("acoustic_decoy") and gear.gadget_specs.has("laser_tripwire"), "Catalog must define acoustic_decoy and laser_tripwire", f)
	_assert(gear.get_gadget_charges("acoustic_decoy") == 2 and gear.get_gadget_charges("laser_tripwire") == 2, "Default gadget charges should be 2", f)

	var prog := ProgressionManager.new()
	_assert(prog.is_unlocked("boreal_ghillie"), "boreal_ghillie should be unlocked by default", f)
	_assert(not prog.is_unlocked("coastal_reeds_ghillie"), "coastal_reeds_ghillie should be locked at Rank 1", f)

	var locked_res: Dictionary = gear.select_ghillie("coastal_reeds_ghillie", prog)
	_assert(not bool(locked_res.get("ok", true)), "Selecting locked coastal_reeds_ghillie should fail at Rank 1", f)

	# Grant ghost mission & rank 2 XP
	prog.record_mission_outcome({"status": "COMPLETED", "mission_id": "op_frostline_relay", "grade": "A", "stealth_ghost": true})
	_assert(prog.is_unlocked("coastal_reeds_ghillie"), "coastal_reeds_ghillie should unlock after Rank 2 + Ghost completion", f)
	var unlocked_res: Dictionary = gear.select_ghillie("coastal_reeds_ghillie", prog)
	_assert(bool(unlocked_res.get("ok", false)), "Selecting unlocked coastal_reeds_ghillie should succeed", f)
	_assert(is_equal_approx(gear.get_effective_camo_multiplier("coastal_harbor"), 0.34), "Coastal reeds ghillie should give 0.34 rating in coastal_harbor", f)

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_ghillie_stealth_perception() -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var vis_default: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.CROUCHING, 0.0, "default_tactical", "boreal_alpine", 0.0, 1.0, 0.0, 1.0, 0.0
	)
	var vis_ghillie: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.CROUCHING, 0.0, "boreal_ghillie", "boreal_alpine", 0.0, 1.0, 0.0, 1.0, 0.18
	)
	_assert(float(vis_ghillie["visibility_score"]) < float(vis_default["visibility_score"]) * 0.55, "Boreal ghillie should reduce visibility score by >45% vs standard rig in boreal_alpine", f)
	_assert(float(vis_ghillie["effective_detect_range_m"]) < float(vis_default["effective_detect_range_m"]), "Boreal ghillie must shrink effective detection range", f)

	# Verify VisionPerceptionSensor gains slower awareness with ghillie inside active detection range
	var sens_def := VisionPerceptionSensor.new()
	var sens_gh := VisionPerceptionSensor.new()
	for _i: int in range(6):
		sens_def.step_vision(Vector3.ZERO, Vector3.FORWARD, Vector3(0.0, 0.0, -28.0), vis_default, 0.1)
		sens_gh.step_vision(Vector3.ZERO, Vector3.FORWARD, Vector3(0.0, 0.0, -28.0), vis_ghillie, 0.1)
	_assert(sens_gh.awareness > 0.0 and sens_gh.awareness < sens_def.awareness, "VisionPerceptionSensor awareness must build slower against Ghillie suit", f)

	# Verify TacticalNpcAgent dynamically pulls player_node.tactical_gear.equipped_ghillie_id (player in front along -Z)
	var player := PlayerController.new()
	player.stance = PlayerController.Stance.STANDING
	player.tactical_gear.select_ghillie("arid_multicam")
	player.tactical_gear.current_biome_id = "arid_canyon"
	var terrain := TerrainChunkBuilder.new()
	terrain.biome_id = "arid_canyon"
	var agent := TacticalNpcAgent.new()
	agent.position = Vector3.ZERO
	agent.terrain_chunk = terrain
	player.position = Vector3(0.0, 0.0, -35.0)
	agent.step_agent(0.25, player, null)
	var arid_aware: float = agent.vision.awareness

	var agent2 := TacticalNpcAgent.new()
	agent2.position = Vector3.ZERO
	agent2.terrain_chunk = terrain
	player.tactical_gear.select_ghillie("winter_white")
	agent2.step_agent(0.25, player, null)
	var snow_aware: float = agent2.vision.awareness
	_assert(arid_aware > 0.0 and arid_aware < snow_aware, "TacticalNpcAgent must evaluate player's equipped_ghillie_id dynamically (arid_multicam < winter_white in arid_canyon)", f)

	agent.free()
	agent2.free()
	terrain.free()
	player.free()
	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_kestrel_and_dope_hud() -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var gear := TacticalGearController.new()
	var wind := WindField3D.new()
	wind.base_wind_mps = Vector3(4.0, 0.0, 0.0) # Blowing East (+X)
	wind.altitude_shear_per_100m = Vector3.ZERO
	wind.gust_amplitude_mps = 0.0
	var solver := BallisticsSolver.new()
	solver.wind_field = wind
	solver.altitude_m = 400.0
	solver.temperature_c = 22.0
	solver.humidity_pct = 55.0

	# Facing North (yaw = 0): +X wind is pure 3 o'clock -> right crosswind (+4.0 m/s)
	var k_north: Dictionary = gear.sample_kestrel(Vector3(0.0, 50.0, 0.0), 0.0, wind, solver)
	_assert(is_equal_approx(float(k_north["wind_speed_mps"]), 4.0), "Kestrel should measure 4.0 m/s wind", f)
	_assert(is_equal_approx(float(k_north["crosswind_mps"]), 4.0), "Facing North, East wind should be +4.0 m/s right crosswind", f)
	_assert(int(k_north["wind_clock"]) == 3 or int(k_north["wind_clock"]) == 9, "Crosswind bearing should map to horizontal clock sector", f)
	_assert(float(k_north["air_density_kg_m3"]) > 1.0 and float(k_north["air_density_kg_m3"]) < 1.25, "Air density out of realistic bounds", f)
	_assert(float(k_north["altitude_m"]) >= 449.0, "Kestrel altitude should incorporate player world elevation", f)

	# Facing East (yaw = -PI/2): East wind becomes pure tailwind (crosswind ~ 0.0)
	var k_east: Dictionary = gear.sample_kestrel(Vector3(0.0, 50.0, 0.0), -PI * 0.5, wind, solver)
	_assert(absf(float(k_east["crosswind_mps"])) < 0.25, "Facing East into East wind should show ~0 crosswind", f)

	# Verify HUD & BallisticDopeCard integration
	var hud := TacticalHudController.new()
	hud._build_clusters()
	var ammo := AmmoSpec.new()
	ammo.id = "762_match"
	ammo.muzzle_velocity_mps = 860.0
	ammo.ballistic_coefficient_g7 = 0.245
	ammo.bullet_mass_kg = 0.01134
	hud.dope_card.recompute_table(solver, ammo, 300.0, 4.0)
	hud.dope_card.set_kestrel_telemetry(k_north, true)
	_assert("KESTREL 5700" in hud.dope_card._header_label.text, "DOPE card should include Kestrel 5700 telemetry when active", f)
	hud.free()

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_thermal_optic_and_gadgets(host: Node) -> Dictionary:
	var p := 0
	var f: Array[String] = []

	# 1. InputProfileManager defaults include new 25.2 gear actions
	var ipm := InputProfileManager.new()
	ipm.apply_defaults()
	for req_act: String in ["toggle_optic_mode", "toggle_kestrel", "deploy_gadget", "cycle_gadget"]:
		_assert(InputMap.has_action(req_act), "Missing InputMap action '%s'" % req_act, f)

	# 2. ScopeOverlay Thermal/NVG shader mode + FLIR unprojection test
	var root_n := Node3D.new()
	host.add_child(root_n)

	var sq := SquadCoordinator.new()
	sq.auto_listen_world_events = false
	root_n.add_child(sq)
	ServiceRegistry.register_service(&"squad_coordinator", sq)

	var enemy := TacticalNpcAgent.new()
	enemy.npc_id = "flir_guard"
	enemy.position = Vector3(0.0, 0.0, -40.0)
	root_n.add_child(enemy)
	sq.register_member(enemy, SquadCoordinator.Role.PATROL)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.6, 0.0)
	cam.fov = 20.0
	root_n.add_child(cam)
	cam.look_at(Vector3(0.0, 1.2, -40.0), Vector3.UP)

	var opt_ctrl := OpticController.new()
	var opt_spec := OpticSpec.new()
	opt_spec.id = "optic_ffp_4_16"
	opt_spec.min_magnification = 4.0
	opt_spec.max_magnification = 16.0
	opt_ctrl.equip_optic(opt_spec)

	var scope_ov := ScopeOverlay.new()
	root_n.add_child(scope_ov)
	scope_ov.update_overlay(true, opt_ctrl, null, cam, 70.0, TacticalGearController.OpticMode.NVG_GREEN)
	_assert(scope_ov.visible, "ScopeOverlay should be visible in ADS", f)
	var mat: ShaderMaterial = scope_ov.get_shader_material()
	_assert(mat != null and int(mat.get_shader_parameter("optic_mode")) == TacticalGearController.OpticMode.NVG_GREEN, "Shader optic_mode should match NVG_GREEN (1)", f)
	_assert("NVG-G3" in scope_ov._turret_label.text, "Turret label should reflect NVG-G3 mode", f)

	scope_ov.update_overlay(true, opt_ctrl, null, cam, 70.0, TacticalGearController.OpticMode.THERMAL_WH)
	_assert(int(mat.get_shader_parameter("optic_mode")) == TacticalGearController.OpticMode.THERMAL_WH, "Shader optic_mode should match THERMAL_WH (2)", f)
	_assert("THERMAL-WH" in scope_ov._turret_label.text, "Turret label should reflect THERMAL-WH mode", f)
	await host.get_tree().process_frame
	scope_ov.update_overlay(true, opt_ctrl, null, cam, 70.0, TacticalGearController.OpticMode.THERMAL_WH)
	_assert(scope_ov.thermal_signatures.size() >= 1, "FLIR White-Hot thermal mode should detect alive enemy inside scope cone", f)

	# 3. Acoustic Decoy lure attraction test
	var gear := TacticalGearController.new()
	var player_pos := Vector3(-18.0, 0.0, 12.0)
	var dec_res: Dictionary = gear.deploy_gadget("acoustic_decoy", player_pos, Vector3.FORWARD, root_n)
	_assert(bool(dec_res.get("ok", false)), "Deploying acoustic_decoy should succeed", f)
	_assert(gear.get_gadget_charges("acoustic_decoy") == 1, "Acoustic decoy charge count should decrement from 2 to 1", f)

	for _step: int in range(6):
		gear.step_gadgets(0.15, [enemy], null, null)
		enemy.step_agent(0.15, null, null)
	_assert(enemy.fsm.current_state == AiCognitiveStateMachine.State.INVESTIGATING or enemy.fsm.current_state == AiCognitiveStateMachine.State.CURIOUS, "Acoustic decoy must attract guard away from UNAWARE", f)
	var dec_pos: Vector3 = dec_res["world_pos"]
	_assert(enemy.memory.investigate_target.distance_to(dec_pos) < 1.0, "Guard must investigate decoy origin, not player position", f)

	# 4. Laser Tripwire arming + detonation + damage test
	var enemy2 := TacticalNpcAgent.new()
	enemy2.npc_id = "trip_guard"
	enemy2.position = Vector3(10.0, 0.0, -10.0)
	root_n.add_child(enemy2)
	var trip_res: Dictionary = gear.deploy_gadget("laser_tripwire", Vector3(10.0, 0.0, -11.5), Vector3.BACK, root_n)
	_assert(bool(trip_res.get("ok", false)), "Deploying laser_tripwire should succeed", f)
	_assert(gear.get_gadget_charges("laser_tripwire") == 1, "Laser tripwire charges should decrement from 2 to 1", f)

	# Arm after 0.8s while enemy2 is outside trigger radius (Wait: position enemy2 at -10 vs tripwire at -10.0 - let's step 0.9s with enemy2 3m away, then walk into wire)
	enemy2.position = Vector3(10.0, 0.0, -5.0)
	gear.step_gadgets(0.95, [enemy2], null, null)
	_assert(gear.total_tripwire_detonations == 0, "Tripwire should NOT trigger while enemy is 5m away", f)
	enemy2.position = trip_res["world_pos"]
	var trig_evs: Array[Dictionary] = gear.step_gadgets(0.1, [enemy2], null, null)
	_assert(trig_evs.size() == 1 and str(trig_evs[0].get("event", "")) == "tripwire_detonated", "Laser tripwire must detonate when armed enemy enters trigger zone", f)
	_assert(enemy2.visual_rig.chest_hit_zone.health < enemy2.visual_rig.chest_hit_zone.max_health, "Laser tripwire detonation must damage target chest HitZoneTarget", f)

	gear.clear_deployed_gadgets()
	if ServiceRegistry != null:
		ServiceRegistry.unregister_service(&"squad_coordinator")
	root_n.queue_free()
	await host.get_tree().process_frame

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_armory_and_save_persistence() -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var storage := StorageAdapter.new("user://test_saves_25_2")
	var prog := ProgressionManager.new()
	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(storage, prog, reg)

	var overlay := LoadoutCustomizationOverlay.new()
	var player := PlayerController.new()
	overlay.bind_systems(WeaponDatabase.new(), prog, player, save_ctrl)

	var lock_chk: Dictionary = overlay.workbench.try_select_ghillie("coastal_reeds_ghillie")
	_assert(not bool(lock_chk.get("ok", true)), "Armory must enforce progression unlock gate on coastal_reeds_ghillie", f)

	var arid_ok: Dictionary = overlay.workbench.try_select_ghillie("arid_multicam")
	_assert(bool(arid_ok.get("ok", false)), "Armory must allow selecting unlocked arid_multicam ghillie", f)
	overlay.workbench.cycle_gadget()
	_assert(overlay.workbench.selected_gadget_id == "laser_tripwire", "Cycling gadget in Armory should switch to laser_tripwire", f)
	player.tactical_gear.set_optic_mode(TacticalGearController.OpticMode.THERMAL_WH)
	player.tactical_gear.toggle_kestrel(true)

	var save_res: Dictionary = overlay.apply_and_save()
	_assert(bool(save_res.get("ok", false)), "Armory apply_and_save should succeed", f)
	_assert(player.tactical_gear.equipped_ghillie_id == "arid_multicam", "apply_and_save must equip selected ghillie onto player", f)

	# Load into a fresh save controller and verify round-trip persistence
	var save_ctrl2 := CampaignSaveController.new(storage, ProgressionManager.new(), RegionalPersistence.new())
	var load_res: Dictionary = save_ctrl2.load_profile()
	_assert(bool(load_res.get("ok", false)), "CampaignSaveController.load_profile should succeed", f)
	_assert(str(save_ctrl2.selected_loadout.get("ghillie_id", "")) == "arid_multicam", "Loaded profile must retain ghillie_id", f)
	_assert(str(save_ctrl2.selected_loadout.get("selected_gadget_id", "")) == "laser_tripwire", "Loaded profile must retain selected_gadget_id", f)
	_assert(int(save_ctrl2.selected_loadout.get("optic_mode", 0)) == TacticalGearController.OpticMode.THERMAL_WH, "Loaded profile must retain optic_mode", f)
	_assert(bool(save_ctrl2.selected_loadout.get("kestrel_active", false)), "Loaded profile must retain kestrel_active", f)

	overlay.free()
	player.free()
	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}
