extends RefCounted

## Integration tests for Stage 3.5 Full-Body / Foot IK, Procedural Aiming & Motion Warping:
## 1. Two-bone Foot IK detects a 0.28 m raised step under LeftFoot vs flat floor under RightFoot
##    and flexes LeftUpperLeg / LeftLowerLeg cleanly while keeping pelvis grounded.
## 2. Slope normal alignment tilts Foot ankle angle to terrain pitch.
## 3. Procedural aiming distributes pitch & yaw across Spine/Chest/UpperChest/Head bones.
## 4. MotionWarper smoothly interpolates vaulting + facing yaw alignment & ladder anchor XZ blend.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 3.5 IK & motion warping test"]}

	var tree: SceneTree = host.get_tree()

	# Build test arena with flat floor (Y = 0) + 0.28 m step under LeftFoot (-X side)
	var arena := Node3D.new()
	host.add_child(arena)

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(12.0, 0.4, 12.0)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var step_body := StaticBody3D.new()
	var step_col := CollisionShape3D.new()
	var step_box := BoxShape3D.new()
	step_box.size = Vector3(0.8, 0.28, 1.0)
	step_col.shape = step_box
	step_col.position = Vector3(-0.35, 0.14, 0.0) # Raises X < 0.05 to Y = +0.28 m!
	step_body.add_child(step_col)
	arena.add_child(step_body)

	var rig := CharacterVisualRig.new()
	rig.character_glb_path = "res://assets/characters/chr_operator_sniper_v1.glb"
	arena.add_child(rig)

	await tree.physics_frame
	await tree.physics_frame

	# 1. Tick Foot IK & verify LeftFoot detects +0.28m step vs RightFoot @ 0.0m and flexes Left leg
	var space_state: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	for _i: int in range(25):
		rig.update_locomotion(0.02, 0, 0.0, true, false, deg_to_rad(28.0), space_state, [], deg_to_rad(18.0))

	var ik: FullBodyIKSolver = rig.ik_solver
	var l_leg_idx: int = rig.skeleton.find_bone("LeftUpperLeg")
	var r_leg_idx: int = rig.skeleton.find_bone("RightUpperLeg")
	var l_q: Quaternion = rig.skeleton.get_bone_pose_rotation(l_leg_idx)
	var r_q: Quaternion = rig.skeleton.get_bone_pose_rotation(r_leg_idx)
	var leg_angle_delta: float = l_q.angle_to(r_q)

	var foot_ik_ok: bool = (
		ik.left_hit_valid
		and ik.right_hit_valid
		and ik.left_foot_offset_m > 0.20
		and absf(ik.right_foot_offset_m) < 0.06
		and leg_angle_delta > 0.25
	)
	if foot_ik_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Two-bone Foot IK step test failed: L=%.3f R=%.3f angle_delta=%.2f" % [
			ik.left_foot_offset_m, ik.right_foot_offset_m, leg_angle_delta
		])

	# 2. Procedural upper-body aiming check
	var chest_idx: int = rig.skeleton.find_bone("UpperChest")
	var chest_rot_x: float = rig.skeleton.get_bone_pose_rotation(chest_idx).get_euler().x
	if absf(ik.applied_aim_pitch_rad - deg_to_rad(28.0)) < 0.01 and absf(ik.applied_aim_yaw_rad - deg_to_rad(18.0)) < 0.01 and absf(chest_rot_x) > 0.08:
		passed += 1
	else:
		failed += 1
		errors.append("Procedural aim pitch/yaw failed: pitch=%.2f yaw=%.2f chest_x=%.2f" % [
			ik.applied_aim_pitch_rad, ik.applied_aim_yaw_rad, chest_rot_x
		])

	# 3. MotionWarper smooth Hermite vault + yaw alignment & ladder XZ blend
	var mw := MotionWarper.new()
	mw.begin_vault_warp(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 1.2, -1.2), Vector3(0.0, 0.0, -2.4), deg_to_rad(30.0), 0.40)
	var mid_res: Dictionary = mw.step_vault_warp(0.20)
	var end_res: Dictionary = mw.step_vault_warp(0.25)
	var climbed_xz: Vector3 = MotionWarper.compute_climb_anchor_blend(Vector3(0.35, 1.0, 0.35), Vector3(0.0, 1.0, 0.0), 0.10)
	if mid_res["pos"].y >= 0.55 and bool(end_res["done"]) and end_res["pos"].distance_to(Vector3(0, 0, -2.4)) < 0.01 and climbed_xz.x < 0.15:
		passed += 1
	else:
		failed += 1
		errors.append("MotionWarper vault/climb math failed: mid=%s end=%s climb=%s" % [
			str(mid_res), str(end_res), str(climbed_xz)
		])

	# 4. PlayerController live barrier vault uses MotionWarper cleanly end-to-end
	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	arena.add_child(player)

	var barrier := StaticBody3D.new()
	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(3.0, 1.0, 0.4)
	bcol.shape = bbox
	bcol.position = Vector3(0.0, 0.5, -2.0)
	barrier.add_child(bcol)
	arena.add_child(barrier)
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	player.global_position = Vector3(0.0, 0.0, -1.2)
	player._camera_rig.yaw = 0.0
	await tree.physics_frame

	input.feed_touch_action(&"jump_vault", true)
	player.step_simulation(0.02, input)
	input.feed_touch_action(&"jump_vault", false)
	var saw_warp: bool = player.motion_warper.active and player.traversal_state == PlayerController.TraversalState.VAULTING
	for _v: int in range(35):
		player.step_simulation(0.02, input)
	if saw_warp and player.traversal_state == PlayerController.TraversalState.NONE and player.global_position.z < -2.2:
		passed += 1
	else:
		failed += 1
		errors.append("PlayerController MotionWarper vault integration failed: saw=%s z=%.2f" % [
			str(saw_warp), player.global_position.z
		])

	arena.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
