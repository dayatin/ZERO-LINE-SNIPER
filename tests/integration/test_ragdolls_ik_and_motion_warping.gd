extends RefCounted

## Subphase P28.6 Integration Suite — PhysicalBone3D Ragdolls, Impulse Transfer & Cover-Snap Motion Warping.
## Verifies:
##   1. RagdollPhysicsController builds 8 PhysicalBone3D bodies over a real 27-bone Skeleton3D character.
##   2. CharacterDamageReactor lethal hit activates ragdoll with clamped hit-zone ballistic impulse (HEAD -> Head).
##   3. RagdollPhysicsController auto-settles physics after settle_timeout_s to protect iGPU/mobile budgets.
##   4. MotionWarper directional cover-snap warp smoothly aligns position and facing yaw onto cover normal.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	# 1. Instantiate real rigged CharacterVisualRig and attach RagdollPhysicsController
	var rig := CharacterVisualRig.new()
	rig.character_glb_path = "res://assets/characters/chr_enemy_rifleman_v1.glb"
	host.add_child(rig)
	_check(rig.skeleton != null, "Real rigged chr_enemy_rifleman_v1.glb Skeleton3D loads cleanly")

	var ragdoll := RagdollPhysicsController.new()
	var bone_count: int = ragdoll.setup_for_skeleton(rig.skeleton)
	_check(bone_count == 8 and ragdoll.simulator != null, "RagdollPhysicsController creates 8 lean PhysicalBone3D bodies on canonical skeleton")

	# 2. Wire into CharacterDamageReactor -> lethal HEAD shot activates ragdoll with clamped Head impulse
	rig.damage_reactor.ragdoll_controller = ragdoll
	rig.damage_reactor.trigger_hit("HEAD", 140.0, 0.0, Vector3(0.0, 0.2, -1.0))
	_check(ragdoll.is_active and not ragdoll.is_settled, "Lethal headshot activates PhysicalBone3D ragdoll simulation")
	_check(ragdoll.last_impulse_bone == "Head", "HEAD hit routes ballistic impulse to Head PhysicalBone3D")
	_check(ragdoll.last_impulse_applied.length() <= RagdollPhysicsController.MAX_BALLISTIC_IMPULSE + 0.01, "Ballistic ragdoll impulse stays realistically clamped")

	# 3. Auto-settle timeout puts ragdoll physics to sleep
	_check(not ragdoll.step_ragdoll(1.5), "Ragdoll remains active at 1.5s / 3.2s")
	_check(ragdoll.step_ragdoll(2.0) and ragdoll.is_settled and not ragdoll.is_active, "Ragdoll auto-settles cleanly after settle_timeout_s")

	# 4. MotionWarper cover-snap alignment
	var mw := MotionWarper.new()
	mw.begin_cover_snap_warp(Vector3(0.0, 0.0, 0.0), Vector3(2.0, 0.0, -2.0), Vector3(0.0, 0.0, 1.0), 0.0, 0.30)
	var mid: Dictionary = mw.step_cover_snap_warp(0.15)
	_check(not bool(mid.get("done", true)) and (mid.get("pos", Vector3.ZERO) as Vector3).length() > 0.5, "Cover-snap warp smoothly interpolates mid-transition")
	var end_st: Dictionary = mw.step_cover_snap_warp(0.20)
	_check(bool(end_st.get("done", false)) and (end_st.get("pos", Vector3.ZERO) as Vector3).is_equal_approx(Vector3(2.0, 0.0, -2.0)), "Cover-snap warp settles cleanly onto exact cover anchor")

	# Strict cleanup to guarantee zero leaked PhysicsBody RIDs
	ragdoll.cleanup()
	rig.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
