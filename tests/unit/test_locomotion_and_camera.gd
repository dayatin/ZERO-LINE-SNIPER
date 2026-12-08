extends RefCounted

## Unit tests for Stage 1.3 PlayerController stance metrics, stamina/HR/sway coupling,
## and PlayerCameraRig eye heights, pitch clamping, and ADS auto-return to First-Person.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var ctrl := PlayerController.new()
	ctrl._ensure_collider()

	# 1. Stance eye heights & capsule collider dimensions match Art Bible (1.68 / 1.10 / 0.38)
	var stand_ok: bool = is_equal_approx(ctrl.get_eye_height(), 1.68) and is_equal_approx(ctrl._capsule.height, 1.80)
	ctrl.request_stance(PlayerController.Stance.CROUCHING)
	var crouch_ok: bool = is_equal_approx(ctrl.get_eye_height(), 1.10) and is_equal_approx(ctrl._capsule.height, 1.22)
	ctrl.request_stance(PlayerController.Stance.PRONE)
	var prone_ok: bool = is_equal_approx(ctrl.get_eye_height(), 0.38) and is_equal_approx(ctrl._capsule.height, 0.50)

	if stand_ok and crouch_ok and prone_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Stance eye/capsule heights failed")

	# 2. Sway stability & silhouette reduction from Standing -> Crouch -> Prone
	ctrl.heart_rate_bpm = 62.0
	ctrl.request_stance(PlayerController.Stance.STANDING)
	var sway_stand: float = ctrl.get_sway_amplitude()
	var sil_stand: float = ctrl.get_silhouette_factor()
	ctrl.request_stance(PlayerController.Stance.CROUCHING)
	var sway_crouch: float = ctrl.get_sway_amplitude()
	ctrl.request_stance(PlayerController.Stance.PRONE)
	var sway_prone: float = ctrl.get_sway_amplitude()
	var sil_prone: float = ctrl.get_silhouette_factor()

	if sway_prone < sway_crouch and sway_crouch < sway_stand and sil_prone < sil_stand:
		passed += 1
	else:
		failed += 1
		errors.append("Stance sway/silhouette ordering invalid")

	# 3. Elevated heart rate increases sway amplitude
	var sway_rest: float = ctrl.get_sway_amplitude()
	ctrl.heart_rate_bpm = 145.0
	var sway_exerted: float = ctrl.get_sway_amplitude()
	if sway_exerted > sway_rest * 1.8:
		passed += 1
	else:
		failed += 1
		errors.append("Heart-rate sway coupling failed: rest=%.5f exerted=%.5f" % [sway_rest, sway_exerted])

	ctrl.free()

	# 4. PlayerCameraRig pitch clamp, FOV scaling, and ADS auto-return to First-Person
	var rig := PlayerCameraRig.new()
	rig._ensure_nodes()
	rig.apply_aim_delta(Vector2(0.5, -10.0)) # Extreme pitch up should clamp at +85 deg
	var pitch_clamped: bool = rig.pitch <= PlayerCameraRig.PITCH_MAX_RAD + 0.0001
	rig.third_person_requested = true
	rig.update_camera(0.5, 1.68, 0.0, 0.001, false, false)
	var tp_active_hip: bool = not rig.is_first_person_active
	rig.update_camera(0.5, 1.68, 0.0, 0.001, false, true)
	var fp_forced_ads: bool = rig.is_first_person_active and rig.camera.fov < 50.0

	if pitch_clamped and tp_active_hip and fp_forced_ads:
		passed += 1
	else:
		failed += 1
		errors.append("CameraRig clamp / TP-to-FP ADS override failed")

	rig.free()
	return {"passed": passed, "failed": failed, "errors": errors}
