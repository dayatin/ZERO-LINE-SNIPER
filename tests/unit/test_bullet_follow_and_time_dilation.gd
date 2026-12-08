extends RefCounted

## Unit tests for Stage 7.2 BulletFollowCamera & Slow-Motion Time Dilation:
## 1. Phase state progression LAUNCH_CHASE -> TERMINAL_APPROACH -> IMPACT_LINGER -> INACTIVE.
## 2. Engine.time_scale ramp down (0.24 -> 0.14) and strict restoration to 1.0 on finish and cancel.
## 3. OFF policy blocking qualification & PlayerCameraRig ownership restoration.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var bcam := BulletFollowCamera.new()
	bcam.auto_listen_events = false
	var cin_rig := CinematicCameraRig.new()
	var p_rig := PlayerCameraRig.new()
	p_rig._ensure_nodes()

	# 1. Policy OFF returns qualifies == false immediately
	bcam.policy = BulletFollowCamera.Policy.OFF
	var solver := BallisticsSolver.new()
	var off_res: Dictionary = bcam.evaluate_shot_qualification(Vector3.ZERO, Vector3.FORWARD, null, solver, null)
	if not bool(off_res.get("qualifies", true)):
		passed += 1
	else:
		failed += 1
		errors.append("Policy OFF failed to disable bullet-cam qualification")

	# 2. Full phase transitions & Engine.time_scale restoration across flight -> terminal -> impact linger -> done
	bcam.policy = BulletFollowCamera.Policy.CINEMATIC
	bcam.apply_engine_time_scale = true
	var proj := ProjectileManager.ProjectileState.new()
	proj.active = true
	proj.origin = Vector3(0.0, 2.0, 0.0)
	proj.pos = Vector3(0.0, 2.0, -30.0)
	proj.vel = Vector3(0.0, 0.0, -820.0)
	var impact_tgt := Vector3(0.0, 2.0, -100.0)

	bcam.begin_follow(proj, impact_tgt, cin_rig, p_rig)
	var ts_launch: float = Engine.time_scale
	var cam_claimed: bool = cin_rig.camera.current and not p_rig.camera.current

	# Advance projectile inside terminal approach (<18m)
	proj.pos = Vector3(0.0, 2.0, -86.0)
	bcam.step_bullet_cam(0.05)
	var in_terminal: bool = (bcam.phase == BulletFollowCamera.Phase.TERMINAL_APPROACH)
	var ts_terminal: float = Engine.time_scale

	# Projectile impacts -> enters IMPACT_LINGER -> completes recover to 1.0x
	bcam._on_projectile_impacted({"hit_pos": impact_tgt})
	bcam.step_bullet_cam(0.02)
	var in_linger: bool = (bcam.phase == BulletFollowCamera.Phase.IMPACT_LINGER)
	for _s: int in range(6):
		bcam.step_bullet_cam(0.20)
	var restored: bool = (
		bcam.phase == BulletFollowCamera.Phase.INACTIVE
		and is_equal_approx(Engine.time_scale, 1.0)
		and not cin_rig.camera.current
		and p_rig.camera.current
	)
	if cam_claimed and ts_launch < 0.30 and in_terminal and ts_terminal < 0.20 and in_linger and restored:
		passed += 1
	else:
		failed += 1
		errors.append("BulletCam phases/time_scale failed: term=%s ling=%s rest=%s ts=%.2f" % [str(in_terminal), str(in_linger), str(restored), Engine.time_scale])

	# 3. Mid-flight cancel_follow restores Engine.time_scale = 1.0 and PlayerCameraRig immediately
	proj.active = true
	proj.pos = Vector3(0.0, 2.0, -20.0)
	bcam.begin_follow(proj, impact_tgt, cin_rig, p_rig)
	bcam.cancel_follow()
	if bcam.phase == BulletFollowCamera.Phase.INACTIVE and is_equal_approx(Engine.time_scale, 1.0) and p_rig.camera.current:
		passed += 1
	else:
		failed += 1
		errors.append("cancel_follow() failed to reset Engine.time_scale or restore camera")

	bcam.free()
	cin_rig.free()
	p_rig.free()
	return {"passed": passed, "failed": failed, "errors": errors}
