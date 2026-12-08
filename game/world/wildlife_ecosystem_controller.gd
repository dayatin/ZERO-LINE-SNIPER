class_name WildlifeEcosystemController
extends WildlifeFlockController

## Stage 14.3 Ecological Multi-Species Wildlife Controller.
## Extends WildlifeFlockController with:
##   - Rigged boreal red deer/stag agents (chr_wildlife_deer_v1.glb) playing
##     Idle_Graze, Walk_Forage, Trot_Alert, Alert_Stare, and Flee_Gallop animations.
##   - Time-of-day & weather habitat behavior (clearings at dawn/dusk/fair weather,
##     sheltering under timber canopies during heavy rain or alpine blizzards).
##   - Stance-sensitive human detection & gunshot stampede alerts onto EventBus.
##   - GPU-instanced MultiMesh ambient butterflies & AlpineTarn schooling trout.

const DEER_SCENE_PATH := "res://assets/characters/chr_wildlife_deer_v1.glb"
const INSECT_SCENE_PATH := "res://assets/props/prop_wildlife_insect_v1.glb"
const TROUT_SCENE_PATH := "res://assets/props/prop_wildlife_trout_v1.glb"

enum DeerBehavior { GRAZING, FORAGING_WALK, SHELTERING, ALERT, FLEEING }


class DeerAgent extends RefCounted:
	var id: String = ""
	var node: Node3D = null
	var anim_player: AnimationPlayer = null
	var home_clearing_pos: Vector3 = Vector3.ZERO
	var timber_shelter_pos: Vector3 = Vector3.ZERO
	var roam_target: Vector3 = Vector3.ZERO
	var behavior: int = DeerBehavior.GRAZING
	var state_timer_s: float = 0.0
	var flee_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
	var wander_phase: float = 0.0
	var grazing_radius_m: float = 7.0
	var stampede_emitted: bool = false


var deer_herd: Array[DeerAgent] = []
var insect_multimesh: MultiMeshInstance3D = null
var trout_multimesh: MultiMeshInstance3D = null
var current_weather_id: String = "clear_day"
var current_hour_of_day: float = 11.5
var terrain_ref: TerrainChunkBuilder = null
var world_bounds_extent_m: float = 88.0

var _loaded_deer_scene: PackedScene = null
var _insect_anchors: Array[Vector3] = []
var _trout_center: Vector3 = Vector3(-15.0, 0.0, -24.0)
var _sim_time_s: float = 0.0
var _quality_tier_idx: int = 2


func _ready() -> void:
	super._ready()
	if auto_listen_events and EventBus != null:
		if not EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.connect(_on_weather_changed)
		if not EventBus.time_of_day_changed.is_connected(_on_time_of_day_changed):
			EventBus.time_of_day_changed.connect(_on_time_of_day_changed)
		if not EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
			EventBus.quality_tier_changed.connect(_on_quality_tier_changed)


func _exit_tree() -> void:
	super._exit_tree()
	if EventBus != null:
		if EventBus.weather_changed.is_connected(_on_weather_changed):
			EventBus.weather_changed.disconnect(_on_weather_changed)
		if EventBus.time_of_day_changed.is_connected(_on_time_of_day_changed):
			EventBus.time_of_day_changed.disconnect(_on_time_of_day_changed)
		if EventBus.quality_tier_changed.is_connected(_on_quality_tier_changed):
			EventBus.quality_tier_changed.disconnect(_on_quality_tier_changed)


func spawn_deer(
	deer_id: String,
	clearing_pos: Vector3,
	timber_shelter_pos: Vector3,
	terrain: TerrainChunkBuilder = null,
	heading_deg: float = 25.0
) -> DeerAgent:
	if terrain != null:
		terrain_ref = terrain
	if _loaded_deer_scene == null and ResourceLoader.exists(DEER_SCENE_PATH):
		_loaded_deer_scene = ResourceLoader.load(DEER_SCENE_PATH) as PackedScene

	var wy: float = terrain.sample_height_at(clearing_pos.x, clearing_pos.z) if terrain != null else clearing_pos.y
	var sy: float = terrain.sample_height_at(timber_shelter_pos.x, timber_shelter_pos.z) if terrain != null else timber_shelter_pos.y

	var d := DeerAgent.new()
	d.id = deer_id
	d.home_clearing_pos = Vector3(clearing_pos.x, wy, clearing_pos.z)
	d.timber_shelter_pos = Vector3(timber_shelter_pos.x, sy, timber_shelter_pos.z)
	d.roam_target = d.home_clearing_pos
	d.wander_phase = float(deer_herd.size()) * 2.1

	var d_node: Node3D
	if _loaded_deer_scene != null:
		d_node = _loaded_deer_scene.instantiate() as Node3D
		_strip_col_hide_lods(d_node)
	else:
		d_node = Node3D.new()
	d_node.name = "Deer_" + deer_id
	d_node.position = d.home_clearing_pos
	d_node.rotation.y = deg_to_rad(heading_deg)
	add_child(d_node)
	d.node = d_node
	d.anim_player = _find_animation_player(d_node)
	_play_clip_if_present(d.anim_player, ["Idle_Graze", "Alert_Stare"])
	deer_herd.append(d)
	return d


func spawn_ambient_insects(center_xz: Array[Vector3], count_per_patch: int = 4, terrain: TerrainChunkBuilder = null) -> int:
	if terrain != null:
		terrain_ref = terrain
	if is_instance_valid(insect_multimesh):
		insect_multimesh.queue_free()
	_insect_anchors.clear()
	for anc: Vector3 in center_xz:
		for k: int in range(maxi(count_per_patch, 1)):
			var th: float = (float(k) / float(maxi(count_per_patch, 1))) * TAU + anc.x * 0.17
			var rad: float = 1.6 + float(k % 3) * 1.1
			var ax: float = anc.x + cos(th) * rad
			var az: float = anc.z + sin(th) * rad
			var ay: float = (terrain.sample_height_at(ax, az) if terrain != null else anc.y) + 0.72 + float(k % 3) * 0.25
			_insect_anchors.append(Vector3(ax, ay, az))

	var mesh: Mesh = _extract_first_lod0_mesh(INSECT_SCENE_PATH)
	if mesh == null or _insect_anchors.is_empty():
		return 0
	insect_multimesh = MultiMeshInstance3D.new()
	insect_multimesh.name = "AmbientInsectsMultiMesh"
	insect_multimesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	insect_multimesh.visibility_range_end = 52.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _insect_anchors.size()
	for i: int in range(_insect_anchors.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _insect_anchors[i]))
	insect_multimesh.multimesh = mm
	add_child(insect_multimesh)
	_refresh_insect_visibility()
	return _insect_anchors.size()


func spawn_tarn_trout(tarn_center_pos: Vector3, count: int = 6) -> int:
	_trout_center = tarn_center_pos
	if is_instance_valid(trout_multimesh):
		trout_multimesh.queue_free()
	var mesh: Mesh = _extract_first_lod0_mesh(TROUT_SCENE_PATH)
	if mesh == null or count <= 0:
		return 0
	trout_multimesh = MultiMeshInstance3D.new()
	trout_multimesh.name = "AlpineTarnTroutMultiMesh"
	trout_multimesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trout_multimesh.visibility_range_end = 45.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i: int in range(count):
		var ang: float = (float(i) / float(count)) * TAU
		var rad: float = 1.6 + float(i % 2) * 1.1
		var p := Vector3(tarn_center_pos.x + cos(ang) * rad, tarn_center_pos.y - 0.28, tarn_center_pos.z + sin(ang) * rad)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -ang), p))
	trout_multimesh.multimesh = mm
	add_child(trout_multimesh)
	return count


func _extract_first_lod0_mesh(glb_path: String) -> Mesh:
	if not ResourceLoader.exists(glb_path):
		return null
	var ps: PackedScene = ResourceLoader.load(glb_path) as PackedScene
	if ps == null:
		return null
	var temp: Node = ps.instantiate()
	var found: Mesh = _find_lod0_mesh_recursive(temp)
	var dup: Mesh = found.duplicate() if found != null else null
	if dup != null:
		for si: int in range(dup.get_surface_count()):
			var m: Material = dup.surface_get_material(si)
			if m != null and not warmup_materials.has(m):
				warmup_materials.append(m)
	temp.free()
	return dup


static func _find_lod0_mesh_recursive(node: Node) -> Mesh:
	if node is MeshInstance3D:
		var u: String = node.name.to_upper()
		if "LOD0" in u or not ("LOD1" in u or "LOD2" in u or "COL" in u):
			return (node as MeshInstance3D).mesh
	for c: Node in node.get_children():
		var m: Mesh = _find_lod0_mesh_recursive(c)
		if m != null:
			return m
	return null


func apply_environment_state(weather_id: String, hour_of_day: float) -> void:
	current_weather_id = weather_id
	current_hour_of_day = hour_of_day
	var severe: bool = is_severe_weather(weather_id)
	for d: DeerAgent in deer_herd:
		if d.behavior == DeerBehavior.FLEEING or d.behavior == DeerBehavior.ALERT:
			continue
		if severe:
			d.behavior = DeerBehavior.SHELTERING
			d.roam_target = d.timber_shelter_pos
		elif d.behavior == DeerBehavior.SHELTERING:
			d.behavior = DeerBehavior.FORAGING_WALK
			d.roam_target = d.home_clearing_pos
	_refresh_insect_visibility()


static func is_severe_weather(weather_id: String) -> bool:
	return weather_id == "heavy_rain" or weather_id == "alpine_blizzard"


func _refresh_insect_visibility() -> void:
	if is_instance_valid(insect_multimesh):
		var daylight_calm: bool = not is_severe_weather(current_weather_id) and current_hour_of_day >= 6.5 and current_hour_of_day <= 20.5
		insect_multimesh.visible = daylight_calm and _quality_tier_idx < 4


func apply_quality_tier(tier_idx: int) -> void:
	_quality_tier_idx = tier_idx
	_refresh_insect_visibility()
	if is_instance_valid(trout_multimesh):
		trout_multimesh.visible = tier_idx < 4


func _on_weather_changed(new_weather: String, _visibility_factor: float = 1.0, _wind_multiplier: float = 1.0) -> void:
	apply_environment_state(new_weather, current_hour_of_day)


func _on_time_of_day_changed(new_hour: float, _phase_name: String = "", _solar_elevation_deg: float = 0.0) -> void:
	apply_environment_state(current_weather_id, new_hour)


func _on_quality_tier_changed(new_tier: int, _name: String, _scale: float) -> void:
	apply_quality_tier(new_tier)


func _on_weapon_fired(weapon_id: String, ammo_id: String, shot_count: int) -> void:
	super._on_weapon_fired(weapon_id, ammo_id, shot_count)
	var suppressed: bool = ("subsonic" in ammo_id or "whisper" in weapon_id or "kestrel" in weapon_id)
	var hear_radius_m: float = 30.0 if suppressed else 165.0
	var origin: Vector3 = (
		(disturbance_source.global_position if disturbance_source.is_inside_tree() else disturbance_source.position)
		if is_instance_valid(disturbance_source)
		else Vector3.ZERO
	)
	for d: DeerAgent in deer_herd:
		if is_instance_valid(d.node) and d.node.position.distance_to(origin) <= hear_radius_m:
			_trigger_deer_flee(d, origin, "gunshot:" + weapon_id)


func _trigger_deer_flee(d: DeerAgent, threat_pos: Vector3, cause: String) -> void:
	d.behavior = DeerBehavior.FLEEING
	d.state_timer_s = 6.5
	var away := Vector3(d.node.position.x - threat_pos.x, 0.0, d.node.position.z - threat_pos.z)
	if away.length_squared() < 0.01:
		away = Vector3(1.0, 0.0, 0.4)
	d.flee_dir = away.normalized()
	_play_clip_if_present(d.anim_player, ["Flee_Gallop", "Trot_Alert"], 1.15)
	if not d.stampede_emitted:
		d.stampede_emitted = true
		alarm_count += 1
		if EventBus != null:
			EventBus.wildlife_alarm_triggered.emit("Deer_" + d.id, d.node.position, cause)


func step_ecosystem(delta_s: float, viewer_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0), viewer_stance: int = 0) -> void:
	super.step_flocks(delta_s)
	_sim_time_s += delta_s

	var flush_dist: float = 15.0 if viewer_stance == PlayerController.Stance.STANDING else (9.0 if viewer_stance == PlayerController.Stance.CROUCHING else 5.0)
	var alert_dist: float = 26.0 if viewer_stance == PlayerController.Stance.STANDING else (15.0 if viewer_stance == PlayerController.Stance.CROUCHING else 8.0)

	for d: DeerAgent in deer_herd:
		if not is_instance_valid(d.node):
			continue
		var pos: Vector3 = d.node.position
		var viewer_dist: float = Vector2(pos.x, pos.z).distance_to(Vector2(viewer_pos.x, viewer_pos.z))
		if d.behavior != DeerBehavior.FLEEING:
			if viewer_dist <= flush_dist:
				_trigger_deer_flee(d, viewer_pos, "deer_human_flush")
			elif viewer_dist <= alert_dist:
				d.behavior = DeerBehavior.ALERT
				d.state_timer_s = 2.5
				var look_dir := Vector3(viewer_pos.x - pos.x, 0.0, viewer_pos.z - pos.z)
				if look_dir.length_squared() > 0.01:
					d.node.rotation.y = atan2(-look_dir.x, -look_dir.z)
				_play_clip_if_present(d.anim_player, ["Alert_Stare"], 1.0)
				continue

		if d.behavior == DeerBehavior.FLEEING:
			d.state_timer_s -= delta_s
			var step_v: Vector3 = d.flee_dir * 8.8 * delta_s
			pos.x = clampf(pos.x + step_v.x, -world_bounds_extent_m, world_bounds_extent_m)
			pos.z = clampf(pos.z + step_v.z, -world_bounds_extent_m, world_bounds_extent_m)
			pos.y = terrain_ref.sample_height_at(pos.x, pos.z) if terrain_ref != null else pos.y
			d.node.position = pos
			d.node.rotation.y = atan2(-d.flee_dir.x, -d.flee_dir.z)
			if d.state_timer_s <= 0.0:
				d.stampede_emitted = false
				d.behavior = DeerBehavior.SHELTERING if is_severe_weather(current_weather_id) else DeerBehavior.ALERT
				_play_clip_if_present(d.anim_player, ["Alert_Stare", "Walk_Forage"], 1.0)
		elif d.behavior == DeerBehavior.SHELTERING or d.behavior == DeerBehavior.FORAGING_WALK:
			var speed: float = 3.2 if d.behavior == DeerBehavior.SHELTERING else 1.15
			var to_tgt := Vector3(d.roam_target.x - pos.x, 0.0, d.roam_target.z - pos.z)
			if to_tgt.length() > 0.85:
				var dir: Vector3 = to_tgt.normalized()
				pos.x += dir.x * speed * delta_s
				pos.z += dir.z * speed * delta_s
				pos.y = terrain_ref.sample_height_at(pos.x, pos.z) if terrain_ref != null else pos.y
				d.node.position = pos
				d.node.rotation.y = atan2(-dir.x, -dir.z)
				_play_clip_if_present(d.anim_player, ["Trot_Alert"] if d.behavior == DeerBehavior.SHELTERING else ["Walk_Forage"])
			else:
				if d.behavior == DeerBehavior.SHELTERING:
					_play_clip_if_present(d.anim_player, ["Alert_Stare", "Idle_Graze"], 0.65)
				else:
					d.behavior = DeerBehavior.GRAZING
					d.state_timer_s = 4.5
					_play_clip_if_present(d.anim_player, ["Idle_Graze"])
		elif d.behavior == DeerBehavior.ALERT:
			d.state_timer_s -= delta_s
			if d.state_timer_s <= 0.0:
				d.behavior = DeerBehavior.SHELTERING if is_severe_weather(current_weather_id) else DeerBehavior.GRAZING
				_play_clip_if_present(d.anim_player, ["Idle_Graze"])
		else:
			d.state_timer_s -= delta_s
			_play_clip_if_present(d.anim_player, ["Idle_Graze"])
			if d.state_timer_s <= 0.0 and not is_severe_weather(current_weather_id):
				d.wander_phase += 1.37
				var rx: float = d.home_clearing_pos.x + cos(d.wander_phase) * (d.grazing_radius_m * 0.65)
				var rz: float = d.home_clearing_pos.z + sin(d.wander_phase * 0.83) * (d.grazing_radius_m * 0.65)
				d.roam_target = Vector3(rx, d.home_clearing_pos.y, rz)
				d.behavior = DeerBehavior.FORAGING_WALK

	if is_instance_valid(insect_multimesh) and insect_multimesh.visible and insect_multimesh.multimesh != null:
		var imm: MultiMesh = insect_multimesh.multimesh
		for ii: int in range(mini(imm.instance_count, _insect_anchors.size())):
			var base: Vector3 = _insect_anchors[ii]
			var ph: float = _sim_time_s * 2.4 + float(ii) * 1.25
			var ipos := Vector3(base.x + cos(ph) * 0.55, base.y + sin(ph * 2.2) * 0.22, base.z + sin(ph * 1.4) * 0.55)
			var flap_s: float = 0.72 + 0.35 * sin(_sim_time_s * 26.0 + float(ii))
			imm.set_instance_transform(ii, Transform3D(Basis(Vector3.UP, -ph).scaled(Vector3(flap_s, 1.0, 1.0)), ipos))

	if is_instance_valid(trout_multimesh) and trout_multimesh.visible and trout_multimesh.multimesh != null:
		var tmm: MultiMesh = trout_multimesh.multimesh
		for ti: int in range(tmm.instance_count):
			var spd: float = 0.45 + float(ti % 3) * 0.14
			var ang: float = _sim_time_s * spd + float(ti) * 1.05
			var rad: float = 1.6 + float(ti % 2) * 1.15 + 0.25 * sin(_sim_time_s * 0.7 + float(ti))
			var tp := Vector3(_trout_center.x + cos(ang) * rad, _trout_center.y - 0.24 - float(ti % 2) * 0.10, _trout_center.z + sin(ang) * rad)
			tmm.set_instance_transform(ti, Transform3D(Basis(Vector3.UP, -ang), tp))


func _physics_process(delta: float) -> void:
	var vpos := Vector3(9999.0, 0.0, 9999.0)
	var vstance: int = 0
	if is_instance_valid(disturbance_source):
		vpos = disturbance_source.global_position if disturbance_source.is_inside_tree() else disturbance_source.position
		if disturbance_source is PlayerController:
			vstance = (disturbance_source as PlayerController).stance
	step_ecosystem(delta, vpos, vstance)
