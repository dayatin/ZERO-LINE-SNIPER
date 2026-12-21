extends RefCounted

## Subphase P29.5 Integration Suite — Human, Wildlife & Environmental Interactions.
## Verifies:
##   1. Downwind animal detects human scent at extended range and flees; upwind animal stays calm.
##   2. Heavy rain / blizzard attenuates scent detection range cleanly.
##   3. Wildlife alarm flushes emit EventBus.wildlife_alarm_triggered and queue AcousticPerceptionSensor cues
##      that elevate guard suspicion without revealing the sniper's exact position.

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
	var reg := WildlifeSpeciesRegistry.new()
	var deer_spec: Dictionary = reg.get_species("boreal_red_deer") # scent_radius_m = 32.0
	var needs := WildlifeNeedsController.AnimalNeedsState.new()

	# Wind blowing toward +X (5 m/s)
	var wind := Vector3(5.0, 0.0, 0.0)
	var sniper_pos := Vector3(0.0, 0.0, 0.0)

	# 1. Upwind deer at (-24, 0, 0) -> wind blows scent away -> NOT detected
	var up_res: Dictionary = WildlifeInteractionCoupler.evaluate_scent_detection(Vector3(-24.0, 0.0, 0.0), sniper_pos, deer_spec, wind, "clear_day", needs)
	_check(not bool(up_res.get("detected", true)), "Upwind deer at 24m does not smell sniper")

	# 2. Downwind deer at (+38, 0, 0) -> wind carries scent -> DETECTED & FLEEING
	var dn_res: Dictionary = WildlifeInteractionCoupler.evaluate_scent_detection(Vector3(38.0, 0.0, 0.0), sniper_pos, deer_spec, wind, "clear_day", needs)
	_check(bool(dn_res.get("detected", false)) and needs.activity == WildlifeNeedsController.ActivityState.FLEEING, "Downwind deer at 38m smells sniper and transitions to FLEEING")

	# 3. Blizzard attenuates downwind scent range -> deer at 38m NOT detected in storm
	var storm_res: Dictionary = WildlifeInteractionCoupler.evaluate_scent_detection(Vector3(38.0, 0.0, 0.0), sniper_pos, deer_spec, wind, "alpine_blizzard", null)
	_check(not bool(storm_res.get("detected", true)) and float(storm_res.get("weather_mult", 1.0)) < 0.5, "Blizzard masks downwind human scent")

	# 4. Wildlife alarm propagates into enemy AcousticPerceptionSensor -> elevates suspicion without omniscient lock
	var alarms: Array[String] = []
	var on_alarm := func(fid: String, _o: Vector3, _c: String) -> void: alarms.append(fid)
	EventBus.wildlife_alarm_triggered.connect(on_alarm)

	var guard_ac := AcousticPerceptionSensor.new()
	var guard_mem := AiMemoryBlackboard.new()
	var alerted: int = WildlifeInteractionCoupler.propagate_wildlife_alarm(
		"deer_herd_north",
		Vector3(38.0, 0.0, 0.0),
		"human_scent_flush",
		[{"sensor": guard_ac, "position": Vector3(60.0, 0.0, 0.0), "npc_id": "guard_north"}],
		1.0
	)
	_check(alerted == 1 and "deer_herd_north" in alarms, "Wildlife alarm emits EventBus signal and alerts nearby guard")
	var evs: Array[Dictionary] = guard_ac.step_acoustics(0.25)
	_check(evs.size() == 1 and str(evs[0].get("kind", "")) == "wildlife_alarm", "Guard receives wildlife_alarm acoustic cue")
	guard_mem.record_acoustic_stimulus(evs[0])
	_check(guard_mem.suspicion >= 0.35 and not guard_mem.has_known_player_pos, "Guard investigates flushed wildlife origin without omniscient player lock")

	EventBus.wildlife_alarm_triggered.disconnect(on_alarm)
	return {"passed": _passed, "failed": _failed, "errors": _errors}
