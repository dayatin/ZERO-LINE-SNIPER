class_name CharacterVisualRig
extends Node3D

## Runtime Skeletal Visual Rig Controller (Stage 3.3).
## Wraps skinned Skeleton3D character .glb scenes, drives LOD0/LOD1/LOD2 distance
## switching, binds WeaponMount_R & BackSlingMount via BoneAttachment3D, attaches
## bone-linked HitZoneTargets, and applies stance/aim procedural bone poses.

const WEAPON_PATHS := {
	"mr762_talon": "res://assets/weapons/wpn_mr762_talon_v1.glb",
	"p9c_kestrel": "res://assets/weapons/wpn_p9c_kestrel_v1.glb",
	"s90_whisper": "res://assets/weapons/wpn_s90_whisper_v1.glb",
}
const CHARACTER_PATHS := {
	"operator_sniper": "res://assets/characters/chr_operator_sniper_v1.glb",
	"enemy_rifleman": "res://assets/characters/chr_enemy_rifleman_v1.glb",
	"civilian_worker": "res://assets/characters/chr_civilian_worker_v1.glb",
	"counter_sniper": "res://assets/characters/chr_counter_sniper_v1.glb",
}
const BIOME_UNIFORM_PRESETS := {
	"boreal_alpine": {
		"operator": Color(0.86, 0.96, 0.84, 1.0),
		"hostile": Color(0.76, 0.82, 0.80, 1.0),
	},
	"arid_canyon": {
		"operator": Color(1.18, 1.04, 0.78, 1.0),
		"hostile": Color(1.12, 0.94, 0.70, 1.0),
	},
	"subarctic_snow": {
		"operator": Color(1.28, 1.32, 1.36, 1.0),
		"hostile": Color(1.18, 1.24, 1.30, 1.0),
	},
	"coastal_harbor": {
		"operator": Color(0.74, 0.84, 0.94, 1.0),
		"hostile": Color(0.66, 0.76, 0.86, 1.0),
	},
}

@export var character_glb_path: String = "res://assets/characters/chr_operator_sniper_v1.glb"
@export var enable_hit_zones: bool = false
@export var skin_tone_index: int = 0
@export var hair_tone_index: int = 0
@export var gear_variant_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var bind_pbr_textures: bool = true

var skeleton: Skeleton3D = null
var lod0_mesh: MeshInstance3D = null
var lod1_mesh: MeshInstance3D = null
var lod2_mesh: MeshInstance3D = null
var lod3_mesh: MeshInstance3D = null
var current_lod: int = 0

var weapon_hand_attach: BoneAttachment3D = null
var back_sling_attach: BoneAttachment3D = null
var head_hit_zone: HitZoneTarget = null
var chest_hit_zone: HitZoneTarget = null
var locomotion_anim: LocomotionAnimController = null
var ik_solver: FullBodyIKSolver = FullBodyIKSolver.new()
var damage_reactor: CharacterDamageReactor = CharacterDamageReactor.new()

var active_weapon_id: String = ""
var first_person_hidden: bool = false

var _character_root: Node3D = null
var _loaded_char_scene: PackedScene = null
var _weapon_scenes: Dictionary = {}
var _hand_weapon_nodes: Dictionary = {}
var _sling_weapon_nodes: Dictionary = {}
var _rest_poses: Dictionary = {} # bone_idx -> Transform3D


func _ready() -> void:
	ensure_loaded()


func ensure_loaded() -> void:
	if _character_root != null:
		return
	if not ResourceLoader.exists(character_glb_path):
		return
	_loaded_char_scene = ResourceLoader.load(character_glb_path) as PackedScene
	if _loaded_char_scene == null:
		return
	_character_root = _loaded_char_scene.instantiate() as Node3D
	if _character_root == null:
		return
	_character_root.name = "CharacterModel"
	add_child(_character_root)

	skeleton = HumanoidRigSpec.find_skeleton(_character_root)
	lod0_mesh = _find_lod_mesh(_character_root, "_LOD0")
	lod1_mesh = _find_lod_mesh(_character_root, "_LOD1")
	lod2_mesh = _find_lod_mesh(_character_root, "_LOD2")
	lod3_mesh = _find_lod_mesh(_character_root, "_LOD3")
	_hide_col_meshes(_character_root)

	if skeleton != null:
		for bi: int in range(skeleton.get_bone_count()):
			_rest_poses[bi] = skeleton.get_bone_pose(bi)
		_setup_bone_attachments()
		if enable_hit_zones:
			_setup_hit_zones()
		locomotion_anim = LocomotionAnimController.new()
		locomotion_anim.name = "LocomotionAnimController"
		add_child(locomotion_anim)
		locomotion_anim.setup(_character_root, skeleton)

	set_lod_distance(0.0)
	_apply_visibility()
	if bind_pbr_textures:
		apply_appearance_variation(skin_tone_index, hair_tone_index, gear_variant_tint)


func apply_appearance_variation(p_skin_idx: int, p_hair_idx: int, p_gear_tint: Color = Color(1.0, 1.0, 1.0, 1.0), cloth_mat_id: String = "mat_tactical_fabric") -> void:
	skin_tone_index = p_skin_idx
	hair_tone_index = p_hair_idx
	gear_variant_tint = p_gear_tint

	var skin_palettes: Array[Color] = [
		Color(1.00, 0.96, 0.93),
		Color(0.92, 0.84, 0.77),
		Color(1.04, 0.99, 0.96),
		Color(0.84, 0.74, 0.65),
	]
	var hair_palettes: Array[Color] = [
		Color(0.11, 0.08, 0.06),
		Color(0.24, 0.14, 0.08),
		Color(0.42, 0.33, 0.19),
		Color(0.08, 0.085, 0.09),
	]
	var skin_mult: Color = skin_palettes[posmod(p_skin_idx, skin_palettes.size())]
	var hair_col: Color = hair_palettes[posmod(p_hair_idx, hair_palettes.size())]
	var pbr := PbrMaterialLibrary.new()
	var skin_base: StandardMaterial3D = pbr.get_standard_material("mat_human_skin")
	var cloth_base: StandardMaterial3D = pbr.get_standard_material(cloth_mat_id)
	if cloth_base == null:
		cloth_base = pbr.get_standard_material("mat_tactical_fabric")

	for mi: MeshInstance3D in [lod0_mesh, lod1_mesh, lod2_mesh]:
		if mi == null or mi.mesh == null:
			continue
		for s_idx: int in range(mi.mesh.get_surface_count()):
			var src_mat: Material = mi.mesh.surface_get_material(s_idx)
			if src_mat == null:
				continue
			var mname: String = src_mat.resource_name
			var out_mat: StandardMaterial3D = null
			if "Skin" in mname and skin_base != null:
				out_mat = skin_base.duplicate() as StandardMaterial3D
				var base_tint: Color = (src_mat as StandardMaterial3D).albedo_color if src_mat is StandardMaterial3D else Color(0.72, 0.56, 0.48)
				out_mat.albedo_color = Color(base_tint.r * skin_mult.r * 1.45, base_tint.g * skin_mult.g * 1.45, base_tint.b * skin_mult.b * 1.45, 1.0)
				out_mat.roughness = 0.54
				out_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
			elif "Hair" in mname:
				out_mat = (src_mat.duplicate() as StandardMaterial3D) if src_mat is StandardMaterial3D else StandardMaterial3D.new()
				out_mat.albedo_color = hair_col
			elif cloth_base != null and (
				"Fatigue" in mname or "WolfGray" in mname or "Cargo" in mname or
				"Parka" in mname or "Denim" in mname or "Rig" in mname or
				"Pack" in mname or "Ghillie" in mname or "Cloak" in mname or
				"Satchel" in mname or "Beanie" in mname
			):
				out_mat = cloth_base.duplicate() as StandardMaterial3D
				var src_col: Color = (src_mat as StandardMaterial3D).albedo_color if src_mat is StandardMaterial3D else Color(0.5, 0.5, 0.5)
				out_mat.albedo_color = Color(
					clampf(src_col.r * p_gear_tint.r * 1.55, 0.04, 0.92),
					clampf(src_col.g * p_gear_tint.g * 1.55, 0.04, 0.92),
					clampf(src_col.b * p_gear_tint.b * 1.55, 0.04, 0.92),
					1.0
				)
				out_mat.uv1_scale = Vector3(3.0, 3.0, 1.0)
			if out_mat != null:
				mi.set_surface_override_material(s_idx, out_mat)


func apply_biome_uniform(biome_id: String, faction_id: String = "hostile") -> Color:
	var biome_map: Dictionary = BIOME_UNIFORM_PRESETS.get(biome_id, BIOME_UNIFORM_PRESETS["boreal_alpine"])
	var tint: Color = biome_map.get(faction_id, biome_map.get("hostile", Color.WHITE))
	var cloth_id: String = "mat_desert_fabric" if biome_id == "arid_canyon" else "mat_tactical_fabric"
	apply_appearance_variation(skin_tone_index, hair_tone_index, tint, cloth_id)
	return tint


func _find_lod_mesh(node: Node, suffix: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name.ends_with(suffix):
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _find_lod_mesh(child, suffix)
		if found != null:
			return found
	return null


func _hide_col_meshes(node: Node) -> void:
	var upper: String = node.name.to_upper()
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var has_auto_col: bool = false
		for c: Node in mi.get_children():
			if c is StaticBody3D:
				has_auto_col = true
				break
		if "COL" in upper or has_auto_col:
			mi.visible = false
	if node is CollisionObject3D and node.name != "HeadHitBody" and node.name != "ChestHitBody":
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	for child: Node in node.get_children():
		_hide_col_meshes(child)


func _setup_bone_attachments() -> void:
	if skeleton == null:
		return
	if skeleton.find_bone("WeaponMount_R") >= 0:
		weapon_hand_attach = BoneAttachment3D.new()
		weapon_hand_attach.name = "WeaponMount_R_Attach"
		weapon_hand_attach.bone_name = "WeaponMount_R"
		skeleton.add_child(weapon_hand_attach)

	if skeleton.find_bone("BackSlingMount") >= 0:
		back_sling_attach = BoneAttachment3D.new()
		back_sling_attach.name = "BackSlingMount_Attach"
		back_sling_attach.bone_name = "BackSlingMount"
		skeleton.add_child(back_sling_attach)

	for wid: String in WEAPON_PATHS.keys():
		var wpath: String = str(WEAPON_PATHS[wid])
		if not ResourceLoader.exists(wpath):
			continue
		var ps := ResourceLoader.load(wpath) as PackedScene
		if ps == null:
			continue
		_weapon_scenes[wid] = ps
		if weapon_hand_attach != null:
			var w_hand := ps.instantiate() as Node3D
			w_hand.name = "TP_Hand_" + wid
			w_hand.visible = false
			_hide_weapon_lod1(w_hand)
			weapon_hand_attach.add_child(w_hand)
			_hand_weapon_nodes[wid] = w_hand
		if back_sling_attach != null:
			var w_sling := ps.instantiate() as Node3D
			w_sling.name = "TP_Sling_" + wid
			w_sling.visible = false
			w_sling.rotation_degrees = Vector3(45.0, 90.0, 0.0)
			_hide_weapon_lod1(w_sling)
			back_sling_attach.add_child(w_sling)
			_sling_weapon_nodes[wid] = w_sling


func _hide_weapon_lod1(node: Node) -> void:
	if node is Node3D and "LOD1" in node.name.to_upper():
		(node as Node3D).visible = false
	for child: Node in node.get_children():
		_hide_weapon_lod1(child)


func _setup_hit_zones() -> void:
	if skeleton == null:
		return
	if skeleton.find_bone("Head") >= 0:
		var h_att := BoneAttachment3D.new()
		h_att.name = "HeadHitAttach"
		h_att.bone_name = "Head"
		skeleton.add_child(h_att)
		head_hit_zone = HitZoneTarget.new()
		head_hit_zone.name = "HeadHitZone"
		head_hit_zone.head_y_min_local = -0.30
		head_hit_zone.armor_rha_mm = 0.0
		head_hit_zone.set_meta("ballistic_material", "flesh")
		h_att.add_child(head_hit_zone)
		var h_body := StaticBody3D.new()
		h_body.name = "HeadHitBody"
		var h_col := CollisionShape3D.new()
		var h_sphere := SphereShape3D.new()
		h_sphere.radius = 0.14
		h_col.shape = h_sphere
		h_col.position = Vector3(0.0, 0.08, 0.0)
		h_body.add_child(h_col)
		head_hit_zone.add_child(h_body)
		head_hit_zone.damaged.connect(func(zn: String, dmg: float, _ad: bool, hp: float) -> void:
			damage_reactor.trigger_hit(zn, dmg, hp, Vector3.BACK)
		)

	if skeleton.find_bone("Chest") >= 0:
		var c_att := BoneAttachment3D.new()
		c_att.name = "ChestHitAttach"
		c_att.bone_name = "Chest"
		skeleton.add_child(c_att)
		chest_hit_zone = HitZoneTarget.new()
		chest_hit_zone.name = "ChestHitZone"
		chest_hit_zone.head_y_min_local = 99.0
		chest_hit_zone.armor_rha_mm = 10.0
		chest_hit_zone.armor_y_min_local = -0.40
		chest_hit_zone.armor_y_max_local = 0.40
		chest_hit_zone.set_meta("ballistic_material", "armor_plate")
		c_att.add_child(chest_hit_zone)
		var c_body := StaticBody3D.new()
		c_body.name = "ChestHitBody"
		var c_col := CollisionShape3D.new()
		var c_box := BoxShape3D.new()
		c_box.size = Vector3(0.36, 0.36, 0.26)
		c_col.shape = c_box
		c_col.position = Vector3(0.0, 0.08, 0.0)
		c_body.add_child(c_col)
		chest_hit_zone.add_child(c_body)
		chest_hit_zone.damaged.connect(func(zn: String, dmg: float, _ad: bool, hp: float) -> void:
			damage_reactor.trigger_hit(zn, dmg, hp, Vector3.BACK)
		)


func set_equipped_weapon(weapon_id: String, stowed_id: String = "") -> void:
	ensure_loaded()
	active_weapon_id = weapon_id
	for k: String in _hand_weapon_nodes.keys():
		var n := _hand_weapon_nodes[k] as Node3D
		if n != null:
			n.visible = (k == weapon_id)
	for sk: String in _sling_weapon_nodes.keys():
		var sn := _sling_weapon_nodes[sk] as Node3D
		if sn != null:
			sn.visible = (not stowed_id.is_empty() and sk == stowed_id)


func set_lod_distance(distance_m: float) -> void:
	if distance_m < 25.0:
		current_lod = 0
	elif distance_m < 75.0:
		current_lod = 1
	else:
		current_lod = 2
	_apply_visibility()


func set_first_person_hidden(hide_mesh: bool) -> void:
	first_person_hidden = hide_mesh
	_apply_visibility()


func _apply_visibility() -> void:
	visible = not first_person_hidden
	if lod0_mesh != null:
		lod0_mesh.visible = (current_lod == 0)
	if lod1_mesh != null:
		lod1_mesh.visible = (current_lod == 1)
	if lod2_mesh != null:
		lod2_mesh.visible = (current_lod == 2)
	if lod3_mesh != null:
		lod3_mesh.visible = (current_lod == 3)


func update_locomotion(
	delta: float,
	stance_id: int,
	speed_mps: float,
	ads_active: bool = false,
	traversal_active: bool = false,
	aim_pitch_rad: float = 0.0,
	space_state: PhysicsDirectSpaceState3D = null,
	exclude_rids: Array[RID] = [],
	aim_yaw_offset_rad: float = 0.0,
	breath_exerted: bool = false,
	turn_rate_rad_s: float = 0.0,
	heart_rate_bpm: float = 68.0,
	breath_hold: bool = false
) -> void:
	ensure_loaded()
	if damage_reactor.is_dead:
		# Reset base pose cleanly before applying progressive death collapse
		if skeleton != null:
			for bi: int in _rest_poses.keys():
				skeleton.set_bone_pose(bi, _rest_poses[bi])
		damage_reactor.update_facial(delta, lod0_mesh, skeleton, false, false, 0.0, 0.0)
		damage_reactor.step_reactions(delta, skeleton, weapon_hand_attach)
		return
	if locomotion_anim != null:
		locomotion_anim.update_locomotion(delta, stance_id, speed_mps, ads_active, traversal_active, turn_rate_rad_s, heart_rate_bpm, breath_hold)
	if skeleton != null:
		var has_rifle: bool = (active_weapon_id == "mr762_talon" or active_weapon_id == "s90_whisper")
		ik_solver.solve_left_hand_forend_ik(skeleton, has_rifle, ads_active, delta)
		ik_solver.solve_procedural_aim(skeleton, aim_pitch_rad, aim_yaw_offset_rad, ads_active)
		if space_state != null:
			ik_solver.solve_foot_ik(skeleton, space_state, global_transform, exclude_rids, stance_id, delta)
		damage_reactor.update_facial(delta, lod0_mesh, skeleton, breath_exerted, ads_active, aim_yaw_offset_rad * 0.35, aim_pitch_rad * 0.25)
		damage_reactor.step_reactions(delta, skeleton, weapon_hand_attach)


func apply_stance_pose(stance_id: int, aim_pitch_rad: float = 0.0) -> void:
	ensure_loaded()
	if skeleton == null:
		return

	# Reset all bones cleanly back to rest pose before layering procedural delta
	for bi: int in _rest_poses.keys():
		skeleton.set_bone_pose(bi, _rest_poses[bi])

	if stance_id == 1: # CROUCHING
		_offset_bone_pos("Hips", Vector3(0.0, -0.34, 0.0))
		_rotate_bone_deg("Spine", Vector3(14.0, 0.0, 0.0))
		_rotate_bone_deg("LeftUpperLeg", Vector3(-52.0, 0.0, 0.0))
		_rotate_bone_deg("LeftLowerLeg", Vector3(88.0, 0.0, 0.0))
		_rotate_bone_deg("RightUpperLeg", Vector3(-32.0, 0.0, 0.0))
		_rotate_bone_deg("RightLowerLeg", Vector3(74.0, 0.0, 0.0))
	elif stance_id == 2: # PRONE
		_offset_bone_pos("Hips", Vector3(0.0, -0.78, 0.0))
		_rotate_bone_deg("Hips", Vector3(-82.0, 0.0, 0.0))
		_rotate_bone_deg("Spine", Vector3(16.0, 0.0, 0.0))
		_rotate_bone_deg("Chest", Vector3(14.0, 0.0, 0.0))
		_rotate_bone_deg("Head", Vector3(22.0, 0.0, 0.0))

	# Procedural aim guard & upper-body pitch offset
	var pitch_deg: float = clampf(rad_to_deg(aim_pitch_rad), -45.0, 45.0)
	_rotate_bone_deg("UpperChest", Vector3(pitch_deg * 0.45, 0.0, 0.0))
	_rotate_bone_deg("RightUpperArm", Vector3(0.0, 42.0, -34.0))
	_rotate_bone_deg("RightLowerArm", Vector3(0.0, 0.0, -64.0))
	_rotate_bone_deg("LeftUpperArm", Vector3(0.0, -40.0, 42.0))
	_rotate_bone_deg("LeftLowerArm", Vector3(0.0, 0.0, 56.0))


func _offset_bone_pos(bone_name: String, delta_pos: Vector3) -> void:
	var idx: int = skeleton.find_bone(bone_name)
	if idx < 0:
		return
	var p: Vector3 = skeleton.get_bone_pose_position(idx)
	skeleton.set_bone_pose_position(idx, p + delta_pos)


func _rotate_bone_deg(bone_name: String, euler_deg: Vector3) -> void:
	var idx: int = skeleton.find_bone(bone_name)
	if idx < 0:
		return
	var q: Quaternion = skeleton.get_bone_pose_rotation(idx)
	var dq := Quaternion.from_euler(Vector3(deg_to_rad(euler_deg.x), deg_to_rad(euler_deg.y), deg_to_rad(euler_deg.z)))
	skeleton.set_bone_pose_rotation(idx, (q * dq).normalized())
