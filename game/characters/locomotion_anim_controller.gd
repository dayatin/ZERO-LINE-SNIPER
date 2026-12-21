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
var tactical_action_override: String = ""
var smooth_speed_mps: float = 0.0
var current_stride_time_scale: float = 1.0
var breathing_phase_rad: float = 0.0
var breathing_chest_pitch_deg: float = 0.0
var turn_lean_deg: float = 0.0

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

	var tactical_clips := {
		&"CoverLeanLeft": &"Cover_Lean_L",
		&"CoverLeanRight": &"Cover_Lean_R",
		&"GadgetDeploy": &"Gadget_Deploy",
		&"SniperBrace": &"Sniper_Brace",
		&"InjuryLimp": &"Injury_Limp_Walk",
	}
	for state_id: StringName in tactical_clips.keys():
		var clip_name: StringName = tactical_clips[state_id]
		if loaded_clip_names.has(String(clip_name)):
			var t_node := AnimationNodeAnimation.new()
			t_node.animation = clip_name
			sm.add_node(state_id, t_node)
			_connect_bidirectional(sm, &"StandingLocomotion", state_id, 0.14)
			_connect_bidirectional(sm, &"CrouchLocomotion", state_id, 0.14)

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


func set_tactical_action(action_name: String) -> bool:
	var valid := ["CoverLeanLeft", "CoverLeanRight", "GadgetDeploy", "SniperBrace", "InjuryLimp"]
	if not valid.has(action_name):
		return false
	tactical_action_override = action_name
	return true


func clear_tactical_action() -> void:
	tactical_action_override = ""


func update_locomotion(
	delta: float,
	stance_id: int,
	speed_mps: float,
	ads_active: bool = false,
	traversal_active: bool = false,
	turn_rate_rad_s: float = 0.0,
	heart_rate_bpm: float = 68.0,
	breath_hold: bool = false
) -> void:
	if not _initialized or anim_tree == null or playback == null:
		return

	smooth_speed_mps = lerpf(smooth_speed_mps, maxf(speed_mps, 0.0), minf(delta * 10.0, 1.0))

	var target_state: String = "StandingLocomotion"
	var ref_clip_speed: float = 2.2
	if traversal_active:
		target_state = "VaultClimb"
		ref_clip_speed = 4.0
	elif not tactical_action_override.is_empty():
		target_state = tactical_action_override
		ref_clip_speed = 1.4 if tactical_action_override == "InjuryLimp" else 1.0
	elif stance_id == 2:
		target_state = "ProneLocomotion"
		ref_clip_speed = 0.95
	elif stance_id == 1:
		target_state = "CrouchLocomotion"
		ref_clip_speed = 2.1
	elif ads_active and smooth_speed_mps < 0.25:
		target_state = "AimRifle"
		ref_clip_speed = 1.0
	else:
		target_state = "StandingLocomotion"
		ref_clip_speed = 5.8 if smooth_speed_mps > 3.6 else 2.2

	if target_state != current_state_name:
		current_state_name = target_state
		playback.travel(StringName(target_state))

	anim_tree.set("parameters/StandingLocomotion/blend_position", smooth_speed_mps)
	anim_tree.set("parameters/CrouchLocomotion/blend_position", clampf(smooth_speed_mps, 0.0, 3.5))
	anim_tree.set("parameters/ProneLocomotion/blend_position", clampf(smooth_speed_mps, 0.0, 1.5))

	# Velocity-matched stride scaling prevents boot sliding between slow stalk and fast sprint
	if smooth_speed_mps > 0.12:
		current_stride_time_scale = clampf(smooth_speed_mps / maxf(ref_clip_speed, 0.5), 0.55, 1.85)
	else:
		current_stride_time_scale = 1.0
	anim_tree.advance(delta * current_stride_time_scale)

	# Sprint momentum banking & physiological breathing oscillator
	var target_lean: float = clampf(turn_rate_rad_s * (smooth_speed_mps * 1.4), -12.0, 12.0) if smooth_speed_mps > 1.8 else 0.0
	turn_lean_deg = lerpf(turn_lean_deg, target_lean, minf(delta * 8.0, 1.0))
	_apply_breathing_and_lean(delta, heart_rate_bpm, breath_hold, stance_id)


func _apply_breathing_and_lean(delta: float, heart_rate_bpm: float, breath_hold: bool, stance_id: int) -> void:
	if _target_skel == null:
		return
	var rate_hz: float = clampf(heart_rate_bpm / 60.0, 0.8, 3.2) * 0.28
	if not breath_hold:
		breathing_phase_rad = fmod(breathing_phase_rad + delta * rate_hz * TAU, TAU)
	var amp_deg: float = 0.25 if breath_hold else (2.4 if stance_id == 0 else 1.6) * clampf(heart_rate_bpm / 85.0, 0.75, 2.1)
	breathing_chest_pitch_deg = sin(breathing_phase_rad) * amp_deg

	var chest_idx: int = _target_skel.find_bone("Chest")
	var uchest_idx: int = _target_skel.find_bone("UpperChest")
	if chest_idx >= 0:
		var qc: Quaternion = _target_skel.get_bone_pose_rotation(chest_idx)
		var dc := Quaternion.from_euler(Vector3(deg_to_rad(breathing_chest_pitch_deg * 0.55), 0.0, deg_to_rad(turn_lean_deg)))
		_target_skel.set_bone_pose_rotation(chest_idx, (qc * dc).normalized())
	if uchest_idx >= 0:
		var qu: Quaternion = _target_skel.get_bone_pose_rotation(uchest_idx)
		var du := Quaternion.from_euler(Vector3(deg_to_rad(breathing_chest_pitch_deg * 0.45), 0.0, 0.0))
		_target_skel.set_bone_pose_rotation(uchest_idx, (qu * du).normalized())
