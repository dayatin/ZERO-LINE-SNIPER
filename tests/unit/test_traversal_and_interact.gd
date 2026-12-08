extends RefCounted

## Unit tests for Stage 1.4 Interactable contract, ClimbableVolume bounds,
## and PlayerCameraRig lateral lean roll/offset.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Interactable toggle + one-shot gating
	var sw := Interactable.new()
	sw.name = "RangeBellSwitch"
	sw.prompt_label = "Activate Range Targets"
	var p1: String = sw.get_prompt_text()
	var ok1: bool = sw.interact(null)
	var p2: String = sw.get_prompt_text()
	sw.one_shot = true
	var blocked_second: bool = not sw.interact(null)
	if p1 == "Activate Range Targets" and ok1 and sw.is_active and "[ON]" in p2 and blocked_second:
		passed += 1
	else:
		failed += 1
		errors.append("Interactable toggle/one-shot contract failed")
	sw.free()

	# 2. ClimbableVolume top/bottom & dismount calculation
	var ladder := ClimbableVolume.new()
	ladder.position = Vector3(2.0, 0.0, -5.0)
	ladder.top_y_offset = 3.2
	ladder.top_dismount_forward_offset = 0.7
	var dismount: Vector3 = ladder.get_top_dismount_position()
	if is_equal_approx(ladder.get_world_top_y(), 3.2) and dismount.y > 3.2 and dismount.z < -5.5:
		passed += 1
	else:
		failed += 1
		errors.append("ClimbableVolume dismount math failed: %s" % str(dismount))
	ladder.free()

	# 3. Camera rig smooth lean lateral offset & roll angle
	var rig := PlayerCameraRig.new()
	rig._ensure_nodes()
	rig.yaw = 0.0
	for _i in range(25):
		rig.update_camera(0.02, 1.68, 0.0, 0.0, false, false, 1.0)
	if rig.current_lean_amount > 0.90 and rig.camera.position.x > 0.34 and rig.camera.rotation.z < -0.14:
		passed += 1
	else:
		failed += 1
		errors.append("Camera lean offset/roll failed: lean=%.2f pos=%s rot=%s" % [
			rig.current_lean_amount, str(rig.camera.position), str(rig.camera.rotation)
		])
	rig.free()

	return {"passed": passed, "failed": failed, "errors": errors}
