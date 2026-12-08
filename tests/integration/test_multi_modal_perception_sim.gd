extends RefCounted

## Integration tests for Stage 5.2 Multi-Modal Perception inside BorealOutpostLevel:
## 1. Solid concrete bunker wall blocks VisionPerceptionSensor physics LOS rays while
##    OutpostWindowGlass lets NPC eyes see cleanly through the open window bay.
## 2. Sunlit ADS optic glint boosts sniper detectability across 65 m vs prone stealth.
## 3. Live WildlifeFlockController alarm event queues into AcousticPerceptionSensor.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 5.2 perception test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var sp: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var vision := VisionPerceptionSensor.new()
	var observer_eye: Vector3 = Vector3(0.0, level.terrain_chunk.sample_height_at(0.0, -72.0) + 1.65, -72.0)
	var looking_south := Vector3(0.0, 0.0, 1.0) # Looking south (+Z) toward outpost & ridge

	# 1. Sniper behind bunker West concrete wall (-2.2, y, -45.0) is OCCLUDED from north observer!
	var hidden_sniper_pos: Vector3 = level.get_outpost_interior_center_pos() + Vector3(-2.1, 1.56, 0.5)
	var vis_std: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.STANDING, 0.0, "default_tactical", "boreal_alpine", 0.0, 1.0, 0.0, 1.0
	)
	var res_wall: Dictionary = vision.step_vision(observer_eye, looking_south, hidden_sniper_pos, vis_std, 0.5, sp)
	var occluded_ok: bool = res_wall["status"] == "occluded" and not bool(res_wall["has_los"])

	# Sniper standing centered behind OutpostWindowGlass (0.0, outpost_y+1.56, -45.0) HAS CLEAR LOS through glass!
	var window_sniper_pos: Vector3 = level.get_outpost_interior_center_pos() + Vector3(0.0, 1.56, 0.0)
	var res_glass: Dictionary = vision.step_vision(observer_eye, looking_south, window_sniper_pos, vis_std, 0.5, sp)
	var through_glass_ok: bool = res_glass["status"] == "visible" and bool(res_glass["has_los"])

	if occluded_ok and through_glass_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Physics wall vs glass LOS failed: wall=%s glass=%s" % [str(res_wall), str(res_glass)])

	# 2. Sunlit Optic Glint triggers faster awareness than dark prone stealth across 65 m
	var v_stealth := VisionPerceptionSensor.new()
	var v_glint := VisionPerceptionSensor.new()
	var vis_dark_prone: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.PRONE, 0.0, "boreal_ghillie", "boreal_alpine", 0.5,
		level.atmosphere_controller.visibility_factor, 0.0, level.atmosphere_controller.solar_glint_multiplier
	)
	var optic_ctrl := OpticController.new()
	var db := WeaponDatabase.new()
	db.load_all()
	var spec: OpticSpec = db.get_optic("optic_ffp_4_16")
	optic_ctrl.equip_optic(spec)
	var raw_glint: float = optic_ctrl.get_glint_intensity(Vector3(0.0, 0.3, 1.0), Vector3(0.0, 0.3, 1.0), true)
	var vis_glint_prone: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.PRONE, 0.0, "boreal_ghillie", "boreal_alpine", 0.5,
		level.atmosphere_controller.visibility_factor, raw_glint, level.atmosphere_controller.solar_glint_multiplier
	)
	v_stealth.step_vision(observer_eye, looking_south, window_sniper_pos, vis_dark_prone, 0.6, sp)
	v_glint.step_vision(observer_eye, looking_south, window_sniper_pos, vis_glint_prone, 0.6, sp)
	if v_glint.glint_spotted and v_glint.awareness > v_stealth.awareness:
		passed += 1
	else:
		failed += 1
		errors.append("Glint awareness boost failed: glint_spotted=%s aware=%.2f vs stealth=%.2f" % [
			str(v_glint.glint_spotted), v_glint.awareness, v_stealth.awareness
		])

	# 3. Acoustic sensor hears wildlife alarm across boreal forest clearing
	var ac := AcousticPerceptionSensor.new()
	var alarm_pos: Vector3 = level.wildlife_flocks.flocks[0].anchor_pos
	var heard_queued: bool = ac.queue_wildlife_alarm(alarm_pos, observer_eye, level.atmosphere_controller.acoustic_masking_factor)
	var arrived: Array[Dictionary] = ac.step_acoustics(0.4)
	if heard_queued and arrived.size() == 1 and arrived[0]["kind"] == "wildlife_alarm":
		passed += 1
	else:
		failed += 1
		errors.append("Wildlife acoustic propagation failed: queued=%s arrived=%s" % [str(heard_queued), str(arrived)])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
