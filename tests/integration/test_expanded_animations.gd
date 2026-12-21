extends RefCounted

## Integration tests for Subphase P30.6:
## Verifies expanded chr_humanoid_anims_v1.glb (13 cyclic NLA clips including
## Cover_Lean_L, Cover_Lean_R, Gadget_Deploy, Sniper_Brace, Injury_Limp_Walk),
## LocomotionAnimController tactical action transitions, WildlifeLocomotionController
## AnimationPlayer sync hook, and RoadTrafficController suspension pitch/roll motion.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for P30.6 expanded animations test"]}

	var tree: SceneTree = host.get_tree()

	# 1. Verify CharacterVisualRig retargets all 13 Blender NLA clips cleanly
	var rig := CharacterVisualRig.new()
	rig.character_glb_path = CharacterVisualRig.CHARACTER_PATHS["operator_sniper"]
	host.add_child(rig)
	await tree.process_frame

	var expected_clips := [
		"Idle_Standing", "Walk_Fwd", "Sprint_Fwd", "Crouch_Idle", "Crouch_Walk",
		"Prone_Idle", "Prone_Crawl", "Aim_Rifle_Idle",
		"Cover_Lean_L", "Cover_Lean_R", "Gadget_Deploy", "Sniper_Brace", "Injury_Limp_Walk",
	]
	var missing_clips: Array[String] = []
	if rig.locomotion_anim != null:
		for cname: String in expected_clips:
			if not rig.locomotion_anim.loaded_clip_names.has(cname):
				missing_clips.append(cname)
	else:
		missing_clips.assign(expected_clips)
	if missing_clips.is_empty():
		passed += 1
	else:
		failed += 1
		errors.append("Missing retargeted clips in chr_humanoid_anims_v1.glb: %s" % str(missing_clips))

	# 2. Verify LocomotionAnimController transitions cleanly across new tactical action states
	if rig.locomotion_anim != null:
		var states_ok: bool = true
		for act: String in ["CoverLeanLeft", "CoverLeanRight", "GadgetDeploy", "SniperBrace", "InjuryLimp"]:
			if not rig.locomotion_anim.set_tactical_action(act):
				states_ok = false
			rig.locomotion_anim.update_locomotion(0.05, 0, 0.8 if act == "InjuryLimp" else 0.0)
			if rig.locomotion_anim.current_state_name != act:
				states_ok = false
		rig.locomotion_anim.clear_tactical_action()
		rig.locomotion_anim.update_locomotion(0.05, 0, 0.0)
		if states_ok and rig.locomotion_anim.current_state_name == "StandingLocomotion":
			passed += 1
		else:
			failed += 1
			errors.append("LocomotionAnimController tactical action transition failed (state=%s)" % rig.locomotion_anim.current_state_name)
	else:
		failed += 1
		errors.append("CharacterVisualRig.locomotion_anim is null")

	rig.queue_free()
	await tree.process_frame

	# 3. Verify WildlifeLocomotionController.sync_animation_player binds gait & speed_scale
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var walk_anim := Animation.new()
	walk_anim.length = 1.0
	lib.add_animation(&"Walk_Forage", walk_anim)
	ap.add_animation_library(&"", lib)
	host.add_child(ap)
	var wst := WildlifeLocomotionController.LocomotionState.new()
	wst.anim_clip = "Walk_Forage"
	wst.anim_speed_scale = 1.25
	var sync_ok: bool = WildlifeLocomotionController.sync_animation_player(wst, ap)
	if sync_ok and String(ap.current_animation) == "Walk_Forage" and is_equal_approx(ap.speed_scale, 1.25):
		passed += 1
	else:
		failed += 1
		errors.append("WildlifeLocomotionController.sync_animation_player failed")
	ap.queue_free()

	# 4. Verify RoadTrafficController vehicle suspension dive during braking
	var rtc := RoadTrafficController.new()
	rtc.auto_listen_events = false
	host.add_child(rtc)
	var wps: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, -60.0)]
	var tv := rtc.spawn_vehicle("susp_test_truck", "civilian", wps, 8.0)
	if tv != null:
		for _i: int in range(12):
			rtc.step_traffic(0.05)
		var speed_before_brake: float = tv.current_speed_mps
		rtc.register_dynamic_obstacle(tv.root_node.position + Vector3(0.0, 0.0, -6.0), 2.5, "roadblock")
		rtc.step_traffic(0.05)
		rtc.step_traffic(0.05)
		if speed_before_brake > 1.0 and tv.suspension_pitch_rad > 0.005:
			passed += 1
		else:
			failed += 1
			errors.append("RoadTrafficController braking suspension pitch did not engage (v=%.2f pitch=%.4f)" % [speed_before_brake, tv.suspension_pitch_rad])
	else:
		failed += 1
		errors.append("Failed to spawn suspension test truck")
	rtc.queue_free()
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
