extends RefCounted

## Unit tests for Stage 5.2 Multi-Modal Perception:
## 1. StealthCamouflageEvaluator contrasts prone+foliage+blizzard vs standing+clear+sunlit glint.
## 2. AcousticPerceptionSensor separates 343 m/s speed-of-sound delay, supersonic crack vs
##    suppressed subsonic shots, and weather masking attenuation in heavy rain.
## 3. Repeat unsuppressed shots from same nest narrow triangulation cone (42 -> 26 -> 10 deg),
##    while >18 m relocation resets triangulation width back to 42 deg.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Camouflage, weather & ADS glint math
	var vis_stealth: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.PRONE, 0.0, "boreal_ghillie", "boreal_alpine", 0.65, 0.35, 0.0, 0.2
	)
	var vis_exposed: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
		PlayerController.Stance.STANDING, 4.5, "default_tactical", "boreal_alpine", 0.0, 1.0, 0.75, 1.0
	)
	if (
		float(vis_exposed["visibility_score"]) > float(vis_stealth["visibility_score"]) * 4.0
		and float(vis_exposed["effective_detect_range_m"]) > float(vis_stealth["effective_detect_range_m"]) * 3.0
		and bool(vis_exposed["glint_detected"])
		and not bool(vis_stealth["glint_detected"])
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stealth visibility differentiation failed: stealth=%s exposed=%s" % [str(vis_stealth), str(vis_exposed)])

	# 2. Acoustic 343 m/s crack vs muzzle report & weather attenuation
	var ac := AcousticPerceptionSensor.new()
	var db := WeaponDatabase.new()
	db.load_all()
	var ammo_match: AmmoSpec = db.get_ammo("762_match")
	var ammo_sub: AmmoSpec = db.get_ammo("762_subsonic")

	var sniper_pos := Vector3(0.0, 5.0, 0.0)
	var listener_pos := Vector3(0.0, 5.0, -140.0) # 140m away

	# Suppressed subsonic shot at 140m -> outside 28m suppressed radius -> zero queued events!
	ac.queue_gunshot(sniper_pos, "s90_whisper", ammo_sub, listener_pos, 1.0)
	var sub_count: int = ac.pending_sounds.size()

	# Unsuppressed supersonic shot at 140m -> queues early crack (~0.15s) + delayed muzzle report (~0.408s)
	ac.queue_gunshot(sniper_pos, "mr762_talon", ammo_match, listener_pos, 1.0)
	var match_count: int = ac.pending_sounds.size()
	var step_crack: Array[Dictionary] = ac.step_acoustics(0.20)
	var crack_first: bool = step_crack.size() == 1 and step_crack[0]["kind"] == "supersonic_crack"
	var step_report: Array[Dictionary] = ac.step_acoustics(0.25)
	var report_second: bool = step_report.size() == 1 and step_report[0]["kind"] == "muzzle_report"

	# Heavy rain acoustic masking (1.48x) cuts 140m supersonic crack detection (165/1.48=111m)
	ac.reset()
	ac.queue_gunshot(sniper_pos, "mr762_talon", ammo_match, listener_pos, 1.48)
	var masked_no_crack: bool = ac.pending_sounds.size() == 1 and ac.pending_sounds[0]["kind"] == "muzzle_report"

	if sub_count == 0 and match_count == 2 and crack_first and report_second and masked_no_crack:
		passed += 1
	else:
		failed += 1
		errors.append("Acoustic delay/suppression/masking failed: sub=%d match=%d crack=%s report=%s masked=%s" % [
			sub_count, match_count, str(crack_first), str(report_second), str(masked_no_crack)
		])

	# 3. Progressive Repeat-Shot Triangulation & Relocation Reset (GDD Pillar 2)
	ac.reset()
	ac.queue_gunshot(sniper_pos, "mr762_talon", ammo_match, listener_pos, 1.0)
	ac.step_acoustics(0.6)
	var cone1: float = ac.current_bearing_cone_deg
	ac.queue_gunshot(sniper_pos + Vector3(3.0, 0.0, 0.0), "mr762_talon", ammo_match, listener_pos, 1.0)
	ac.step_acoustics(0.6)
	var cone2: float = ac.current_bearing_cone_deg
	ac.queue_gunshot(sniper_pos + Vector3(-2.0, 0.0, 1.5), "mr762_talon", ammo_match, listener_pos, 1.0)
	ac.step_acoustics(0.6)
	var cone3: float = ac.current_bearing_cone_deg
	# Relocate 30m away -> uncertainty cone resets wide!
	ac.queue_gunshot(sniper_pos + Vector3(30.0, 0.0, 0.0), "mr762_talon", ammo_match, listener_pos, 1.0)
	ac.step_acoustics(0.6)
	var cone_reloc: float = ac.current_bearing_cone_deg

	if cone1 >= 40.0 and cone2 < cone1 and cone3 <= 12.0 and cone_reloc >= 40.0:
		passed += 1
	else:
		failed += 1
		errors.append("Triangulation cone progression failed: %.1f -> %.1f -> %.1f -> reloc %.1f" % [
			cone1, cone2, cone3, cone_reloc
		])

	return {"passed": passed, "failed": failed, "errors": errors}
