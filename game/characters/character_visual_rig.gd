class_name CharacterVisualRig
extends Node3D

## Runtime Skeletal Visual Rig Controller (Stage 3.3).
## Wraps skinned Skeleton3D character .glb scenes, drives LOD0/LOD1/LOD2 distance
## switching, binds WeaponMount_R & BackSlingMount via BoneAttachment3D, attaches
## bone-linked HitZoneTargets, and applies stance/aim procedural bone poses.

const WEAPON_PATHS := {
	"mr762_talon": "res://assets/weapons/wpn_mr762_talon_v1.glb",
	"p9c_kestrel": "res://assets/weapons/wpn_p9c_kestrel_v1.glb",
}

@export var character_glb_path: String = "res://assets/characters/chr_operator_sniper_v1.glb"
@export var enable_hit_zones: bool = false

var skeleton: Skeleton3D = null
var lod0_mesh: MeshInstance3D = null
var lod1_mesh: MeshInstance3D = null
var lod2_mesh: MeshInstance3D = null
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
	if node is MeshInstance3D and "COL" in upper:
		(node as MeshInstance3D).visible = false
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
	breath_exerted: bool = false
) -> void:
	ensure_loaded()
	if damage_reactor.is_dead:
		# Reset base pose cleanly before applying progressive death collapse
		if skeleton != null:
			for bi: int in _rest_poses.keys():
				skeleton.set_bone_pose(bi, _rest_poses[bi])
		damage_reactor.update_facial(delta, lod0_mesh, skeleton, false)
		damage_reactor.step_reactions(delta, skeleton, weapon_hand_attach)
		return
	if locomotion_anim != null:
		locomotion_anim.update_locomotion(delta, stance_id, speed_mps, ads_active, traversal_active)
	if skeleton != null:
		ik_solver.solve_procedural_aim(skeleton, aim_pitch_rad, aim_yaw_offset_rad, ads_active)
		if space_state != null:
			ik_solver.solve_foot_ik(skeleton, space_state, global_transform, exclude_rids, stance_id, delta)
		damage_reactor.update_facial(delta, lod0_mesh, skeleton, breath_exerted)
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
