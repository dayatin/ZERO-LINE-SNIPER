extends RefCounted

## Unit tests for Stage 6.2 Narrative Architecture, Briefings, Dialogue & Recon Planning:
## 1. BriefingSpec loading, validation & regional persistence flag resolution.
## 2. DialogueController priority queueing, non-overlapping playback, and one_shot dedup.
## 3. ReconPlanner WeaponDatabase validation, stealth/storm advisories & invalid input rejection.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. BriefingSpec load, validation & dynamic regional intel
	var brief: BriefingSpec = BriefingSpec.load_for_mission("op_frostline_relay")
	var v_errs: Array[String] = brief.validate() if brief != null else ["missing briefing"]
	var dyn_empty: Array[String] = brief.resolve_dynamic_intel(PackedStringArray()) if brief != null else []
	var dyn_flagged: Array[String] = brief.resolve_dynamic_intel(PackedStringArray(["supply_convoy_cut"])) if brief != null else []
	if brief != null and v_errs.is_empty() and brief.recon_pois.size() == 4 and dyn_empty.is_empty() and dyn_flagged.size() == 1:
		passed += 1
	else:
		failed += 1
		errors.append("BriefingSpec load or regional intel resolution failed: %s" % str(v_errs))

	# 2. DialogueController priority sorting & one_shot deduplication
	var dlg := DialogueController.new()
	dlg.auto_listen_events = false
	var loaded_bank: bool = dlg.load_comms_bank()
	dlg.queue_trigger("mission_state:ACTIVE") # priority 10 -> starts immediately
	dlg.queue_trigger("objective_done:download_telemetry") # priority 18
	dlg.queue_trigger("ai_state:Combat") # priority 40 -> jumps front of queue ahead of p18
	var first_id: String = str(dlg.active_line.get("id", ""))
	var next_queued_id: String = str(dlg.queue[0].get("id", "")) if not dlg.queue.is_empty() else ""
	var dup_added: int = dlg.queue_trigger("mission_state:ACTIVE")
	dlg.step_dialogue(5.0) # Finish first line -> should advance to priority 40 'combat_compromised'
	var second_id: String = str(dlg.active_line.get("id", ""))
	if loaded_bank and first_id == "mission_start_frostline" and next_queued_id == "combat_compromised" and dup_added == 0 and second_id == "combat_compromised":
		passed += 1
	else:
		failed += 1
		errors.append("DialogueController priority/one_shot failed (1st=%s next=%s 2nd=%s dup=%d)" % [first_id, next_queued_id, second_id, dup_added])
	dlg.free()

	# 3. ReconPlanner loadout validation & Ghost vs Subsonic blizzard readiness logic
	var mdb := MissionDatabase.new()
	mdb.load_all()
	var wdb := WeaponDatabase.new()
	wdb.load_all()
	var planner := ReconPlanner.new()
	planner.initialize(mdb.get_mission("op_frostline_relay"), brief, wdb)
	planner.select_insertion_window("overcast_day")
	var bad_loadout: Dictionary = planner.select_loadout("nonexistent_rifle", "762_match", "optic_ffp_4_16")
	var loud_res: Dictionary = planner.select_loadout("mr762_talon", "762_match", "optic_ffp_4_16")
	var stealth_warn: bool = false
	for adv: String in planner.advisories:
		if adv.begins_with("STEALTH_RISK"):
			stealth_warn = true
	planner.select_insertion_window("blizzard_cover")
	var sub_res: Dictionary = planner.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8")
	var synergy_note: bool = false
	for adv: String in planner.advisories:
		if adv.begins_with("SYNERGY"):
			synergy_note = true
	planner.toggle_pin_poi("poi_radar_dish")
	if not bool(bad_loadout["ok"]) and bool(loud_res["ok"]) and bool(sub_res["ok"]) and stealth_warn and synergy_note and planner.pinned_poi_ids.size() == 1:
		passed += 1
	else:
		failed += 1
		errors.append("ReconPlanner validation/advisories failed")

	return {"passed": passed, "failed": failed, "errors": errors}
