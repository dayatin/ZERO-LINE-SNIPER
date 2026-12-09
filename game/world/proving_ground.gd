class_name ProvingGroundLevel
extends Node3D

## Stage 1.5 Initial Playable Proving Ground Level.
## Uses Visual-QA-approved Blender .glb production assets:
##  - env_watchtower_v1.glb (climbable observation tower)
##  - prop_concrete_barrier_v1.glb (vaultable cover barriers)
##  - prop_range_bench_v1.glb (shooting bench + interactive range floodlight console)
##  - prop_steel_target_v1.glb (distance-staged AR500 steel targets at 100-500m)

const WATCHTOWER_SCENE_PATH := "res://assets/environments/env_watchtower_v1.glb"
const BARRIER_SCENE_PATH := "res://assets/props/prop_concrete_barrier_v1.glb"
const BENCH_SCENE_PATH := "res://assets/props/prop_range_bench_v1.glb"
const TARGET_SCENE_PATH := "res://assets/props/prop_steel_target_v1.glb"
const UTILITY_TRUCK_SCENE_PATH := "res://assets/props/prop_utility_truck_v1.glb"
const SUPPLY_CRATES_SCENE_PATH := "res://assets/props/prop_supply_crates_v1.glb"
const FUEL_DRUM_SCENE_PATH := "res://assets/props/prop_fuel_drum_v1.glb"
const SANDBAG_WALL_SCENE_PATH := "res://assets/props/prop_sandbag_wall_v1.glb"
const AMMO_CASE_SCENE_PATH := "res://assets/props/prop_ammo_case_v1.glb"
const TERRAIN_SPLAT_SHADER_PATH := "res://world/shaders/terrain_biome_splat.gdshader"

var warmup_materials: Array[Material] = []
var watchtower_climb_volume: ClimbableVolume
var floodlight_switch: Interactable
var range_floodlights: Array[SpotLight3D] = []
var placed_barriers: Array[Node3D] = []
var placed_targets: Array[Node3D] = []
var placed_vehicles: Array[Node3D] = []
var placed_story_props: Array[Node3D] = []
var distance_markers: Array[Node3D] = []
var wind_flags: Array[Dictionary] = []
var projectile_manager: ProjectileManager
var impact_vfx_manager: ImpactVfxManager
var acoustic_controller: AcousticBallisticsController
var atmosphere_controller: AtmosphereController = null
var pbr_library: PbrMaterialLibrary = PbrMaterialLibrary.new()
var horizon_vista: HorizonVistaRing = null
var foliage_field: FoliageField = null
var terrain_shader_material: ShaderMaterial = null
var auto_listen_events: bool = true
var target_react_timers: Dictionary = {}
var target_flash_timers: Dictionary = {}
var _floodlights_on: bool = false
var _wind_flag_phase: float = 0.0
var _terrain_noise: FastNoiseLite = null
var range_stats: Dictionary = {
	"shots_fired": 0,
	"target_hits": 0,
	"misses": 0,
	"total_score": 0,
	"best_distance_m": 0.0,
	"accuracy_pct": 0.0,
	"last_target": "",
	"last_zone": "",
}


func _ready() -> void:
	_setup_ballistics_and_wind()
	_build_atmosphere_and_sun()
	_build_range_terrain()
	_spawn_production_assets()
	if auto_listen_events and EventBus != null:
		if not EventBus.weapon_fired.is_connected(_on_range_weapon_fired):
			EventBus.weapon_fired.connect(_on_range_weapon_fired)
		if not EventBus.projectile_impacted.is_connected(_on_range_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_range_projectile_impacted)
		if not EventBus.projectile_missed.is_connected(_on_range_projectile_missed):
			EventBus.projectile_missed.connect(_on_range_projectile_missed)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.weapon_fired.is_connected(_on_range_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_range_weapon_fired)
		if EventBus.projectile_impacted.is_connected(_on_range_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_range_projectile_impacted)
		if EventBus.projectile_missed.is_connected(_on_range_projectile_missed):
			EventBus.projectile_missed.disconnect(_on_range_projectile_missed)


func _setup_ballistics_and_wind() -> void:
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "ProjectileManager"
	# Configure two micro-climate wind corridors downrange: valley funnel (200m) & ridge shear (400m)
	projectile_manager.solver.wind_field.base_wind_mps = Vector3(2.4, 0.0, -0.5)
	projectile_manager.solver.wind_field.add_corridor("ValleyFunnel_200m", Vector3(0.0, 12.0, -200.0), Vector3(60.0, 30.0, 55.0), Vector3(2.8, 0.0, 0.0), 14.0)
	projectile_manager.solver.wind_field.add_corridor("RidgeShear_400m", Vector3(0.0, 16.0, -400.0), Vector3(65.0, 35.0, 60.0), Vector3(-1.8, 0.0, -0.8), 14.0)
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
	var world_env := WorldEnvironment.new()
	world_env.name = "ProvingGroundEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.33, 0.55)
	sky_mat.sky_horizon_color = Color(0.62, 0.70, 0.78)
	sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.14)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.00055
	env.fog_light_color = Color(0.66, 0.73, 0.80)
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "RangeSun"
	sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 450.0
	add_child(sun)

	horizon_vista = HorizonVistaRing.new()
	horizon_vista.name = "RangeHorizonVista"
	horizon_vista.inner_radius_m = 560.0
	horizon_vista.outer_radius_m = 3400.0
	horizon_vista.base_elevation_m = -16.0
	horizon_vista.max_ridge_height_m = 450.0
	horizon_vista.snowline_m = 210.0
	add_child(horizon_vista)
	if horizon_vista.ridge_material != null and not warmup_materials.has(horizon_vista.ridge_material):
		warmup_materials.append(horizon_vista.ridge_material)

	atmosphere_controller = AtmosphereController.new()
	atmosphere_controller.name = "RangeAtmosphereController"
	atmosphere_controller.time_of_day_hours = 10.5
	atmosphere_controller.pbr_library = pbr_library
	add_child(atmosphere_controller)
	atmosphere_controller.bind_world(world_env, sun, projectile_manager.solver, null, horizon_vista)
	for p_mat: Material in atmosphere_controller.collect_materials():
		if not warmup_materials.has(p_mat):
			warmup_materials.append(p_mat)


func sample_range_height_at(wx: float, wz: float) -> float:
	if _terrain_noise == null:
		_terrain_noise = FastNoiseLite.new()
		_terrain_noise.seed = 20262201
		_terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_terrain_noise.frequency = 0.018
		_terrain_noise.fractal_octaves = 4
	# Keep central shooting lane (-16..+16 m, z=+24..-512 m) dead flat at y = 0.0
	var flank_t: float = smoothstep(16.0, 74.0, absf(wx))
	var back_t: float = smoothstep(-512.0, -560.0, wz) if wz < -512.0 else 0.0
	var front_t: float = smoothstep(22.0, 52.0, wz) if wz > 22.0 else 0.0
	var mask: float = clampf(maxf(flank_t, maxf(back_t, front_t)), 0.0, 1.0)
	if mask <= 0.0001:
		return 0.0
	var n01: float = clampf((_terrain_noise.get_noise_2d(wx, wz) + 1.0) * 0.5, 0.0, 1.0)
	var hill: float = pow(n01, 1.25) * 14.5 + 3.2
	return (hill * flank_t) + (back_t * (8.5 + n01 * 5.0)) + (front_t * (4.0 + n01 * 3.0))


func _build_range_terrain() -> void:
	# Contoured 190 m x 660 m shooting valley with Biome-Splat PBR shader + exact trimesh collider
	var ground := StaticBody3D.new()
	ground.name = "RangeTerrain"
	ground.set_meta("ballistic_material", "soil")
	var g_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(190.0, 1.0, 680.0)
	g_col.shape = g_box
	g_col.position = Vector3(0.0, -0.5, -280.0)
	ground.add_child(g_col)

	var nx: int = 54
	var nz: int = 116
	var x_min: float = -95.0
	var x_max: float = 95.0
	var z_max: float = 55.0
	var z_min: float = -605.0
	var stride: int = nx + 1

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize((nz + 1) * stride)
	uvs.resize((nz + 1) * stride)
	for gz: int in range(nz + 1):
		var tz: float = float(gz) / float(nz)
		var wz: float = lerpf(z_max, z_min, tz)
		for gx: int in range(nx + 1):
			var tx: float = float(gx) / float(nx)
			var wx: float = lerpf(x_min, x_max, tx)
			var wy: float = sample_range_height_at(wx, wz)
			var idx: int = gz * stride + gx
			verts[idx] = Vector3(wx, wy, wz)
			uvs[idx] = Vector2(wx * 0.08, wz * 0.08)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(verts.size()):
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])
	for gz: int in range(nz):
		for gx: int in range(nx):
			var i00: int = gz * stride + gx
			var i10: int = i00 + 1
			var i01: int = (gz + 1) * stride + gx
			var i11: int = i01 + 1
			st.add_index(i00); st.add_index(i11); st.add_index(i10)
			st.add_index(i00); st.add_index(i01); st.add_index(i11)
	st.generate_normals()
	var valley_mesh: ArrayMesh = st.commit()

	var g_mesh := MeshInstance3D.new()
	g_mesh.name = "ContouredRangeValley"
	g_mesh.mesh = valley_mesh
	if ResourceLoader.exists(TERRAIN_SPLAT_SHADER_PATH):
		terrain_shader_material = ShaderMaterial.new()
		terrain_shader_material.shader = ResourceLoader.load(TERRAIN_SPLAT_SHADER_PATH) as Shader
		terrain_shader_material.set_shader_parameter("color_ground", Color(0.18, 0.24, 0.14))
		terrain_shader_material.set_shader_parameter("color_rock", Color(0.28, 0.27, 0.25))
		terrain_shader_material.set_shader_parameter("color_peak", Color(0.70, 0.74, 0.78))
		terrain_shader_material.set_shader_parameter("cliff_slope_threshold", 0.86)
		terrain_shader_material.set_shader_parameter("peak_elevation_m", 16.5)
		terrain_shader_material.set_shader_parameter("uv_world_scale", 0.22)
		if pbr_library != null:
			pbr_library.apply_to_terrain_shader(terrain_shader_material, "boreal_alpine")
		g_mesh.material_override = terrain_shader_material
		warmup_materials.append(terrain_shader_material)
		if atmosphere_controller != null:
			atmosphere_controller.register_terrain_material(terrain_shader_material)
	else:
		var ground_mat: Material = pbr_library.get_standard_material("mat_boreal_soil") if pbr_library != null else StandardMaterial3D.new()
		g_mesh.material_override = ground_mat
		warmup_materials.append(ground_mat)
	ground.add_child(g_mesh)

	var valley_col := CollisionShape3D.new()
	valley_col.shape = valley_mesh.create_trimesh_shape()
	ground.add_child(valley_col)

	# Concrete shooting firing pad at player spawn (0, 0, 0)
	var pad_mesh := MeshInstance3D.new()
	pad_mesh.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(14.0, 0.06, 10.0), 0.015, Vector2(4.0, 3.0))
	pad_mesh.position = Vector3(0.0, 0.01, -2.0)
	var pad_mat: Material = pbr_library.get_standard_material("mat_cast_concrete") if pbr_library != null else StandardMaterial3D.new()
	if pbr_library == null:
		(pad_mat as StandardMaterial3D).albedo_color = Color(0.36, 0.36, 0.35)
		(pad_mat as StandardMaterial3D).roughness = 0.88
	pad_mesh.material_override = pad_mat
	warmup_materials.append(pad_mat)
	ground.add_child(pad_mesh)

	# Raised trapezoidal earthen backstop berm behind 500 m targets
	var berm_col := CollisionShape3D.new()
	var berm_shape := BoxShape3D.new()
	berm_shape.size = Vector3(90.0, 6.0, 8.0)
	berm_col.shape = berm_shape
	berm_col.position = Vector3(0.0, 3.0, -522.0)
	ground.add_child(berm_col)

	var berm_mesh := MeshInstance3D.new()
	berm_mesh.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(90.0, 6.0, 8.0), 1.85, Vector2(12.0, 2.0))
	berm_mesh.position = Vector3(0.0, 3.0, -522.0)
	var berm_mat: Material = pbr_library.get_standard_material("mat_wet_mud") if pbr_library != null else StandardMaterial3D.new()
	if pbr_library == null:
		(berm_mat as StandardMaterial3D).albedo_color = Color(0.28, 0.23, 0.17)
		(berm_mat as StandardMaterial3D).roughness = 0.95
	berm_mesh.material_override = berm_mat
	warmup_materials.append(berm_mat)
	ground.add_child(berm_mesh)

	add_child(ground)


func _instantiate_glb(path: String, node_name: String, pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		push_error("ProvingGround: Failed to load production asset: " + path)
		return null
	var inst: Node3D = scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	add_child(inst)
	var mats: Array[Material] = GlbColliderHelper.prepare_asset_instance(inst)
	for m: Material in mats:
		if not (m in warmup_materials):
			warmup_materials.append(m)
	return inst


func _spawn_production_assets() -> void:
	# 1. Shooting Bench + Interactive Floodlight Console at firing line
	var bench: Node3D = _instantiate_glb(BENCH_SCENE_PATH, "ShootingBench", Vector3(1.8, 0.0, -3.0), 0.0)
	if bench != null:
		bench.set_meta("ballistic_material", "wood")
		floodlight_switch = Interactable.new()
		floodlight_switch.name = "RangeFloodlightSwitch"
		floodlight_switch.prompt_label = "Toggle Range Floodlights"
		floodlight_switch.position = Vector3(0.56, 0.90, 0.12)
		var sw_area := Area3D.new()
		var sw_col := CollisionShape3D.new()
		var sw_box := BoxShape3D.new()
		sw_box.size = Vector3(0.55, 0.55, 0.55)
		sw_col.shape = sw_box
		sw_area.add_child(sw_col)
		floodlight_switch.add_child(sw_area)
		floodlight_switch.interacted.connect(_on_floodlights_toggled)
		bench.add_child(floodlight_switch)

	# 2. Climbable Sniper Observation Watchtower on left flank of firing pad
	var tower: Node3D = _instantiate_glb(WATCHTOWER_SCENE_PATH, "ObservationWatchtower", Vector3(-6.2, 0.0, -3.5), 0.0)
	if tower != null:
		if pbr_library != null:
			var tower_map := {
				"MAT_Tower_AgedTimber": pbr_library.get_standard_material("mat_aged_timber"),
				"MAT_Tower_GalvanizedSteel": pbr_library.get_standard_material("mat_brushed_gunmetal"),
				"MAT_Tower_CorrugatedSteel": pbr_library.get_standard_material("mat_brushed_gunmetal"),
				"MAT_Tower_CastConcrete": pbr_library.get_standard_material("mat_cast_concrete"),
			}
			for tm: Material in GlbColliderHelper.apply_pbr_material_map(tower, tower_map, false):
				if not warmup_materials.has(tm):
					warmup_materials.append(tm)
		watchtower_climb_volume = ClimbableVolume.new()
		watchtower_climb_volume.name = "WatchtowerLadderClimb"
		watchtower_climb_volume.position = Vector3(0.68, 0.0, -1.24)
		watchtower_climb_volume.top_y_offset = 2.40
		watchtower_climb_volume.top_dismount_forward_offset = 0.65
		var climb_col := CollisionShape3D.new()
		var climb_box := BoxShape3D.new()
		climb_box.size = Vector3(0.9, 2.5, 0.8)
		climb_col.shape = climb_box
		climb_col.position = Vector3(0.0, 1.25, 0.0)
		watchtower_climb_volume.add_child(climb_col)
		tower.add_child(watchtower_climb_volume)

	# 3. Vaultable Concrete Cover Barriers downrange for tactical cover & vault drills
	var barrier_specs := [
		{"name": "CoverBarrier_NearC", "pos": Vector3(0.0, 0.0, -7.2), "rot": 0.0},
		{"name": "CoverBarrier_NearL", "pos": Vector3(-3.2, 0.0, -9.8), "rot": 18.0},
		{"name": "CoverBarrier_MidR", "pos": Vector3(3.4, 0.0, -12.5), "rot": -15.0},
	]
	for spec: Dictionary in barrier_specs:
		var b: Node3D = _instantiate_glb(BARRIER_SCENE_PATH, spec["name"], spec["pos"], spec["rot"])
		if b != null:
			b.set_meta("ballistic_material", "concrete")
			placed_barriers.append(b)

	# 3b. Staging 4x4 Utility Truck & Firing-Line Storytelling Props
	var truck: Node3D = _instantiate_glb(UTILITY_TRUCK_SCENE_PATH, "RangeUtilityTruck", Vector3(9.4, 0.0, -5.2), -28.0)
	if truck != null:
		truck.set_meta("ballistic_material", "ar500_steel")
		placed_vehicles.append(truck)
	var range_props := [
		{"path": SUPPLY_CRATES_SCENE_PATH, "name": "RangeSupplyCrates", "pos": Vector3(-4.4, 0.0, -4.6), "rot": 14.0, "mat": "wood"},
		{"path": FUEL_DRUM_SCENE_PATH, "name": "RangeFuelDrum", "pos": Vector3(-5.2, 0.0, -5.4), "rot": 0.0, "mat": "ar500_steel"},
		{"path": SANDBAG_WALL_SCENE_PATH, "name": "RangeSandbagParapet", "pos": Vector3(5.6, 0.0, -7.0), "rot": -12.0, "mat": "concrete"},
		{"path": AMMO_CASE_SCENE_PATH, "name": "RangeBenchAmmoCase", "pos": Vector3(1.15, 0.78, -2.95), "rot": 8.0, "mat": "ar500_steel"},
	]
	for rps: Dictionary in range_props:
		var rp: Node3D = _instantiate_glb(str(rps["path"]), str(rps["name"]), rps["pos"], float(rps["rot"]))
		if rp != null:
			rp.set_meta("ballistic_material", str(rps["mat"]))
			placed_story_props.append(rp)

	# 4. Distance-staged AR500 Steel Silhouette Targets (100 m, 200 m, 300 m, 500 m)
	var target_specs := [
		{"name": "SteelTarget_100m", "pos": Vector3(-4.0, 0.0, -100.0)},
		{"name": "SteelTarget_200m", "pos": Vector3(3.5, 0.0, -200.0)},
		{"name": "SteelTarget_300m", "pos": Vector3(0.0, 0.0, -300.0)},
		{"name": "SteelTarget_500m", "pos": Vector3(6.5, 0.0, -500.0)},
	]
	for tspec: Dictionary in target_specs:
		var t: Node3D = _instantiate_glb(TARGET_SCENE_PATH, tspec["name"], tspec["pos"], 0.0)
		if t != null:
			t.set_meta("ballistic_material", "ar500_steel")
			var hz := HitZoneTarget.new()
			hz.name = tspec["name"] + "_HitZone"
			hz.max_health = 10000.0 # Reusable range steel plate
			var tgt_ref: Node3D = t
			hz.damaged.connect(func(zone_name: String, _dmg: float, _arm: bool, _hp: float) -> void:
				trigger_target_reaction(tgt_ref, zone_name)
			)
			t.add_child(hz)
			placed_targets.append(t)
			# Target illumination spotlight controlled by RangeFloodlightSwitch
			var spot := SpotLight3D.new()
			spot.name = tspec["name"] + "_Spot"
			spot.position = tspec["pos"] + Vector3(0.0, 4.2, 4.5)
			spot.rotation_degrees = Vector3(-42.0, 0.0, 0.0)
			spot.spot_range = 14.0
			spot.spot_angle = 32.0
			spot.light_energy = 0.0 # Toggled ON by RangeFloodlightSwitch
			spot.light_color = Color(1.0, 0.94, 0.82)
			add_child(spot)
			range_floodlights.append(spot)

	# 5. Range Distance Marker Boards (100m - 500m) & Live Wind-Reactive Range Flags
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = Color(0.16, 0.19, 0.16)
	sign_mat.roughness = 0.82
	var post_mat: Material = pbr_library.get_standard_material("mat_brushed_gunmetal") if pbr_library != null else sign_mat
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = Color(0.95, 0.34, 0.08)
	flag_mat.roughness = 0.72
	flag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	warmup_materials.append(sign_mat)
	warmup_materials.append(flag_mat)

	for d_m: int in [100, 200, 300, 400, 500]:
		var mk := Node3D.new()
		mk.name = "DistanceMarker_%dm" % d_m
		mk.position = Vector3(-11.5, 0.0, -float(d_m))
		var plate := MeshInstance3D.new()
		plate.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(1.25, 1.45, 0.08), 0.015)
		plate.position = Vector3(0.0, 0.725, 0.0)
		plate.material_override = sign_mat
		mk.add_child(plate)
		var lbl := Label3D.new()
		lbl.text = "%d M" % d_m
		lbl.font_size = 56
		lbl.modulate = Color(0.98, 0.84, 0.28)
		lbl.position = Vector3(0.0, 1.15, 0.05)
		mk.add_child(lbl)
		add_child(mk)
		distance_markers.append(mk)

	for f_dist: float in [100.0, 200.0, 300.0, 400.0]:
		var f_pos := Vector3(11.0, 0.0, -f_dist)
		var fp := Node3D.new()
		fp.name = "RangeWindFlag_%.0fm" % f_dist
		fp.position = f_pos
		var pole := MeshInstance3D.new()
		pole.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.08, 3.6, 0.08), 0.01)
		pole.position = Vector3(0.0, 1.8, 0.0)
		pole.material_override = post_mat
		fp.add_child(pole)

		var pivot := Node3D.new()
		pivot.name = "FlagPivot"
		pivot.position = Vector3(0.0, 3.35, 0.0)
		fp.add_child(pivot)

		var cloth := MeshInstance3D.new()
		cloth.name = "FlagBanner"
		cloth.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(1.45, 0.42, 0.03), 0.008)
		cloth.position = Vector3(0.74, -0.04, 0.0)
		cloth.material_override = flag_mat
		pivot.add_child(cloth)
		add_child(fp)
		wind_flags.append({"root": fp, "pivot": pivot, "cloth": cloth, "world_pos": f_pos})

	# 6. Ecological valley-slope Boreal Pine, Silver Birch & Fallen Log forest flanks (outside |X| < 13.8m firing lanes)
	foliage_field = FoliageField.new()
	foliage_field.name = "RangePerimeterForest"
	foliage_field.wind_field = projectile_manager.solver.wind_field
	foliage_field.custom_height_sampler = Callable(self, "sample_range_height_at")
	var range_excludes: Array[Dictionary] = [
		{"center": Vector2(-6.2, -3.5), "radius": 6.0},
		{"center": Vector2(1.8, -3.0), "radius": 5.0},
		{"center": Vector2(0.0, 0.0), "radius": 10.0},
	]
	foliage_field.populate_forest_groves(null, 38, 26, 6, range_excludes, 82.0, -320.0, 14.0, 14205, 22.0, NAN)
	foliage_field.populate_on_terrain(null, 440, range_excludes, 82.0, 4602, -999.0, 21.0, NAN)
	foliage_field.populate_undergrowth(null, 110, 48, 95, range_excludes, Vector2(999.0, 999.0), 0.0, -999.0, 80.0, -290.0, 12.0, 21.0, NAN, 14260)
	add_child(foliage_field)
	for fm: Material in foliage_field.warmup_materials:
		if not warmup_materials.has(fm):
			warmup_materials.append(fm)


func _on_floodlights_toggled(_actor: Node, new_state: bool) -> void:
	_floodlights_on = new_state
	for spot: SpotLight3D in range_floodlights:
		spot.light_energy = 5.5 if new_state else 0.0


func trigger_target_reaction(tgt: Node3D, zone_name: String = "TORSO") -> void:
	if tgt == null or not is_instance_valid(tgt):
		return
	target_react_timers[tgt.name] = 2.4
	for idx: int in range(placed_targets.size()):
		if placed_targets[idx] == tgt and idx < range_floodlights.size():
			target_flash_timers[idx] = 0.55
			if is_instance_valid(range_floodlights[idx]):
				range_floodlights[idx].light_energy = 14.0
	range_stats["last_target"] = tgt.name
	range_stats["last_zone"] = zone_name


func _process(delta: float) -> void:
	_wind_flag_phase += delta
	if projectile_manager != null and projectile_manager.solver != null and projectile_manager.solver.wind_field != null:
		var wf: WindField3D = projectile_manager.solver.wind_field
		for idx_f: int in range(wind_flags.size()):
			var fentry: Dictionary = wind_flags[idx_f]
			var pivot := fentry.get("pivot", null) as Node3D
			var cloth := fentry.get("cloth", null) as Node3D
			if not is_instance_valid(pivot):
				continue
			var w_vec: Vector3 = wf.sample_wind_at(fentry.get("world_pos", Vector3.ZERO) as Vector3, true)
			var w_spd: float = Vector2(w_vec.x, w_vec.z).length()
			var yaw_target: float = atan2(-w_vec.z, w_vec.x) if w_spd > 0.05 else 0.0
			var flutter: float = sin(_wind_flag_phase * (3.5 + w_spd * 1.4) + float(idx_f) * 1.7) * clampf(w_spd * 0.04, 0.03, 0.24)
			pivot.rotation.y = lerp_angle(pivot.rotation.y, yaw_target + flutter, minf(delta * 8.0, 1.0))
			if is_instance_valid(cloth):
				cloth.rotation.z = lerpf(-0.62, -0.04, clampf(w_spd / 7.5, 0.0, 1.0))

	if not target_react_timers.is_empty():
		var keys: Array = target_react_timers.keys()
		for k: Variant in keys:
			var rem: float = float(target_react_timers[k]) - delta
			var tgt_node: Node3D = null
			for pt: Node3D in placed_targets:
				if is_instance_valid(pt) and pt.name == str(k):
					tgt_node = pt
					break
			if rem <= 0.0:
				target_react_timers.erase(k)
				if tgt_node != null:
					tgt_node.rotation_degrees.x = 0.0
			else:
				target_react_timers[k] = rem
				if tgt_node != null:
					# Snap back on impact then rebound smoothly over 2.4s
					var u: float = rem / 2.4
					var kick_deg: float = -28.0 * sin(clampf(u, 0.0, 1.0) * PI * 0.65)
					tgt_node.rotation_degrees.x = kick_deg

	if not target_flash_timers.is_empty():
		var fkeys: Array = target_flash_timers.keys()
		for fi: Variant in fkeys:
			var idx: int = int(fi)
			var rem_f: float = float(target_flash_timers[fi]) - delta
			if rem_f <= 0.0:
				target_flash_timers.erase(fi)
				if idx >= 0 and idx < range_floodlights.size() and is_instance_valid(range_floodlights[idx]):
					range_floodlights[idx].light_energy = 5.5 if _floodlights_on else 0.0
			else:
				target_flash_timers[fi] = rem_f
				if idx >= 0 and idx < range_floodlights.size() and is_instance_valid(range_floodlights[idx]):
					var base_e: float = 5.5 if _floodlights_on else 0.0
					range_floodlights[idx].light_energy = lerpf(base_e, 14.0, clampf(rem_f / 0.55, 0.0, 1.0))


func _on_range_weapon_fired(_weapon_id: String, _ammo_id: String, _shot_count: int) -> void:
	range_stats["shots_fired"] = int(range_stats["shots_fired"]) + 1
	_recompute_range_accuracy()


func _on_range_projectile_impacted(impact: Dictionary) -> void:
	if bool(impact.get("is_target_hit", false)):
		range_stats["target_hits"] = int(range_stats["target_hits"]) + 1
		range_stats["total_score"] = int(range_stats["total_score"]) + int(impact.get("points", 100))
		var d: float = float(impact.get("distance_m", 0.0))
		range_stats["best_distance_m"] = maxf(float(range_stats["best_distance_m"]), d)
		range_stats["last_target"] = str(impact.get("target_name", impact.get("collider_name", "")))
		var hz: Dictionary = impact.get("hit_zone", {}) as Dictionary
		range_stats["last_zone"] = str(hz.get("zone", "PLATE"))
	else:
		range_stats["misses"] = int(range_stats["misses"]) + 1
	_recompute_range_accuracy()


func _on_range_projectile_missed(_miss_info: Dictionary) -> void:
	range_stats["misses"] = int(range_stats["misses"]) + 1
	_recompute_range_accuracy()


func _recompute_range_accuracy() -> void:
	var sf: int = int(range_stats["shots_fired"])
	var th: int = int(range_stats["target_hits"])
	range_stats["accuracy_pct"] = (float(th) / float(maxi(sf, 1))) * 100.0 if sf > 0 else 0.0
	if EventBus != null:
		EventBus.range_stats_updated.emit(range_stats.duplicate())
