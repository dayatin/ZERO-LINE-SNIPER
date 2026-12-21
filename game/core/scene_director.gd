class_name SceneDirector
extends RefCounted

## Manages leak-free live switching between ProvingGroundLevel and Campaign Biome Levels
## (Subphase 20.1, DEFECT-010), rebinding player spawn, ballistics, planning, and MissionManager.

const LEVEL_SCENES := {
	"proving_ground": "res://scenes/proving_ground.tscn",
	"boreal_outpost": "res://scenes/boreal_outpost.tscn",
	"arid_canyon": "res://scenes/arid_canyon.tscn",
	"coastal_harbor": "res://scenes/coastal_harbor.tscn",
	"subarctic_fortress": "res://scenes/subarctic_fortress.tscn",
}

var active_level_id: String = ""
var active_mission_id: String = ""
var active_level_node: Node3D = null
var proving_ground_ref: ProvingGroundLevel = null
var boreal_outpost_ref: BorealOutpostLevel = null
var arid_canyon_ref: AridCanyonLevel = null
var coastal_harbor_ref: CoastalHarborLevel = null
var subarctic_fortress_ref: SubarcticFortressLevel = null
var transition_count: int = 0


func unload_active_level(host: Node) -> void:
	if active_level_node != null and is_instance_valid(active_level_node):
		var pbr: PbrMaterialLibrary = active_level_node.get("pbr_library") as PbrMaterialLibrary
		if pbr != null:
			pbr.clear_cache()
		if active_level_node.get_parent() == host and host != null:
			host.remove_child(active_level_node)
		active_level_node.queue_free()
	if ServiceRegistry != null:
		for key: StringName in [&"projectile_manager", &"impact_vfx_manager", &"acoustic_controller", &"forensic_trace_manager", &"tactical_nav_manager", &"tactical_cover_graph", &"squad_coordinator", &"ai_lod_scheduler"]:
			ServiceRegistry.unregister_service(key)
	active_level_node = null
	proving_ground_ref = null
	boreal_outpost_ref = null
	arid_canyon_ref = null
	coastal_harbor_ref = null
	subarctic_fortress_ref = null


func switch_level(
	host: Node,
	level_id: String,
	player: PlayerController,
	mission_mgr: MissionManager = null,
	mission_id: String = "",
	apply_planning_result: Dictionary = {},
	planning_overlay: MissionPlanningOverlay = null,
	open_world_dir: OpenWorldDirector = null,
	range_dir: RangeChallengeDirector = null,
	scenario_ed: ScenarioEditorPanel = null,
	shot_telemetry: ShotTelemetryRecorder = null,
	freeroam_overlay: FreeRoamOpsOverlay = null,
	prewarmer: ShaderPrewarmer = null
) -> Dictionary:
	if host == null:
		return {"ok": false, "reason": "null_host"}
	var scene_path: String = str(LEVEL_SCENES.get(level_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return {"ok": false, "reason": "unknown_level:" + level_id}

	if freeroam_overlay != null:
		freeroam_overlay.level_ref = null
	if scenario_ed != null:
		scenario_ed.level_ref = null
	if planning_overlay != null:
		planning_overlay.level_ref = null
	if open_world_dir != null:
		open_world_dir.bind_world_systems(null, null, null)

	unload_active_level(host)

	var packed := ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		return {"ok": false, "reason": "load_failed:" + scene_path}

	var new_lvl := packed.instantiate() as Node3D
	if new_lvl == null:
		return {"ok": false, "reason": "instantiate_failed"}

	host.add_child(new_lvl)
	# Keep PlayerController rendered cleanly in tree after level node
	if player != null and is_instance_valid(player) and player.get_parent() == host:
		host.move_child(player, host.get_child_count() - 1)

	active_level_id = level_id
	active_level_node = new_lvl
	active_mission_id = mission_id
	transition_count += 1

	var warm_mats: Array[Material] = []
	var active_pm: ProjectileManager = null

	if new_lvl is BorealOutpostLevel:
		var bo := new_lvl as BorealOutpostLevel
		boreal_outpost_ref = bo
		active_pm = bo.projectile_manager
		warm_mats = bo.warmup_materials.duplicate()
		if player != null:
			_reset_player_for_spawn(player, bo.get_player_spawn_transform(), 0.0)
			if bo.foliage_field != null:
				bo.foliage_field.trample_target = player
			if bo.wildlife_flocks != null:
				bo.wildlife_flocks.disturbance_source = player
			if bo.streaming_controller != null:
				bo.streaming_controller.viewer_node = player
		if open_world_dir != null:
			open_world_dir.bind_world_systems(bo.atmosphere_controller, bo.streaming_controller, null)
		if freeroam_overlay != null:
			freeroam_overlay.bind_systems(open_world_dir, mission_mgr, bo, player)
		if scenario_ed != null and mission_mgr != null:
			scenario_ed.bind_systems(scenario_ed.storage, mission_mgr, bo)
		if planning_overlay != null:
			planning_overlay.level_ref = bo
			planning_overlay.player_ref = player
	elif new_lvl is AridCanyonLevel:
		var ac := new_lvl as AridCanyonLevel
		arid_canyon_ref = ac
		active_pm = ac.projectile_manager
		warm_mats = ac.warmup_materials.duplicate()
		if player != null:
			_reset_player_for_spawn(player, ac.get_player_spawn_transform(), 0.0)
			if ac.atmosphere_controller != null:
				ac.atmosphere_controller.precipitation_anchor = player
			if ac.foliage_field != null:
				ac.foliage_field.trample_target = player
			if ac.wildlife_flocks != null:
				ac.wildlife_flocks.disturbance_source = player
			if ac.streaming_controller != null:
				ac.streaming_controller.viewer_node = player
		if open_world_dir != null:
			open_world_dir.bind_world_systems(ac.atmosphere_controller, ac.streaming_controller, null)
		if freeroam_overlay != null:
			freeroam_overlay.bind_systems(open_world_dir, mission_mgr, null, player)
		if planning_overlay != null:
			planning_overlay.level_ref = null
			planning_overlay.player_ref = player
	elif new_lvl is CoastalHarborLevel:
		var ch := new_lvl as CoastalHarborLevel
		coastal_harbor_ref = ch
		active_pm = ch.projectile_manager
		warm_mats = ch.warmup_materials.duplicate()
		if player != null:
			_reset_player_for_spawn(player, ch.get_player_spawn_transform(), 0.0)
			if ch.atmosphere_controller != null:
				ch.atmosphere_controller.precipitation_anchor = player
			if ch.foliage_field != null:
				ch.foliage_field.trample_target = player
			if ch.wildlife_flocks != null:
				ch.wildlife_flocks.disturbance_source = player
			if ch.streaming_controller != null:
				ch.streaming_controller.viewer_node = player
		if open_world_dir != null:
			open_world_dir.bind_world_systems(ch.atmosphere_controller, ch.streaming_controller, null)
		if freeroam_overlay != null:
			freeroam_overlay.bind_systems(open_world_dir, mission_mgr, null, player)
		if planning_overlay != null:
			planning_overlay.level_ref = null
			planning_overlay.player_ref = player
	elif new_lvl is SubarcticFortressLevel:
		var sf := new_lvl as SubarcticFortressLevel
		subarctic_fortress_ref = sf
		active_pm = sf.projectile_manager
		warm_mats = sf.warmup_materials.duplicate()
		if player != null:
			_reset_player_for_spawn(player, sf.get_player_spawn_transform(), 0.0)
			if sf.atmosphere_controller != null:
				sf.atmosphere_controller.precipitation_anchor = player
			if sf.foliage_field != null:
				sf.foliage_field.trample_target = player
			if sf.wildlife_flocks != null:
				sf.wildlife_flocks.disturbance_source = player
			if sf.streaming_controller != null:
				sf.streaming_controller.viewer_node = player
		if open_world_dir != null:
			open_world_dir.bind_world_systems(sf.atmosphere_controller, sf.streaming_controller, null)
		if freeroam_overlay != null:
			freeroam_overlay.bind_systems(open_world_dir, mission_mgr, null, player)
		if planning_overlay != null:
			planning_overlay.level_ref = null
			planning_overlay.player_ref = player
	elif new_lvl is ProvingGroundLevel:
		var pg := new_lvl as ProvingGroundLevel
		proving_ground_ref = pg
		active_pm = pg.projectile_manager
		warm_mats = pg.warmup_materials.duplicate()
		if player != null:
			_reset_player_for_spawn(player, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0)), 0.0)
			if pg.atmosphere_controller != null:
				pg.atmosphere_controller.precipitation_anchor = player
		if range_dir != null:
			range_dir.bind_proving_ground(pg)
		if planning_overlay != null:
			planning_overlay.level_ref = null

	if shot_telemetry != null and player != null and player.weapon_controller != null:
		shot_telemetry.bind_ballistics(active_pm.solver if active_pm != null else null, player.weapon_controller.database)

	if prewarmer != null and not warm_mats.is_empty():
		prewarmer.warmup_materials(host, warm_mats)

	var started_mission: bool = false
	var spawned_garrison: bool = false
	if mission_mgr != null:
		if level_id in ["boreal_outpost", "arid_canyon", "coastal_harbor", "subarctic_fortress"]:
			var default_mid: String = "op_iron_blizzard" if level_id == "subarctic_fortress" else ("op_cold_tide" if level_id == "coastal_harbor" else ("op_glass_watchtower" if level_id == "arid_canyon" else "op_frostline_relay"))
			var m_id: String = mission_id if not mission_id.is_empty() else default_mid
			active_mission_id = m_id
			var m_spec: MissionSpec = null
			if apply_planning_result.has("mission_spec") and apply_planning_result["mission_spec"] is MissionSpec:
				m_spec = apply_planning_result["mission_spec"] as MissionSpec
			else:
				var m_db := MissionDatabase.new()
				m_db.load_all()
				m_spec = m_db.get_mission(m_id)
			var diff_tier: int = int(apply_planning_result.get("difficulty_tier", DifficultyProfile.Tier.VETERAN))
			mission_mgr.set_difficulty_tier(diff_tier)
			var lvl_ref: Node = boreal_outpost_ref if boreal_outpost_ref != null else (arid_canyon_ref if arid_canyon_ref != null else (coastal_harbor_ref if coastal_harbor_ref != null else subarctic_fortress_ref))
			if boreal_outpost_ref != null:
				boreal_outpost_ref.setup_live_garrison(m_spec, player, diff_tier)
				spawned_garrison = true
			elif arid_canyon_ref != null:
				arid_canyon_ref.setup_live_garrison(m_spec, player, diff_tier)
				spawned_garrison = true
			elif coastal_harbor_ref != null:
				coastal_harbor_ref.setup_live_garrison(m_spec, player, diff_tier)
				spawned_garrison = true
			elif subarctic_fortress_ref != null:
				subarctic_fortress_ref.setup_live_garrison(m_spec, player, diff_tier)
				spawned_garrison = true
			if m_spec != null:
				var op_mode: String = "contract" if m_spec.mission_kind == "contract" else "campaign"
				var rd_env: Dictionary = apply_planning_result.get("readiness", apply_planning_result) as Dictionary
				var act_atmo: AtmosphereController = boreal_outpost_ref.atmosphere_controller if boreal_outpost_ref != null else (arid_canyon_ref.atmosphere_controller if arid_canyon_ref != null else (coastal_harbor_ref.atmosphere_controller if coastal_harbor_ref != null else (subarctic_fortress_ref.atmosphere_controller if subarctic_fortress_ref != null else null)))
				if not rd_env.is_empty():
					if rd_env.has("weather_id") and act_atmo != null:
						act_atmo.transition_weather(str(rd_env["weather_id"]), 0.0)
					if rd_env.has("time_of_day_hours") and act_atmo != null:
						act_atmo.set_time_of_day(float(rd_env["time_of_day_hours"]))
					started_mission = mission_mgr.start_mission(m_spec, false, lvl_ref, op_mode)
				else:
					started_mission = mission_mgr.start_mission(m_spec, true, lvl_ref, op_mode)
		else:
			if mission_mgr.current_state in [MissionManager.MissionState.ACTIVE, MissionManager.MissionState.EXFIL_READY]:
				mission_mgr.abort_mission("switched_to_range")
			mission_mgr.current_state = MissionManager.MissionState.IDLE
			mission_mgr.active_mission = null
			mission_mgr.objective_states.clear()
			mission_mgr.objective_map.clear()

	if EventBus != null:
		EventBus.level_changed.emit(level_id, active_mission_id)

	return {
		"ok": true,
		"level_id": level_id,
		"mission_id": active_mission_id,
		"mission_started": started_mission,
		"garrison_spawned": spawned_garrison,
		"transition_count": transition_count,
	}


func _reset_player_for_spawn(player: PlayerController, spawn_xf: Transform3D, yaw_rad: float) -> void:
	player.velocity = Vector3.ZERO
	player.reset_vitals_and_health()
	player.spotted_targets.clear()
	player.exit_climb_volume()
	player.traversal_state = PlayerController.TraversalState.NONE
	player.binoculars_active = false
	player.optic_overlay_active = false
	player.request_stance(PlayerController.Stance.STANDING)
	player.global_transform = spawn_xf
	if player._camera_rig != null:
		player._camera_rig.reset_camera(yaw_rad)
		player._camera_rig.binoculars_active = false
		player._camera_rig.third_person_requested = false
	if player.weapon_controller != null:
		player.weapon_controller.recoil_offset_rad = Vector2.ZERO
		player.weapon_controller.replenish_all_ammo()
