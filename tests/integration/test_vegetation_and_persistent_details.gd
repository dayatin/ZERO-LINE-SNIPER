extends RefCounted

## Integration tests for Stage 4.5 Interactive Vegetation, Footprints & Wildlife inside BorealOutpostLevel:
## 1. BorealOutpostLevel populates FoliageField MultiMesh clumps grounded on terrain,
##    initializes ForensicTraceManager, and spawns WildlifeFlockController raven flocks.
## 2. FoliageField synchronizes WindField3D wind & player trample uniforms dynamically.
## 3. Unsuppressed shot / close sprint disturbance flushes crow flocks into elevated spiral flight
##    and records brass casing + bullet impact scar in ForensicTraceManager.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 4.5 integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	# 1. Verify FoliageField, ForensicTraceManager, and WildlifeFlockController instantiated & registered
	var reg_ftm: Variant = ServiceRegistry.get_service(&"forensic_trace_manager") if ServiceRegistry != null else null
	var reg_wf: Variant = ServiceRegistry.get_service(&"wildlife_flock_controller") if ServiceRegistry != null else null
	if (
		level.foliage_field != null
		and level.foliage_field.clump_count >= 200
		and level.foliage_field.shader_material != null
		and level.forensic_traces != null
		and reg_ftm == level.forensic_traces
		and level.wildlife_flocks != null
		and reg_wf == level.wildlife_flocks
		and level.wildlife_flocks.flocks.size() == 2
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stage 4.5 subsystems incomplete in BorealOutpostLevel")

	# 2. Verify Foliage shader receives WindField3D updates and trample position
	level.foliage_field.update_environment_inputs(Vector3(7.5, 0.0, -2.0), Vector3(12.0, 2.0, -30.0))
	var sh_wind: Variant = level.foliage_field.shader_material.get_shader_parameter("wind_velocity")
	var sh_trample: Variant = level.foliage_field.shader_material.get_shader_parameter("trample_pos")
	if sh_wind is Vector3 and (sh_wind as Vector3).length() > 7.0 and sh_trample is Vector3 and is_equal_approx((sh_trample as Vector3).x, 12.0):
		passed += 1
	else:
		failed += 1
		errors.append("Foliage shader uniforms not updated: wind=%s trample=%s" % [str(sh_wind), str(sh_trample)])

	# 3. Trigger Wildlife alarm & Forensic trace events in live SceneTree -> verify upward crow flight & trace query
	var alarms: Array[String] = []
	var alarm_cb := func(fid: String, _orig: Vector3, _cause: String) -> void:
		alarms.append(fid)
	if EventBus != null:
		EventBus.wildlife_alarm_triggered.connect(alarm_cb)

	var flock0: WildlifeFlockController.BirdFlock = level.wildlife_flocks.flocks[0]
	var initial_y: float = flock0.birds[0].position.y
	level.wildlife_flocks.check_disturbance(flock0.anchor_pos + Vector3(4.0, 0.0, 0.0), 8.0, "sprint")
	for _s: int in range(15):
		level.wildlife_flocks.step_flocks(0.05)

	level.forensic_traces.record_footprint(Vector3(0.0, 0.0, -30.0), 0.0, "soil", true)
	level.forensic_traces.record_brass_casing(Vector3(0.0, 0.0, -30.0), 0.0)
	if EventBus != null:
		EventBus.projectile_impacted.emit({
			"hit_pos": Vector3(0.0, 1.2, -45.0),
			"hit_normal": Vector3.BACK,
			"surface_material": "concrete",
		})
	await tree.process_frame

	if EventBus != null and EventBus.wildlife_alarm_triggered.is_connected(alarm_cb):
		EventBus.wildlife_alarm_triggered.disconnect(alarm_cb)

	var flushed_y: float = flock0.birds[0].position.y
	var near_traces: Array[Dictionary] = level.forensic_traces.query_traces_near(Vector3(0.0, 0.0, -30.0), 2.5)
	if flock0.startled and flushed_y > initial_y + 2.0 and not alarms.is_empty() and near_traces.size() == 2 and level.forensic_traces.total_scars >= 1:
		passed += 1
	else:
		failed += 1
		errors.append("Live wildlife/trace test failed: startled=%s y=%.2f->%.2f alarms=%s traces=%d scars=%d" % [
			str(flock0.startled), initial_y, flushed_y, str(alarms), near_traces.size(), level.forensic_traces.total_scars
		])

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
