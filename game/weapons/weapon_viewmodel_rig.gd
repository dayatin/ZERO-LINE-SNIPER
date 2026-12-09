class_name WeaponViewmodelRig
extends Node3D

## First-Person Procedural & Articulated Weapon Viewmodel Rig (Stage 2.5).
## Loads verified Blender-authored weapon .glb scenes, hides LOD1 fallbacks,
## switches active weapon meshes, and drives bolt cycling, pistol slide blowback,
## magazine drop/re-seat, bipod fold/deploy, recoil kickback, and barrel obstruction.

const WEAPON_SCENE_PATHS := {
	"mr762_talon": "res://assets/weapons/wpn_mr762_talon_v1.glb",
	"p9c_kestrel": "res://assets/weapons/wpn_p9c_kestrel_v1.glb",
	"s90_whisper": "res://assets/weapons/wpn_s90_whisper_v1.glb",
}
const OPTIC_COATED_GLASS_SHADER := "res://world/shaders/optic_coated_glass.gdshader"

const RIFLE_HIP_POS := Vector3(0.20, -0.21, -0.44)
const RIFLE_ADS_POS := Vector3(0.0, -0.088, -0.30)
const PISTOL_HIP_POS := Vector3(0.18, -0.18, -0.40)
const PISTOL_ADS_POS := Vector3(0.0, -0.036, -0.34)

var active_weapon_id: String = ""
var ads_blend: float = 0.0
var obstruct_blend: float = 0.0
var bipod_deploy_blend: float = 0.0
var bolt_cycle_progress: float = 0.0
var magazine_drop_amount: float = 0.0
var slide_blowback_amount: float = 0.0

var _models: Dictionary = {} # weapon_id -> Node3D
var _parts: Dictionary = {} # weapon_id -> Dictionary of child nodes + rest poses
var _loaded_scenes: Dictionary = {} # weapon_id -> PackedScene

var _last_shots_fired_total: int = 0
var _recoil_kick_z: float = 0.0
var _recoil_kick_pitch: float = 0.0
var _sway_phase: float = 0.0


func _ready() -> void:
	ensure_weapons_loaded()


func ensure_weapons_loaded() -> void:
	for wid: String in WEAPON_SCENE_PATHS.keys():
		if _models.has(wid):
			continue
		var path: String = str(WEAPON_SCENE_PATHS[wid])
		if not ResourceLoader.exists(path):
			continue
		var packed := ResourceLoader.load(path) as PackedScene
		if packed == null:
			continue
		_loaded_scenes[wid] = packed
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = "VM_" + wid
		inst.visible = false
		add_child(inst)
		_models[wid] = inst
		_apply_coated_optics_shader(inst)
		_register_articulated_parts(wid, inst)


func _apply_coated_optics_shader(root: Node3D) -> void:
	if not ResourceLoader.exists(OPTIC_COATED_GLASS_SHADER):
		return
	var sh := ResourceLoader.load(OPTIC_COATED_GLASS_SHADER) as Shader
	if sh == null:
		return
	var glass_mat := ShaderMaterial.new()
	glass_mat.shader = sh
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				for si: int in range(mi.mesh.get_surface_count()):
					var sm: Material = mi.mesh.surface_get_material(si)
					if sm != null and "CoatedLens" in sm.resource_name:
						mi.set_surface_override_material(si, glass_mat)


func _register_articulated_parts(wid: String, root: Node3D) -> void:
	var info: Dictionary = {}
	var part_names: Array[String] = []
	if wid == "mr762_talon":
		part_names = ["Talon_Body_LOD0", "Talon_Optic_LOD0", "Talon_Bolt_LOD0", "Talon_Magazine_LOD0", "Talon_Bipod_LOD0", "Talon_Body_LOD1"]
	elif wid == "s90_whisper":
		part_names = ["S90_Body_LOD0", "S90_Optic_LOD0", "S90_Bolt_LOD0", "S90_Magazine_LOD0", "S90_Bipod_LOD0", "S90_Body_LOD1"]
	else:
		part_names = ["Kestrel_Frame_LOD0", "Kestrel_Slide_LOD0", "Kestrel_Magazine_LOD0", "Kestrel_Frame_LOD1"]

	for pname: String in part_names:
		var node := root.find_child(pname, true, false) as Node3D
		if node != null:
			info[pname] = {
				"node": node,
				"rest_pos": node.position,
				"rest_rot": node.rotation,
			}
			if pname.ends_with("_LOD1"):
				node.visible = false
	_parts[wid] = info


func get_active_model_root() -> Node3D:
	return _models.get(active_weapon_id, null) as Node3D


func get_part_node(weapon_id: String, part_name: String) -> Node3D:
	if not _parts.has(weapon_id):
		return null
	var pmap: Dictionary = _parts[weapon_id]
	if not pmap.has(part_name):
		return null
	return (pmap[part_name] as Dictionary).get("node", null) as Node3D


func get_part_rest_position(weapon_id: String, part_name: String) -> Vector3:
	if not _parts.has(weapon_id):
		return Vector3.ZERO
	var pmap: Dictionary = _parts[weapon_id]
	if not pmap.has(part_name):
		return Vector3.ZERO
	return (pmap[part_name] as Dictionary).get("rest_pos", Vector3.ZERO)


func get_part_rest_rotation(weapon_id: String, part_name: String) -> Vector3:
	if not _parts.has(weapon_id):
		return Vector3.ZERO
	var pmap: Dictionary = _parts[weapon_id]
	if not pmap.has(part_name):
		return Vector3.ZERO
	return (pmap[part_name] as Dictionary).get("rest_rot", Vector3.ZERO)


func collect_materials() -> Array[Material]:
	ensure_weapons_loaded()
	var mats: Array[Material] = []
	for wid: String in _models.keys():
		var root: Node3D = _models[wid]
		_collect_mats_recursive(root, mats)
	return mats


func _collect_mats_recursive(node: Node, out_mats: Array[Material]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i: int in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(i)
				if mat != null and not out_mats.has(mat):
					out_mats.append(mat)
	for child: Node in node.get_children():
		_collect_mats_recursive(child, out_mats)


func trigger_shot_impulse(is_rifle: bool) -> void:
	_recoil_kick_z = 0.068 if is_rifle else 0.044
	_recoil_kick_pitch = 0.088 if is_rifle else 0.115
	slide_blowback_amount = 1.0


func update_rig(
	delta: float,
	wc: WeaponController,
	ads_active: bool,
	optic_overlay_visible: bool,
	speed_mps: float,
	sway_amp: float,
	is_first_person: bool,
	pip_scope_active: bool
) -> void:
	ensure_weapons_loaded()
	if wc == null:
		visible = false
		return

	var slot: WeaponController.WeaponSlotInstance = wc.get_active_slot()
	if slot == null or slot.spec == null:
		visible = false
		return

	var wid: String = slot.spec.id
	if wid != active_weapon_id:
		active_weapon_id = wid
		for k: String in _models.keys():
			var model_node := _models[k] as Node3D
			if model_node != null:
				model_node.visible = (k == wid)

	# Hide full 3D viewmodel when full-screen magnified optic overlay occupies viewport
	visible = is_first_person and not (optic_overlay_visible and not pip_scope_active)

	var is_rifle: bool = (slot.spec.slot == "primary" or "rifle" in slot.spec.category)
	if wc.shots_fired_total != _last_shots_fired_total:
		if wc.shots_fired_total > _last_shots_fired_total:
			trigger_shot_impulse(is_rifle)
		_last_shots_fired_total = wc.shots_fired_total

	var blend_step: float = minf(delta * 11.0, 1.0)
	var target_ads: float = 1.0 if (ads_active and wc.state == WeaponController.State.READY) else 0.0
	ads_blend = lerpf(ads_blend, target_ads, blend_step)

	var target_obstruct: float = 1.0 if (wc.is_barrel_obstructed or wc.state == WeaponController.State.OBSTRUCTED) else 0.0
	obstruct_blend = lerpf(obstruct_blend, target_obstruct, minf(delta * 14.0, 1.0))

	_recoil_kick_z = lerpf(_recoil_kick_z, 0.0, minf(delta * 16.0, 1.0))
	_recoil_kick_pitch = lerpf(_recoil_kick_pitch, 0.0, minf(delta * 14.0, 1.0))
	slide_blowback_amount = lerpf(slide_blowback_amount, 0.0, minf(delta * 20.0, 1.0))

	_sway_phase += delta * (1.4 + speed_mps * 1.9)
	var sway_scale: float = clampf(sway_amp * 4.5, 0.001, 0.025) * (1.0 - ads_blend * 0.65)
	var sway_offset := Vector3(
		cos(_sway_phase * 0.9) * sway_scale,
		sin(_sway_phase * 1.8) * sway_scale * 0.75,
		0.0
	)

	var equip_drop: float = 0.0
	var equip_pitch: float = 0.0
	if wc.state == WeaponController.State.EQUIPPING:
		var rem: float = clampf(wc.state_timer_s / maxf(slot.spec.equip_time_s, 0.05), 0.0, 1.0)
		equip_drop = -0.18 * rem
		equip_pitch = deg_to_rad(-34.0) * rem

	var reload_offset := Vector3.ZERO
	var reload_rot := Vector3.ZERO
	magazine_drop_amount = 0.0
	if wc.state == WeaponController.State.RELOADING_TACTICAL or wc.state == WeaponController.State.RELOADING_EMPTY:
		var dur: float = slot.spec.reload_tactical_s if wc.state == WeaponController.State.RELOADING_TACTICAL else slot.spec.reload_empty_s
		var p: float = 1.0 - clampf(wc.state_timer_s / maxf(dur, 0.05), 0.0, 1.0)
		var tilt_env: float = sin(p * PI)
		reload_offset = Vector3(0.035, -0.030, 0.050) * tilt_env
		reload_rot = Vector3(deg_to_rad(12.0), deg_to_rad(-16.0), deg_to_rad(15.0)) * tilt_env
		var mag_phase: float = clampf((p - 0.12) / 0.70, 0.0, 1.0)
		magazine_drop_amount = sin(mag_phase * PI)

	var hip_pos: Vector3 = RIFLE_HIP_POS if is_rifle else PISTOL_HIP_POS
	var ads_pos: Vector3 = RIFLE_ADS_POS if is_rifle else PISTOL_ADS_POS
	var base_pos: Vector3 = hip_pos.lerp(ads_pos, ads_blend)

	# Wall/cover clearance pulls firearm toward body and angles muzzle upward
	var obs_offset := Vector3(-0.04, -0.10, 0.19) * obstruct_blend
	var obs_rot := Vector3(deg_to_rad(32.0), deg_to_rad(26.0), 0.0) * obstruct_blend

	position = base_pos + sway_offset + reload_offset + obs_offset + Vector3(0.0, equip_drop, _recoil_kick_z)
	rotation = Vector3(
		_recoil_kick_pitch + equip_pitch + reload_rot.x + obs_rot.x,
		(0.015 * (1.0 - ads_blend)) + reload_rot.y + obs_rot.y,
		reload_rot.z + obs_rot.z
	)

	_update_articulated_parts(delta, wid, wc, slot)


func _update_articulated_parts(
	delta: float,
	wid: String,
	wc: WeaponController,
	slot: WeaponController.WeaponSlotInstance
) -> void:
	if not _parts.has(wid):
		return
	var pmap: Dictionary = _parts[wid]

	if wid == "mr762_talon" or wid == "s90_whisper":
		var pfx: String = "Talon" if wid == "mr762_talon" else "S90"
		bolt_cycle_progress = 0.0
		if pmap.has(pfx + "_Bolt_LOD0"):
			var b_entry: Dictionary = pmap[pfx + "_Bolt_LOD0"]
			var bolt := b_entry["node"] as Node3D
			var rest_pos: Vector3 = b_entry["rest_pos"]
			var rest_rot: Vector3 = b_entry["rest_rot"]
			if wc.state == WeaponController.State.BOLT_CYCLING:
				var bp: float = 1.0 - clampf(wc.state_timer_s / maxf(slot.spec.bolt_cycle_time_s, 0.05), 0.0, 1.0)
				bolt_cycle_progress = bp
				var lift: float = 0.0
				var pull: float = 0.0
				if bp < 0.22:
					lift = bp / 0.22
				elif bp < 0.52:
					lift = 1.0
					pull = (bp - 0.22) / 0.30
				elif bp < 0.80:
					lift = 1.0
					pull = 1.0 - ((bp - 0.52) / 0.28)
				else:
					lift = 1.0 - ((bp - 0.80) / 0.20)
				bolt.position = rest_pos + Vector3(0.0, 0.0, 0.095 * pull)
				bolt.rotation = rest_rot + Vector3(0.0, 0.0, deg_to_rad(58.0) * lift)
			elif wid == "s90_whisper" and slide_blowback_amount > 0.01:
				bolt.position = rest_pos + Vector3(0.0, 0.0, 0.065 * slide_blowback_amount)
				bolt.rotation = rest_rot
			else:
				bolt.position = rest_pos
				bolt.rotation = rest_rot

		if pmap.has(pfx + "_Magazine_LOD0"):
			var m_entry: Dictionary = pmap[pfx + "_Magazine_LOD0"]
			var mag := m_entry["node"] as Node3D
			var m_rest_pos: Vector3 = m_entry["rest_pos"]
			var m_rest_rot: Vector3 = m_entry["rest_rot"]
			mag.position = m_rest_pos + Vector3(0.0, -0.145 * magazine_drop_amount, 0.015 * magazine_drop_amount)
			mag.rotation = m_rest_rot + Vector3(deg_to_rad(-10.0) * magazine_drop_amount, 0.0, 0.0)

		if pmap.has(pfx + "_Optic_LOD0"):
			var opt_entry: Dictionary = pmap[pfx + "_Optic_LOD0"]
			var optic_node := opt_entry["node"] as Node3D
			var opt_id: String = wc.optic_controller.spec.id if (wc.optic_controller != null and wc.optic_controller.spec != null) else slot.optic_id
			optic_node.visible = (opt_id != "iron_sights")

		if pmap.has(pfx + "_Bipod_LOD0"):
			var bp_entry: Dictionary = pmap[pfx + "_Bipod_LOD0"]
			var bipod := bp_entry["node"] as Node3D
			bipod.visible = slot.bipod_attached
			var bp_rest_rot: Vector3 = bp_entry["rest_rot"]
			var target_deploy: float = 1.0 if (slot.bipod_attached and wc.bipod_deployed) else 0.0
			bipod_deploy_blend = lerpf(bipod_deploy_blend, target_deploy, minf(delta * 10.0, 1.0))
			var fold_rad: float = deg_to_rad(84.0) * (1.0 - bipod_deploy_blend)
			bipod.rotation = bp_rest_rot + Vector3(fold_rad, 0.0, 0.0)

	elif wid == "p9c_kestrel":
		if pmap.has("Kestrel_Slide_LOD0"):
			var s_entry: Dictionary = pmap["Kestrel_Slide_LOD0"]
			var slide := s_entry["node"] as Node3D
			var s_rest_pos: Vector3 = s_entry["rest_pos"]
			var locked_open: bool = (not slot.chambered and slot.mag_rounds == 0)
			if wc.state == WeaponController.State.RELOADING_EMPTY:
				var ep: float = 1.0 - clampf(wc.state_timer_s / maxf(slot.spec.reload_empty_s, 0.05), 0.0, 1.0)
				locked_open = ep < 0.78
			var slide_travel: float = 0.040 if locked_open else (0.042 * slide_blowback_amount)
			slide.position = s_rest_pos + Vector3(0.0, 0.0, slide_travel)

		if pmap.has("Kestrel_Magazine_LOD0"):
			var km_entry: Dictionary = pmap["Kestrel_Magazine_LOD0"]
			var kmag := km_entry["node"] as Node3D
			var km_rest_pos: Vector3 = km_entry["rest_pos"]
			kmag.position = km_rest_pos + Vector3(0.0, -0.125 * magazine_drop_amount, 0.032 * magazine_drop_amount)
