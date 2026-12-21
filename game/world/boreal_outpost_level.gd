class_name BorealOutpostLevel
extends Node3D

## Stage 4.2 Production Boreal Alpine Outpost Level.
## Assembles a 256m x 256m Boreal Alpine terrain chunk with leveled tactical pads,
## altitude/temperature-driven RK4 ballistics & wind corridor, all 5 production
## Blender environment/prop kits, breakable glass window ballistics, radar objective,
## and a patrolling enemy rifleman using SkeletonProfileHumanoid + Foot IK.

const FIELD_OUTPOST_SCENE_PATH := "res://assets/environments/env_field_outpost_v1.glb"
const NORDIC_CABIN_SCENE_PATH := "res://assets/environments/env_nordic_cabin_v1.glb"
const INDUSTRIAL_SUBSTATION_SCENE_PATH := "res://assets/environments/env_industrial_substation_v1.glb"
const RADAR_DISH_SCENE_PATH := "res://assets/environments/env_radar_dish_v1.glb"
const PINE_TREE_SCENE_PATH := "res://assets/props/prop_pine_tree_v1.glb"
const BOULDER_CLUSTER_SCENE_PATH := "res://assets/environments/env_boulder_cluster_v1.glb"
const CLIFF_MODULAR_SCENE_PATH := "res://assets/environments/env_cliff_modular_v1.glb"
const CAVE_OVERHANG_SCENE_PATH := "res://assets/environments/env_cave_overhang_v1.glb"
const RIVERBANK_SCREE_SCENE_PATH := "res://assets/environments/env_riverbank_scree_v1.glb"
const UTILITY_TRUCK_SCENE_PATH := "res://assets/props/prop_utility_truck_v1.glb"
const SUPPLY_CRATES_SCENE_PATH := "res://assets/props/prop_supply_crates_v1.glb"
const FUEL_DRUM_SCENE_PATH := "res://assets/props/prop_fuel_drum_v1.glb"
const SANDBAG_WALL_SCENE_PATH := "res://assets/props/prop_sandbag_wall_v1.glb"
const AMMO_CASE_SCENE_PATH := "res://assets/props/prop_ammo_case_v1.glb"
const ENEMY_CHARACTER_PATH := "res://assets/characters/chr_enemy_rifleman_v1.glb"
const CIVILIAN_CHARACTER_PATH := "res://assets/characters/chr_civilian_worker_v1.glb"

const SPAWN_PAD_XZ := Vector2(0.0, 0.0)
const OUTPOST_PAD_XZ := Vector2(0.0, -45.0)
const RADAR_PAD_XZ := Vector2(0.0, -95.0)
const TARN_BASIN_XZ := Vector2(-15.0, -24.0)
const CAVE_PAD_XZ := Vector2(21.0, -26.0)
const CABIN_PAD_XZ := Vector2(-21.0, -52.0)
const SUBSTATION_PAD_XZ := Vector2(-8.0, -90.5)

var biome_spec: TerrainBiomeSpec = null
var terrain_chunk: TerrainChunkBuilder = null
var field_outpost: Node3D = null
var nordic_cabin: Node3D = null
var industrial_substation: Node3D = null
var cabin_interior_zone: InteriorExposureZone = null
var road_network: RoadNetworkBuilder = null
var outpost_window_glass: StaticBody3D = null
var outpost_window_mesh: MeshInstance3D = null
var outpost_window_col: CollisionShape3D = null
var outpost_window_broken: bool = false
var outpost_comms_console: Interactable = null
var radar_dish_node: Node3D = null
var radar_hit_zone: HitZoneTarget = null
var radar_console: Interactable = null
var enemy_rifleman: CharacterVisualRig = null

var placed_pines: Array[Node3D] = []
var placed_boulders: Array[Node3D] = []
var placed_cliffs: Array[Node3D] = []
var placed_caves: Array[Node3D] = []
var placed_scree: Array[Node3D] = []
var placed_vehicles: Array[Node3D] = []
var placed_story_props: Array[Node3D] = []
var placed_civilians: Array[CharacterVisualRig] = []
var warmup_materials: Array[Material] = []

var projectile_manager: ProjectileManager = null
var impact_vfx_manager: ImpactVfxManager = null
var acoustic_controller: AcousticBallisticsController = null
var atmosphere_controller: AtmosphereController = null
var foliage_field: FoliageField = null
var forensic_traces: ForensicTraceManager = null
var wildlife_flocks: WildlifeFlockController = null
var streaming_controller: WorldLodAndStreamingController = null
var occlusion_culler: OcclusionCullerBuilder = null
var nav_manager: TacticalNavManager = null
var cover_graph: TacticalCoverGraph = null
var world_environment: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var pbr_library: PbrMaterialLibrary = PbrMaterialLibrary.new()
var outpost_interior_zone: InteriorExposureZone = null
var cave_interior_zone: InteriorExposureZone = null
var water_body_controller: WaterBodyController = null
var horizon_vista: HorizonVistaRing = null
var perimeter_chunks: Array[TerrainChunkBuilder] = []
var daily_schedule_director: DailyScheduleDirector = null
var road_traffic_controller: RoadTrafficController = null
var squad_coordinator: SquadCoordinator = null
var ai_lod_scheduler: AiLodScheduler = null
var garrison_agents: Array[TacticalNpcAgent] = []
var live_player_ref: PlayerController = null
var exfil_beacon: Node3D = null
var exfil_beacon_light: OmniLight3D = null

var _patrol_phase: float = 0.0
var _patrol_center: Vector3 = Vector3.ZERO
var _awareness_accum_s: float = 0.0
var _enemy_ammo_cache: AmmoSpec = null


func _ready() -> void:
	biome_spec = TerrainBiomeSpec.load_biome("boreal_alpine")
	_build_terrain()
	_setup_ballistics_and_wind()
	_build_atmosphere_and_sun()
	_spawn_production_kits()
	_setup_road_and_utility_corridor()
	_setup_ai_navigation_and_cover()
	_setup_living_details()
	_spawn_enemy_patrol()
	_build_exfil_beacon()
	if EventBus != null and not EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
		EventBus.mission_state_changed.connect(_on_mission_state_changed)
	if EventBus != null and not EventBus.weapon_fired.is_connected(_on_level_weapon_fired):
		EventBus.weapon_fired.connect(_on_level_weapon_fired)


func _exit_tree() -> void:
	if pbr_library != null:
		pbr_library.clear_cache()
	if EventBus != null:
		if EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.disconnect(_on_mission_state_changed)
		if EventBus.weapon_fired.is_connected(_on_level_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_level_weapon_fired)


func _build_terrain() -> void:
	terrain_chunk = TerrainChunkBuilder.new()
	terrain_chunk.name = "BorealTerrainChunk"
	terrain_chunk.biome_id = "boreal_alpine"
	terrain_chunk.chunk_size_m = 256.0
	terrain_chunk.grid_resolution = 129
	terrain_chunk.noise_seed = 20264201
	terrain_chunk.add_flat_pad(SPAWN_PAD_XZ, 6.0, 14.0)
	terrain_chunk.add_flat_pad(OUTPOST_PAD_XZ, 8.0, 16.0)
	terrain_chunk.add_flat_pad(RADAR_PAD_XZ, 7.0, 15.0)
	terrain_chunk.add_flat_pad(CAVE_PAD_XZ, 4.2, 8.5)
	terrain_chunk.add_flat_pad(CABIN_PAD_XZ, 5.8, 11.5)
	terrain_chunk.add_flat_pad(SUBSTATION_PAD_XZ, 4.2, 9.0)
	terrain_chunk.add_water_basin(TARN_BASIN_XZ, 4.5, 7.5, 1.8)
	terrain_chunk.build_chunk(biome_spec)
	add_child(terrain_chunk)
	if terrain_chunk.shader_material != null and not warmup_materials.has(terrain_chunk.shader_material):
		warmup_materials.append(terrain_chunk.shader_material)

	water_body_controller = WaterBodyController.new()
	water_body_controller.name = "BorealWaterBody"
	add_child(water_body_controller)
	var bed_y: float = terrain_chunk.sample_height_at(TARN_BASIN_XZ.x, TARN_BASIN_XZ.y)
	water_body_controller.create_lake_basin("AlpineTarn", Vector3(TARN_BASIN_XZ.x, bed_y + 1.05, TARN_BASIN_XZ.y), Vector2(13.0, 13.0))
	var water_surface_y: float = bed_y + 1.05
	if terrain_chunk.shader_material != null:
		terrain_chunk.shader_material.set_shader_parameter("water_level_y", water_surface_y)
	for wmat: Material in water_body_controller.collect_materials():
		if not warmup_materials.has(wmat):
			warmup_materials.append(wmat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"water_body", water_body_controller)

	# Stage 13.1: Seamless 3x3 surrounding perimeter foothills & panoramic distant mountain massif
	var tile_offsets := [
		Vector2(-256.0, 0.0), Vector2(256.0, 0.0),
		Vector2(0.0, -256.0), Vector2(0.0, 256.0),
		Vector2(-256.0, -256.0), Vector2(256.0, -256.0),
		Vector2(-256.0, 256.0), Vector2(256.0, 256.0),
	]
	for off_xz: Vector2 in tile_offsets:
		var perim := TerrainChunkBuilder.new()
		perim.name = "PerimeterTerrain_%d_%d" % [int(off_xz.x), int(off_xz.y)]
		perim.biome_id = "boreal_alpine"
		perim.chunk_size_m = 256.0
		perim.grid_resolution = 33
		perim.noise_seed = 20264201
		perim.world_offset_xz = off_xz
		perim.enable_collider = false
		perim.position = Vector3(off_xz.x, 0.0, off_xz.y)
		perim.build_chunk(biome_spec)
		if perim.shader_material != null:
			perim.shader_material.set_shader_parameter("water_level_y", water_surface_y)
		add_child(perim)
		perimeter_chunks.append(perim)

	horizon_vista = HorizonVistaRing.new()
	horizon_vista.name = "BorealHorizonVista"
	horizon_vista.inner_radius_m = 360.0
	horizon_vista.outer_radius_m = 3200.0
	horizon_vista.base_elevation_m = -12.0
	horizon_vista.max_ridge_height_m = 440.0
	horizon_vista.snowline_m = 205.0
	add_child(horizon_vista)
	horizon_vista.configure_for_biome(biome_spec)


func _setup_ballistics_and_wind() -> void:
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "ProjectileManager"
	projectile_manager.solver.altitude_m = biome_spec.altitude_m
	projectile_manager.solver.temperature_c = biome_spec.temperature_c
	projectile_manager.solver.humidity_pct = biome_spec.humidity_pct
	projectile_manager.solver.wind_field.base_wind_mps = biome_spec.base_wind_mps

	var gap_y: float = terrain_chunk.sample_height_at(0.0, -70.0) + 10.0
	projectile_manager.solver.wind_field.add_corridor(
		"AlpineGap_70m",
		Vector3(0.0, gap_y, -70.0),
		Vector3(70.0, 32.0, 42.0),
		Vector3(2.1, 0.0, -0.4),
		12.0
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

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"projectile_manager", projectile_manager)
		ServiceRegistry.register_service(&"impact_vfx_manager", impact_vfx_manager)
		ServiceRegistry.register_service(&"acoustic_controller", acoustic_controller)


func _build_atmosphere_and_sun() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "BorealWorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.25, 0.42)
	sky_mat.sky_horizon_color = Color(0.56, 0.64, 0.72)
	sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.11)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.00075
	env.fog_light_color = Color(0.60, 0.68, 0.74)
	world_environment.environment = env
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "AlpineSun"
	sun_light.rotation_degrees = Vector3(-28.0, 34.0, 0.0)
	sun_light.light_energy = 1.2
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 190.0
	add_child(sun_light)

	atmosphere_controller = AtmosphereController.new()
	atmosphere_controller.name = "AtmosphereController"
	atmosphere_controller.time_of_day_hours = 10.5
	atmosphere_controller.pbr_library = pbr_library
	if terrain_chunk != null and terrain_chunk.shader_material != null:
		atmosphere_controller.register_terrain_material(terrain_chunk.shader_material)
	for pchunk: TerrainChunkBuilder in perimeter_chunks:
		if pchunk != null and pchunk.shader_material != null:
			atmosphere_controller.register_terrain_material(pchunk.shader_material)
	add_child(atmosphere_controller)
	atmosphere_controller.bind_world(world_environment, sun_light, projectile_manager.solver, biome_spec, horizon_vista)
	if water_body_controller != null:
		water_body_controller.sync_with_atmosphere(atmosphere_controller)
	for p_mat: Material in atmosphere_controller.collect_materials():
		if not warmup_materials.has(p_mat):
			warmup_materials.append(p_mat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"atmosphere_controller", atmosphere_controller)


func _instantiate_glb(path: String, node_name: String, pos: Vector3, rot_y_deg: float = 0.0, scale_vec: Vector3 = Vector3.ONE, pbr_slot_map: Dictionary = {}, use_vertex_ao: bool = true) -> Node3D:
	if not ResourceLoader.exists(path):
		push_error("BorealOutpostLevel: Missing production asset: " + path)
		return null
	var scene: PackedScene = ResourceLoader.load(path) as PackedScene
	if scene == null:
		push_error("BorealOutpostLevel: Failed to load production asset: " + path)
		return null
	var inst: Node3D = scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	inst.scale = scale_vec
	add_child(inst)
	var mats: Array[Material] = GlbColliderHelper.prepare_asset_instance(inst)
	if not pbr_slot_map.is_empty():
		var bound_pbr: Array[Material] = GlbColliderHelper.apply_pbr_material_map(inst, pbr_slot_map, use_vertex_ao)
		for bm: Material in bound_pbr:
			if not warmup_materials.has(bm):
				warmup_materials.append(bm)
	for m: Material in mats:
		if not warmup_materials.has(m):
			warmup_materials.append(m)
	return inst


func _build_geology_pbr_slot_map() -> Dictionary:
	if pbr_library == null:
		return {}
	var granite: StandardMaterial3D = pbr_library.get_standard_material("mat_granite_rock")
	var moss: StandardMaterial3D = pbr_library.get_standard_material("mat_forest_moss")
	var wet_mud: StandardMaterial3D = pbr_library.get_standard_material("mat_wet_mud")
	var soil: StandardMaterial3D = pbr_library.get_standard_material("mat_boreal_soil")
	var map: Dictionary = {}
	if granite != null:
		for key: String in ["MAT_Cliff_BasaltDark", "MAT_Cliff_GraniteStrata", "MAT_Biome_GraniteSlate", "MAT_Cave_InteriorRock", "MAT_Cave_GraniteArch", "MAT_Bank_GraniteCobble"]:
			map[key] = granite
	if moss != null:
		for key: String in ["MAT_Cliff_AlpineMoss", "MAT_Biome_LichenMoss", "MAT_Cave_MossCap", "MAT_Bank_ForestMoss"]:
			map[key] = moss
	if wet_mud != null:
		map["MAT_Bank_WetSlate"] = wet_mud
	if soil != null:
		map["MAT_Biome_WeatheredScree"] = soil
	return map


func _build_architecture_pbr_slot_map() -> Dictionary:
	if pbr_library == null:
		return {}
	var conc: StandardMaterial3D = pbr_library.get_standard_material("mat_cast_concrete")
	var timber: StandardMaterial3D = pbr_library.get_standard_material("mat_aged_timber")
	var steel: StandardMaterial3D = pbr_library.get_standard_material("mat_brushed_gunmetal")
	var granite: StandardMaterial3D = pbr_library.get_standard_material("mat_granite_rock")
	var plaster: StandardMaterial3D = pbr_library.get_standard_material("mat_weathered_plaster")
	var map: Dictionary = {}
	if conc != null:
		for k: String in ["MAT_Outpost_CastConcrete", "MAT_Substation_CastConcrete", "MAT_Tower_CastConcrete"]:
			map[k] = conc
	if timber != null:
		for k: String in ["MAT_Outpost_AgedTimber", "MAT_Cabin_AgedTimber", "MAT_Cabin_PineTrim", "MAT_Tower_AgedTimber"]:
			map[k] = timber
	if steel != null:
		for k: String in ["MAT_Outpost_CorrugatedSteel", "MAT_Outpost_ReinforcedSteel", "MAT_Substation_CorrugatedSteel", "MAT_Tower_GalvanizedSteel", "MAT_Tower_CorrugatedSteel"]:
			map[k] = steel
	if granite != null:
		for k: String in ["MAT_Outpost_GranitePlinth", "MAT_Cabin_GraniteStone"]:
			map[k] = granite
	if plaster != null:
		map["MAT_Substation_WeatheredPlaster"] = plaster
	return map


func _spawn_production_kits() -> void:
	# 1. Enterable Field Outpost Interior (doorway oriented +Z toward approach ridge; wide window facing -Z radar)
	var arch_pbr_map: Dictionary = _build_architecture_pbr_slot_map()
	var outpost_y: float = terrain_chunk.sample_height_at(OUTPOST_PAD_XZ.x, OUTPOST_PAD_XZ.y)
	field_outpost = _instantiate_glb(
		FIELD_OUTPOST_SCENE_PATH,
		"BorealFieldOutpost",
		Vector3(OUTPOST_PAD_XZ.x, outpost_y - 0.12, OUTPOST_PAD_XZ.y),
		180.0,
		Vector3.ONE,
		arch_pbr_map,
		false
	)
	if field_outpost != null:
		field_outpost.set_meta("ballistic_material", "concrete")
		_attach_outpost_window_and_console(field_outpost)
		outpost_interior_zone = InteriorExposureZone.new()
		outpost_interior_zone.zone_id = "boreal_field_outpost"
		outpost_interior_zone.zone_size = Vector3(6.5, 3.6, 6.5)
		outpost_interior_zone.position = Vector3(OUTPOST_PAD_XZ.x, outpost_y + 1.6, OUTPOST_PAD_XZ.y)
		add_child(outpost_interior_zone)
		if atmosphere_controller != null:
			atmosphere_controller.register_interior_zone(outpost_interior_zone)

	# 1b. Walkable Nordic Ranger Cabin Overlook + InteriorExposureZone
	var cabin_y: float = terrain_chunk.sample_height_at(CABIN_PAD_XZ.x, CABIN_PAD_XZ.y)
	nordic_cabin = _instantiate_glb(
		NORDIC_CABIN_SCENE_PATH,
		"NordicRangerCabin",
		Vector3(CABIN_PAD_XZ.x, cabin_y - 0.14, CABIN_PAD_XZ.y),
		155.0,
		Vector3.ONE,
		arch_pbr_map,
		false
	)
	if nordic_cabin != null:
		nordic_cabin.set_meta("ballistic_material", "wood")
		cabin_interior_zone = InteriorExposureZone.new()
		cabin_interior_zone.zone_id = "boreal_ranger_cabin"
		cabin_interior_zone.zone_size = Vector3(6.4, 3.4, 5.4)
		cabin_interior_zone.position = Vector3(CABIN_PAD_XZ.x, cabin_y + 1.5, CABIN_PAD_XZ.y)
		cabin_interior_zone.rotation_degrees = Vector3(0.0, 155.0, 0.0)
		add_child(cabin_interior_zone)
		if atmosphere_controller != null:
			atmosphere_controller.register_interior_zone(cabin_interior_zone)

	# 1c. Northern Ridge Hydro/Radar Power Substation Utility Annex
	var sub_y: float = terrain_chunk.sample_height_at(SUBSTATION_PAD_XZ.x, SUBSTATION_PAD_XZ.y)
	industrial_substation = _instantiate_glb(
		INDUSTRIAL_SUBSTATION_SCENE_PATH,
		"RadarPowerSubstation",
		Vector3(SUBSTATION_PAD_XZ.x, sub_y - 0.08, SUBSTATION_PAD_XZ.y),
		25.0,
		Vector3.ONE,
		arch_pbr_map,
		false
	)
	if industrial_substation != null:
		industrial_substation.set_meta("ballistic_material", "concrete")

	# 2. Tactical Radar Dish Objective on Northern Ridge Pad
	var radar_y: float = terrain_chunk.sample_height_at(RADAR_PAD_XZ.x, RADAR_PAD_XZ.y)
	radar_dish_node = _instantiate_glb(
		RADAR_DISH_SCENE_PATH,
		"ObjectiveRadarDish",
		Vector3(RADAR_PAD_XZ.x, radar_y - 0.04, RADAR_PAD_XZ.y),
		0.0
	)
	if radar_dish_node != null:
		radar_dish_node.set_meta("ballistic_material", "ar500_steel")
		radar_hit_zone = HitZoneTarget.new()
		radar_hit_zone.name = "ObjectiveRadarDish_HitZone"
		radar_hit_zone.max_health = 350.0
		radar_hit_zone.armor_rha_mm = 8.0
		radar_dish_node.add_child(radar_hit_zone)

		radar_console = _create_interactable(
			"RadarControlConsole",
			"Sabotage Radar Transceiver",
			Vector3(1.6, 1.0, 1.2),
			true
		)
		radar_dish_node.add_child(radar_console)

	var geo_pbr_map: Dictionary = _build_geology_pbr_slot_map()

	# 3. Sculpted Alpine Cliff Massifs along asymmetrical valley flanks
	var cliff_specs := [
		{"pos": Vector2(-34.0, -35.0), "rot": 78.0, "scale": Vector3(1.32, 1.22, 1.28)},
		{"pos": Vector2(-36.5, -56.0), "rot": 94.0, "scale": Vector3(1.18, 1.08, 1.24)},
		{"pos": Vector2(-36.0, -76.0), "rot": 84.0, "scale": Vector3(1.42, 1.35, 1.32)},
		{"pos": Vector2(34.5, -38.0), "rot": -82.0, "scale": Vector3(1.30, 1.24, 1.28)},
		{"pos": Vector2(38.0, -58.0), "rot": -68.0, "scale": Vector3(1.20, 1.15, 1.22)},
		{"pos": Vector2(37.0, -79.0), "rot": -96.0, "scale": Vector3(1.45, 1.32, 1.36)},
	]
	for idx: int in range(cliff_specs.size()):
		var cs: Dictionary = cliff_specs[idx]
		var xz: Vector2 = cs["pos"]
		var cy: float = terrain_chunk.sample_height_at(xz.x, xz.y) - 0.50
		var cliff: Node3D = _instantiate_glb(
			CLIFF_MODULAR_SCENE_PATH,
			"AlpineCliff_%d" % idx,
			Vector3(xz.x, cy, xz.y),
			float(cs["rot"]),
			cs["scale"],
			geo_pbr_map
		)
		if cliff != null:
			cliff.set_meta("ballistic_material", "concrete")
			placed_cliffs.append(cliff)

	# 4. Walkable Alpine Rock Cave Sniper Hideout + InteriorExposureZone
	var cave_y: float = terrain_chunk.sample_height_at(CAVE_PAD_XZ.x, CAVE_PAD_XZ.y) - 0.14
	var cave_node: Node3D = _instantiate_glb(
		CAVE_OVERHANG_SCENE_PATH,
		"OverwatchRockCave",
		Vector3(CAVE_PAD_XZ.x, cave_y, CAVE_PAD_XZ.y),
		-32.0,
		Vector3(1.12, 1.08, 1.12),
		geo_pbr_map
	)
	if cave_node != null:
		cave_node.set_meta("ballistic_material", "concrete")
		placed_caves.append(cave_node)
		cave_interior_zone = InteriorExposureZone.new()
		cave_interior_zone.zone_id = "boreal_rock_cave"
		cave_interior_zone.zone_size = Vector3(4.2, 2.8, 4.2)
		cave_interior_zone.position = Vector3(CAVE_PAD_XZ.x, cave_y + 1.45, CAVE_PAD_XZ.y)
		add_child(cave_interior_zone)
		if atmosphere_controller != null:
			atmosphere_controller.register_interior_zone(cave_interior_zone)

	# 5. Riverbank & Shoreline Scree framing the AlpineTarn basin
	var tarn_bed_y: float = terrain_chunk.sample_height_at(TARN_BASIN_XZ.x, TARN_BASIN_XZ.y)
	var scree_specs := [
		{"pos": Vector2(-19.2, -20.2), "rot": 48.0, "scale": Vector3(0.95, 0.92, 0.95)},
		{"pos": Vector2(-11.2, -27.4), "rot": -132.0, "scale": Vector3(1.05, 0.96, 1.02)},
		{"pos": Vector2(-18.6, -27.8), "rot": 144.0, "scale": Vector3(0.88, 0.88, 0.92)},
		{"pos": Vector2(-11.4, -19.8), "rot": -38.0, "scale": Vector3(0.90, 0.85, 0.88)},
	]
	for s_idx: int in range(scree_specs.size()):
		var ss: Dictionary = scree_specs[s_idx]
		var sxz: Vector2 = ss["pos"]
		var sy_ground: float = maxf(terrain_chunk.sample_height_at(sxz.x, sxz.y), tarn_bed_y + 0.72) - 0.14
		var scree: Node3D = _instantiate_glb(
			RIVERBANK_SCREE_SCENE_PATH,
			"RiverbankScree_%d" % s_idx,
			Vector3(sxz.x, sy_ground, sxz.y),
			float(ss["rot"]),
			ss["scale"],
			geo_pbr_map
		)
		if scree != null:
			scree.set_meta("ballistic_material", "concrete")
			placed_scree.append(scree)

	# 6. Granite Boulder Outcrops for natural asymmetrical tactical cover along flanks
	var boulder_specs := [
		{"pos": Vector2(-7.5, -18.0), "rot": 22.0, "scale": Vector3(1.1, 1.0, 1.1)},
		{"pos": Vector2(8.5, -24.0), "rot": -40.0, "scale": Vector3(1.25, 1.1, 1.2)},
		{"pos": Vector2(-11.0, -64.0), "rot": 65.0, "scale": Vector3(1.3, 1.15, 1.3)},
		{"pos": Vector2(10.5, -68.0), "rot": -115.0, "scale": Vector3(1.15, 1.05, 1.1)},
		{"pos": Vector2(-6.5, -102.0), "rot": 15.0, "scale": Vector3(1.2, 1.0, 1.2)},
		{"pos": Vector2(-24.5, -44.0), "rot": 138.0, "scale": Vector3(1.08, 0.95, 1.14)},
		{"pos": Vector2(22.5, -60.0), "rot": -74.0, "scale": Vector3(1.18, 1.04, 1.06)},
	]
	for b_idx: int in range(boulder_specs.size()):
		var bs: Dictionary = boulder_specs[b_idx]
		var bx: Vector2 = bs["pos"]
		var by: float = terrain_chunk.sample_height_at(bx.x, bx.y) - 0.18
		var b: Node3D = _instantiate_glb(
			BOULDER_CLUSTER_SCENE_PATH,
			"GraniteBoulder_%d" % b_idx,
			Vector3(bx.x, by, bx.y),
			float(bs["rot"]),
			bs["scale"],
			geo_pbr_map
		)
		if b != null:
			b.set_meta("ballistic_material", "concrete")
			placed_boulders.append(b)

	# 5. Boreal Pine Grove outside central sniper corridor
	var pine_positions := [
		Vector2(-14.0, -8.0), Vector2(15.0, -10.0), Vector2(-24.0, -30.0), Vector2(19.0, -30.0),
		Vector2(-18.0, -52.0), Vector2(18.5, -55.0), Vector2(-24.0, -78.0), Vector2(23.0, -80.0),
		Vector2(-16.0, -108.0), Vector2(17.0, -106.0), Vector2(-28.0, -14.0), Vector2(27.0, -16.0),
	]
	var hero_pine_mat: ShaderMaterial = FoliageField.build_tree_canopy_shader_material(FoliageField.PINE_CARD_TEX_PATH, 9.6, true)
	var hero_bark_mat: StandardMaterial3D = pbr_library.get_standard_material("mat_conifer_bark") if pbr_library != null else null
	if hero_pine_mat != null and not warmup_materials.has(hero_pine_mat):
		warmup_materials.append(hero_pine_mat)
	if hero_bark_mat != null and not warmup_materials.has(hero_bark_mat):
		warmup_materials.append(hero_bark_mat)
	for p_idx: int in range(pine_positions.size()):
		var pxz: Vector2 = pine_positions[p_idx]
		var py: float = terrain_chunk.sample_height_at(pxz.x, pxz.y) - 0.16
		var scale_f: float = 0.88 + float(p_idx % 4) * 0.12
		var tree_node: Node3D = _instantiate_glb(
			PINE_TREE_SCENE_PATH,
			"BorealPine_%d" % p_idx,
			Vector3(pxz.x, py, pxz.y),
			float((p_idx * 47) % 360),
			Vector3(scale_f, scale_f * (0.94 + float(p_idx % 3) * 0.06), scale_f)
		)
		if tree_node != null:
			tree_node.set_meta("ballistic_material", "wood")
			FoliageField.apply_wind_shader_to_tree_instance(tree_node, hero_pine_mat, hero_bark_mat)
			placed_pines.append(tree_node)


func _attach_outpost_window_and_console(outpost: Node3D) -> void:
	# GlTF local (+2.35 Z) rotates 180 deg with outpost -> North window overlooking radar (-Z world)
	outpost_window_glass = StaticBody3D.new()
	outpost_window_glass.name = "OutpostWindowGlass"
	outpost_window_glass.position = Vector3(0.0, 1.56, 2.35)
	outpost_window_glass.set_meta("ballistic_material", "glass")

	outpost_window_col = CollisionShape3D.new()
	outpost_window_col.name = "GlassCollision"
	var glass_box := BoxShape3D.new()
	glass_box.size = Vector3(2.55, 1.08, 0.04)
	outpost_window_col.shape = glass_box
	outpost_window_glass.add_child(outpost_window_col)

	outpost_window_mesh = MeshInstance3D.new()
	outpost_window_mesh.name = "GlassPaneMesh"
	outpost_window_mesh.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(2.55, 1.08, 0.025), 0.003)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.72, 0.86, 0.92, 0.36)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.1
	outpost_window_mesh.material_override = glass_mat
	warmup_materials.append(glass_mat)
	outpost_window_glass.add_child(outpost_window_mesh)

	var glass_hz := HitZoneTarget.new()
	glass_hz.name = "OutpostWindowGlass_HitZone"
	glass_hz.max_health = 5.0
	glass_hz.allow_pass_through = true
	glass_hz.damaged.connect(_on_window_glass_shattered)
	outpost_window_glass.add_child(glass_hz)
	outpost.add_child(outpost_window_glass)

	# Interior tactical comms interactable beside interior steel desk
	outpost_comms_console = _create_interactable(
		"OutpostCommsInteractable",
		"Download Field Telemetry",
		Vector3(-1.35, 1.15, 1.45),
		true
	)
	outpost.add_child(outpost_comms_console)


func _on_window_glass_shattered(_zone: String, _dmg: float, _ad: bool, _hp: float) -> void:
	outpost_window_broken = true
	if is_instance_valid(outpost_window_mesh):
		outpost_window_mesh.visible = false
	if is_instance_valid(outpost_window_col):
		outpost_window_col.set_deferred("disabled", true)


func _create_interactable(node_name: String, label: String, local_pos: Vector3, is_one_shot: bool) -> Interactable:
	var item := Interactable.new()
	item.name = node_name
	item.prompt_label = label
	item.one_shot = is_one_shot
	item.position = local_pos
	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.85, 0.85, 0.85)
	col.shape = box
	area.add_child(col)
	item.add_child(area)
	return item


func _spawn_enemy_patrol() -> void:
	var patrol_xz := Vector2(4.0, -86.0)
	var py: float = terrain_chunk.sample_height_at(patrol_xz.x, patrol_xz.y)
	_patrol_center = Vector3(0.0, py, patrol_xz.y)

	enemy_rifleman = CharacterVisualRig.new()
	enemy_rifleman.name = "PatrolEnemyRifleman"
	enemy_rifleman.character_glb_path = ENEMY_CHARACTER_PATH
	enemy_rifleman.enable_hit_zones = true
	enemy_rifleman.skin_tone_index = 1
	enemy_rifleman.hair_tone_index = 1
	enemy_rifleman.gear_variant_tint = Color(0.95, 0.96, 1.0)
	enemy_rifleman.position = Vector3(patrol_xz.x, py, patrol_xz.y)
	add_child(enemy_rifleman)
	enemy_rifleman.set_equipped_weapon("mr762_talon", "")
	if foliage_field != null:
		foliage_field.secondary_trample_target = enemy_rifleman

	var civ_specs := [
		{"name": "OutpostFieldSpecialist", "xz": Vector2(-3.2, -41.2), "rot": 155.0, "skin": 0, "hair": 2, "tint": Color(1.0, 0.96, 0.90)},
		{"name": "CabinRangerTechnician", "xz": Vector2(-17.8, -48.6), "rot": 40.0, "skin": 2, "hair": 3, "tint": Color(0.74, 0.88, 0.96)},
	]
	for cs: Dictionary in civ_specs:
		var cxz: Vector2 = cs["xz"]
		var cy: float = terrain_chunk.sample_height_at(cxz.x, cxz.y)
		var civ := CharacterVisualRig.new()
		civ.name = str(cs["name"])
		civ.character_glb_path = CIVILIAN_CHARACTER_PATH
		civ.enable_hit_zones = false
		civ.skin_tone_index = int(cs["skin"])
		civ.hair_tone_index = int(cs["hair"])
		civ.gear_variant_tint = cs["tint"]
		civ.position = Vector3(cxz.x, cy, cxz.y)
		civ.rotation_degrees = Vector3(0.0, float(cs["rot"]), 0.0)
		add_child(civ)
		placed_civilians.append(civ)

	daily_schedule_director = DailyScheduleDirector.new()
	daily_schedule_director.name = "BorealDailyScheduleDirector"
	daily_schedule_director.bind_world(atmosphere_controller, terrain_chunk)
	add_child(daily_schedule_director)

	var outpost_shelter := Vector3(OUTPOST_PAD_XZ.x - 1.2, terrain_chunk.sample_height_at(OUTPOST_PAD_XZ.x - 1.2, OUTPOST_PAD_XZ.y), OUTPOST_PAD_XZ.y)
	var cabin_shelter := Vector3(CABIN_PAD_XZ.x, terrain_chunk.sample_height_at(CABIN_PAD_XZ.x, CABIN_PAD_XZ.y), CABIN_PAD_XZ.y)
	if placed_civilians.size() >= 1:
		var m_work := placed_civilians[0].position
		var m_alt := Vector3(-4.0, terrain_chunk.sample_height_at(-4.0, -39.0), -39.0)
		daily_schedule_director.register_civilian(placed_civilians[0], "OutpostFieldSpecialist", "mechanic", {
			"work_pos": m_work,
			"shift_pos": m_alt,
			"night_pos": outpost_shelter,
			"shelter_pos": outpost_shelter,
			"work_points": [m_work, m_alt],
		}, -0.22)
	if placed_civilians.size() >= 2:
		var w_work := placed_civilians[1].position
		var w_alt := Vector3(-19.0, terrain_chunk.sample_height_at(-19.0, -47.0), -47.0)
		daily_schedule_director.register_civilian(placed_civilians[1], "CabinRangerTechnician", "woodcutter", {
			"work_pos": w_work,
			"shift_pos": w_alt,
			"night_pos": cabin_shelter,
			"shelter_pos": cabin_shelter,
			"work_points": [w_work, w_alt],
		}, 0.26)
	if road_traffic_controller != null:
		for cv: CharacterVisualRig in placed_civilians:
			road_traffic_controller.register_tracked_actor(cv)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"daily_schedules", daily_schedule_director)


func _physics_process(delta: float) -> void:
	if daily_schedule_director != null:
		daily_schedule_director.step_schedules(delta)
	if road_traffic_controller != null:
		road_traffic_controller.step_traffic(delta)
	if ai_lod_scheduler != null and not garrison_agents.is_empty():
		var viewer_p: Vector3 = live_player_ref.global_position if is_instance_valid(live_player_ref) else Vector3.ZERO
		ai_lod_scheduler.step_all(delta, viewer_p, live_player_ref, foliage_field)
		_awareness_accum_s += delta
		if _awareness_accum_s >= 0.15:
			_awareness_accum_s = 0.0
			_emit_awareness_summary()
	if not is_instance_valid(enemy_rifleman) or terrain_chunk == null:
		return
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if get_world_3d() != null else null
	if enemy_rifleman.damage_reactor.is_dead:
		enemy_rifleman.update_locomotion(delta, 0, 0.0, false, false, 0.0, space_state, [])
		return

	_patrol_phase += delta * 0.42
	var target_x: float = sin(_patrol_phase) * 7.0
	var next_x: float = sin(_patrol_phase + 0.04) * 7.0
	var dir_x: float = signf(next_x - target_x)
	var gy: float = terrain_chunk.sample_height_at(target_x, _patrol_center.z)
	enemy_rifleman.position = Vector3(target_x, gy, _patrol_center.z)
	enemy_rifleman.rotation.y = (PI * 0.5) if dir_x < 0.0 else (-PI * 0.5)
	enemy_rifleman.update_locomotion(delta, 0, 1.45, false, false, 0.0, space_state, [])


func _setup_road_and_utility_corridor() -> void:
	road_network = RoadNetworkBuilder.new()
	road_network.name = "BorealRoadNetwork"
	add_child(road_network)

	var br_xz := Vector2(-6.8, -24.0)
	var br_y: float = maxf(terrain_chunk.sample_height_at(-6.8, -19.0), terrain_chunk.sample_height_at(-6.8, -29.0)) + 0.04
	road_network.place_bridge("ValleySupplyBridge", Vector3(br_xz.x, br_y, br_xz.y), 2.0)

	var main_highway_pts: Array[Vector2] = [
		Vector2(-15.5, 22.0), Vector2(-7.8, 4.0), Vector2(-6.8, -15.0), Vector2(-6.8, -24.0),
		Vector2(-6.6, -34.0), Vector2(-7.2, -45.5), Vector2(-12.2, -68.0), Vector2(-13.8, -88.0), Vector2(12.0, -110.0),
	]
	road_network.build_road_ribbon("MountainSupplyHighway", main_highway_pts, 4.2, "asphalt", terrain_chunk, br_xz, 5.2, br_y)

	var cabin_spur_pts: Array[Vector2] = [Vector2(-7.6, -46.0), Vector2(-13.5, -49.0), Vector2(-18.8, -50.8)]
	road_network.build_road_ribbon("CabinDirtTrack", cabin_spur_pts, 2.6, "dirt", terrain_chunk)

	var outpost_spur_pts: Array[Vector2] = [Vector2(-6.8, -42.5), Vector2(-4.2, -42.4), Vector2(-1.8, -42.2)]
	road_network.build_road_ribbon("OutpostApronTrack", outpost_spur_pts, 2.4, "dirt", terrain_chunk)

	var pole_pts: Array[Vector2] = [
		Vector2(-12.2, 16.0), Vector2(-11.4, -4.0), Vector2(-11.0, -24.0),
		Vector2(-11.4, -44.0), Vector2(-15.5, -66.0), Vector2(-14.5, -86.0),
	]
	var sub_target: Vector3 = industrial_substation.position if industrial_substation != null else Vector3(SUBSTATION_PAD_XZ.x, br_y, SUBSTATION_PAD_XZ.y)
	road_network.place_power_line_along_points(pole_pts, terrain_chunk, sub_target)

	road_network.place_road_sign("BridgeCautionSign", Vector2(-4.1, -16.5), 185.0, terrain_chunk)
	road_network.place_road_sign("OutpostForkSign", Vector2(-4.1, -39.5), 180.0, terrain_chunk)
	road_network.place_culvert_drain("TarnEmbankmentCulvert", Vector2(-10.4, -17.5), 90.0, terrain_chunk)
	road_network.place_culvert_drain("NorthHollowCulvert", Vector2(-13.6, -62.0), 82.0, terrain_chunk)

	_spawn_vehicles_and_story_props()

	road_traffic_controller = RoadTrafficController.new()
	road_traffic_controller.name = "BorealRoadTraffic"
	road_traffic_controller.bind_world(terrain_chunk, atmosphere_controller)
	add_child(road_traffic_controller)
	var hwy_pts: Array[Vector3] = RoadTrafficController.extract_road_waypoints(road_network, "MountainSupplyHighway")
	if hwy_pts.size() >= 2:
		var patrol_truck: RoadTrafficController.TrafficVehicle = road_traffic_controller.spawn_vehicle(
			"HighwayPatrolConvoyTruck",
			"patrol",
			hwy_pts,
			4.2,
			"ping_pong",
			0.36,
			false
		)
		if patrol_truck != null and patrol_truck.root_node != null:
			placed_vehicles.append(patrol_truck.root_node)
	for tm: Material in road_traffic_controller.warmup_materials:
		if not warmup_materials.has(tm):
			warmup_materials.append(tm)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"road_traffic", road_traffic_controller)

	for rm: Material in road_network.warmup_materials:
		if not warmup_materials.has(rm):
			warmup_materials.append(rm)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"road_network", road_network)


func _spawn_vehicles_and_story_props() -> void:
	var truck_specs := [
		{"name": "OutpostSupplyTruck", "xz": Vector2(-4.4, -36.5), "rot": -14.0},
		{"name": "SubstationUtilityTruck", "xz": Vector2(-10.8, -86.5), "rot": 22.0},
	]
	for ts: Dictionary in truck_specs:
		var xz: Vector2 = ts["xz"]
		var ty: float = (terrain_chunk.sample_height_at(xz.x, xz.y) if terrain_chunk != null else 0.0) - 0.02
		var tr: Node3D = _instantiate_glb(UTILITY_TRUCK_SCENE_PATH, str(ts["name"]), Vector3(xz.x, ty, xz.y), float(ts["rot"]))
		if tr != null:
			tr.set_meta("ballistic_material", "ar500_steel")
			placed_vehicles.append(tr)

	var prop_specs := [
		{"path": SUPPLY_CRATES_SCENE_PATH, "name": "OutpostCrates_W", "xz": Vector2(-3.2, -45.2), "rot": 18.0, "mat": "wood"},
		{"path": FUEL_DRUM_SCENE_PATH, "name": "OutpostFuelDrum_W", "xz": Vector2(-2.2, -45.6), "rot": 0.0, "mat": "ar500_steel"},
		{"path": AMMO_CASE_SCENE_PATH, "name": "OutpostAmmoCase_E", "xz": Vector2(2.6, -44.2), "rot": -25.0, "mat": "ar500_steel"},
		{"path": SANDBAG_WALL_SCENE_PATH, "name": "OutpostSandbagWall_E", "xz": Vector2(4.2, -43.5), "rot": -20.0, "mat": "concrete"},
		{"path": SANDBAG_WALL_SCENE_PATH, "name": "BridgeCheckpointSandbags", "xz": Vector2(-3.8, -19.8), "rot": 15.0, "mat": "concrete"},
		{"path": SUPPLY_CRATES_SCENE_PATH, "name": "CabinPorchCrates", "xz": Vector2(-18.2, -50.2), "rot": -12.0, "mat": "wood"},
		{"path": FUEL_DRUM_SCENE_PATH, "name": "SubstationFuelDrum", "xz": Vector2(-5.4, -89.8), "rot": 30.0, "mat": "ar500_steel"},
	]
	for ps: Dictionary in prop_specs:
		var pxz: Vector2 = ps["xz"]
		var py: float = (terrain_chunk.sample_height_at(pxz.x, pxz.y) if terrain_chunk != null else 0.0) - 0.03
		var pr: Node3D = _instantiate_glb(str(ps["path"]), str(ps["name"]), Vector3(pxz.x, py, pxz.y), float(ps["rot"]))
		if pr != null:
			pr.set_meta("ballistic_material", str(ps["mat"]))
			placed_story_props.append(pr)


func _setup_living_details() -> void:
	foliage_field = FoliageField.new()
	foliage_field.name = "BorealFoliageField"
	foliage_field.wind_field = projectile_manager.solver.wind_field
	var pad_excludes: Array[Dictionary] = [
		{"center": SPAWN_PAD_XZ, "radius": 5.5},
		{"center": OUTPOST_PAD_XZ, "radius": 8.0},
		{"center": RADAR_PAD_XZ, "radius": 6.5},
		{"center": TARN_BASIN_XZ, "radius": 9.8},
		{"center": CAVE_PAD_XZ, "radius": 6.5},
		{"center": CABIN_PAD_XZ, "radius": 6.2},
		{"center": SUBSTATION_PAD_XZ, "radius": 4.8},
	]
	if road_network != null:
		for rexc: Dictionary in road_network.build_foliage_exclude_pads(3.0):
			pad_excludes.append(rexc)
	var water_y: float = (terrain_chunk.sample_height_at(TARN_BASIN_XZ.x, TARN_BASIN_XZ.y) + 1.05) if water_body_controller != null else -999.0
	foliage_field.populate_on_terrain(terrain_chunk, 960, pad_excludes, 78.0, 4501, water_y, 0.0)
	var forest_excludes: Array[Dictionary] = pad_excludes.duplicate()
	for p_hero: Node3D in placed_pines:
		forest_excludes.append({"center": Vector2(p_hero.position.x, p_hero.position.z), "radius": 4.2})
		if p_hero.get_child_count() > 0:
			for c: Node in p_hero.get_children():
				if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).mesh.get_surface_count() >= 2:
					var ov: Material = (c as MeshInstance3D).get_surface_override_material(1)
					if ov is ShaderMaterial and not foliage_field.forest_shader_materials.has(ov):
						foliage_field.forest_shader_materials.append(ov as ShaderMaterial)
	for c_node: Node3D in placed_cliffs:
		forest_excludes.append({"center": Vector2(c_node.position.x, c_node.position.z), "radius": 6.0})
	foliage_field.populate_forest_groves(terrain_chunk, 28, 20, 6, forest_excludes, 92.0, -112.0, 16.0, 14101, 7.5)
	foliage_field.populate_undergrowth(terrain_chunk, 90, 42, 110, forest_excludes, TARN_BASIN_XZ, 10.5, water_y, 88.0, -108.0, 16.0, 0.0, NAN, 14250)
	add_child(foliage_field)
	for fm: Material in foliage_field.warmup_materials:
		if not warmup_materials.has(fm):
			warmup_materials.append(fm)

	forensic_traces = ForensicTraceManager.new()
	forensic_traces.name = "ForensicTraceManager"
	add_child(forensic_traces)
	if road_traffic_controller != null:
		road_traffic_controller.forensic_traces = forensic_traces
	if impact_vfx_manager != null and atmosphere_controller != null:
		impact_vfx_manager.set_wind_velocity(atmosphere_controller.base_wind_mps)
	for tm: Material in forensic_traces.collect_materials():
		if not warmup_materials.has(tm):
			warmup_materials.append(tm)

	var eco := WildlifeEcosystemController.new()
	eco.name = "WildlifeEcosystemController"
	add_child(eco)
	eco.spawn_flock("PineClearing_W", Vector3(-16.0, 0.0, -34.0), 4, terrain_chunk)
	eco.spawn_flock("PineClearing_E", Vector3(17.0, 0.0, -72.0), 4, terrain_chunk)
	eco.spawn_deer("TarnStag_NW", Vector3(-24.0, 0.0, -18.0), Vector3(-34.0, 0.0, -14.0), terrain_chunk, -40.0)
	eco.spawn_deer("MeadowStag_SE", Vector3(26.0, 0.0, -54.0), Vector3(36.0, 0.0, -60.0), terrain_chunk, 125.0)
	var tarn_w_y: float = terrain_chunk.sample_height_at(TARN_BASIN_XZ.x, TARN_BASIN_XZ.y) + 1.05
	eco.spawn_tarn_trout(Vector3(TARN_BASIN_XZ.x, tarn_w_y, TARN_BASIN_XZ.y), 6)
	eco.spawn_ambient_insects([
		Vector3(TARN_BASIN_XZ.x + 5.5, 0.0, TARN_BASIN_XZ.y + 4.0),
		Vector3(-9.0, 0.0, -14.0),
		Vector3(14.0, 0.0, -48.0),
	], 4, terrain_chunk)
	wildlife_flocks = eco
	for wm: Material in eco.warmup_materials:
		if not warmup_materials.has(wm):
			warmup_materials.append(wm)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"forensic_trace_manager", forensic_traces)
		ServiceRegistry.register_service(&"wildlife_flock_controller", wildlife_flocks)
		ServiceRegistry.register_service(&"wildlife_ecosystem", eco)

	streaming_controller = WorldLodAndStreamingController.new()
	streaming_controller.name = "WorldLodAndStreamingController"
	add_child(streaming_controller)

	if field_outpost != null:
		streaming_controller.register_lod_instance(field_outpost, 42.0, 95.0)
	if nordic_cabin != null:
		streaming_controller.register_lod_instance(nordic_cabin, 40.0, 92.0)
	if industrial_substation != null:
		streaming_controller.register_lod_instance(industrial_substation, 36.0, 88.0)
	if radar_dish_node != null:
		streaming_controller.register_lod_instance(radar_dish_node, 36.0, 88.0)

	var west_nodes: Array[Node3D] = []
	var east_nodes: Array[Node3D] = []
	for c: Node3D in placed_cliffs:
		streaming_controller.register_lod_instance(c, 34.0, 85.0)
		if c.position.x < 0.0:
			west_nodes.append(c)
		else:
			east_nodes.append(c)
	for b: Node3D in placed_boulders:
		streaming_controller.register_lod_instance(b, 28.0, 72.0)
		if b.position.x < 0.0:
			west_nodes.append(b)
		else:
			east_nodes.append(b)
	for cv: Node3D in placed_caves:
		streaming_controller.register_lod_instance(cv, 38.0, 92.0)
		east_nodes.append(cv)
	for sc: Node3D in placed_scree:
		streaming_controller.register_lod_instance(sc, 24.0, 62.0)
		_disable_shadow_recursive(sc)
		west_nodes.append(sc)
	for p_node: Node3D in placed_pines:
		streaming_controller.register_lod_instance(p_node, 30.0, 76.0)
		if p_node.position.x < 0.0:
			west_nodes.append(p_node)
		else:
			east_nodes.append(p_node)

	streaming_controller.register_sector("WestFlankSector", Vector3(-24.0, terrain_chunk.sample_height_at(-24.0, -52.0), -52.0), 70.0, 92.0, west_nodes, true)
	streaming_controller.register_sector("EastFlankSector", Vector3(24.0, terrain_chunk.sample_height_at(24.0, -52.0), -52.0), 70.0, 92.0, east_nodes, true)
	if foliage_field != null:
		for ch: Node in foliage_field.get_children():
			if ch is GeometryInstance3D:
				var uname: String = ch.name.to_upper()
				var base_end: float = 135.0 if ("GRASS" in uname or "DEBRIS" in uname or "FERN" in uname) else 240.0
				streaming_controller.register_visibility_node(ch as GeometryInstance3D, base_end, 16.0)
	for pchunk: TerrainChunkBuilder in perimeter_chunks:
		if pchunk != null:
			streaming_controller.register_async_chunk(
				pchunk.name,
				pchunk.position,
				360.0,
				430.0,
				pchunk,
				true
			)
	for hm: Material in streaming_controller.warmup_materials:
		if not warmup_materials.has(hm):
			warmup_materials.append(hm)
	occlusion_culler = OcclusionCullerBuilder.new()
	occlusion_culler.name = "BorealOcclusionCuller"
	add_child(occlusion_culler)
	for solid_n: Node3D in [field_outpost, nordic_cabin, industrial_substation]:
		if solid_n != null:
			occlusion_culler.add_box_occluder_for_node(solid_n, 0.84, 2.0)
	for c_occ: Node3D in placed_cliffs:
		occlusion_culler.add_box_occluder_for_node(c_occ, 0.78, 3.0)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"world_lod_and_streaming", streaming_controller)


func _disable_shadow_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch: Node in node.get_children():
		_disable_shadow_recursive(ch)


func _setup_ai_navigation_and_cover() -> void:
	nav_manager = TacticalNavManager.new()
	nav_manager.name = "TacticalNavManager"
	add_child(nav_manager)
	nav_manager.bake_from_world_root(self, AABB(Vector3(-85.0, -8.0, -125.0), Vector3(170.0, 42.0, 145.0)))

	cover_graph = TacticalCoverGraph.new()
	cover_graph.name = "TacticalCoverGraph"
	add_child(cover_graph)

	for b: Node3D in placed_boulders:
		cover_graph.add_perimeter_cover_for_object(b.position + Vector3(0.0, 0.16, 0.0), 1.35, TacticalCoverGraph.CoverHeight.HALF_CROUCH, b.name, 0.9)
	for c: Node3D in placed_cliffs:
		cover_graph.add_perimeter_cover_for_object(c.position + Vector3(0.0, 0.45, 0.0), 2.8, TacticalCoverGraph.CoverHeight.FULL_WALL, c.name, 1.0)
	if radar_dish_node != null:
		cover_graph.add_perimeter_cover_for_object(radar_dish_node.position, 1.2, TacticalCoverGraph.CoverHeight.FULL_WALL, radar_dish_node.name, 0.9)
	if field_outpost != null:
		var outpost_center: Vector3 = field_outpost.position + Vector3(0.0, 0.16, 0.0)
		cover_graph.add_cover_node(outpost_center + Vector3(-3.8, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "OutpostWall_W")
		cover_graph.add_cover_node(outpost_center + Vector3(3.8, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "OutpostWall_E")
		cover_graph.add_cover_node(outpost_center + Vector3(0.0, 0.0, -1.6), Vector3(0.0, 0.0, -1.0), TacticalCoverGraph.CoverHeight.HALF_CROUCH, "OutpostInteriorNorthSill")
		cover_graph.add_cover_node(outpost_center + Vector3(-1.8, 0.0, 3.2), Vector3(0.0, 0.0, -1.0), TacticalCoverGraph.CoverHeight.FULL_WALL, "OutpostSouthWall_W")

	if industrial_substation != null:
		cover_graph.add_perimeter_cover_for_object(industrial_substation.position + Vector3(0.0, 0.2, 0.0), 3.1, TacticalCoverGraph.CoverHeight.FULL_WALL, industrial_substation.name, 0.95)
	if nordic_cabin != null:
		cover_graph.add_perimeter_cover_for_object(nordic_cabin.position + Vector3(0.0, 0.2, 0.0), 3.6, TacticalCoverGraph.CoverHeight.FULL_WALL, nordic_cabin.name, 0.95)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"tactical_nav_manager", nav_manager)
		ServiceRegistry.register_service(&"tactical_cover_graph", cover_graph)


func get_player_spawn_transform() -> Transform3D:
	var sy: float = terrain_chunk.sample_height_at(SPAWN_PAD_XZ.x, SPAWN_PAD_XZ.y) if terrain_chunk != null else 0.0
	return Transform3D(Basis.IDENTITY, Vector3(SPAWN_PAD_XZ.x, sy + 0.05, SPAWN_PAD_XZ.y))


func get_outpost_door_approach_pos() -> Vector3:
	var oy: float = terrain_chunk.sample_height_at(OUTPOST_PAD_XZ.x, OUTPOST_PAD_XZ.y) if terrain_chunk != null else 0.0
	return Vector3(OUTPOST_PAD_XZ.x, oy + 0.05, OUTPOST_PAD_XZ.y + 4.8)


func get_outpost_interior_center_pos() -> Vector3:
	var oy: float = terrain_chunk.sample_height_at(OUTPOST_PAD_XZ.x, OUTPOST_PAD_XZ.y) if terrain_chunk != null else 0.0
	return Vector3(OUTPOST_PAD_XZ.x, oy + 0.04, OUTPOST_PAD_XZ.y)


func get_cabin_interior_center_pos() -> Vector3:
	var ky: float = terrain_chunk.sample_height_at(CABIN_PAD_XZ.x, CABIN_PAD_XZ.y) if terrain_chunk != null else 0.0
	return Vector3(CABIN_PAD_XZ.x, ky + 0.08, CABIN_PAD_XZ.y)


func get_cave_overhang_interior_pos() -> Vector3:
	var cy: float = terrain_chunk.sample_height_at(CAVE_PAD_XZ.x, CAVE_PAD_XZ.y) if terrain_chunk != null else 0.0
	return Vector3(CAVE_PAD_XZ.x, cy + 0.05, CAVE_PAD_XZ.y)


func _build_exfil_beacon() -> void:
	if exfil_beacon != null:
		return
	var ex_xz := Vector2(-18.0, -8.0)
	var ey: float = terrain_chunk.sample_height_at(ex_xz.x, ex_xz.y) if terrain_chunk != null else 0.0
	exfil_beacon = Node3D.new()
	exfil_beacon.name = "WestRidgeExfilBeacon"
	exfil_beacon.position = Vector3(ex_xz.x, ey, ex_xz.y)
	exfil_beacon.visible = false
	add_child(exfil_beacon)

	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.24, 4.8, 0.24), 0.10)
	ring_mi.position = Vector3(0.0, 2.4, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.56, 0.14, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.98, 0.54, 0.12)
	mat.emission_energy_multiplier = 2.4
	ring_mi.material_override = mat
	exfil_beacon.add_child(ring_mi)

	exfil_beacon_light = OmniLight3D.new()
	exfil_beacon_light.position = Vector3(0.0, 1.4, 0.0)
	exfil_beacon_light.light_color = Color(1.0, 0.62, 0.18)
	exfil_beacon_light.light_energy = 3.2
	exfil_beacon_light.omni_range = 14.0
	exfil_beacon.add_child(exfil_beacon_light)


func set_exfil_beacon_active(active: bool) -> void:
	if exfil_beacon != null:
		exfil_beacon.visible = active


func _on_mission_state_changed(_mission_id: String, _prev_state: String, new_state: String) -> void:
	set_exfil_beacon_active(new_state == "EXFIL_READY")


func setup_live_garrison(
	mission_spec: MissionSpec = null,
	player_ref: PlayerController = null,
	difficulty_tier: int = DifficultyProfile.Tier.VETERAN
) -> void:
	live_player_ref = player_ref
	var diff_spec: Dictionary = DifficultyProfile.get_spec(difficulty_tier)
	var ai_acuity: float = float(diff_spec.get("ai_acuity", 1.0))
	var wind_mult: float = float(diff_spec.get("wind_scale", 1.0))
	if projectile_manager != null and projectile_manager.solver != null and projectile_manager.solver.wind_field != null:
		var wf: WindField3D = projectile_manager.solver.wind_field
		if mission_spec != null and mission_spec.wind_speed_override_mps > 0.0:
			wf.base_wind_mps = Vector3(mission_spec.wind_speed_override_mps * wind_mult, 0.0, -1.2 * wind_mult)
			wf.gust_amplitude_mps = 1.65 * wind_mult
		else:
			wf.base_wind_mps = Vector3(3.2 * wind_mult, 0.0, -0.6 * wind_mult)
			wf.gust_amplitude_mps = 0.85 * wind_mult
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
	squad_coordinator.name = "BorealGarrisonSquad"
	add_child(squad_coordinator)

	ai_lod_scheduler = AiLodScheduler.new()
	ai_lod_scheduler.register_squad(squad_coordinator)

	if _enemy_ammo_cache == null:
		var wdb := WeaponDatabase.new()
		wdb.load_all()
		_enemy_ammo_cache = wdb.get_ammo("762_match")

	if radar_hit_zone != null and not radar_hit_zone.eliminated.is_connected(_on_radar_disrupted):
		radar_hit_zone.eliminated.connect(_on_radar_disrupted)

	var spawns: Array = mission_spec.squad_spawns if (mission_spec != null and not mission_spec.squad_spawns.is_empty()) else [
		{"npc_id": "outpost_patrol_1", "role": "PATROL", "pos": [-6.5, 0.0, -54.0]},
		{"npc_id": "outpost_radio_1", "role": "RADIO_OPERATOR", "pos": [6.8, 0.0, -58.0]},
		{"npc_id": "hvt_commander", "role": "COUNTER_SNIPER", "pos": [3.2, 0.0, -88.0]},
	]
	for idx: int in range(spawns.size()):
		var sp_dict: Dictionary = spawns[idx]
		var npc_name: String = str(sp_dict.get("npc_id", "garrison_%d" % idx))
		var role_str: String = str(sp_dict.get("role", "PATROL")).to_upper()
		var raw_pos: Array = sp_dict.get("pos", [0.0, 0.0, -56.0])
		var px: float = float(raw_pos[0]) if raw_pos.size() >= 1 else 0.0
		var pz: float = float(raw_pos[2]) if raw_pos.size() >= 3 else -56.0
		if absf(px) < 2.2 and pz > -90.0:
			px = -6.5 if idx == 0 else 4.5
		var py: float = terrain_chunk.sample_height_at(px, pz) if terrain_chunk != null else 0.0

		var agent := TacticalNpcAgent.new()
		agent.npc_id = npc_name
		agent.name = npc_name
		agent.numeric_id = 100 + idx
		agent.position = Vector3(px, py, pz)
		agent.squad_coordinator = squad_coordinator
		agent.combat_pm = projectile_manager
		agent.combat_ammo = _enemy_ammo_cache
		agent.is_counter_sniper_role = (role_str == "COUNTER_SNIPER")
		agent.acuity_scale = ai_acuity
		agent.damage_scale = float(diff_spec.get("ai_damage_scale", 1.0))
		agent.bind_world(nav_manager, cover_graph, terrain_chunk, atmosphere_controller, forensic_traces)
		var wp2 := Vector3(px - 4.0 if px < 0.0 else px + 4.0, terrain_chunk.sample_height_at(px - 4.0 if px < 0.0 else px + 4.0, pz - 4.0) if terrain_chunk != null else 0.0, pz - 4.0)
		agent.patrol_waypoints = [agent.position, wp2]
		add_child(agent)
		if agent.visual_rig != null:
			agent.visual_rig.apply_appearance_variation(idx % 4, (idx + 1) % 4, Color(0.88, 0.90, 0.94) if role_str == "COUNTER_SNIPER" else Color(0.95, 0.96, 1.0))

		var sq_role := SquadCoordinator.Role.PATROL
		if role_str == "RADIO_OPERATOR":
			sq_role = SquadCoordinator.Role.RADIO_OPERATOR
		elif role_str == "COUNTER_SNIPER":
			sq_role = SquadCoordinator.Role.COUNTER_SNIPER
		squad_coordinator.register_member(agent, sq_role, "boreal_garrison")
		ai_lod_scheduler.register_agent(agent)
		garrison_agents.append(agent)

	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"squad_coordinator", squad_coordinator)
		ServiceRegistry.register_service(&"ai_lod_scheduler", ai_lod_scheduler)
	_emit_awareness_summary()


func _on_radar_disrupted(_t_name: String, _zone: String, _hits: int) -> void:
	if squad_coordinator != null:
		squad_coordinator.radio_relay_intact = false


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
