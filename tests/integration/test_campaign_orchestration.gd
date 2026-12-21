extends RefCounted

## Subphase P26.3 Integration & Unit Suite — Multi-Stage Campaign Orchestration.
## Verifies:
##   1. Existing campaign_meridian_arc.json loads and validates cleanly through CampaignDirector.
##   2. Extended CampaignArcSpec schema v2 supports required_flags, forbidden_flags, required_all_previous, and consequence_rules.
##   3. CampaignDirector computes cross-mission operational modifiers from RegionalPersistence flags & alert heat.
##   4. Chapter launch gating (locked vs unlocked), MissionManager integration, outcome recording, and to_dict/from_dict round-trip.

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
	var db := MissionDatabase.new()
	var db_res: Dictionary = db.load_all()
	_check(bool(db_res.get("ok", false)), "MissionDatabase loads all production missions cleanly")

	# 1. Existing Meridian Arc compatibility
	var meridian_arc: CampaignArcSpec = CampaignArcSpec.load_arc()
	_check(meridian_arc != null, "campaign_meridian_arc.json loads cleanly")
	var meridian_dir := CampaignDirector.new()
	var init_m: Dictionary = meridian_dir.initialize(meridian_arc, db)
	_check(bool(init_m.get("ok", false)), "CampaignDirector validates existing campaign_meridian_arc.json cleanly")
	_check(meridian_dir.get_next_recommended_mission() == "op_frostline_relay", "Initial recommended mission is op_frostline_relay")

	# 2. Schema v2 multi-stage branching arc with consequence rules
	var v2_arc_dict := {
		"schema_version": 2,
		"id": "campaign_v2_orchestration_test",
		"title": "Meridian Adaptive Front",
		"chapters": [
			{"chapter_index": 1, "mission_id": "op_frostline_relay", "required_previous": "", "title": "Ch I"},
			{"chapter_index": 2, "mission_id": "op_glass_watchtower", "required_previous": "op_frostline_relay", "title": "Ch II"},
			{
				"chapter_index": 3,
				"mission_id": "op_cold_tide",
				"required_previous": "op_frostline_relay",
				"required_flags": ["radar_destroyed"],
				"forbidden_flags": ["harbor_compromised"],
				"title": "Ch III-A Coastal Covert",
			},
			{
				"chapter_index": 4,
				"mission_id": "op_iron_blizzard",
				"required_all_previous": ["op_frostline_relay", "op_glass_watchtower"],
				"title": "Ch IV Final Assault",
			},
		],
		"consequence_rules": [
			{
				"when_flag": "radar_destroyed",
				"target_missions": ["op_glass_watchtower", "op_cold_tide"],
				"garrison_alert_multiplier": 0.85,
				"patrol_reinforcement_delta": -1,
				"advisory": "Enemy radar dark: reduced overwatch alert sensitivity.",
			},
			{
				"when_flag": "garrison_escalated",
				"garrison_alert_multiplier": 1.25,
				"patrol_reinforcement_delta": 1,
				"xp_bonus_multiplier": 1.15,
				"advisory": "High-alert QRF active across corridor.",
			},
		],
	}
	var v2_arc: CampaignArcSpec = CampaignArcSpec.from_dict(v2_arc_dict)
	var director := CampaignDirector.new()
	var init_v2: Dictionary = director.initialize(v2_arc, db)
	_check(bool(init_v2.get("ok", false)), "Schema v2 branching CampaignArcSpec validates cleanly")

	var mgr := MissionManager.new()
	host.add_child(mgr)

	# Locked chapter cannot launch
	var locked_launch: Dictionary = director.launch_chapter("op_glass_watchtower", mgr)
	_check(not bool(locked_launch.get("ok", false)) and str(locked_launch.get("error", "")) == "chapter_locked", "Locked chapter cannot be launched")

	# Launch Chapter I
	var ch1_launch: Dictionary = director.launch_chapter("op_frostline_relay", mgr)
	_check(bool(ch1_launch.get("ok", false)), "Unlocked Chapter I launches via CampaignDirector")

	# Record Chapter I completion with radar_destroyed consequence flag
	var progress_events: Array[int] = []
	var on_prog := func(_cid: String, done_c: int, _tot: int, _unl: PackedStringArray) -> void: progress_events.append(done_c)
	EventBus.campaign_progress_updated.connect(on_prog)

	var rec1: Dictionary = director.record_mission_outcome({
		"mission_id": "op_frostline_relay",
		"region_id": "meridian_north_01",
		"status": "COMPLETED",
		"grade": "S",
		"elapsed_s": 142.5,
		"stealth_ghost": true,
		"combat_alerts": 0,
		"consequence_flags": PackedStringArray(["radar_destroyed"]),
	})
	_check(int(rec1.get("completed_count", 0)) == 1, "Completed count increments to 1")
	_check("op_glass_watchtower" in (rec1.get("newly_unlocked", PackedStringArray()) as PackedStringArray), "Chapter II unlocks after Chapter I")
	_check("op_cold_tide" in (rec1.get("newly_unlocked", PackedStringArray()) as PackedStringArray), "Flag-gated Chapter III-A unlocks when radar_destroyed flag present")
	_check(not director.is_mission_unlocked("op_iron_blizzard"), "required_all_previous Chapter IV stays locked until Chapter II also completes")
	_check(progress_events.size() == 1 and progress_events[0] == 1, "campaign_progress_updated signal emitted")

	# Verify cross-mission operational modifiers from radar_destroyed
	var mods_ch2: Dictionary = director.compute_operational_modifiers("op_glass_watchtower")
	_check(is_equal_approx(float(mods_ch2.get("garrison_alert_multiplier", 1.0)), 0.85), "radar_destroyed reduces Chapter II garrison_alert_multiplier to 0.85")
	_check(int(mods_ch2.get("patrol_reinforcement_delta", 0)) == -1, "radar_destroyed reduces Chapter II patrol_reinforcement_delta by 1")
	_check((mods_ch2.get("advisories", []) as Array).size() >= 1, "Operational modifier includes radar-dark intel advisory")

	# Complete Chapter II with combat alerts & garrison_escalated -> unlocks Chapter IV
	director.record_mission_outcome({
		"mission_id": "op_glass_watchtower",
		"region_id": "meridian_north_01",
		"status": "COMPLETED",
		"grade": "B",
		"elapsed_s": 210.0,
		"stealth_ghost": false,
		"combat_alerts": 3,
		"consequence_flags": PackedStringArray(["garrison_escalated"]),
	})
	_check(director.is_mission_unlocked("op_iron_blizzard"), "Chapter IV unlocks once both required_all_previous chapters complete")
	_check(is_equal_approx(director.get_campaign_completion_ratio(), 0.5), "Campaign completion ratio is 0.50 (2/4 chapters)")

	# Serialization round-trip
	var snap: Dictionary = director.to_dict()
	var restored := CampaignDirector.new()
	restored.initialize(v2_arc, db)
	restored.from_dict(snap)
	_check(restored.get_completed_chapter_count() == 2, "Restored CampaignDirector preserves completed chapter count")
	_check(restored.is_mission_unlocked("op_iron_blizzard"), "Restored CampaignDirector preserves unlocked Chapter IV")
	_check("radar_destroyed" in restored.get_all_world_flags() and "garrison_escalated" in restored.get_all_world_flags(), "Restored CampaignDirector preserves regional consequence flags")

	EventBus.campaign_progress_updated.disconnect(on_prog)
	mgr.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
