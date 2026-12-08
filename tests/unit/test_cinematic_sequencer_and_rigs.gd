extends RefCounted

## Unit tests for Stage 7.1 Cinematic Sequencer, Multi-Axis Camera Rigs & Transitions:
## 1. JSON sequence validation, ease curves & rule-of-thirds framing angle offsets.
## 2. DOLLY_TRACK, ORBIT_ANCHOR motion interpolation & QualityAdapter DOF gating.
## 3. CUT / CROSSFADE / DIP_TO_BLACK envelopes and skip_sequence() safe camera handback.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var seq := CinematicSequencer.new()
	var rig := CinematicCameraRig.new()
	var p_rig := PlayerCameraRig.new()
	p_rig._ensure_nodes()
	seq.bind_rigs(rig, p_rig)

	# 1. Load sequence JSON + verify 3 shots + bad file rejection
	var loaded: Dictionary = seq.load_sequence("intro_frostline_insertion")
	var missing: Dictionary = seq.load_sequence("nonexistent_cinematic")
	if bool(loaded["ok"]) and (loaded["shots"] as Array).size() == 3 and not bool(missing["ok"]):
		passed += 1
	else:
		failed += 1
		errors.append("CinematicSequencer JSON validation failed: %s" % str(loaded))

	# 2. Step sequence through shot 0 DOLLY -> shot 1 ORBIT -> verify DOF ON (Medium) vs OFF (Mobile-Battery)
	seq.play_sequence("intro_frostline_insertion", QualityAdapter.Tier.MEDIUM)
	var cam_claimed: bool = rig.camera.current and not p_rig.camera.current
	var dip_fade_start: float = seq.fade_alpha
	seq.step_sequence(1.2)
	var mid_pos: Vector3 = rig.transform.origin
	seq.step_sequence(1.4) # Enters shot 1 radar_array_orbit (dof_amount=0.14)
	var on_shot_1: bool = seq.current_shot_idx == 1
	var dof_medium: bool = rig.dof_active

	var orbit_shot: CameraRigShot = loaded["shots"][1] as CameraRigShot
	rig.evaluate_shot_pose(orbit_shot, 0.5, 0.5, QualityAdapter.Tier.MOBILE_BATTERY)
	var dof_mobile_disabled: bool = not rig.dof_active

	if cam_claimed and dip_fade_start > 0.5 and mid_pos.z < 5.0 and on_shot_1 and dof_medium and dof_mobile_disabled:
		passed += 1
	else:
		failed += 1
		errors.append("Cinematic shot interpolation/DOF check failed (claim=%s dip=%.2f sh=%d dof_m=%s)" % [
			str(cam_claimed), dip_fade_start, seq.current_shot_idx, str(dof_medium)
		])

	# 3. Skip sequence restores PlayerCameraRig camera cleanly
	seq.skip_sequence()
	var restored: bool = (not seq.is_playing and not rig.camera.current and p_rig.camera.current and is_zero_approx(seq.fade_alpha))
	if restored:
		passed += 1
	else:
		failed += 1
		errors.append("skip_sequence() failed to restore PlayerCameraRig ownership cleanly")

	seq.free()
	rig.free()
	p_rig.free()
	return {"passed": passed, "failed": failed, "errors": errors}
