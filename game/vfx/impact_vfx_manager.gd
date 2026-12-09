class_name ImpactVfxManager
extends Node3D

## Pooled Surface-Aware Ballistic Impact & Muzzle VFX Manager (Stage 2.6).
## Routes surface materials (steel sparks, concrete dust, wood splinters, soil plume,
## glass shards) to pooled CPUParticles3D bursts with zero runtime shader hitches.

const SURFACE_PRESET_MAP := {
	"ar500_steel": "metal_sparks",
	"armor_plate": "metal_sparks",
	"metal": "metal_sparks",
	"concrete": "concrete_dust",
	"stone": "concrete_dust",
	"brick": "concrete_dust",
	"wood": "wood_splinters",
	"soil": "soil_plume",
	"dirt": "soil_plume",
	"sand": "soil_plume",
	"snow": "snow_puff",
	"glass": "glass_shards",
	"water": "water_splash",
	"flesh": "soil_plume",
}

const PRESET_CONFIGS := {
	"metal_sparks": {
		"color": Color(1.0, 0.72, 0.25, 1.0),
		"emission": Color(1.0, 0.62, 0.15),
		"emission_energy": 3.4,
		"unshaded": true,
		"amount": 18,
		"lifetime": 0.42,
		"vel_min": 7.0,
		"vel_max": 16.0,
		"spread_deg": 42.0,
		"gravity": Vector3(0.0, -11.0, 0.0),
		"scale": 0.45,
	},
	"concrete_dust": {
		"color": Color(0.76, 0.75, 0.72, 0.88),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 16,
		"lifetime": 0.75,
		"vel_min": 2.4,
		"vel_max": 7.5,
		"spread_deg": 38.0,
		"gravity": Vector3(0.0, -3.5, 0.0),
		"scale": 1.35,
	},
	"wood_splinters": {
		"color": Color(0.58, 0.42, 0.24, 1.0),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 14,
		"lifetime": 0.55,
		"vel_min": 3.8,
		"vel_max": 10.5,
		"spread_deg": 40.0,
		"gravity": Vector3(0.0, -9.8, 0.0),
		"scale": 0.85,
	},
	"soil_plume": {
		"color": Color(0.34, 0.27, 0.19, 0.92),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 18,
		"lifetime": 0.82,
		"vel_min": 3.0,
		"vel_max": 9.0,
		"spread_deg": 32.0,
		"gravity": Vector3(0.0, -7.8, 0.0),
		"scale": 1.45,
	},
	"glass_shards": {
		"color": Color(0.82, 0.94, 0.98, 0.85),
		"emission": Color(0.35, 0.48, 0.55),
		"emission_energy": 0.6,
		"unshaded": true,
		"amount": 14,
		"lifetime": 0.48,
		"vel_min": 4.5,
		"vel_max": 12.0,
		"spread_deg": 48.0,
		"gravity": Vector3(0.0, -9.8, 0.0),
		"scale": 0.65,
	},
	"snow_puff": {
		"color": Color(0.92, 0.96, 1.0, 0.88),
		"emission": Color(0.22, 0.28, 0.34),
		"emission_energy": 0.15,
		"unshaded": false,
		"amount": 20,
		"lifetime": 0.95,
		"vel_min": 2.2,
		"vel_max": 6.8,
		"spread_deg": 48.0,
		"gravity": Vector3(0.0, -2.1, 0.0),
		"scale": 1.40,
		"wind_sensitive": true,
	},
	"masonry_chips": {
		"color": Color(0.56, 0.54, 0.50, 1.0),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 10,
		"lifetime": 0.52,
		"vel_min": 4.2,
		"vel_max": 11.0,
		"spread_deg": 52.0,
		"gravity": Vector3(0.0, -14.5, 0.0),
		"scale": 0.55,
	},
	"wood_chips": {
		"color": Color(0.46, 0.31, 0.16, 1.0),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 10,
		"lifetime": 0.48,
		"vel_min": 4.0,
		"vel_max": 9.8,
		"spread_deg": 48.0,
		"gravity": Vector3(0.0, -12.8, 0.0),
		"scale": 0.52,
	},
	"water_splash": {
		"color": Color(0.82, 0.92, 0.98, 0.78),
		"emission": Color(0.18, 0.28, 0.34),
		"emission_energy": 0.25,
		"unshaded": false,
		"amount": 22,
		"lifetime": 0.65,
		"vel_min": 4.0,
		"vel_max": 11.5,
		"spread_deg": 28.0,
		"gravity": Vector3(0.0, -11.0, 0.0),
		"scale": 1.30,
	},
	"muzzle_suppressed": {
		"color": Color(0.52, 0.54, 0.56, 0.45),
		"emission": Color(0.75, 0.48, 0.18),
		"emission_energy": 0.4,
		"unshaded": false,
		"amount": 8,
		"lifetime": 0.28,
		"vel_min": 2.5,
		"vel_max": 6.0,
		"spread_deg": 24.0,
		"gravity": Vector3(0.0, 0.6, 0.0),
		"scale": 0.75,
	},
	"muzzle_unsuppressed": {
		"color": Color(1.0, 0.78, 0.36, 0.95),
		"emission": Color(1.0, 0.65, 0.20),
		"emission_energy": 4.2,
		"unshaded": true,
		"amount": 14,
		"lifetime": 0.22,
		"vel_min": 5.5,
		"vel_max": 13.0,
		"spread_deg": 32.0,
		"gravity": Vector3(0.0, 0.4, 0.0),
		"scale": 1.0,
	},
	"signal_flare_ember": {
		"color": Color(1.0, 0.28, 0.14, 0.96),
		"emission": Color(1.0, 0.32, 0.12),
		"emission_energy": 4.8,
		"unshaded": true,
		"amount": 20,
		"lifetime": 1.15,
		"vel_min": 4.5,
		"vel_max": 9.5,
		"spread_deg": 28.0,
		"gravity": Vector3(0.0, -2.6, 0.0),
		"scale": 0.9,
	},
	"radar_sabotage_arc": {
		"color": Color(0.55, 0.85, 1.0, 1.0),
		"emission": Color(0.45, 0.80, 1.0),
		"emission_energy": 5.2,
		"unshaded": true,
		"amount": 24,
		"lifetime": 0.55,
		"vel_min": 6.5,
		"vel_max": 18.0,
		"spread_deg": 65.0,
		"gravity": Vector3(0.0, -9.8, 0.0),
		"scale": 0.75,
	},
	"dust_shockwave": {
		"color": Color(0.68, 0.69, 0.70, 0.82),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"unshaded": false,
		"amount": 22,
		"lifetime": 1.05,
		"vel_min": 5.0,
		"vel_max": 12.5,
		"spread_deg": 82.0,
		"gravity": Vector3(0.0, -1.8, 0.0),
		"scale": 1.85,
	},
}

class VfxSlot extends RefCounted:
	var particles: CPUParticles3D = null
	var debris_particles: CPUParticles3D = null
	var remaining_s: float = 0.0
	var preset: String = ""
	var debris_preset: String = ""

var pool_manager: PoolManager = PoolManager.new()
var active_slots: Array[VfxSlot] = []
var total_vfx_spawned: int = 0
var total_casings_ejected: int = 0
var current_wind_mps: Vector3 = Vector3(2.8, 0.0, -0.8)
var last_vfx_info: Dictionary = {}
var last_casing_info: Dictionary = {}

var _quad_mesh: ArrayMesh
var _casing_mesh: ArrayMesh
var _casing_mat: StandardMaterial3D = null
var _preset_materials: Dictionary = {} # preset_id -> StandardMaterial3D
var _all_particles: Array[CPUParticles3D] = []


func _ready() -> void:
	_ensure_pool()
	if EventBus != null and not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
		EventBus.projectile_impacted.connect(_on_projectile_impacted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_owned_nodes()


func _exit_tree() -> void:
	if EventBus != null and EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
		EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
	_cleanup_owned_nodes()


func _cleanup_owned_nodes() -> void:
	for slot: VfxSlot in active_slots:
		if slot.particles != null and is_instance_valid(slot.particles) and slot.particles.get_parent() == null:
			slot.particles.free()
		if slot.debris_particles != null and is_instance_valid(slot.debris_particles) and slot.debris_particles.get_parent() == null:
			slot.debris_particles.free()
	active_slots.clear()
	for p: CPUParticles3D in _all_particles:
		if is_instance_valid(p) and p.get_parent() == null:
			p.free()
	_all_particles.clear()


func _ensure_pool() -> void:
	if _quad_mesh != null:
		return
	_quad_mesh = ProceduralMeshLibrary.create_particle_sprite_mesh(Vector2(0.075, 0.075), false)
	_casing_mesh = ProceduralMeshLibrary.create_cartridge_casing_mesh(1.15)
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color(0.78, 0.60, 0.24)
	_casing_mat.metallic = 0.88
	_casing_mat.roughness = 0.24

	for pid: String in PRESET_CONFIGS.keys():
		var cfg: Dictionary = PRESET_CONFIGS[pid]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cfg["color"]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		if bool(cfg.get("unshaded", false)):
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var em_energy: float = float(cfg.get("emission_energy", 0.0))
		if em_energy > 0.01:
			mat.emission_enabled = true
			mat.emission = cfg["emission"]
			mat.emission_energy_multiplier = em_energy
		_preset_materials[pid] = mat

	pool_manager.register_pool(&"vfx_bursts", func() -> VfxSlot:
		var slot := VfxSlot.new()
		var cp := CPUParticles3D.new()
		cp.one_shot = true
		cp.explosiveness = 0.92
		cp.emitting = false
		cp.visible = false
		cp.mesh = _quad_mesh
		slot.particles = cp
		_all_particles.append(cp)

		var dp := CPUParticles3D.new()
		dp.one_shot = true
		dp.explosiveness = 0.95
		dp.emitting = false
		dp.visible = false
		dp.mesh = _quad_mesh
		slot.debris_particles = dp
		_all_particles.append(dp)
		return slot
	, 12, 56)

	pool_manager.register_pool(&"vfx_casings", func() -> VfxSlot:
		var slot := VfxSlot.new()
		var cp := CPUParticles3D.new()
		cp.one_shot = true
		cp.explosiveness = 1.0
		cp.emitting = false
		cp.visible = false
		cp.amount = 1
		cp.lifetime = 0.72
		cp.mesh = _casing_mesh
		cp.material_override = _casing_mat
		cp.particle_flag_align_y = false
		cp.angular_velocity_min = 320.0
		cp.angular_velocity_max = 680.0
		slot.particles = cp
		_all_particles.append(cp)
		return slot
	, 6, 20)


func set_wind_velocity(wind_mps: Vector3) -> void:
	current_wind_mps = wind_mps


func collect_materials() -> Array[Material]:
	_ensure_pool()
	var mats: Array[Material] = []
	for pid: String in _preset_materials.keys():
		var m := _preset_materials[pid] as Material
		if m != null:
			mats.append(m)
	if _casing_mat != null:
		mats.append(_casing_mat)
	return mats


static func resolve_preset_for_surface(surface_material: String) -> String:
	var key: String = surface_material.to_lower()
	return str(SURFACE_PRESET_MAP.get(key, "concrete_dust"))


func _on_projectile_impacted(impact: Dictionary) -> void:
	spawn_impact_vfx(impact)


func spawn_impact_vfx(impact: Dictionary) -> Dictionary:
	_ensure_pool()
	var surf: String = str(impact.get("surface_material", "concrete"))
	var outcome: String = str(impact.get("outcome", "STOP"))
	var hit_pos: Vector3 = impact.get("hit_pos", Vector3.ZERO)
	var hit_norm: Vector3 = impact.get("hit_normal", Vector3.UP)
	if hit_norm.length_squared() < 0.001:
		hit_norm = Vector3.UP
	var preset: String = resolve_preset_for_surface(surf)
	var debris_pid: String = ""
	if surf.to_lower() in ["concrete", "brick", "stone"]:
		debris_pid = "masonry_chips"
	elif surf.to_lower() == "wood":
		debris_pid = "wood_chips"
	_trigger_burst(preset, hit_pos, hit_norm.normalized(), 1.0, debris_pid)

	total_vfx_spawned += 1
	last_vfx_info = {
		"surface_material": surf,
		"vfx_preset": preset,
		"outcome": outcome,
		"hit_pos": hit_pos,
		"active_slots": active_slots.size(),
	}
	if EventBus != null:
		EventBus.impact_vfx_spawned.emit(surf, outcome, hit_pos)
	return last_vfx_info.duplicate()


func spawn_muzzle_flash(origin: Vector3, forward_dir: Vector3, suppressed: bool) -> Dictionary:
	_ensure_pool()
	var preset: String = "muzzle_suppressed" if suppressed else "muzzle_unsuppressed"
	var dir: Vector3 = forward_dir.normalized() if forward_dir.length_squared() > 0.001 else Vector3.FORWARD
	_trigger_burst(preset, origin, dir, 0.65 if suppressed else 1.0)
	total_vfx_spawned += 1
	last_vfx_info = {
		"surface_material": "muzzle",
		"vfx_preset": preset,
		"outcome": "MUZZLE",
		"hit_pos": origin,
		"active_slots": active_slots.size(),
	}
	return last_vfx_info.duplicate()


func spawn_cinematic_vfx(preset_id: String, pos: Vector3, dir: Vector3 = Vector3.UP, energy_scale: float = 1.0) -> Dictionary:
	_ensure_pool()
	var resolved_preset: String = preset_id if PRESET_CONFIGS.has(preset_id) else "concrete_dust"
	var norm_dir: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3.UP
	_trigger_burst(resolved_preset, pos, norm_dir, maxf(energy_scale, 0.25))
	total_vfx_spawned += 1
	last_vfx_info = {
		"surface_material": "cinematic",
		"vfx_preset": resolved_preset,
		"outcome": "CUTSCENE_VFX",
		"hit_pos": pos,
		"active_slots": active_slots.size(),
	}
	return last_vfx_info.duplicate()


func _trigger_burst(preset: String, pos: Vector3, dir: Vector3, energy_scale: float, debris_pid: String = "") -> void:
	var slot: VfxSlot = pool_manager.acquire(&"vfx_bursts") as VfxSlot
	if slot == null or slot.particles == null:
		return
	var cfg: Dictionary = PRESET_CONFIGS.get(preset, PRESET_CONFIGS["concrete_dust"])
	var cp: CPUParticles3D = slot.particles
	if cp.get_parent() == null and is_inside_tree():
		add_child(cp)

	cp.position = pos
	cp.material_override = _preset_materials.get(preset, null)
	cp.amount = int(cfg["amount"])
	cp.lifetime = float(cfg["lifetime"])
	cp.direction = dir
	cp.spread = float(cfg["spread_deg"])
	var is_aerosol: bool = bool(cfg.get("wind_sensitive", false)) or (preset in ["concrete_dust", "soil_plume", "snow_puff", "dust_shockwave", "muzzle_suppressed"])
	var wind_accel: Vector3 = current_wind_mps * 0.65 if is_aerosol else Vector3.ZERO
	cp.gravity = (cfg["gravity"] as Vector3) + wind_accel
	cp.initial_velocity_min = float(cfg["vel_min"]) * energy_scale
	cp.initial_velocity_max = float(cfg["vel_max"]) * energy_scale
	cp.scale_amount_min = float(cfg["scale"]) * 0.65
	cp.scale_amount_max = float(cfg["scale"]) * 1.25
	cp.visible = true
	if cp.is_inside_tree():
		cp.restart()
		cp.emitting = true

	slot.debris_preset = debris_pid
	if slot.debris_particles != null:
		var dp: CPUParticles3D = slot.debris_particles
		if not debris_pid.is_empty() and PRESET_CONFIGS.has(debris_pid):
			var dcfg: Dictionary = PRESET_CONFIGS[debris_pid]
			if dp.get_parent() == null and is_inside_tree():
				add_child(dp)
			dp.position = pos
			dp.material_override = _preset_materials.get(debris_pid, null)
			dp.amount = int(dcfg["amount"])
			dp.lifetime = float(dcfg["lifetime"])
			dp.direction = dir
			dp.spread = float(dcfg["spread_deg"])
			dp.gravity = dcfg["gravity"]
			dp.initial_velocity_min = float(dcfg["vel_min"]) * energy_scale
			dp.initial_velocity_max = float(dcfg["vel_max"]) * energy_scale
			dp.scale_amount_min = float(dcfg["scale"]) * 0.65
			dp.scale_amount_max = float(dcfg["scale"]) * 1.25
			dp.visible = true
			if dp.is_inside_tree():
				dp.restart()
				dp.emitting = true
		else:
			dp.emitting = false
			dp.visible = false

	slot.preset = preset
	slot.remaining_s = float(cfg["lifetime"]) + 0.12
	active_slots.append(slot)


func spawn_casing_ejection_arc(
	origin: Vector3,
	right_dir: Vector3,
	up_dir: Vector3 = Vector3.UP,
	forward_dir: Vector3 = Vector3.FORWARD
) -> Dictionary:
	_ensure_pool()
	var slot: VfxSlot = pool_manager.acquire(&"vfx_casings") as VfxSlot
	if slot == null or slot.particles == null:
		return {}
	var cp: CPUParticles3D = slot.particles
	if cp.get_parent() == null and is_inside_tree():
		add_child(cp)

	var eject_dir: Vector3 = (right_dir * 0.78 + up_dir * 0.56 - forward_dir * 0.24).normalized()
	cp.position = origin
	cp.direction = eject_dir
	cp.spread = 8.0
	cp.gravity = Vector3(0.0, -9.8, 0.0)
	cp.initial_velocity_min = 2.6
	cp.initial_velocity_max = 3.8
	cp.scale_amount_min = 1.0
	cp.scale_amount_max = 1.0
	cp.visible = true
	if cp.is_inside_tree():
		cp.restart()
		cp.emitting = true

	slot.preset = "brass_casing_arc"
	slot.remaining_s = cp.lifetime + 0.10
	active_slots.append(slot)
	total_casings_ejected += 1
	total_vfx_spawned += 1
	last_casing_info = {
		"surface_material": "brass_casing",
		"vfx_preset": "brass_casing_arc",
		"outcome": "EJECT",
		"hit_pos": origin,
		"active_slots": active_slots.size(),
	}
	return last_casing_info.duplicate()


func step_vfx(delta: float) -> void:
	var i: int = active_slots.size() - 1
	while i >= 0:
		var slot: VfxSlot = active_slots[i]
		slot.remaining_s -= delta
		if slot.remaining_s <= 0.0:
			var pool_key: StringName = &"vfx_casings" if slot.preset == "brass_casing_arc" else &"vfx_bursts"
			if slot.particles != null:
				slot.particles.emitting = false
				slot.particles.visible = false
			if slot.debris_particles != null:
				slot.debris_particles.emitting = false
				slot.debris_particles.visible = false
			active_slots.remove_at(i)
			pool_manager.release(pool_key, slot)
		i -= 1


func _process(delta: float) -> void:
	step_vfx(delta)
