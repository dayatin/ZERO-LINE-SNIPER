extends RefCounted

## Subphase P28.3 Integration & Unit Suite — Patrols, Investigation, Perception & Threat Detection.
## Verifies:
##   1. AcousticPerceptionSensor.queue_drone_noise() detects low-altitude drone hovers & ignores silent high-altitude flight.
##   2. AiMemoryBlackboard elevates suspicion on drone_noise arrival without omniscient player position lock.
##   3. VisionPerceptionSensor.evaluate_gadget_beam_detection() spots optical laser tripwires inside FOV/range and rejects outside-FOV/fogged beams.
##   4. TacticalPatrolInvestigator generates adaptive 4-point sector sweeps and completes clearance systematically.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	# 1. Drone acoustic detection: silent high-altitude ignored, low-altitude hover queued & raises suspicion
	var ac := AcousticPerceptionSensor.new()
	var mem := AiMemoryBlackboard.new()
	var listener_pos := Vector3(0.0, 0.0, -30.0)
	var drone_pos := Vector3(5.0, 6.0, -24.0)

	_check(not ac.queue_drone_noise(drone_pos, 0.0, listener_pos, 1.0, "guard_1"), "Silent high-altitude drone (0 m noise) is not heard")
	_check(ac.queue_drone_noise(drone_pos, 24.0, listener_pos, 1.0, "guard_1"), "Low-altitude hovering drone within 24m is queued")
	var arrived: Array[Dictionary] = ac.step_acoustics(0.25)
	_check(arrived.size() == 1 and str(arrived[0].get("kind", "")) == "drone_noise", "Drone acoustic event arrives after speed-of-sound delay")
	mem.record_acoustic_stimulus(arrived[0])
	_check(mem.suspicion >= 0.45 and not mem.has_known_player_pos, "Drone noise raises suspicion without omnisciently revealing sniper position")

	# 2. Vision gadget beam detection (laser tripwire)
	var vis := VisionPerceptionSensor.new()
	var eye := Vector3(0.0, 1.6, 0.0)
	var fwd := Vector3(0.0, 0.0, -1.0)
	var det_ok: Dictionary = vis.evaluate_gadget_beam_detection(eye, fwd, Vector3(1.5, 0.8, -12.0), 22.0, 1.0)
	_check(bool(det_ok.get("detected", false)), "Guard spots armed laser tripwire beam within FOV & range")
	var det_behind: Dictionary = vis.evaluate_gadget_beam_detection(eye, fwd, Vector3(0.0, 0.8, 10.0), 22.0, 1.0)
	_check(not bool(det_behind.get("detected", true)) and str(det_behind.get("reason", "")) == "outside_fov", "Tripwire behind guard is outside FOV")
	var det_fog: Dictionary = vis.evaluate_gadget_beam_detection(eye, fwd, Vector3(0.0, 0.8, -16.0), 22.0, 0.45)
	_check(not bool(det_fog.get("detected", true)) and str(det_fog.get("reason", "")) == "out_of_range", "Dense fog/blizzard shrinks tripwire visibility range")

	# 3. TacticalPatrolInvestigator adaptive sector sweep
	var inv := TacticalPatrolInvestigator.new()
	var wps_tight: Array[Vector3] = inv.begin_investigation(Vector3(10.0, 0.0, -20.0), "tripwire_spotted", Vector3(0.0, 0.0, -20.0), 45.0)
	_check(wps_tight.size() == 4 and inv.sweep_radius_m <= 8.0, "Focused tripwire clue generates tight 4-point search diamond")
	var wps_wide: Array[Vector3] = inv.begin_investigation(Vector3(10.0, 0.0, -20.0), "acoustic_gunshot", Vector3(0.0, 0.0, -20.0), 60.0)
	_check(wps_wide.size() == 4 and inv.sweep_radius_m >= 15.0, "Wide acoustic bearing generates broader 4-point sector sweep")

	var finished: bool = false
	for i: int in range(4):
		var target_wp: Vector3 = inv.get_current_waypoint()
		var st: Dictionary = inv.step_sweep(target_wp, 2.0)
		if bool(st.get("completed", false)):
			finished = true
	_check(finished and not inv.active_sweep and inv.sweeps_completed == 1, "Patrol investigator systematically clears all 4 waypoints and marks sector clear")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
