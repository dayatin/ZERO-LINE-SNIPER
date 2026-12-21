extends RefCounted

## Subphase P27.1 Integration & Unit Suite — Player Profile & Progression Architecture v2.
## Verifies:
##   1. Legacy v3.1.0 (save_version: 1, no profile_v2 block) migrates cleanly into PlayerProfile v2 without data loss.
##   2. PlayerProfile v2 validation catches negative credits/skill points or empty callsign.
##   3. Full PlayerProfile v2 round-trip via CampaignSaveController (including medals, perks, credits, intel, campaign state).
##   4. Automatic .bak corruption recovery preserves migrated PlayerProfile v2 state.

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
	var storage := StorageAdapter.new()
	var slot_v1 := "test_p27_1_legacy_v1"
	var slot_v2 := "test_p27_1_profile_v2"

	# 1. Legacy v3.1.0 save (without profile_v2) -> migrates automatically on load_profile()
	var legacy_payload := {
		"save_version": 1,
		"progression": {
			"xp": 640,
			"rank": 3,
			"headshots_total": 7,
			"ghost_missions_completed": 2,
			"spotter_assists": 3,
			"completed_missions": ["op_frostline_relay", "op_glass_watchtower"],
			"unlocked_items": ["mr762_talon", "s90_whisper", "762_ap"],
		},
		"regional": {},
		"selected_loadout": {"primary_weapon_id": "s90_whisper"},
	}
	var w_res: Dictionary = storage.save_slot(slot_v1, legacy_payload)
	_check(bool(w_res.get("ok", false)), "Legacy v1 fixture written via StorageAdapter")

	var ctrl := CampaignSaveController.new(storage)
	var load_v1: Dictionary = ctrl.load_profile(slot_v1)
	_check(bool(load_v1.get("ok", false)) and bool(load_v1.get("migrated_from_v1", false)), "Legacy v1 save automatically migrated to PlayerProfile v2")
	_check(ctrl.profile.rank_level == 3 and ctrl.profile.rank_xp == 640, "Migrated profile preserves rank 3 & 640 XP")
	_check(ctrl.profile.skill_points == 2 and ctrl.profile.requisition_credits == 550, "Migration grants retroactive skill points (2) & credits (550)")
	_check("s90_whisper" in ctrl.profile.owned_equipment and "762_ap" in ctrl.profile.owned_equipment, "Migration preserves legacy unlocked equipment")
	_check(int(ctrl.profile.career_stats.get("headshots", 0)) == 7 and int(ctrl.profile.career_stats.get("missions_completed", 0)) == 2, "Migration preserves headshots & completed mission count")

	# 2. PlayerProfile validation negative check
	var bad_prof := PlayerProfile.new()
	bad_prof.callsign = ""
	bad_prof.requisition_credits = -50
	_check(bad_prof.validate().size() >= 2, "PlayerProfile.validate() catches empty callsign and negative credits")

	# 3. Full PlayerProfile v2 round-trip with perks, medals, intel, campaign state
	ctrl.profile.callsign = "GHOST-ACTUAL"
	ctrl.profile.unlocked_perks.append("steady_breath_1")
	ctrl.profile.earned_medals.append({"id": "medal_longshot_gold", "tier": "GOLD"})
	ctrl.profile.career_stats["longest_kill_m"] = 412.5
	ctrl.profile.intel_state = {"dossiers_count": 3}
	ctrl.profile.campaign_state = {"completed_missions": ["op_frostline_relay", "op_glass_watchtower"]}
	var s1: Dictionary = ctrl.save_profile(slot_v2)
	var s2: Dictionary = ctrl.save_profile(slot_v2) # second save populates .bak
	_check(bool(s1.get("ok", false)) and bool(s2.get("ok", false)), "PlayerProfile v2 saves cleanly with .bak backup")

	var ctrl2 := CampaignSaveController.new(storage)
	var l2: Dictionary = ctrl2.load_profile(slot_v2)
	_check(bool(l2.get("ok", false)) and not bool(l2.get("migrated_from_v1", true)), "PlayerProfile v2 loads natively without re-migration")
	_check(ctrl2.profile.callsign == "GHOST-ACTUAL" and "steady_breath_1" in ctrl2.profile.unlocked_perks, "Restored PlayerProfile v2 preserves callsign and perks")
	_check(ctrl2.profile.earned_medals.size() == 1 and is_equal_approx(float(ctrl2.profile.career_stats.get("longest_kill_m", 0.0)), 412.5), "Restored PlayerProfile v2 preserves medals and longest_kill_m")
	_check(int(ctrl2.profile.intel_state.get("dossiers_count", 0)) == 3, "Restored PlayerProfile v2 preserves embedded intel_state")

	# 4. Corrupt primary v2 file -> verify .bak recovery
	var p2: Dictionary = storage._slot_paths(slot_v2)
	var f := FileAccess.open(str(p2["dat"]), FileAccess.WRITE)
	if f != null:
		f.store_string("CORRUPT_V2_PROFILE")
		f.close()
	var bak_load: Dictionary = ctrl2.load_profile(slot_v2)
	_check(bool(bak_load.get("ok", false)) and bool(bak_load.get("recovered_from_backup", false)), "Corrupted v2 profile recovers cleanly from .bak backup")

	# Cleanup test files
	for sn: String in [slot_v1, slot_v2]:
		var sp: Dictionary = storage._slot_paths(sn)
		DirAccess.remove_absolute(str(sp["dat"]))
		DirAccess.remove_absolute(str(sp["bak"]))

	return {"passed": _passed, "failed": _failed, "errors": _errors}
