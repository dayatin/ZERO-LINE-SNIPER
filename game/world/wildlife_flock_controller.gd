class_name WildlifeFlockController
extends Node3D

## Reactive Ambient Wildlife Alarm Controller (Stage 4.5 / GDD Boreal Biome).
## Places foraging prop_wildlife_crow_v1.glb flocks and flushes them into ascending
## spiral flight on nearby unsuppressed gunshots or high-noise sprinting footsteps.

const CROW_SCENE_PATH := "res://assets/props/prop_wildlife_crow_v1.glb"

class BirdFlock extends RefCounted:
	var id: String = ""
	var anchor_pos: Vector3 = Vector3.ZERO
	var base_alert_radius_m: float = 16.0
	var startled: bool = false
	var elapsed_flight_s: float = 0.0
	var birds: Array[Node3D] = []
	var home_offsets: Array[Vector3] = []

var flocks: Array[BirdFlock] = []
var warmup_materials: Array[Material] = []
var auto_listen_events: bool = true
var alarm_count: int = 0
var disturbance_source: Node3D = null

var _loaded_crow_scene: PackedScene = null


func _ready() -> void:
	if auto_listen_events and EventBus != null and not EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.connect(_on_weapon_fired)


func _exit_tree() -> void:
	if EventBus != null and EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)


func spawn_flock(flock_id: String, anchor_pos: Vector3, count: int = 4, terrain: TerrainChunkBuilder = null) -> BirdFlock:
	if _loaded_crow_scene == null and ResourceLoader.exists(CROW_SCENE_PATH):
		_loaded_crow_scene = ResourceLoader.load(CROW_SCENE_PATH) as PackedScene

	var f := BirdFlock.new()
	f.id = flock_id
	f.anchor_pos = anchor_pos
	for i: int in range(maxi(count, 1)):
		var ang: float = (float(i) / float(maxi(count, 1))) * TAU
		var rad: float = 1.4 + float(i % 2) * 0.9
		var ox: float = cos(ang) * rad
		var oz: float = sin(ang) * rad
		var wy: float = terrain.sample_height_at(anchor_pos.x + ox, anchor_pos.z + oz) if terrain != null else anchor_pos.y
		var spawn_pos := Vector3(anchor_pos.x + ox, wy + 0.04, anchor_pos.z + oz)

		var bird_node: Node3D
		if _loaded_crow_scene != null:
			bird_node = _loaded_crow_scene.instantiate() as Node3D
			_strip_col_hide_lods(bird_node)
		else:
			bird_node = Node3D.new()
		bird_node.name = "%s_Bird_%d" % [flock_id, i]
		bird_node.position = spawn_pos
		bird_node.rotation.y = ang + PI * 0.5
		add_child(bird_node)
		f.birds.append(bird_node)
		f.home_offsets.append(spawn_pos)

	flocks.append(f)
	return f


func _strip_col_hide_lods(root: Node) -> void:
	for ch: Node in root.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if "COL" in mi.name or "LOD1" in mi.name:
				mi.visible = false
			else:
				for si: int in range(mi.get_surface_override_material_count()):
					var m: Material = mi.mesh.surface_get_material(si) if mi.mesh != null else null
					if m != null and not warmup_materials.has(m):
						warmup_materials.append(m)
		_strip_col_hide_lods(ch)


func check_disturbance(source_pos: Vector3, noise_radius_m: float, cause: String = "footstep") -> int:
	var triggered_now: int = 0
	for f: BirdFlock in flocks:
		if f.startled:
			continue
		if f.anchor_pos.distance_to(source_pos) <= (f.base_alert_radius_m + noise_radius_m):
			f.startled = true
			f.elapsed_flight_s = 0.0
			alarm_count += 1
			triggered_now += 1
			if EventBus != null:
				EventBus.wildlife_alarm_triggered.emit(f.id, f.anchor_pos, cause)
	return triggered_now


func step_flocks(delta_s: float) -> void:
	for f: BirdFlock in flocks:
		if not f.startled:
			continue
		f.elapsed_flight_s += delta_s
		var t: float = f.elapsed_flight_s
		for idx: int in range(f.birds.size()):
			var b: Node3D = f.birds[idx]
			if not is_instance_valid(b):
				continue
			var home: Vector3 = f.home_offsets[idx]
			var orbit_ang: float = t * 1.65 + float(idx) * 1.15
			var radius: float = 2.5 + t * 3.8
			var climb_y: float = minf(t * 4.5, 22.0)
			b.position = Vector3(home.x + cos(orbit_ang) * radius, home.y + climb_y, home.z + sin(orbit_ang) * radius)
			b.rotation.y = -orbit_ang
			b.rotation.z = sin(t * 14.0 + float(idx)) * 0.18


func _physics_process(delta: float) -> void:
	step_flocks(delta)


func _on_weapon_fired(weapon_id: String, ammo_id: String, _shot_count: int) -> void:
	var suppressed: bool = ("subsonic" in ammo_id or "whisper" in weapon_id or "kestrel" in weapon_id)
	var hear_radius_m: float = 24.0 if suppressed else 135.0
	var origin: Vector3 = (
		(disturbance_source.global_position if disturbance_source.is_inside_tree() else disturbance_source.position)
		if is_instance_valid(disturbance_source)
		else (flocks[0].anchor_pos if not flocks.is_empty() else global_position)
	)
	for f: BirdFlock in flocks:
		if not f.startled and f.anchor_pos.distance_to(origin) <= hear_radius_m:
			f.startled = true
			f.elapsed_flight_s = 0.0
			alarm_count += 1
			if EventBus != null:
				EventBus.wildlife_alarm_triggered.emit(f.id, f.anchor_pos, "gunshot:" + weapon_id)
