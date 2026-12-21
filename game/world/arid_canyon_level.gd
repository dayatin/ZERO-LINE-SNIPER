class_name AridCanyonLevel
extends Node3D

## Second Playable Campaign Biome Level — Arid Highland Canyon (Subphase 22.2).
## Houses Operation Glass Watchtower with sun-baked sandstone ridges (480 m sightline),
## swirling canyon crosswind corridors, weathered desert outpost + floodlight grid console,
## soaring canyon raptors, TacticalNpcAgent garrison, AiLodScheduler, and extraction beacon.

const WATCHTOWER_SCENE_PATH := "res://assets/environments/env_arid_watchtower_v1.glb"
const SANDSTONE_CLIFF_SCENE_PATH := "res://assets/environments/env_sandstone_cliff_v1.glb"
const COMPOUND_SCENE_PATH := "res://assets/environments/env_field_outpost_v1.glb"
const BARRIER_SCENE_PATH := "res://assets/props/prop_concrete_barrier_v1.glb"
const BENCH_SCENE_PATH := "res://assets/props/prop_range_bench_v1.glb"
const CRATES_SCENE_PATH := "res://assets/props/prop_supply_crates_v1.glb"
const SANDBAG_WALL_SCENE_PATH := "res://assets/props/prop_sandbag_wall_v1.glb"
const SAND_BOULDER_SCENE_PATH := "res://assets/environments/env_boulder_cluster_v1.glb"
const ARID_SCRUB_SCENE_PATH := "res://assets/props/prop_arid_scrub_v1.glb"

var biome_spec: TerrainBiomeSpec = null
var terrain_chunk: TerrainChunkBuilder = null
var north_mesa_chunk: TerrainChunkBuilder = null
var perimeter_chunks: Array[TerrainChunkBuilder] = []
var horizon_vista: HorizonVistaRing = null
var streaming_controller: WorldLodAndStreamingController = null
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

var watchtower_node: Node3D = null
var compound_node: Node3D = null
var watchtower_climb_volume: ClimbableVolume = null
var floodlight_switch: Interactable = null
var canyon_floodlights: Array[SpotLight3D] = []
var exfil_beacon: MeshInstance3D = null
var exfil_light: OmniLight3D = null
var garrison_agents: Array[TacticalNpcAgent] = []
var placed_barriers: Array[Node3D] = []
var arid_scrub_mm: MultiMeshInstance3D = null
var warmup_materials: Array[Material] = []
var live_player_ref: PlayerController = null

var _enemy_ammo_cache: AmmoSpec = null
var _floodlights_on: bool = true
var _exfil_pulse_phase: float = 0.0
var _exfil_active: bool = false
var _awareness_accum: float = 0.0


func _ready() -> void:
	biome_spec = TerrainBiomeSpec.load_biome("arid_canyon")
	_build_terrain_and_horizon()
	_setup_ballistics_and_wind()
	_build_atmosphere_and_sun()
	_build_outpost_compound_and_boulders()
	_build_desert_foliage_and_raptors()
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


func sample_canyon_height_at(wx: float, wz: float) -> float:
	if wz < -224.0 and north_mesa_chunk != null:
		return north_mesa_chunk.sample_height_at(wx - north_mesa_chunk.world_offset_xz.x, wz - north_mesa_chunk.world_offset_xz.y)
	if terrain_chunk != null:
		return terrain_chunk.sample_height_at(wx - terrain_chunk.world_offset_xz.x, wz - terrain_chunk.world_offset_xz.y)
	return 0.0


func get_player_spawn_transform() -> Transform3D:
	var sy: float = sample_canyon_height_at(0.0, 0.0)
	return Transform3D(Basis.IDENTITY, Vector3(0.0, sy + 0.08, 0.0))


func _build_terrain_and_horizon() -> void:
	terrain_chunk = TerrainChunkBuilder.new()
	terrain_chunk.name = "AridSouthTerrain"
	terrain_chunk.biome_id = "arid_canyon"
	terrain_chunk.chunk_size_m = 256.0
	terrain_chunk.grid_resolution = 85
	terrain_chunk.noise_seed = 20262202
	terrain_chunk.noise_frequency = 0.012
	terrain_chunk.world_offset_xz = Vector2(0.0, -96.0)
	terrain_chunk.position = Vector3(0.0, 0.0, -96.0)
	# Local coords relative to (0, -96): player perch (0, +96), exfil (-12, +98), sunken canyon compound (2, +4) & canyon corridor
	terrain_chunk.add_flat_pad(Vector2(0.0, 96.0), 10.0, 18.0)
	terrain_chunk.add_flat_pad(Vector2(-12.0, 98.0), 7.0, 12.0)
	terrain_chunk.add_water_basin(Vector2(2.0, 4.0), 14.0, 26.0, 4.5)
	terrain_chunk.add_water_basin(Vector2(0.0, -40.0), 14.0, 28.0, 4.0)
	terrain_chunk.add_water_basin(Vector2(0.0, -90.0), 14.0, 28.0, 4.0)
	terrain_chunk.build_chunk(biome_spec)
	add_child(terrain_chunk)
	if terrain_chunk.shader_material != null:
		warmup_materials.append(terrain_chunk.shader_material)

	# Stitched northern canyon ridge chunk covering Z = -224 .. -480 (480 m sightline + 300 m Marksman perch)
	north_mesa_chunk = TerrainChunkBuilder.new()
	north_mesa_chunk.name = "AridNorthMesaTerrain"
	north_mesa_chunk.biome_id = "arid_canyon"
	north_mesa_chunk.chunk_size_m = 256.0
	north_mesa_chunk.grid_resolution = 65
	north_mesa_chunk.noise_seed = 20262202
	north_mesa_chunk.noise_frequency = 0.012
	north_mesa_chunk.world_offset_xz = Vector2(0.0, -352.0)
	north_mesa_chunk.position = Vector3(0.0, 0.0, -352.0)
	north_mesa_chunk.add_flat_pad(Vector2(0.0, 52.0), 9.0, 16.0)
	north_mesa_chunk.build_chunk(biome_spec)
	add_child(north_mesa_chunk)
	perimeter_chunks.append(north_mesa_chunk)
	if north_mesa_chunk.shader_material != null:
		warmup_materials.append(north_mesa_chunk.shader_material)

	horizon_vista = HorizonVistaRing.new()
	horizon_vista.name = "AridHorizonVista"
	horizon_vista.inner_radius_m = 460.0
	horizon_vista.outer_radius_m = 3600.0
	horizon_vista.base_elevation_m = -18.0
	horizon_vista.noise_seed = 20262299
	add_child(horizon_vista)
	horizon_vista.configure_for_biome(biome_spec)
	if horizon_vista.ridge_material != null:
		warmup_materials.append(horizon_vista.ridge_material)

	streaming_controller = WorldLodAndStreamingController.new()
	streaming_controller.name = "AridWorldStreaming"
	add_child(streaming_controller)
	streaming_controller.register_async_chunk("canyon_north_mesa", Vector3(0.0, 0.0, -352.0), 480.0, 560.0, north_mesa_chunk, true)


func _setup_ballistics_and_wind() -> void:
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "ProjectileManager"
	projectile_manager.solver.altitude_m = biome_spec.altitude_m
	projectile_manager.solver.temperature_c = biome_spec.temperature_c
	projectile_manager.solver.humidity_pct = biome_spec.humidity_pct
	projectile_manager.solver.wind_field.base_wind_mps = biome_spec.base_wind_mps

	var draw_y: float = sample_canyon_height_at(0.0, -120.0) + 12.0
	projectile_manager.solver.wind_field.add_corridor(
		"CanyonDraw_120m",
		Vector3(0.0, draw_y, -120.0),
		Vector3(75.0, 35.0, 48.0),
		Vector3(3.2, 0.0, 0.4),
		14.0
	)
	var shear_y: float = sample_canyon_height_at(0.0, -280.0) + 16.0
	projectile_manager.solver.wind_field.add_corridor(
		"RedMesaShear_280m",
		Vector3(0.0, shear_y, -280.0),
		Vector3(85.0, 40.0, 56.0),
		Vector3(-4.2, 0.0, -1.1),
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
	world_environment.name = "AridWorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.34, 0.62)
	sky_mat.sky_horizon_color = Color(0.78, 0.72, 0.60)
	sky_mat.ground_bottom_color = Color(0.24, 0.17, 0.12)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.00045
	env.fog_light_color = Color(0.76, 0.70, 0.58)
	world_environment.environment = env
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "CanyonSun"
	sun_light.rotation_degrees = Vector3(-42.0, 22.0, 0.0)
	sun_light.light_energy = 1.38
	sun_light.light_color = Color(1.0, 0.94, 0.84)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 450.0
	add_child(sun_light)

	atmosphere_controller = AtmosphereController.new()
	atmosphere_controller.name = "AridAtmosphereController"
	atmosphere_controller.time_of_day_hours = 14.0
	atmosphere_controller.pbr_library = pbr_library
	if terrain_chunk != null and terrain_chunk.shader_material != null:
		atmosphere_controller.register_terrain_material(terrain_chunk.shader_material)
	if north_mesa_chunk != null and north_mesa_chunk.shader_material != null:
		atmosphere_controller.register_terrain_material(north_mesa_chunk.shader_material)
	add_child(atmosphere_controller)
	atmosphere_controller.bind_world(world_environment, sun_light, projectile_manager.solver, biome_spec, horizon_vista)
	for p_mat: Material in atmosphere_controller.collect_materials():
		if not warmup_materials.has(p_mat):
			warmup_materials.append(p_mat)
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"atmosphere_controller", atmosphere_controller)


func _instantiate_glb(path: String, node_name: String, wx: float, wz: float, rot_y_deg: float = 0.0) -> Node3D:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = Vector3(wx, sample_canyon_height_at(wx, wz), wz)
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	add_child(inst)
	for m: Material in GlbColliderHelper.prepare_asset_instance(inst):
		if not warmup_materials.has(m):
			warmup_materials.append(m)
	return inst


func _build_outpost_compound_and_boulders() -> void:
	# 1. Insertion Observation Watchtower + Sector Floodlight Switch
	watchtower_node = _instantiate_glb(WATCHTOWER_SCENE_PATH, "GlassWatchtower", -5.8, -6.2, 8.0)
	if watchtower_node != null:
		watchtower_climb_volume = ClimbableVolume.new()
		watchtower_climb_volume.name = "CanyonWatchtowerClimb"
		watchtower_climb_volume.position = Vector3(0.68, 0.0, -1.24)
		watchtower_climb_volume.top_y_offset = 2.40
		watchtower_climb_volume.top_dismount_forward_offset = 0.65
		var cc := CollisionShape3D.new()
		var cb := BoxShape3D.new()
		cb.size = Vector3(0.9, 2.5, 0.8)
		cc.shape = cb
		cc.position = Vector3(0.0, 1.25, 0.0)
		watchtower_climb_volume.add_child(cc)
		watchtower_node.add_child(watchtower_climb_volume)

	# 2. Firing-line bench + Sector Floodlight Grid Switch (matches op_glass_watchtower RangeFloodlightSwitch contract)
	var bench := _instantiate_glb(BENCH_SCENE_PATH, "CanyonOverlookBench", 2.0, -4.0, 0.0)
	if bench != null:
		bench.set_meta("ballistic_material", "wood")
		floodlight_switch = Interactable.new()
		floodlight_switch.name = "RangeFloodlightSwitch"
		floodlight_switch.prompt_label = "Cut Sector Floodlight Grid"
		floodlight_switch.position = Vector3(0.54, 0.90, 0.12)
		var sw_area := Area3D.new()
		var sw_col := CollisionShape3D.new()
		var sw_box := BoxShape3D.new()
		sw_box.size = Vector3(0.65, 0.65, 0.65)
		sw_col.shape = sw_box
		sw_area.add_child(sw_col)
		floodlight_switch.add_child(sw_area)
		floodlight_switch.interacted.connect(_on_floodlights_toggled)
		bench.add_child(floodlight_switch)

	# 3. Weathered Canyon Outpost Compound downrange (-92 m) + Overlook Mesa Cover (300 m)
	compound_node = _instantiate_glb(COMPOUND_SCENE_PATH, "AridOutpostCompound", 2.0, -92.0, 14.0)
	_instantiate_glb(SANDBAG_WALL_SCENE_PATH, "SouthRidgeSandbags", 0.0, -7.8, 0.0)
	_instantiate_glb(CRATES_SCENE_PATH, "SouthSupplyCrates", -3.4, -3.2, -18.0)

	var barrier_coords := [
		Vector3(-4.5, 0.0, -88.0),
		Vector3(6.5, 0.0, -94.0),
		Vector3(-2.5, 0.0, -296.0),
	]
	for i: int in range(barrier_coords.size()):
		var c: Vector3 = barrier_coords[i]
		var bar: Node3D = _instantiate_glb(BARRIER_SCENE_PATH, "CanyonCoverBarrier_%d" % i, c.x, c.z, float(i * 17 - 12))
		if bar != null:
			bar.set_meta("ballistic_material", "concrete")
			placed_barriers.append(bar)

	# Canyon Compound Floodlights toggled by RangeFloodlightSwitch
	for fl_pos: Vector3 in [Vector3(2.0, 8.0, -88.0), Vector3(0.0, 12.0, -296.0)]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(fl_pos.x, sample_canyon_height_at(fl_pos.x, fl_pos.z) + fl_pos.y, fl_pos.z)
		sp.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
		sp.spot_range = 32.0
		sp.light_energy = 5.5
		sp.light_color = Color(1.0, 0.90, 0.72)
		add_child(sp)
		canyon_floodlights.append(sp)

	# 4. Batched Sandstone Canyon Boulders (1 draw call via MultiMeshInstance3D framing flank ridges)
	if ResourceLoader.exists(SAND_BOULDER_SCENE_PATH):
		var b_scene := ResourceLoader.load(SAND_BOULDER_SCENE_PATH) as PackedScene
		var b_mesh: Mesh = _extract_first_lod0_mesh(b_scene)
		if b_mesh != null:
			var b_mat := StandardMaterial3D.new()
			b_mat.albedo_color = Color(0.46, 0.30, 0.19)
			b_mat.roughness = 0.92
			b_mesh.surface_set_material(0, b_mat)
			warmup_materials.append(b_mat)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "SandstoneBouldersMultiMesh"
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = b_mesh
			var rng := RandomNumberGenerator.new()
			rng.seed = 20262277
			var xforms: Array[Transform3D] = []
			for _k: int in range(36):
				var side: float = -1.0 if (rng.randf() < 0.5) else 1.0
				var bx: float = side * rng.randf_range(16.0, 96.0)
				var bz: float = rng.randf_range(-420.0, 8.0)
				var by: float = sample_canyon_height_at(bx, bz)
				var sc: float = rng.randf_range(1.4, 3.8)
				var basis := Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))).scaled(Vector3(sc * 1.2, sc * 0.85, sc))
				xforms.append(Transform3D(basis, Vector3(bx, by - 0.3, bz)))
			mm.instance_count = xforms.size()
			for idx: int in range(xforms.size()):
				mm.set_instance_transform(idx, xforms[idx])
			mmi.multimesh = mm
			add_child(mmi)

	# 4b. Stratified Sandstone Cliff Monoliths framing canyon walls (1 draw call via MultiMeshInstance3D)
	if ResourceLoader.exists(SANDSTONE_CLIFF_SCENE_PATH):
		var c_scene := ResourceLoader.load(SANDSTONE_CLIFF_SCENE_PATH) as PackedScene
		var c_mesh: Mesh = _extract_first_lod0_mesh(c_scene)
		if c_mesh != null:
			for s_i: int in range(c_mesh.get_surface_count()):
				var smat: Material = c_mesh.surface_get_material(s_i)
				if smat != null and not warmup_materials.has(smat):
					warmup_materials.append(smat)
			var c_mmi := MultiMeshInstance3D.new()
			c_mmi.name = "SandstoneCliffsMultiMesh"
			var c_mm := MultiMesh.new()
			c_mm.transform_format = MultiMesh.TRANSFORM_3D
			c_mm.mesh = c_mesh
			var c_rng := RandomNumberGenerator.new()
			c_rng.seed = 20262301
			var c_xforms: Array[Transform3D] = []
			for _k: int in range(22):
				var side: float = -1.0 if (c_rng.randf() < 0.5) else 1.0
				var cx: float = side * c_rng.randf_range(34.0, 96.0)
				var cz: float = c_rng.randf_range(-420.0, 12.0)
				var cy: float = sample_canyon_height_at(cx, cz) - 1.2
				var csc: float = c_rng.randf_range(1.6, 3.2)
				var yaw_rad: float = c_rng.randf_range(-0.45, 0.45) + (0.0 if side > 0.0 else PI)
				var c_basis := Basis(Vector3.UP, yaw_rad).scaled(Vector3(csc * 1.15, csc * 1.25, csc))
				c_xforms.append(Transform3D(c_basis, Vector3(cx, cy, cz)))
			c_mm.instance_count = c_xforms.size()
			for idx_c: int in range(c_xforms.size()):
				c_mm.set_instance_transform(idx_c, c_xforms[idx_c])
			c_mmi.multimesh = c_mm
			add_child(c_mmi)

	# 5. South Timber Trail Extraction Beacon at (-12, y, 2)
	var ex_x: float = -12.0
	var ex_z: float = 2.0
	var ex_y: float = sample_canyon_height_at(ex_x, ex_z)
	exfil_beacon = MeshInstance3D.new()
	exfil_beacon.name = "SouthCanyonExfilBeacon"
	exfil_beacon.position = Vector3(ex_x, ex_y + 1.8, ex_z)
	exfil_beacon.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.46, 3.6, 0.46), 0.14)
	var ex_mat := StandardMaterial3D.new()
	ex_mat.albedo_color = Color(0.22, 0.88, 0.42, 0.45)
	ex_mat.emission_enabled = true
	ex_mat.emission = Color(0.18, 0.95, 0.42)
	ex_mat.emission_energy_multiplier = 1.6
	ex_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	exfil_beacon.material_override = ex_mat
	exfil_beacon.visible = false
	add_child(exfil_beacon)
	exfil_light = OmniLight3D.new()
	exfil_light.position = Vector3(ex_x, ex_y + 2.2, ex_z)
	exfil_light.light_color = Color(0.28, 0.96, 0.48)
	exfil_light.omni_range = 10.0
	exfil_light.visible = false
	add_child(exfil_light)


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
		if n is MeshInstance3D and not ("LOD" in n.name.to_upper() and not "LOD0" in n.name.to_upper()) and not ("COL" in n.name.to_upper()):
			out_m = (n as MeshInstance3D).mesh
			break
	root.free()
	return out_m


func _build_desert_foliage_and_raptors() -> void:
	foliage_field = FoliageField.new()
	foliage_field.name = "AridCanyonScrub"
	foliage_field.wind_field = projectile_manager.solver.wind_field
	foliage_field.custom_height_sampler = Callable(self, "sample_canyon_height_at")
	var pad_excludes: Array[Dictionary] = [
		{"center": Vector2(0.0, 0.0), "radius": 9.0},
		{"center": Vector2(2.0, -92.0), "radius": 11.0},
	]
	foliage_field.populate_on_terrain(null, 260, pad_excludes, 108.0, 22021, -999.0, 12.0, NAN)
	foliage_field.populate_undergrowth(null, 24, 52, 70, pad_excludes, Vector2(999.0, 999.0), 0.0, -999.0, 105.0, -340.0, 14.0, 12.0, NAN, 22029)
	add_child(foliage_field)
	for fm: Material in foliage_field.warmup_materials:
		if not warmup_materials.has(fm):
			warmup_materials.append(fm)

	# Batched woody sagebrush/arid scrub clusters across canyon flats (1 draw call)
	if ResourceLoader.exists(ARID_SCRUB_SCENE_PATH):
		var s_scene := ResourceLoader.load(ARID_SCRUB_SCENE_PATH) as PackedScene
		var s_mesh: Mesh = _extract_first_lod0_mesh(s_scene)
		if s_mesh != null:
			for si: int in range(s_mesh.get_surface_count()):
				var smat: Material = s_mesh.surface_get_material(si)
				if smat != null and not warmup_materials.has(smat):
					warmup_materials.append(smat)
			arid_scrub_mm = MultiMeshInstance3D.new()
			arid_scrub_mm.name = "AridScrubPropsMultiMesh"
			var smm := MultiMesh.new()
			smm.transform_format = MultiMesh.TRANSFORM_3D
			smm.mesh = s_mesh
			var s_rng := RandomNumberGenerator.new()
			s_rng.seed = 30052
			var s_xforms: Array[Transform3D] = []
			for _k: int in range(42):
				var side: float = -1.0 if (s_rng.randf() < 0.5) else 1.0
				var sx: float = side * s_rng.randf_range(8.0, 62.0)
				var sz: float = s_rng.randf_range(-340.0, 6.0)
				var sy: float = sample_canyon_height_at(sx, sz)
				var sc: float = s_rng.randf_range(0.75, 1.55)
				var s_basis := Basis(Vector3.UP, s_rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * sc)
				s_xforms.append(Transform3D(s_basis, Vector3(sx, sy - 0.04, sz)))
			smm.instance_count = s_xforms.size()
			for idx_s: int in range(s_xforms.size()):
				smm.set_instance_transform(idx_s, s_xforms[idx_s])
			arid_scrub_mm.multimesh = smm
			arid_scrub_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(arid_scrub_mm)
			if streaming_controller != null:
				streaming_controller.register_visibility_node(arid_scrub_mm, 210.0, 18.0)

	wildlife_flocks = WildlifeFlockController.new()
	wildlife_flocks.name = "CanyonThermalRaptors"
	add_child(wildlife_flocks)
	var f1 := wildlife_flocks.spawn_flock("canyon_raptors_east", Vector3(26.0, sample_canyon_height_at(26.0, -68.0) + 18.0, -68.0), 4, null)
	if f1 != null:
		f1.base_alert_radius_m = 42.0
	var f2 := wildlife_flocks.spawn_flock("canyon_raptors_mesa", Vector3(-30.0, sample_canyon_height_at(-30.0, -210.0) + 22.0, -210.0), 3, null)
	if f2 != null:
		f2.base_alert_radius_m = 48.0
	for wm: Material in wildlife_flocks.warmup_materials:
		if not warmup_materials.has(wm):
			warmup_materials.append(wm)


func _build_navigation_and_cover() -> void:
	nav_manager = TacticalNavManager.new()
	nav_manager.name = "AridNavManager"
	add_child(nav_manager)
	nav_manager.bake_from_world_root(self, AABB(Vector3(-90.0, -12.0, -210.0), Vector3(180.0, 60.0, 230.0)))

	cover_graph = TacticalCoverGraph.new()
	cover_graph.name = "AridCoverGraph"
	add_child(cover_graph)
	var c_anchors := [
		Vector2(-4.5, -88.0), Vector2(6.5, -94.0), Vector2(2.0, -92.0),
		Vector2(-2.5, -296.0), Vector2(0.0, -300.0), Vector2(0.0, -100.0),
	]
	for idx_c: int in range(c_anchors.size()):
		var anc: Vector2 = c_anchors[idx_c]
		cover_graph.add_cover_node(Vector3(anc.x, sample_canyon_height_at(anc.x, anc.y), anc.y), Vector3(0.0, 0.0, 1.0), TacticalCoverGraph.CoverHeight.HALF_CROUCH, "canyon_%d" % idx_c)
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
			projectile_manager.solver.wind_field.base_wind_mps = Vector3(mission_spec.wind_speed_override_mps * wind_mult, 0.0, 1.0 * wind_mult)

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
	squad_coordinator.name = "AridGarrisonSquad"
	add_child(squad_coordinator)

	ai_lod_scheduler = AiLodScheduler.new()
	ai_lod_scheduler.register_squad(squad_coordinator)

	if _enemy_ammo_cache == null:
		var wdb := WeaponDatabase.new()
		wdb.load_all()
		_enemy_ammo_cache = wdb.get_ammo("762_match")

	var spawns: Array = mission_spec.squad_spawns if (mission_spec != null and not mission_spec.squad_spawns.is_empty()) else [
		{"npc_id": "spotter_watchtower", "role": "PATROL", "pos": [0.0, 0.0, -100.0]},
		{"npc_id": "hvt_marksman", "role": "COUNTER_SNIPER", "pos": [0.0, 0.0, -300.0]},
	]
	for idx: int in range(spawns.size()):
		var sp_d: Dictionary = spawns[idx]
		var npc_id: String = str(sp_d.get("npc_id", "arid_guard_%d" % idx))
		var role_str: String = str(sp_d.get("role", "PATROL")).to_upper()
		var raw_p: Array = sp_d.get("pos", [0.0, 0.0, -100.0])
		var px: float = float(raw_p[0]) if raw_p.size() >= 1 else 0.0
		var pz: float = float(raw_p[2]) if raw_p.size() >= 3 else -100.0
		var py: float = sample_canyon_height_at(px, pz)

		var agent := TacticalNpcAgent.new()
		agent.npc_id = npc_id
		agent.name = npc_id
		agent.numeric_id = 200 + idx
		agent.position = Vector3(px, py, pz)
		agent.squad_coordinator = squad_coordinator
		agent.combat_pm = projectile_manager
		agent.combat_ammo = _enemy_ammo_cache
		agent.is_counter_sniper_role = (role_str == "COUNTER_SNIPER")
		agent.acuity_scale = ai_acuity
		agent.damage_scale = float(diff_spec.get("ai_damage_scale", 1.0))
		agent.bind_world(nav_manager, cover_graph, terrain_chunk, atmosphere_controller, forensic_traces)
		var wp2 := Vector3(px + (5.0 if idx % 2 == 0 else -5.0), sample_canyon_height_at(px + (5.0 if idx % 2 == 0 else -5.0), pz - 4.0), pz - 4.0)
		agent.patrol_waypoints = [agent.position, wp2]
		add_child(agent)
		if agent.visual_rig != null:
			agent.visual_rig.apply_appearance_variation(idx % 4, (idx + 2) % 4, Color(0.84, 0.72, 0.56))

		var sq_role := SquadCoordinator.Role.COUNTER_SNIPER if role_str == "COUNTER_SNIPER" else SquadCoordinator.Role.PATROL
		squad_coordinator.register_member(agent, sq_role, "arid_garrison")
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


func _on_floodlights_toggled(_actor: Node, _new_state: bool) -> void:
	_floodlights_on = not _floodlights_on
	for sp: SpotLight3D in canyon_floodlights:
		if is_instance_valid(sp):
			sp.light_energy = 5.5 if _floodlights_on else 0.0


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
