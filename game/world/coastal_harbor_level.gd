class_name CoastalHarborLevel
extends Node3D

## Third Playable Campaign Biome Level — North Atlantic Fjord Harbor (Subphase 25.4).
## Houses Operation Cold Tide with wet basalt coastal headland, deep fjord inlet water,
## creosote timber piers (env_coastal_pier_v1), elevated lighthouse (env_harbor_lighthouse_v1),
## ISO cargo shipping containers (prop_shipping_container_v1), sea-gale WindField3D corridors,
## destructible CoastalRadarHitZone & FuelDepotHitZone objectives, coastal wildlife,
## TacticalNpcAgent garrison, AiLodScheduler, and extraction beacon.

const PIER_SCENE_PATH := "res://assets/environments/env_coastal_pier_v1.glb"
const LIGHTHOUSE_SCENE_PATH := "res://assets/environments/env_harbor_lighthouse_v1.glb"
const CONTAINER_SCENE_PATH := "res://assets/props/prop_shipping_container_v1.glb"
const RADAR_DISH_SCENE_PATH := "res://assets/environments/env_radar_dish_v1.glb"
const BARRIER_SCENE_PATH := "res://assets/props/prop_concrete_barrier_v1.glb"
const CRATES_SCENE_PATH := "res://assets/props/prop_supply_crates_v1.glb"
const FUEL_TANK_SCENE_PATH := "res://assets/props/prop_maritime_fuel_tank_v1.glb"
const BASALT_BOULDER_SCENE_PATH := "res://assets/props/prop_coastal_basalt_boulder_v1.glb"

const PIER_XZ := Vector2(4.0, -128.0)
const RADAR_XZ := Vector2(14.0, -172.0)
const LIGHTHOUSE_XZ := Vector2(-28.0, -242.0)
const WATER_SURFACE_Y := -0.45

var biome_spec: TerrainBiomeSpec = null
var terrain_chunk: TerrainChunkBuilder = null
var north_headland_chunk: TerrainChunkBuilder = null
var horizon_vista: HorizonVistaRing = null
var water_body_controller: WaterBodyController = null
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

var pier_node: Node3D = null
var lighthouse_node: Node3D = null
var lighthouse_beacon_light: OmniLight3D = null
var lighthouse_gallery_zone: InteriorExposureZone = null
var radar_dish_node: Node3D = null
var radar_hit_zone: HitZoneTarget = null
var fuel_depot_node: Node3D = null
var fuel_hit_zone: HitZoneTarget = null
var exfil_beacon: MeshInstance3D = null
var exfil_light: OmniLight3D = null
var placed_containers: Array[Node3D] = []
var basalt_boulders_mm: MultiMeshInstance3D = null
var garrison_agents: Array[TacticalNpcAgent] = []
var warmup_materials: Array[Material] = []
var live_player_ref: PlayerController = null

var _enemy_ammo_cache: AmmoSpec = null
var _exfil_pulse_phase: float = 0.0
var _exfil_active: bool = false
var _awareness_accum: float = 0.0
var _beacon_rot_phase: float = 0.0


func _ready() -> void:
	biome_spec = TerrainBiomeSpec.load_biome("coastal_harbor")
	_build_terrain_water_and_horizon()
	_setup_ballistics_and_wind()
	_build_atmosphere_and_sun()
	_build_harbor_architecture_and_objectives()
	_build_coastal_foliage_and_birds()
	_build_navigation_and_cover()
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


func sample_harbor_height_at(wx: float, wz: float) -> float:
	if wz < -224.0 and north_headland_chunk != null:
		return north_headland_chunk.sample_height_at(wx - north_headland_chunk.world_offset_xz.x, wz - north_headland_chunk.world_offset_xz.y)
	if terrain_chunk != null:
		return terrain_chunk.sample_height_at(wx - terrain_chunk.world_offset_xz.x, wz - terrain_chunk.world_offset_xz.y)
	return 0.0


func get_player_spawn_transform() -> Transform3D:
	var sy: float = sample_harbor_height_at(0.0, 0.0)
	return Transform3D(Basis.IDENTITY, Vector3(0.0, maxf(sy, 0.0) + 0.08, 0.0))


func _build_terrain_water_and_horizon() -> void:
	terrain_chunk = TerrainChunkBuilder.new()
	terrain_chunk.name = "CoastalSouthTerrain"
	terrain_chunk.biome_id = "coastal_harbor"
	terrain_chunk.chunk_size_m = 256.0
	terrain_chunk.grid_resolution = 72
	terrain_chunk.noise_seed = 20262504
	terrain_chunk.noise_frequency = 0.011
	terrain_chunk.world_offset_xz = Vector2(0.0, -96.0)
	terrain_chunk.position = Vector3(0.0, 0.0, -96.0)
	# Overwatch headland perch near (0, +96), exfil (-14, +100), fjord bay carved downrange around (-12..18, -10..-80)
	terrain_chunk.add_flat_pad(Vector2(0.0, 96.0), 10.0, 16.0)
	terrain_chunk.add_flat_pad(Vector2(-14.0, 100.0), 7.0, 12.0)
	terrain_chunk.add_flat_pad(Vector2(14.0, -76.0), 8.0, 14.0)
	terrain_chunk.add_water_basin(Vector2(0.0, -48.0), 30.0, 52.0, 14.0)
	terrain_chunk.add_flat_pad(Vector2(4.0, -22.0), 9.0, 14.0)
	terrain_chunk.build_chunk(biome_spec)
	if terrain_chunk.shader_material != null:
		terrain_chunk.shader_material.set_shader_parameter("water_level_y", WATER_SURFACE_Y)
		warmup_materials.append(terrain_chunk.shader_material)
	add_child(terrain_chunk)

	north_headland_chunk = TerrainChunkBuilder.new()
	north_headland_chunk.name = "CoastalNorthHeadland"
	north_headland_chunk.biome_id = "coastal_harbor"
	north_headland_chunk.chunk_size_m = 256.0
	north_headland_chunk.grid_resolution = 56
	north_headland_chunk.noise_seed = 20262504
	north_headland_chunk.noise_frequency = 0.011
	north_headland_chunk.world_offset_xz = Vector2(0.0, -352.0)
	north_headland_chunk.position = Vector3(0.0, 0.0, -352.0)
	north_headland_chunk.add_flat_pad(Vector2(-28.0, 110.0), 8.0, 14.0)
	north_headland_chunk.build_chunk(biome_spec)
	if north_headland_chunk.shader_material != null:
		north_headland_chunk.shader_material.set_shader_parameter("water_level_y", WATER_SURFACE_Y)
		warmup_materials.append(north_headland_chunk.shader_material)
	add_child(north_headland_chunk)

	# Animated Fjord Inlet Water Basin beneath pier
	water_body_controller = WaterBodyController.new()
	water_body_controller.name = "CoastalFjordWater"
	add_child(water_body_controller)
	water_body_controller.create_lake_basin("FjordInletWater", Vector3(0.0, WATER_SURFACE_Y, -138.0), Vector2(96.0, 96.0))
	for wmat: Material in water_body_controller.collect_materials():
		if not warmup_materials.has(wmat):
			warmup_materials.append(wmat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"water_body", water_body_controller)

	horizon_vista = HorizonVistaRing.new()
	horizon_vista.name = "CoastalHorizonVista"
	horizon_vista.inner_radius_m = 460.0
	horizon_vista.outer_radius_m = 3600.0
	horizon_vista.base_elevation_m = -4.0
	horizon_vista.noise_seed = 20262599
	add_child(horizon_vista)
	horizon_vista.configure_for_biome(biome_spec)
	if horizon_vista.ridge_material != null:
		warmup_materials.append(horizon_vista.ridge_material)

	streaming_controller = WorldLodAndStreamingController.new()
	streaming_controller.name = "CoastalWorldStreaming"
	add_child(streaming_controller)
	streaming_controller.register_async_chunk("coastal_north_headland", Vector3(0.0, 0.0, -352.0), 480.0, 560.0, north_headland_chunk, true)


func _setup_ballistics_and_wind() -> void:
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "ProjectileManager"
	projectile_manager.solver.altitude_m = biome_spec.altitude_m
	projectile_manager.solver.temperature_c = biome_spec.temperature_c
	projectile_manager.solver.humidity_pct = biome_spec.humidity_pct
	projectile_manager.solver.wind_field.base_wind_mps = biome_spec.base_wind_mps

	projectile_manager.solver.wind_field.add_corridor(
		"HarborChannelGale_140m",
		Vector3(0.0, 6.0, -140.0),
		Vector3(75.0, 32.0, 48.0),
		Vector3(3.8, 0.0, 0.9),
		14.0
	)
	projectile_manager.solver.wind_field.add_corridor(
		"LighthouseHeadlandShear_240m",
		Vector3(-24.0, 12.0, -242.0),
		Vector3(75.0, 36.0, 52.0),
		Vector3(-2.6, 0.0, 1.8),
		14.0
	)
	add_child(projectile_manager)

	impact_vfx_manager = ImpactVfxManager.new()
	impact_vfx_manager.name = "ImpactVfxManager"
	add_child(impact_vfx_manager)
	for vmat: Material in impact_vfx_manager.collect_materials():
		if not warmup_materials.has(vmat):
			warmup_materials.append(vmat)

	acoustic_controller = AcousticBallisticsController.new()
	acoustic_controller.name = "AcousticBallisticsController"
	add_child(acoustic_controller)

	forensic_traces = ForensicTraceManager.new()
	forensic_traces.name = "ForensicTraceManager"
	add_child(forensic_traces)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"projectile_manager", projectile_manager)
		ServiceRegistry.register_service(&"impact_vfx_manager", impact_vfx_manager)
		ServiceRegistry.register_service(&"acoustic_controller", acoustic_controller)
		ServiceRegistry.register_service(&"forensic_trace_manager", forensic_traces)


func _build_atmosphere_and_sun() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "CoastalWorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.34, 0.44)
	sky_mat.sky_horizon_color = Color(0.64, 0.70, 0.75)
	sky_mat.ground_bottom_color = Color(0.12, 0.16, 0.20)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.0011
	env.fog_light_color = Color(0.66, 0.72, 0.76)
	world_environment.environment = env
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "FjordDawnSun"
	sun_light.rotation_degrees = Vector3(-26.0, 38.0, 0.0)
	sun_light.light_energy = 1.15
	sun_light.light_color = Color(0.95, 0.94, 0.92)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 450.0
	add_child(sun_light)

	atmosphere_controller = AtmosphereController.new()
	atmosphere_controller.name = "CoastalAtmosphereController"
	atmosphere_controller.time_of_day_hours = 8.2
	atmosphere_controller.pbr_library = pbr_library
	if terrain_chunk != null and terrain_chunk.shader_material != null:
		atmosphere_controller.register_terrain_material(terrain_chunk.shader_material)
	if north_headland_chunk != null and north_headland_chunk.shader_material != null:
		atmosphere_controller.register_terrain_material(north_headland_chunk.shader_material)
	add_child(atmosphere_controller)
	atmosphere_controller.bind_world(world_environment, sun_light, projectile_manager.solver, biome_spec, horizon_vista)
	atmosphere_controller.transition_weather("overcast_mist", 0.0)
	if water_body_controller != null:
		water_body_controller.sync_with_atmosphere(atmosphere_controller)
	for p_mat: Material in atmosphere_controller.collect_materials():
		if not warmup_materials.has(p_mat):
			warmup_materials.append(p_mat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"atmosphere_controller", atmosphere_controller)


func _instantiate_glb(path: String, node_name: String, world_pos: Vector3, rot_y_deg: float = 0.0, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = ResourceLoader.load(path) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = world_pos
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	inst.scale = scale_vec
	add_child(inst)
	for m: Material in GlbColliderHelper.prepare_asset_instance(inst):
		if not warmup_materials.has(m):
			warmup_materials.append(m)
	return inst


func _build_harbor_architecture_and_objectives() -> void:
	# 1. Creosote Timber Piers spanning into fjord basin (deck flush at Y = WATER_SURFACE_Y + 1.38 = -0.27m)
	pier_node = _instantiate_glb(PIER_SCENE_PATH, "CoastalPier_Main", Vector3(PIER_XZ.x, WATER_SURFACE_Y, PIER_XZ.y), 0.0)
	if pier_node != null:
		pier_node.set_meta("ballistic_material", "wood")
		var dock_mat: StandardMaterial3D = pbr_library.get_standard_material("mat_dock_timber")
		if dock_mat != null:
			_apply_pbr_to_first_mesh(pier_node, dock_mat)

	# 2. Harbor Lighthouse perched on NW basalt headland (-28, -242)
	var lh_y: float = sample_harbor_height_at(LIGHTHOUSE_XZ.x, LIGHTHOUSE_XZ.y) - 0.10
	lighthouse_node = _instantiate_glb(LIGHTHOUSE_SCENE_PATH, "HarborLighthouse_NW", Vector3(LIGHTHOUSE_XZ.x, lh_y, LIGHTHOUSE_XZ.y), 25.0)
	if lighthouse_node != null:
		lighthouse_node.set_meta("ballistic_material", "concrete")
		lighthouse_beacon_light = OmniLight3D.new()
		lighthouse_beacon_light.name = "LighthouseBeaconLight"
		lighthouse_beacon_light.position = Vector3(0.0, 11.4, 0.0)
		lighthouse_beacon_light.light_color = Color(1.0, 0.86, 0.55)
		lighthouse_beacon_light.light_energy = 2.6
		lighthouse_beacon_light.omni_range = 42.0
		lighthouse_node.add_child(lighthouse_beacon_light)
		lighthouse_gallery_zone = InteriorExposureZone.new()
		lighthouse_gallery_zone.name = "HarborLighthouseGalleryZone"
		lighthouse_gallery_zone.zone_id = "harbor_lighthouse_gallery"
		lighthouse_gallery_zone.zone_size = Vector3(4.2, 3.2, 4.2)
		lighthouse_gallery_zone.position = Vector3(LIGHTHOUSE_XZ.x, lh_y + 10.6, LIGHTHOUSE_XZ.y)
		add_child(lighthouse_gallery_zone)

	# 3. ISO 20-ft Shipping Containers grounded on dry dockyard shoreline pads
	var cont_specs := [
		{"xz": Vector2(-12.5, -104.0), "rot": 18.0},
		{"xz": Vector2(12.5, -112.0), "rot": -12.0},
		{"xz": Vector2(-8.0, -172.0), "rot": 78.0},
		{"xz": Vector2(20.0, -162.0), "rot": 12.0},
	]
	for idx: int in range(cont_specs.size()):
		var cs: Dictionary = cont_specs[idx]
		var cxz: Vector2 = cs["xz"]
		var cy: float = maxf(sample_harbor_height_at(cxz.x, cxz.y), WATER_SURFACE_Y + 0.15)
		var cont: Node3D = _instantiate_glb(CONTAINER_SCENE_PATH, "ShippingContainer_%d" % idx, Vector3(cxz.x, cy - 0.02, cxz.y), float(cs["rot"]))
		if cont != null:
			cont.set_meta("ballistic_material", "ar500_steel")
			placed_containers.append(cont)

	# Overwatch ridge cover at spawn
	_instantiate_glb(BARRIER_SCENE_PATH, "HarborOverwatchBarrier", Vector3(0.0, sample_harbor_height_at(0.0, -4.5), -4.5), 0.0)
	_instantiate_glb(CRATES_SCENE_PATH, "HarborSpawnCrates", Vector3(-3.2, sample_harbor_height_at(-3.2, -2.5), -2.5), -14.0)
	occlusion_culler = OcclusionCullerBuilder.new()
	occlusion_culler.name = "CoastalOcclusionCuller"
	add_child(occlusion_culler)
	if lighthouse_node != null:
		occlusion_culler.add_box_occluder_for_node(lighthouse_node, 0.80, 2.0)
	for c_node: Node3D in placed_containers:
		occlusion_culler.add_box_occluder_for_node(c_node, 0.88, 2.0)

	# 4. Destructible Objective #1: Coastal Surveillance Radar Dish + CoastalRadarHitZone
	var rad_y: float = sample_harbor_height_at(RADAR_XZ.x, RADAR_XZ.y)
	radar_dish_node = _instantiate_glb(RADAR_DISH_SCENE_PATH, "HarborCoastalRadar", Vector3(RADAR_XZ.x, rad_y - 0.04, RADAR_XZ.y), -18.0)
	if radar_dish_node != null:
		radar_dish_node.set_meta("ballistic_material", "ar500_steel")
		var rad_body := StaticBody3D.new()
		rad_body.name = "CoastalRadarBody"
		var rad_col := CollisionShape3D.new()
		var rad_box := BoxShape3D.new()
		rad_box.size = Vector3(3.2, 3.6, 3.2)
		rad_col.shape = rad_box
		rad_col.position = Vector3(0.0, 1.8, 0.0)
		rad_body.add_child(rad_col)
		radar_dish_node.add_child(rad_body)

		radar_hit_zone = HitZoneTarget.new()
		radar_hit_zone.name = "CoastalRadarHitZone"
		radar_hit_zone.max_health = 320.0
		radar_hit_zone.armor_rha_mm = 7.5
		radar_hit_zone.head_y_min_local = 2.4
		radar_hit_zone.armor_y_min_local = 0.5
		radar_hit_zone.armor_y_max_local = 2.0
		radar_hit_zone.eliminated.connect(_on_sabotage_target_destroyed)
		radar_dish_node.add_child(radar_hit_zone)

	# 5. Destructible Objective #2: Pressurized Maritime Fuel Depot + FuelDepotHitZone on pierhead (P30.3 Blender asset)
	fuel_depot_node = _instantiate_glb(FUEL_TANK_SCENE_PATH, "PierFuelDepot", Vector3(PIER_XZ.x, WATER_SURFACE_Y + 1.42, PIER_XZ.y), 90.0, Vector3.ONE)
	if fuel_depot_node != null:
		fuel_depot_node.set_meta("ballistic_material", "ar500_steel")
		var fuel_body := StaticBody3D.new()
		fuel_body.name = "FuelDepotBody"
		var fuel_col := CollisionShape3D.new()
		var fuel_box := BoxShape3D.new()
		fuel_box.size = Vector3(2.2, 1.6, 2.2)
		fuel_col.shape = fuel_box
		fuel_col.position = Vector3(0.0, 0.8, 0.0)
		fuel_body.add_child(fuel_col)
		fuel_depot_node.add_child(fuel_body)

		fuel_hit_zone = HitZoneTarget.new()
		fuel_hit_zone.name = "FuelDepotHitZone"
		fuel_hit_zone.max_health = 180.0
		fuel_hit_zone.armor_rha_mm = 4.0
		fuel_hit_zone.head_y_min_local = 1.2
		fuel_hit_zone.armor_y_min_local = 0.2
		fuel_hit_zone.armor_y_max_local = 1.0
		fuel_hit_zone.eliminated.connect(_on_sabotage_target_destroyed)
		fuel_depot_node.add_child(fuel_hit_zone)

	# 6. Extraction Beacon (-14, +4)
	var ex_y: float = sample_harbor_height_at(-14.0, 4.0)
	exfil_beacon = MeshInstance3D.new()
	exfil_beacon.name = "CoastalExfilBeacon"
	exfil_beacon.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.75, 2.6, 0.75), 0.12)
	var ex_mat := StandardMaterial3D.new()
	ex_mat.albedo_color = Color(0.18, 0.85, 0.96)
	ex_mat.emission_enabled = true
	ex_mat.emission = Color(0.22, 0.92, 0.98)
	ex_mat.emission_energy_multiplier = 1.4
	exfil_beacon.material_override = ex_mat
	exfil_beacon.position = Vector3(-14.0, ex_y + 1.3, 4.0)
	exfil_beacon.visible = false
	add_child(exfil_beacon)

	exfil_light = OmniLight3D.new()
	exfil_light.position = Vector3(-14.0, ex_y + 2.8, 4.0)
	exfil_light.light_color = Color(0.22, 0.92, 0.98)
	exfil_light.light_energy = 2.0
	exfil_light.omni_range = 16.0
	exfil_light.visible = false
	add_child(exfil_light)


func _apply_pbr_to_first_mesh(root: Node3D, mat: StandardMaterial3D) -> void:
	for ch: Node in root.get_children():
		if ch is MeshInstance3D:
			(ch as MeshInstance3D).material_override = mat
			return
		elif ch is Node3D:
			_apply_pbr_to_first_mesh(ch as Node3D, mat)


func _build_coastal_foliage_and_birds() -> void:
	foliage_field = FoliageField.new()
	foliage_field.name = "CoastalFoliageField"
	foliage_field.wind_field = projectile_manager.solver.wind_field
	foliage_field.custom_height_sampler = Callable(self, "sample_harbor_height_at")
	var pad_excludes: Array[Dictionary] = [
		{"center": Vector2(0.0, 0.0), "radius": 10.0},
		{"center": Vector2(PIER_XZ.x, PIER_XZ.y), "radius": 24.0},
		{"center": Vector2(RADAR_XZ.x, RADAR_XZ.y), "radius": 11.0},
		{"center": Vector2(LIGHTHOUSE_XZ.x, LIGHTHOUSE_XZ.y), "radius": 10.0},
	]
	foliage_field.populate_on_terrain(null, 210, pad_excludes, 108.0, 25041, WATER_SURFACE_Y + 0.35, 12.0, NAN)
	foliage_field.populate_forest_groves(null, 14, 10, 4, pad_excludes, 100.0, -320.0, 14.0, 25047, 14.0)
	foliage_field.populate_undergrowth(null, 24, 34, 42, pad_excludes, Vector2(0.0, -138.0), 38.0, WATER_SURFACE_Y + 0.35, 100.0, -320.0, 14.0, 12.0, NAN, 25049)
	add_child(foliage_field)
	for fmat: Material in foliage_field.warmup_materials:
		if not warmup_materials.has(fmat):
			warmup_materials.append(fmat)

	wildlife_flocks = WildlifeFlockController.new()
	wildlife_flocks.name = "CoastalSeabirdFlocks"
	add_child(wildlife_flocks)
	var flk := wildlife_flocks.spawn_flock("coastal_gulls_bay", Vector3(-12.0, 14.0, -110.0), 6, null)
	if flk != null:
		flk.base_alert_radius_m = 44.0
	for wmat: Material in wildlife_flocks.warmup_materials:
		if not warmup_materials.has(wmat):
			warmup_materials.append(wmat)

	# Batched columnar coastal basalt boulders framing fjord headland & shoreline (1 draw call)
	if ResourceLoader.exists(BASALT_BOULDER_SCENE_PATH):
		var b_scene := ResourceLoader.load(BASALT_BOULDER_SCENE_PATH) as PackedScene
		var b_mesh: Mesh = _extract_first_lod0_mesh(b_scene)
		if b_mesh != null:
			var wet_basalt_mat: StandardMaterial3D = pbr_library.get_standard_material("mat_wet_basalt")
			if wet_basalt_mat != null:
				if b_mesh.get_surface_count() > 0:
					b_mesh.surface_set_material(0, wet_basalt_mat)
				if not warmup_materials.has(wet_basalt_mat):
					warmup_materials.append(wet_basalt_mat)
			for si: int in range(b_mesh.get_surface_count()):
				var smat: Material = b_mesh.surface_get_material(si)
				if smat != null and not warmup_materials.has(smat):
					warmup_materials.append(smat)
			basalt_boulders_mm = MultiMeshInstance3D.new()
			basalt_boulders_mm.name = "CoastalBasaltBouldersMultiMesh"
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = b_mesh
			var rng := RandomNumberGenerator.new()
			rng.seed = 30051
			var xforms: Array[Transform3D] = []
			for _k: int in range(22):
				var side: float = -1.0 if (rng.randf() < 0.5) else 1.0
				var bx: float = side * rng.randf_range(16.0, 56.0)
				var bz: float = rng.randf_range(-248.0, -32.0)
				var by: float = maxf(sample_harbor_height_at(bx, bz), WATER_SURFACE_Y - 0.15)
				var sc: float = rng.randf_range(0.95, 2.2)
				var b_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.25), sc))
				xforms.append(Transform3D(b_basis, Vector3(bx, by - 0.18, bz)))
			mm.instance_count = xforms.size()
			for idx: int in range(xforms.size()):
				mm.set_instance_transform(idx, xforms[idx])
			basalt_boulders_mm.multimesh = mm
			add_child(basalt_boulders_mm)
			if streaming_controller != null:
				streaming_controller.register_visibility_node(basalt_boulders_mm, 240.0, 20.0)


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


func _build_navigation_and_cover() -> void:
	nav_manager = TacticalNavManager.new()
	nav_manager.name = "CoastalNavManager"
	add_child(nav_manager)
	nav_manager.bake_from_world_root(self, AABB(Vector3(-90.0, -12.0, -260.0), Vector3(180.0, 60.0, 280.0)))

	cover_graph = TacticalCoverGraph.new()
	cover_graph.name = "CoastalCoverGraph"
	add_child(cover_graph)
	var c_anchors := [
		Vector2(-8.5, -90.0),
		Vector2(10.5, -130.0),
		Vector2(-6.0, -156.0),
		Vector2(18.0, -160.0),
		Vector2(14.0, -170.0),
		Vector2(-26.0, -240.0),
	]
	for i: int in range(c_anchors.size()):
		var a: Vector2 = c_anchors[i]
		cover_graph.add_cover_node(Vector3(a.x, maxf(sample_harbor_height_at(a.x, a.y), WATER_SURFACE_Y + 1.4), a.y), Vector3(0.0, 0.0, 1.0), TacticalCoverGraph.CoverHeight.HALF_CROUCH, "harbor_%d" % i)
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
		if mission_spec != null and mission_spec.wind_speed_override_mps > 0.0:
			projectile_manager.solver.wind_field.base_wind_mps = Vector3(mission_spec.wind_speed_override_mps * wind_mult, 0.0, 1.4 * wind_mult)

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
	squad_coordinator.name = "CoastalGarrisonSquad"
	add_child(squad_coordinator)

	ai_lod_scheduler = AiLodScheduler.new()
	ai_lod_scheduler.register_squad(squad_coordinator)

	if _enemy_ammo_cache == null:
		var wdb := WeaponDatabase.new()
		wdb.load_all()
		_enemy_ammo_cache = wdb.get_ammo("762_match")

	var spawns: Array = mission_spec.squad_spawns if (mission_spec != null and not mission_spec.squad_spawns.is_empty()) else [
		{"npc_id": "dock_patrol_1", "role": "PATROL", "pos": [-6.0, 0.0, -92.0]},
		{"npc_id": "pier_radio_op", "role": "RADIO_OPERATOR", "pos": [12.0, 0.0, -142.0]},
		{"npc_id": "harbor_commander", "role": "PATROL", "pos": [4.0, 0.0, -182.0]},
		{"npc_id": "lighthouse_sniper", "role": "COUNTER_SNIPER", "pos": [-28.0, 0.0, -242.0]},
	]
	for idx: int in range(spawns.size()):
		var sp_d: Dictionary = spawns[idx]
		var npc_id: String = str(sp_d.get("npc_id", "coastal_guard_%d" % idx))
		var role_str: String = str(sp_d.get("role", "PATROL")).to_upper()
		var raw_p: Array = sp_d.get("pos", [0.0, 0.0, -95.0])
		var px: float = float(raw_p[0]) if raw_p.size() >= 1 else 0.0
		var pz: float = float(raw_p[2]) if raw_p.size() >= 3 else -95.0
		var py: float = maxf(sample_harbor_height_at(px, pz), WATER_SURFACE_Y + 1.42 if absf(px - PIER_XZ.x) < 3.5 and pz < -125.0 and pz > -150.0 else -99.0)

		var agent := TacticalNpcAgent.new()
		agent.npc_id = npc_id
		agent.name = npc_id
		agent.numeric_id = 300 + idx
		agent.position = Vector3(px, py, pz)
		agent.squad_coordinator = squad_coordinator
		agent.combat_pm = projectile_manager
		agent.combat_ammo = _enemy_ammo_cache
		agent.is_counter_sniper_role = (role_str == "COUNTER_SNIPER")
		agent.acuity_scale = ai_acuity
		agent.damage_scale = float(diff_spec.get("ai_damage_scale", 1.0))
		agent.bind_world(nav_manager, cover_graph, terrain_chunk, atmosphere_controller, forensic_traces)
		var wp2 := Vector3(px + (4.5 if idx % 2 == 0 else -4.5), maxf(sample_harbor_height_at(px + 4.0, pz - 4.0), WATER_SURFACE_Y + 1.42), pz - 4.0)
		agent.patrol_waypoints = [agent.position, wp2]
		add_child(agent)
		if agent.visual_rig != null:
			agent.visual_rig.apply_appearance_variation(idx % 4, (idx + 1) % 4, Color(0.28, 0.34, 0.38))

		var sq_role := SquadCoordinator.Role.COUNTER_SNIPER if role_str == "COUNTER_SNIPER" else (SquadCoordinator.Role.RADIO_OPERATOR if role_str == "RADIO_OPERATOR" else SquadCoordinator.Role.PATROL)
		squad_coordinator.register_member(agent, sq_role, "coastal_garrison")
		ai_lod_scheduler.register_agent(agent)
		garrison_agents.append(agent)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"squad_coordinator", squad_coordinator)
		ServiceRegistry.register_service(&"ai_lod_scheduler", ai_lod_scheduler)
	_emit_awareness_summary()


func _process(delta: float) -> void:
	if lighthouse_beacon_light != null:
		_beacon_rot_phase += delta * 1.6
		lighthouse_beacon_light.light_energy = 1.4 + (sin(_beacon_rot_phase) * 0.5 + 0.5) * 2.4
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


func _on_sabotage_target_destroyed(target_name: String, _zone_name: String, _total_hits: int) -> void:
	var blast_pos := Vector3(RADAR_XZ.x, 1.5, RADAR_XZ.y) if "Radar" in target_name else Vector3(PIER_XZ.x, WATER_SURFACE_Y + 2.0, PIER_XZ.y)
	if impact_vfx_manager != null:
		impact_vfx_manager.spawn_impact_vfx({"surface_material": "ar500_steel", "hit_pos": blast_pos, "hit_normal": Vector3.UP, "outcome": "RICOCHET"})
	for ag: TacticalNpcAgent in garrison_agents:
		if is_instance_valid(ag):
			ag.receive_acoustic_stimulus(blast_pos, "tripwire_blast")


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
