extends RefCounted

## Integration tests for Stage 3.4 Locomotion Animation Suite & State Machine:
## 1. Blender-authored chr_humanoid_anims_v1.glb supplies all 8 cyclic NLA clips.
## 2. CharacterVisualRig initializes LocomotionAnimController (AnimationPlayer + AnimationTree).
## 3. State machine blends Idle -> Walk -> Sprint -> Crouch -> Prone -> VaultClimb cleanly
##    and drives real Skeleton3D bone pose motion across gait & stance transitions.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 3.4 locomotion anim test"]}

	var rig := CharacterVisualRig.new()
	rig.character_glb_path = "res://assets/characters/chr_operator_sniper_v1.glb"
	host.add_child(rig)

	var tree: SceneTree = host.get_tree()
	await tree.process_frame

	var loc: LocomotionAnimController = rig.locomotion_anim
	var expected_clips := [
		"Idle_Standing", "Walk_Fwd", "Sprint_Fwd",
		"Crouch_Idle", "Crouch_Walk", "Prone_Idle", "Prone_Crawl", "Aim_Rifle_Idle"
	]
	var clips_ok: bool = loc != null and loc.anim_tree != null and loc.anim_tree.active
	var missing_clips: Array[String] = []
	if clips_ok:
		for cname: String in expected_clips:
			if not (cname in loc.loaded_clip_names):
				missing_clips.append(cname)
		clips_ok = missing_clips.is_empty()
	if clips_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Missing AnimationTree or clips (%s)" % ", ".join(missing_clips))

	# 2. Walk -> Sprint speed blend space + oscillatory gait on LeftUpperLeg bone
	var skel: Skeleton3D = rig.skeleton
	var l_leg_idx: int = skel.find_bone("LeftUpperLeg")
	var hips_idx: int = skel.find_bone("Hips")
	var min_leg_ang: float = 99.0
	var max_leg_ang: float = -99.0
	for _i: int in range(35):
		rig.update_locomotion(0.03, 0, 2.5, false, false, 0.0)
		var q_leg: Quaternion = skel.get_bone_pose_rotation(l_leg_idx)
		var ex: float = q_leg.get_euler().x
		min_leg_ang = minf(min_leg_ang, ex)
		max_leg_ang = maxf(max_leg_ang, ex)

	rig.update_locomotion(0.10, 0, 6.0, false, false, 0.0)
	var sprint_blend: float = float(loc.anim_tree.get("parameters/StandingLocomotion/blend_position"))
	if loc.current_state_name == "StandingLocomotion" and (max_leg_ang - min_leg_ang) > 0.25 and sprint_blend > 3.0:
		passed += 1
	else:
		failed += 1
		errors.append("Standing walk/sprint gait blend failed: leg_span=%.2f sprint_blend=%.2f" % [
			max_leg_ang - min_leg_ang, sprint_blend
		])

	# 3. Crossfade transition to CrouchLocomotion -> ProneLocomotion drops Hips cleanly
	for _c: int in range(25):
		rig.update_locomotion(0.02, 1, 0.0, false, false, 0.0)
	var crouch_state_ok: bool = loc.current_state_name == "CrouchLocomotion"
	var crouch_y: float = skel.get_bone_pose_position(hips_idx).y

	for _p: int in range(30):
		rig.update_locomotion(0.02, 2, 0.0, false, false, 0.0)
	var prone_state_ok: bool = loc.current_state_name == "ProneLocomotion"
	var prone_y: float = skel.get_bone_pose_position(hips_idx).y

	if crouch_state_ok and prone_state_ok and crouch_y < 0.72 and prone_y < 0.26:
		passed += 1
	else:
		failed += 1
		errors.append("Crouch/Prone state transition failed: st=(%s,%s) y=(%.2f,%.2f)" % [
			str(crouch_state_ok), str(prone_state_ok), crouch_y, prone_y
		])

	# 4. AimRifle & VaultClimb transitions
	rig.update_locomotion(0.02, 0, 0.0, true, false, 0.0)
	var aim_ok: bool = loc.current_state_name == "AimRifle"
	rig.update_locomotion(0.02, 0, 2.0, false, true, 0.0)
	var vault_ok: bool = loc.current_state_name == "VaultClimb"
	if aim_ok and vault_ok:
		passed += 1
	else:
		failed += 1
		errors.append("AimRifle / VaultClimb transitions failed: aim=%s vault=%s" % [str(aim_ok), str(vault_ok)])

	rig.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
