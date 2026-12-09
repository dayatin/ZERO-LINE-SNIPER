extends RefCounted

## Integration tests for Stage 17.2 Persistent Snow/Mud Footprints,
## Tire Tracks, Disturbed Foliage Trample, Surface-Matched Impact Decals/Chips & Brass Ejection.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 17.2 test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var ftm: ForensicTraceManager = level.forensic_traces
	var vfx: ImpactVfxManager = level.impact_vfx_manager
	var ff: FoliageField = level.foliage_field

	# 1. Snow/Mud/Soil PBR Footprint Decals + Footstep Alternation + Pool Cap
	var s_snow: ForensicTraceManager.TraceSlot = ftm.record_footprint(Vector3(1.0, 0.5, -10.0), 0.2, "snow", true)
	var snow_tex: Texture2D = s_snow.decal_node.texture_albedo if (s_snow != null and s_snow.decal_node != null) else null
	var snow_mod: Color = s_snow.decal_node.modulate if (s_snow != null and s_snow.decal_node != null) else Color.WHITE
	var s_mud: ForensicTraceManager.TraceSlot = ftm.record_footprint(Vector3(1.0, 0.5, -10.5), 0.2, "mud", false)
	var mud_mod: Color = s_mud.decal_node.modulate if (s_mud != null and s_mud.decal_node != null) else Color.WHITE
	ftm.record_footstep_phase("test_hiker", Vector3(2.0, 0.5, -10.0), 0.0, 1.5, 0.2, "snow")
	var dup_step: ForensicTraceManager.TraceSlot = ftm.record_footstep_phase("test_hiker", Vector3(2.1, 0.5, -10.0), 0.0, 1.5, 1.4, "snow")
	var next_step: ForensicTraceManager.TraceSlot = ftm.record_footstep_phase("test_hiker", Vector3(2.5, 0.5, -10.0), 0.0, 1.5, PI + 0.3, "snow")
	for k: int in range(115):
		ftm.record_footprint(Vector3(float(k) * 0.4, 0.5, -12.0), 0.0, "mud", (k % 2) == 0)

	var fp_active: int = 0
	for sl: ForensicTraceManager.TraceSlot in ftm.active_traces:
		if sl.trace_type == "footprint":
			fp_active += 1

	var fp_ok: bool = (
		snow_tex != null
		and mud_mod != snow_mod
		and dup_step == null and next_step != null
		and fp_active <= ForensicTraceManager.MAX_FOOTPRINTS
	)
	if fp_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 17.2 footprint decals / alternation / pool cap failed (active=%d)" % fp_active)

	# 2. RoadTrafficController Tire Track Decals behind moving truck
	var tracks_before: int = ftm.total_tire_tracks
	for _t: int in range(24):
		level.road_traffic_controller.step_traffic(0.06, 12.0, 1.0)
	var tracks_added: int = ftm.total_tire_tracks - tracks_before
	if tracks_added >= 2 and ftm.query_traces_near(level.road_traffic_controller.vehicles[0].root_node.position, 15.0, "tire_track").size() >= 1:
		passed += 1
	else:
		failed += 1
		errors.append("Vehicle tire-track decals failed (added=%d)" % tracks_added)

	# 3. Surface-Matched Impact Scars + Masonry Chips + Snow Puff + Wind Drift + Brass Arc
	vfx.set_wind_velocity(Vector3(8.5, 0.0, 2.5))
	var slots_before: int = vfx.active_slots.size()
	vfx.spawn_impact_vfx({"surface_material": "concrete", "outcome": "STOP", "hit_pos": Vector3(0.0, 1.0, -40.0), "hit_normal": Vector3(0.0, 0.0, 1.0)})
	var concrete_burst_added: int = vfx.active_slots.size() - slots_before
	var conc_dust_slot: ImpactVfxManager.VfxSlot = vfx.active_slots[slots_before]
	var wind_drifted: bool = conc_dust_slot.particles.gravity.x > 4.0
	var chips_ok: bool = (conc_dust_slot.debris_preset == "masonry_chips" and conc_dust_slot.debris_particles != null and conc_dust_slot.debris_particles.visible)

	var snow_res: Dictionary = vfx.spawn_impact_vfx({"surface_material": "snow", "outcome": "STOP", "hit_pos": Vector3(2.0, 1.0, -40.0), "hit_normal": Vector3.UP})
	var scar_conc: ForensicTraceManager.TraceSlot = ftm.record_impact_scar(Vector3(0.0, 1.2, -41.0), Vector3.FORWARD, "concrete")
	var scar_metal: ForensicTraceManager.TraceSlot = ftm.record_impact_scar(Vector3(0.5, 1.2, -41.0), Vector3.FORWARD, "ar500_steel")
	var brass_res: Dictionary = vfx.spawn_casing_ejection_arc(Vector3(0.0, 1.6, -5.0), Vector3.RIGHT, Vector3.UP, Vector3.FORWARD)
	vfx.step_vfx(2.5)

	if (
		concrete_burst_added == 1
		and chips_ok
		and wind_drifted
		and str(snow_res.get("vfx_preset", "")) == "snow_puff"
		and scar_conc != null and scar_metal != null
		and scar_conc.decal_node != null and scar_conc.decal_node.modulate != scar_metal.decal_node.modulate
		and str(brass_res.get("vfx_preset", "")) == "brass_casing_arc"
		and vfx.total_casings_ejected >= 1
		and vfx.active_slots.is_empty()
	):
		passed += 1
	else:
		failed += 1
		errors.append("Impact debris/snow_puff/wind_drift/brass_arc check failed (bursts=%d wind=%s ejected=%d left=%d)" % [
			concrete_burst_added, str(wind_drifted), vfx.total_casings_ejected, vfx.active_slots.size()
		])

	# 4. Foliage Trample Uniforms (u_actor_trample_pos / radius / secondary / trail)
	ff.update_environment_inputs(Vector3(4.0, 0.0, -1.0), Vector3(-2.0, 0.5, -18.0), 2.05, Vector3(3.0, 0.5, -20.0), Vector3(-2.0, 0.5, -16.5))
	var sh_ok: bool = false
	if ff.shader_material != null:
		var u_pos: Variant = ff.shader_material.get_shader_parameter("u_actor_trample_pos")
		var u_rad: Variant = ff.shader_material.get_shader_parameter("u_actor_trample_radius")
		var u_sec: Variant = ff.shader_material.get_shader_parameter("u_secondary_trample_pos")
		var u_trl: Variant = ff.shader_material.get_shader_parameter("u_trail_trample_pos")
		sh_ok = (
			u_pos is Vector3 and (u_pos as Vector3).distance_to(Vector3(-2.0, 0.5, -18.0)) < 0.01
			and float(u_rad) > 2.0
			and u_sec is Vector3 and (u_sec as Vector3).distance_to(Vector3(3.0, 0.5, -20.0)) < 0.01
			and u_trl is Vector3 and (u_trl as Vector3).distance_to(Vector3(-2.0, 0.5, -16.5)) < 0.01
		)
	if sh_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Foliage trample multi-actor shader uniform wiring failed")

	level.queue_free()
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
