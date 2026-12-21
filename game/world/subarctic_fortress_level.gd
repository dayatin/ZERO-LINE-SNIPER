class_name SubarcticFortressLevel
extends Node3D

## Chapter III Playable Campaign Biome Level — Sub-Arctic Tundra Fortress (Subphase P26.7).
## Houses Operation Iron Blizzard with subarctic_snow terrain, low-snowline mountain horizon,
## alpine_blizzard storm atmosphere, twin arctic gale WindField3D corridors, fortified field outpost
## with interactive RadarControlConsole, overwatch watchtower, radar dish, tactical vantage nests,
## TacticalNpcAgent garrison + AiLodScheduler, and extraction beacon.

const OUTPOST_SCENE_PATH := "res://assets/environments/env_subarctic_bunker_v1.glb"
const WATCHTOWER_SCENE_PATH := "res://assets/environments/env_watchtower_v1.glb"
const RADAR_DISH_SCENE_PATH := "res://assets/environments/env_radar_dish_v1.glb"
const CLIFF_SCENE_PATH := "res://assets/environments/env_cliff_modular_v1.glb"
const BOULDER_SCENE_PATH := "res://assets/environments/env_boulder_cluster_v1.glb"
const BARRIER_SCENE_PATH := "res://assets/props/prop_concrete_barrier_v1.glb"
const SANDBAG_SCENE_PATH := "res://assets/props/prop_sandbag_wall_v1.glb"
const CRATES_SCENE_PATH := "res://assets/props/prop_supply_crates_v1.glb"
const SNOWDRIFT_SCENE_PATH := "res://assets/props/prop_snowdrift_berm_v1.glb"

const OUTPOST_XZ := Vector2(-4.0, -56.0)
const WATCHTOWER_XZ := Vector2(0.0, -90.0)
const RADAR_XZ := Vector2(12.0, -72.0)
const EXFIL_XZ := Vector2(-18.0, -8.0)

var biome_spec: TerrainBiomeSpec = null
var terrain_chunk: TerrainChunkBuilder = null
var horizon_vista: HorizonVistaRing = null
var streaming_controller: WorldLodAndStreamingController = null
var occlusion_culler: OcclusionCullerBuilder = null
var pbr_library: PbrMaterialLibrary = PbrMaterialLibrary.new()

var world_environment: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var atmosphere_controller: AtmosphereController = null
var foliage_field: FoliageField = null
var wildlife_flocks: WildlifeFlockController = null
var projectile_manager: ProjectileManager = null
var impact_vfx_manager: ImpactVfxManager = null
var acoustic_controller: AcousticBallisticsController = null
var forensic_traces: ForensicTraceManager = null
var nav_manager: TacticalNavManager = null
var cover_graph: TacticalCoverGraph = null
var squad_coordinator: SquadCoordinator = null
var ai_lod_scheduler: AiLodScheduler = null
var vantage_system: VantagePointSystem = null

var outpost_node: Node3D = null
var bunker_interior_zone: InteriorExposureZone = null
var watchtower_node: Node3D = null
var radar_dish_node: Node3D = null
var radar_console: Interactable = null
var exfil_beacon: MeshInstance3D = null
var exfil_light: OmniLight3D = null
var garrison_agents: Array[TacticalNpcAgent] = []
var snowdrift_berms_mm: MultiMeshInstance3D = null
var warmup_materials: Array[Material] = []
var live_player_ref: PlayerController = null

var _enemy_ammo_cache: AmmoSpec = null
var _exfil_pulse_phase: float = 0.0
var _exfil_active: bool = false
var _awareness_accum: float = 0.0


func _ready() -> void:
	biome_spec = TerrainBiomeSpec.load_biome("subarctic_snow")
	_build_terrain_and_horizon()
	_setup_ballistics_and_wind()
	_build_atmosphere_and_sun()
	_build_fortress_architecture_and_objectives()
	_build_tundra_foliage_and_wildlife()
	_build_navigation_cover_and_vantages()
	if EventBus != null and not EventBus.weapon_fired.is_connected(_on_level_weapon_fired):
		EventBus.weapon_fired.connect(_on_level_weapon_fired)
	if EventBus != null and not EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
		EventBus.mission_state_changed.connect(_on_mission_state_changed)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.weapon_fired.is_connected(_on_level_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_level_weapon_fired)
		if EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.disconnect(_on_mission_state_changed)


func sample_fortress_height_at(wx: float, wz: float) -> float:
	if terrain_chunk != null:
		return terrain_chunk.sample_height_at(wx, wz)
	return 0.0


func get_player_spawn_transform() -> Transform3D:
	var sy: float = sample_fortress_height_at(0.0, 0.0)
	return Transform3D(Basis.IDENTITY, Vector3(0.0, sy + 0.08, 0.0))


func _build_terrain_and_horizon() -> void:
	pbr_library.load_library()
	terrain_chunk = TerrainChunkBuilder.new()
	terrain_chunk.name = "SubarcticTerrainChunk"
	terrain_chunk.biome_id = "subarctic_snow"
	terrain_chunk.chunk_size_m = 256.0
	terrain_chunk.grid_resolution = 64
	terrain_chunk.noise_seed = 20262607
	terrain_chunk.add_flat_pad(Vector2(0.0, 0.0), 10.0, 16.0)
	terrain_chunk.add_flat_pad(OUTPOST_XZ, 14.0, 20.0)
	terrain_chunk.add_flat_pad(WATCHTOWER_XZ, 10.0, 16.0)
	terrain_chunk.add_flat_pad(RADAR_XZ, 9.0, 15.0)
	terrain_chunk.add_flat_pad(EXFIL_XZ, 8.0, 14.0)
	terrain_chunk.build_chunk(biome_spec)
	if terrain_chunk.shader_material != null:
		warmup_materials.append(terrain_chunk.shader_material)
	add_child(terrain_chunk)

	horizon_vista = HorizonVistaRing.new()
	horizon_vista.name = "SubarcticHorizonVista"
	add_child(horizon_vista)
	horizon_vista.configure_for_biome(biome_spec)
	if horizon_vista.ridge_material != null:
		warmup_materials.append(horizon_vista.ridge_material)

	streaming_controller = WorldLodAndStreamingController.new()
	streaming_controller.name = "SubarcticStreamingController"
	add_child(streaming_controller)


func _setup_ballistics_and_wind() -> void:
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "SubarcticProjectileManager"
	add_child(projectile_manager)
	if projectile_manager.solver != null and projectile_manager.solver.wind_field != null and biome_spec != null:
		projectile_manager.solver.altitude_m = biome_spec.altitude_m
		projectile_manager.solver.temperature_c = biome_spec.temperature_c
		projectile_manager.solver.humidity_pct = biome_spec.humidity_pct
		var wf: WindField3D = projectile_manager.solver.wind_field
		wf.base_wind_mps = biome_spec.base_wind_mps
		wf.add_corridor(
			"TundraValleyGale_45m",
			Vector3(0.0, 8.0, -52.0),
			Vector3(85.0, 28.0, 24.0),
			Vector3(7.4, 0.0, -2.2),
			12.0
		)
		wf.add_corridor(
			"FortressRidgeShear_85m",
			Vector3(0.0, 12.0, -96.0),
			Vector3(90.0, 34.0, 28.0),
			Vector3(-6.2, 0.0, -2.8),
			14.0
		)

	impact_vfx_manager = ImpactVfxManager.new()
	impact_vfx_manager.name = "SubarcticImpactVfx"
	add_child(impact_vfx_manager)

	acoustic_controller = AcousticBallisticsController.new()
	acoustic_controller.name = "SubarcticAcousticController"
	add_child(acoustic_controller)

	forensic_traces = ForensicTraceManager.new()
	forensic_traces.name = "SubarcticForensicTraces"
	add_child(forensic_traces)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"projectile_manager", projectile_manager)
		ServiceRegistry.register_service(&"impact_vfx_manager", impact_vfx_manager)
		ServiceRegistry.register_service(&"acoustic_controller", acoustic_controller)
		ServiceRegistry.register_service(&"forensic_trace_manager", forensic_traces)


func _build_atmosphere_and_sun() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "SubarcticWorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.12, 0.19)
	sky_mat.sky_horizon_color = Color(0.24, 0.30, 0.38)
	sky.sky_material = sky_mat
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.48, 0.56)
	env.fog_density = 0.0045
	world_environment.environment = env
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "SubarcticMoonSunLight"
	sun_light.rotation_degrees = Vector3(-32.0, -35.0, 0.0)
	sun_light.light_energy = 0.95
	sun_light.shadow_enabled = true
	add_child(sun_light)

	atmosphere_controller = AtmosphereController.new()
	atmosphere_controller.name = "SubarcticAtmosphereController"
	add_child(atmosphere_controller)
	atmosphere_controller.bind_world(world_environment, sun_light, projectile_manager.solver, biome_spec, horizon_vista)
	atmosphere_controller.transition_weather("alpine_blizzard", 0.0)
	atmosphere_controller.set_time_of_day(21.0)
	for p_mat: Material in atmosphere_controller.collect_materials():
		if not warmup_materials.has(p_mat):
			warmup_materials.append(p_mat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"atmosphere_controller", atmosphere_controller)


func _instantiate_glb(path: String, node_name: String, pos: Vector3, rot_y_deg: float = 0.0, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = scale_vec
	add_child(inst)
	for m: Material in GlbColliderHelper.prepare_asset_instance(inst):
		if not warmup_materials.has(m):
			warmup_materials.append(m)
	if streaming_controller != null:
		streaming_controller.register_lod_instance(inst, 34.0, 88.0, 165.0)
	return inst


func _build_fortress_architecture_and_objectives() -> void:
	# 1. Fortified Sub-Arctic Concrete Command Bunker + InteriorExposureZone + Interactive RadarControlConsole
	var out_y: float = sample_fortress_height_at(OUTPOST_XZ.x, OUTPOST_XZ.y)
	outpost_node = _instantiate_glb(OUTPOST_SCENE_PATH, "SubarcticCommandBunker", Vector3(OUTPOST_XZ.x, out_y - 0.05, OUTPOST_XZ.y), 12.0)
	if outpost_node != null:
		var frost_conc: StandardMaterial3D = pbr_library.get_standard_material("mat_frost_concrete")
		if frost_conc != null:
			if not warmup_materials.has(frost_conc):
				warmup_materials.append(frost_conc)
			_apply_pbr_by_token(outpost_node, "FrostConcrete", frost_conc)
		occlusion_culler = OcclusionCullerBuilder.new()
		occlusion_culler.name = "SubarcticOcclusionCuller"
		add_child(occlusion_culler)
		occlusion_culler.add_box_occluder_for_node(outpost_node, 0.85, 2.0)
	bunker_interior_zone = InteriorExposureZone.new()
	bunker_interior_zone.name = "SubarcticBunkerInteriorZone"
	bunker_interior_zone.zone_id = "subarctic_command_bunker"
	bunker_interior_zone.zone_size = Vector3(7.4, 2.8, 5.4)
	bunker_interior_zone.position = Vector3(OUTPOST_XZ.x, out_y + 1.45, OUTPOST_XZ.y)
	add_child(bunker_interior_zone)

	radar_console = Interactable.new()
	radar_console.name = "RadarControlConsole"
	radar_console.prompt_label = "Sabotage Encrypted Radar Transceiver"
	radar_console.position = Vector3(OUTPOST_XZ.x, out_y + 1.0, OUTPOST_XZ.y + 1.5)
	var col_shape := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.6, 1.4, 1.2)
	col_shape.shape = cbox
	radar_console.add_child(col_shape)
	add_child(radar_console)

	# 2. Counter-Sniper Overwatch Watchtower (-90m)
	var wt_y: float = sample_fortress_height_at(WATCHTOWER_XZ.x, WATCHTOWER_XZ.y)
	watchtower_node = _instantiate_glb(WATCHTOWER_SCENE_PATH, "FortressOverwatchTower", Vector3(WATCHTOWER_XZ.x, wt_y - 0.05, WATCHTOWER_XZ.y), 180.0)

	# 3. Encrypted Radar Dish Array
	var rad_y: float = sample_fortress_height_at(RADAR_XZ.x, RADAR_XZ.y)
	radar_dish_node = _instantiate_glb(RADAR_DISH_SCENE_PATH, "FortressRadarDish", Vector3(RADAR_XZ.x, rad_y - 0.05, RADAR_XZ.y), -25.0)

	# 4. Perimeter Defense Barriers, Sandbags, Cliffs & Boulders
	_instantiate_glb(BARRIER_SCENE_PATH, "SpawnSnowBarrier", Vector3(0.0, sample_fortress_height_at(0.0, -4.5), -4.5), 0.0)
	_instantiate_glb(SANDBAG_SCENE_PATH, "WestRidgeSandbags", Vector3(-16.0, sample_fortress_height_at(-16.0, -24.0), -24.0), 22.0)
	_instantiate_glb(SANDBAG_SCENE_PATH, "EastFlankSandbags", Vector3(18.0, sample_fortress_height_at(18.0, -32.0), -32.0), -28.0)
	_instantiate_glb(CRATES_SCENE_PATH, "OutpostSupplyCrates", Vector3(OUTPOST_XZ.x + 5.5, sample_fortress_height_at(OUTPOST_XZ.x + 5.5, OUTPOST_XZ.y + 3.0), OUTPOST_XZ.y + 3.0), 18.0)
	_instantiate_glb(CLIFF_SCENE_PATH, "NorthGlacierCliff_W", Vector3(-42.0, sample_fortress_height_at(-42.0, -108.0), -108.0), 15.0, Vector3(1.3, 1.4, 1.2))
	_instantiate_glb(CLIFF_SCENE_PATH, "NorthGlacierCliff_E", Vector3(44.0, sample_fortress_height_at(44.0, -104.0), -104.0), -20.0, Vector3(1.25, 1.35, 1.2))
	_instantiate_glb(BOULDER_SCENE_PATH, "TundraBoulder_1", Vector3(-14.0, sample_fortress_height_at(-14.0, -40.0), -40.0), 30.0)
	_instantiate_glb(BOULDER_SCENE_PATH, "TundraBoulder_2", Vector3(16.0, sample_fortress_height_at(16.0, -48.0), -48.0), -42.0)

	# Batched wind-sculpted sastrugi snowdrift berms across tundra ridges (1 draw call)
	if ResourceLoader.exists(SNOWDRIFT_SCENE_PATH):
		var sd_scene := ResourceLoader.load(SNOWDRIFT_SCENE_PATH) as PackedScene
		var sd_mesh: Mesh = _extract_first_lod0_mesh(sd_scene)
		if sd_mesh != null:
			for si: int in range(sd_mesh.get_surface_count()):
				var smat: Material = sd_mesh.surface_get_material(si)
				if smat != null and not warmup_materials.has(smat):
					warmup_materials.append(smat)
			snowdrift_berms_mm = MultiMeshInstance3D.new()
			snowdrift_berms_mm.name = "SnowdriftBermsMultiMesh"
			var sd_mm := MultiMesh.new()
			sd_mm.transform_format = MultiMesh.TRANSFORM_3D
			sd_mm.mesh = sd_mesh
			var sd_rng := RandomNumberGenerator.new()
			sd_rng.seed = 30053
			var sd_xforms: Array[Transform3D] = []
			for _k: int in range(18):
				var side: float = -1.0 if (sd_rng.randf() < 0.5) else 1.0
				var dx: float = side * sd_rng.randf_range(12.0, 52.0)
				var dz: float = sd_rng.randf_range(-108.0, -8.0)
				var dy: float = sample_fortress_height_at(dx, dz)
				var sc: float = sd_rng.randf_range(0.85, 1.65)
				var sd_basis := Basis(Vector3.UP, sd_rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * 0.9, sc))
				sd_xforms.append(Transform3D(sd_basis, Vector3(dx, dy - 0.12, dz)))
			sd_mm.instance_count = sd_xforms.size()
			for idx_d: int in range(sd_xforms.size()):
				sd_mm.set_instance_transform(idx_d, sd_xforms[idx_d])
			snowdrift_berms_mm.multimesh = sd_mm
			add_child(snowdrift_berms_mm)
			if streaming_controller != null:
				streaming_controller.register_visibility_node(snowdrift_berms_mm, 195.0, 16.0)

	# 5. Extraction Beacon (-18, -8)
	var ex_y: float = sample_fortress_height_at(EXFIL_XZ.x, EXFIL_XZ.y)
	exfil_beacon = MeshInstance3D.new()
	exfil_beacon.name = "SubarcticExfilBeacon"
	exfil_beacon.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.75, 2.6, 0.75), 0.12)
	var ex_mat := StandardMaterial3D.new()
	ex_mat.albedo_color = Color(0.24, 0.88, 0.98)
	ex_mat.emission_enabled = true
	ex_mat.emission = Color(0.28, 0.94, 1.0)
	ex_mat.emission_energy_multiplier = 1.5
	exfil_beacon.material_override = ex_mat
	exfil_beacon.position = Vector3(EXFIL_XZ.x, ex_y + 1.3, EXFIL_XZ.y)
	exfil_beacon.visible = false
	add_child(exfil_beacon)

	exfil_light = OmniLight3D.new()
	exfil_light.position = Vector3(EXFIL_XZ.x, ex_y + 2.8, EXFIL_XZ.y)
	exfil_light.light_color = Color(0.28, 0.94, 1.0)
	exfil_light.light_energy = 2.0
	exfil_light.omni_range = 16.0
	exfil_light.visible = false
	add_child(exfil_light)


func _apply_pbr_by_token(root: Node, token: String, mat: StandardMaterial3D) -> void:
	for ch: Node in root.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.mesh != null:
				for si: int in range(mi.mesh.get_surface_count()):
					var src_m: Material = mi.mesh.surface_get_material(si)
					if src_m != null and token in src_m.resource_name:
						mi.set_surface_override_material(si, mat)
		_apply_pbr_by_token(ch, token, mat)


func _extract_first_lod0_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var root := scene.instantiate()
	if root == null:
		return null
	var out_m: Mesh = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var up: String = n.name.to_upper()
			if not ("LOD" in up and not "LOD0" in up) and not ("COL" in up):
				out_m = (n as MeshInstance3D).mesh
				break
	root.free()
	return out_m


func _build_tundra_foliage_and_wildlife() -> void:
	foliage_field = FoliageField.new()
	foliage_field.name = "SubarcticFoliageField"
	foliage_field.wind_field = projectile_manager.solver.wind_field
	foliage_field.custom_height_sampler = Callable(self, "sample_fortress_height_at")
	var pad_excludes: Array[Dictionary] = [
		{"center": Vector2(0.0, 0.0), "radius": 10.0},
		{"center": OUTPOST_XZ, "radius": 15.0},
		{"center": WATCHTOWER_XZ, "radius": 11.0},
		{"center": RADAR_XZ, "radius": 10.0},
	]
	foliage_field.populate_on_terrain(terrain_chunk, 120, pad_excludes, 96.0, 26071)
	foliage_field.populate_forest_groves(terrain_chunk, 16, 4, 4, pad_excludes, 96.0, -118.0, 12.0, 26073, 14.0)
	add_child(foliage_field)
	for fmat: Material in foliage_field.warmup_materials:
		if not warmup_materials.has(fmat):
			warmup_materials.append(fmat)

	wildlife_flocks = WildlifeFlockController.new()
	wildlife_flocks.name = "SubarcticAvianFlocks"
	add_child(wildlife_flocks)
	var flk := wildlife_flocks.spawn_flock("tundra_ravens", Vector3(8.0, 18.0, -64.0), 5, terrain_chunk)
	if flk != null:
		flk.base_alert_radius_m = 46.0
	for wmat: Material in wildlife_flocks.warmup_materials:
		if not warmup_materials.has(wmat):
			warmup_materials.append(wmat)


func _build_navigation_cover_and_vantages() -> void:
	nav_manager = TacticalNavManager.new()
	nav_manager.name = "SubarcticNavManager"
	add_child(nav_manager)
	nav_manager.bake_from_world_root(self, AABB(Vector3(-90.0, -12.0, -135.0), Vector3(180.0, 60.0, 160.0)))

	cover_graph = TacticalCoverGraph.new()
	cover_graph.name = "SubarcticCoverGraph"
	add_child(cover_graph)
	var c_anchors := [
		Vector2(-16.0, -24.0),
		Vector2(18.0, -32.0),
		Vector2(-10.0, -52.0),
		Vector2(6.0, -58.0),
		Vector2(12.0, -70.0),
		Vector2(0.0, -88.0),
	]
	for i: int in range(c_anchors.size()):
		var a: Vector2 = c_anchors[i]
		cover_graph.add_cover_node(Vector3(a.x, sample_fortress_height_at(a.x, a.y), a.y), Vector3(0.0, 0.0, 1.0), TacticalCoverGraph.CoverHeight.HALF_CROUCH, "subarctic_%d" % i)

	vantage_system = VantagePointSystem.new()
	vantage_system.register_vantage({
		"id": "vp_west_snow_ridge",
		"title": "West Snow Ridge",
		"world_pos": [-16.0, sample_fortress_height_at(-16.0, -24.0), -24.0],
		"radius_m": 6.0,
		"concealment_bonus": 0.38,
		"wind_shelter": 0.35,
	})
	vantage_system.register_vantage({
		"id": "vp_east_glacier_flank",
		"title": "East Glacier Flank",
		"world_pos": [18.0, sample_fortress_height_at(18.0, -32.0), -32.0],
		"radius_m": 6.0,
		"concealment_bonus": 0.34,
		"wind_shelter": 0.30,
	})

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"tactical_nav_manager", nav_manager)
		ServiceRegistry.register_service(&"tactical_cover_graph", cover_graph)


func setup_live_garrison(
	mission_spec: MissionSpec = null,
	player_ref: PlayerController = null,
	difficulty_tier: int = DifficultyProfile.Tier.VETERAN
) -> void:
	live_player_ref = player_ref
	var diff_spec: Dictionary = DifficultyProfile.get_spec(difficulty_tier)
	var ai_acuity: float = float(diff_spec.get("ai_acuity", 1.0))
	var wind_mult: float = float(diff_spec.get("wind_scale", 1.0))
	if projectile_manager != null and projectile_manager.solver != null and projectile_manager.solver.wind_field != null and biome_spec != null:
		projectile_manager.solver.wind_field.base_wind_mps = biome_spec.base_wind_mps * wind_mult

	for old_ag: TacticalNpcAgent in garrison_agents:
		if is_instance_valid(old_ag):
			if old_ag.get_parent() == self:
				remove_child(old_ag)
			old_ag.queue_free()
	garrison_agents.clear()
	if is_instance_valid(squad_coordinator):
		if squad_coordinator.get_parent() == self:
			remove_child(squad_coordinator)
		squad_coordinator.queue_free()
	squad_coordinator = SquadCoordinator.new()
	squad_coordinator.name = "SubarcticGarrisonSquad"
	add_child(squad_coordinator)

	ai_lod_scheduler = AiLodScheduler.new()
	ai_lod_scheduler.register_squad(squad_coordinator)

	if _enemy_ammo_cache == null:
		var wdb := WeaponDatabase.new()
		wdb.load_all()
		_enemy_ammo_cache = wdb.get_ammo("762_match")

	var spawns: Array = mission_spec.squad_spawns if (mission_spec != null and not mission_spec.squad_spawns.is_empty()) else [
		{"npc_id": "hunter_sniper", "role": "COUNTER_SNIPER", "pos": [0.0, 0.0, -90.0]},
		{"npc_id": "outpost_radio_lead", "role": "RADIO_OPERATOR", "pos": [-4.0, 0.0, -54.0]},
	]
	for idx: int in range(spawns.size()):
		var sp_d: Dictionary = spawns[idx]
		var npc_id: String = str(sp_d.get("npc_id", "subarctic_guard_%d" % idx))
		var role_str: String = str(sp_d.get("role", "PATROL")).to_upper()
		var raw_p: Array = sp_d.get("pos", [0.0, 0.0, -60.0])
		var px: float = float(raw_p[0]) if raw_p.size() >= 1 else 0.0
		var pz: float = float(raw_p[2]) if raw_p.size() >= 3 else -60.0
		var py: float = sample_fortress_height_at(px, pz)

		var agent := TacticalNpcAgent.new()
		agent.npc_id = npc_id
		agent.name = npc_id
		agent.numeric_id = 400 + idx
		agent.position = Vector3(px, py, pz)
		agent.squad_coordinator = squad_coordinator
		agent.combat_pm = projectile_manager
		agent.combat_ammo = _enemy_ammo_cache
		agent.is_counter_sniper_role = (role_str == "COUNTER_SNIPER")
		agent.acuity_scale = ai_acuity
		agent.damage_scale = float(diff_spec.get("ai_damage_scale", 1.0))
		agent.bind_world(nav_manager, cover_graph, terrain_chunk, atmosphere_controller, forensic_traces)
		var wp2 := Vector3(px + (4.5 if idx % 2 == 0 else -4.5), sample_fortress_height_at(px + 4.0, pz - 4.0), pz - 4.0)
		agent.patrol_waypoints = [agent.position, wp2]
		add_child(agent)
		if agent.visual_rig != null:
			agent.visual_rig.apply_appearance_variation(idx % 4, (idx + 2) % 4, Color(0.74, 0.78, 0.82))

		var sq_role := SquadCoordinator.Role.COUNTER_SNIPER if role_str == "COUNTER_SNIPER" else (SquadCoordinator.Role.RADIO_OPERATOR if role_str == "RADIO_OPERATOR" else SquadCoordinator.Role.PATROL)
		squad_coordinator.register_member(agent, sq_role, "subarctic_garrison")
		ai_lod_scheduler.register_agent(agent)
		garrison_agents.append(agent)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"squad_coordinator", squad_coordinator)
		ServiceRegistry.register_service(&"ai_lod_scheduler", ai_lod_scheduler)
	_emit_awareness_summary()


func _process(delta: float) -> void:
	if _exfil_active and exfil_beacon != null:
		_exfil_pulse_phase += delta * 2.8
		var mat := exfil_beacon.material_override as StandardMaterial3D
		if mat != null:
			mat.emission_energy_multiplier = 1.2 + sin(_exfil_pulse_phase) * 0.7
	if ai_lod_scheduler != null and not garrison_agents.is_empty():
		var viewer_pos: Vector3 = live_player_ref.global_position if is_instance_valid(live_player_ref) else Vector3.ZERO
		ai_lod_scheduler.step_all(delta, viewer_pos, live_player_ref, foliage_field)
		_awareness_accum += delta
		if _awareness_accum >= 0.18:
			_awareness_accum = 0.0
			_emit_awareness_summary()


func _on_mission_state_changed(_mid: String, _prev: String, new_state: String) -> void:
	_exfil_active = (new_state == "EXFIL_READY")
	if exfil_beacon != null:
		exfil_beacon.visible = _exfil_active
	if exfil_light != null:
		exfil_light.visible = _exfil_active


func _on_level_weapon_fired(weapon_id: String, ammo_id: String, _shot_count: int) -> void:
	if garrison_agents.is_empty() or not is_instance_valid(live_player_ref):
		return
	var ammo: AmmoSpec = null
	var supp_override: int = -1
	if live_player_ref.weapon_controller != null:
		if live_player_ref.weapon_controller.database != null:
			ammo = live_player_ref.weapon_controller.database.get_ammo(ammo_id)
		var active_slot: WeaponController.WeaponSlotInstance = live_player_ref.weapon_controller.get_active_slot()
		if active_slot != null:
			supp_override = 1 if active_slot.suppressor_attached else 0
	var origin: Vector3 = live_player_ref.global_position
	for ag: TacticalNpcAgent in garrison_agents:
		if is_instance_valid(ag):
			ag.receive_acoustic_stimulus(origin, "gunshot", weapon_id, ammo, supp_override)


func _emit_awareness_summary() -> void:
	var max_susp: float = 0.0
	var max_state_idx: int = 0
	var alert_cnt: int = 0
	for ag: TacticalNpcAgent in garrison_agents:
		if not is_instance_valid(ag) or (ag.visual_rig != null and ag.visual_rig.damage_reactor.is_dead):
			continue
		max_susp = maxf(max_susp, maxf(ag.memory.suspicion, ag.vision.awareness))
		var st_i: int = int(ag.fsm.current_state)
		if st_i > max_state_idx:
			max_state_idx = st_i
		if st_i >= int(AiCognitiveStateMachine.State.ALERTED_SEARCHING):
			alert_cnt += 1
	if EventBus != null:
		EventBus.ai_awareness_summary.emit(max_susp, AiCognitiveStateMachine.STATE_NAMES[max_state_idx], alert_cnt)
