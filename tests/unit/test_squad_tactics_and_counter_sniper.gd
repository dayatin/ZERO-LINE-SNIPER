extends RefCounted

## Unit tests for Stage 5.4 SquadCoordinator, Radio Disruption, Smoke LOS Blocking & CounterSniperController:
## 1. Vocal callouts work within <= 28m, while long-range (80m) radio alerts fail when the
##    RADIO_OPERATOR is killed or comms relay is disabled.
## 2. Deployed smoke screen occludes VisionPerceptionSensor line of sight across covered corridor.
## 3. CounterSniperController applies ballistic drop pitch compensation scaled to distance.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var sq := SquadCoordinator.new()
	var spotter := TacticalNpcAgent.new(); spotter.npc_id = "spotter"; spotter.position = Vector3(0.0, 0.0, 0.0)
	var close_mate := TacticalNpcAgent.new(); close_mate.npc_id = "close_mate"; close_mate.position = Vector3(18.0, 0.0, 0.0)
	var far_mate := TacticalNpcAgent.new(); far_mate.npc_id = "far_mate"; far_mate.position = Vector3(95.0, 0.0, 0.0)
	var radio_op := TacticalNpcAgent.new(); radio_op.npc_id = "radio_op"; radio_op.position = Vector3(12.0, 0.0, -5.0)
	sq.add_child(spotter); sq.add_child(close_mate); sq.add_child(far_mate); sq.add_child(radio_op)

	sq.register_member(spotter, SquadCoordinator.Role.PATROL)
	sq.register_member(close_mate, SquadCoordinator.Role.PATROL)
	sq.register_member(far_mate, SquadCoordinator.Role.PATROL)
	sq.register_member(radio_op, SquadCoordinator.Role.RADIO_OPERATOR)

	# 1. With alive RADIO_OPERATOR -> broadcast reaches both close (18m) & far (95m) squadmates
	var reach_with_radio: int = sq.broadcast_threat_intel(spotter, Vector3(0.0, 2.0, -120.0), 0.9)
	# Kill RADIO_OPERATOR -> squad radio breaks; spotter's callout only reaches close_mate (18m <= 28m)
	far_mate.fsm.reset()
	far_mate.memory.reset()
	radio_op._ensure_rig()
	if radio_op.visual_rig != null:
		radio_op.visual_rig.damage_reactor.is_dead = true
	else:
		sq.radio_relay_intact = false
	var radio_dead_flag: bool = not sq.is_radio_network_active()
	var reach_no_radio: int = sq.broadcast_threat_intel(spotter, Vector3(0.0, 2.0, -120.0), 0.9)

	if reach_with_radio == 3 and radio_dead_flag and reach_no_radio == 1 and far_mate.fsm.current_state == AiCognitiveStateMachine.State.UNAWARE:
		passed += 1
	else:
		failed += 1
		errors.append("Radio disruption check failed: with_radio=%d dead_flag=%s no_radio=%d far_state=%s" % [
			reach_with_radio, str(radio_dead_flag), reach_no_radio, far_mate.fsm.get_state_name()
		])

	# 2. Smoke Screen blocks VisionPerceptionSensor LOS cleanly
	var sc := sq.deploy_smoke_screen(Vector3(0.0, 0.0, -40.0), 7.0, 10.0)
	var vision := VisionPerceptionSensor.new()
	var vis_std := StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.STANDING, 0.0, "default_tactical", "boreal_alpine", 0.0, 1.0, 0.0, 1.0
	)
	var v_open := vision.step_vision(Vector3(0.0, 1.6, 0.0), Vector3.FORWARD, Vector3(0.0, 1.6, -80.0), vis_std, 0.5, null, [], "npc", [])
	var v_smoked := vision.step_vision(Vector3(0.0, 1.6, 0.0), Vector3.FORWARD, Vector3(0.0, 1.6, -80.0), vis_std, 0.5, null, [], "npc", sq.get_smoke_volumes())
	if bool(v_open["has_los"]) and v_smoked["status"] == "smoke_occluded" and not bool(v_smoked["has_los"]):
		passed += 1
	else:
		failed += 1
		errors.append("Smoke occlusion failed: open=%s smoked=%s sc=%s" % [str(v_open), str(v_smoked), str(sc != null)])

	# 3. CounterSniperController applies higher elevation drop compensation at 400m than 100m
	var cs := CounterSniperController.new()
	var db := WeaponDatabase.new(); db.load_all()
	var ammo: AmmoSpec = db.get_ammo("762_match")
	var d100: Vector3 = cs.compute_compensated_launch_dir(Vector3(0.0, 5.0, 0.0), Vector3(0.0, 5.0, -100.0), ammo)
	var p100: float = cs.last_aim_pitch_rad
	var d400: Vector3 = cs.compute_compensated_launch_dir(Vector3(0.0, 5.0, 0.0), Vector3(0.0, 5.0, -400.0), ammo)
	var p400: float = cs.last_aim_pitch_rad
	if d100.y > 0.0 and p400 > p100 * 3.0 and d400.length() > 0.99:
		passed += 1
	else:
		failed += 1
		errors.append("Counter-sniper ballistic pitch compensation failed: p100=%.5f p400=%.5f" % [p100, p400])

	sq.free()
	return {"passed": passed, "failed": failed, "errors": errors}
