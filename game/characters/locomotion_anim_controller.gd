class_name LocomotionAnimController
extends Node

## Stage 3.4 Locomotion Animation State Machine & BlendSpace1D Controller.
## Retargets Blender NLA locomotion clips from chr_humanoid_anims_v1.glb onto any
## Skeleton3D sharing Zero Line's SkeletonProfileHumanoid hierarchy and drives smooth
## speed/stance blending across Standing, Crouch, Prone, AimRifle, and VaultClimb.

const ANIM_LIBRARY_GLB := "res://assets/characters/chr_humanoid_anims_v1.glb"

var anim_player: AnimationPlayer = null
var anim_tree: AnimationTree = null
var playback: AnimationNodeStateMachinePlayback = null
var loaded_clip_names: Array[String] = []
var current_state_name: String = "StandingLocomotion"
var smooth_speed_mps: float = 0.0

var _target_root: Node3D = null
var _target_skel: Skeleton3D = null
var _loaded_anim_scene: PackedScene = null
var _initialized: bool = false


func setup(character_root: Node3D, skel: Skeleton3D) -> bool:
	if _initialized:
		return true
	if character_root == null or skel == null:
		return false
	_target_root = character_root
	_target_skel = skel

	anim_player = AnimationPlayer.new()
	anim_player.name = "LocomotionAnimationPlayer"
	anim_player.root_node = NodePath("..")
	character_root.add_child(anim_player)

	var lib_ok: bool = _populate_retargeted_library()
	if not lib_ok:
		return false

	_build_animation_tree(character_root)
	_initialized = true
	return true


func _populate_retargeted_library() -> bool:
	if not ResourceLoader.exists(ANIM_LIBRARY_GLB):
		return false
	_loaded_anim_scene = ResourceLoader.load(ANIM_LIBRARY_GLB) as PackedScene
	if _loaded_anim_scene == null:
		return false
	var tmp_inst := _loaded_anim_scene.instantiate() as Node3D
	if tmp_inst == null:
		return false

	var src_ap: AnimationPlayer = _find_anim_player(tmp_inst)
	if src_ap == null:
		tmp_inst.free()
		return false

	var skel_rel: String = String(_target_root.get_path_to(_target_skel))
	var lib := AnimationLibrary.new()
	loaded_clip_names.clear()

	for lib_name: StringName in src_ap.get_animation_library_list():
		var src_lib: AnimationLibrary = src_ap.get_animation_library(lib_name)
		if src_lib == null:
			continue
		for anim_name: StringName in src_lib.get_animation_list():
			var src_anim: Animation = src_lib.get_animation(anim_name)
			if src_anim == null:
				continue
			var cloned: Animation = src_anim.duplicate(true) as Animation
			cloned.loop_mode = Animation.LOOP_LINEAR
			# Rebind bone track paths cleanly to target Skeleton3D relative path
			for ti: int in range(cloned.get_track_count()):
				var tp: String = String(cloned.track_get_path(ti))
				var colon_idx: int = tp.find(":")
				if colon_idx >= 0:
					var sub: String = tp.substr(colon_idx)
					cloned.track_set_path(ti, NodePath(skel_rel + sub))
			var clean_name: String = String(anim_name)
			lib.add_animation(StringName(clean_name), cloned)
			loaded_clip_names.append(clean_name)

	anim_player.add_animation_library(&"", lib)
	tmp_inst.free()
	return not loaded_clip_names.is_empty()


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c: Node in node.get_children():
		var f := _find_anim_player(c)
		if f != null:
			return f
	return null


func _make_blendspace(points: Array) -> AnimationNodeBlendSpace1D:
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 6.5
	bs.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED
	for pt: Dictionary in points:
		var anim_node := AnimationNodeAnimation.new()
		anim_node.animation = StringName(str(pt["clip"]))
		bs.add_blend_point(anim_node, float(pt["pos"]), -1, StringName(str(pt["clip"])))
	return bs


func _connect_bidirectional(sm: AnimationNodeStateMachine, a: StringName, b: StringName, xfade: float = 0.16) -> void:
	var t1 := AnimationNodeStateMachineTransition.new()
	t1.xfade_time = xfade
	sm.add_transition(a, b, t1)
	var t2 := AnimationNodeStateMachineTransition.new()
	t2.xfade_time = xfade
	sm.add_transition(b, a, t2)


func _build_animation_tree(character_root: Node3D) -> void:
	var sm := AnimationNodeStateMachine.new()

	sm.add_node(&"StandingLocomotion", _make_blendspace([
		{"clip": "Idle_Standing", "pos": 0.0},
		{"clip": "Walk_Fwd", "pos": 2.2},
		{"clip": "Sprint_Fwd", "pos": 5.8},
	]))
	sm.add_node(&"CrouchLocomotion", _make_blendspace([
		{"clip": "Crouch_Idle", "pos": 0.0},
		{"clip": "Crouch_Walk", "pos": 2.1},
	]))
	sm.add_node(&"ProneLocomotion", _make_blendspace([
		{"clip": "Prone_Idle", "pos": 0.0},
		{"clip": "Prone_Crawl", "pos": 0.95},
	]))

	var aim_node := AnimationNodeAnimation.new()
	aim_node.animation = &"Aim_Rifle_Idle"
	sm.add_node(&"AimRifle", aim_node)

	var vault_node := AnimationNodeAnimation.new()
	vault_node.animation = &"Sprint_Fwd"
	sm.add_node(&"VaultClimb", vault_node)

	var start_tr := AnimationNodeStateMachineTransition.new()
	start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition(&"Start", &"StandingLocomotion", start_tr)

	_connect_bidirectional(sm, &"StandingLocomotion", &"CrouchLocomotion", 0.18)
	_connect_bidirectional(sm, &"CrouchLocomotion", &"ProneLocomotion", 0.22)
	_connect_bidirectional(sm, &"StandingLocomotion", &"ProneLocomotion", 0.24)
	_connect_bidirectional(sm, &"StandingLocomotion", &"AimRifle", 0.14)
	_connect_bidirectional(sm, &"StandingLocomotion", &"VaultClimb", 0.14)
	_connect_bidirectional(sm, &"CrouchLocomotion", &"AimRifle", 0.14)

	anim_tree = AnimationTree.new()
	anim_tree.name = "LocomotionAnimationTree"
	anim_tree.tree_root = sm
	anim_tree.root_node = NodePath("..")
	anim_tree.anim_player = NodePath("../LocomotionAnimationPlayer")
	anim_tree.callback_mode_process = AnimationTree.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	character_root.add_child(anim_tree)
	anim_tree.active = true
	playback = anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback


func update_locomotion(
	delta: float,
	stance_id: int,
	speed_mps: float,
	ads_active: bool = false,
	traversal_active: bool = false
) -> void:
	if not _initialized or anim_tree == null or playback == null:
		return

	smooth_speed_mps = lerpf(smooth_speed_mps, maxf(speed_mps, 0.0), minf(delta * 10.0, 1.0))

	var target_state: String = "StandingLocomotion"
	if traversal_active:
		target_state = "VaultClimb"
	elif stance_id == 2:
		target_state = "ProneLocomotion"
	elif stance_id == 1:
		target_state = "CrouchLocomotion"
	elif ads_active and smooth_speed_mps < 0.25:
		target_state = "AimRifle"
	else:
		target_state = "StandingLocomotion"

	if target_state != current_state_name:
		current_state_name = target_state
		playback.travel(StringName(target_state))

	anim_tree.set("parameters/StandingLocomotion/blend_position", smooth_speed_mps)
	anim_tree.set("parameters/CrouchLocomotion/blend_position", clampf(smooth_speed_mps, 0.0, 3.5))
	anim_tree.set("parameters/ProneLocomotion/blend_position", clampf(smooth_speed_mps, 0.0, 1.5))
	anim_tree.advance(delta)
