extends RefCounted

## Unit tests for Stage 8.3: LoadoutCustomizationPanel ProgressionManager unlock gating,
## cartridge compatibility, Survival ammo reserve preview, and RK4 DOPE summary calculation.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var wdb := WeaponDatabase.new()
	wdb.load_all()
	var prog := ProgressionManager.new()
	var planner := ReconPlanner.new()
	planner.set_progression_gate(prog)

	var panel := LoadoutCustomizationPanel.new()
	panel.bind_inventory(wdb, prog, planner)

	# 1. Unlock gate blocks locked rifle & cartridge initially, permits unlocked loadout
	var locked_res: Dictionary = panel.try_select_loadout("s90_whisper", "762_subsonic", "optic_ffp_4_16")
	var unlocked_res: Dictionary = panel.try_select_loadout("mr762_talon", "762_match", "optic_ffp_4_16")
	if not bool(locked_res.get("ok", true)) and str(locked_res.get("locked_item", "")) == "s90_whisper" and bool(unlocked_res.get("ok", false)):
		passed += 1
	else:
		failed += 1
		errors.append("LoadoutCustomizationPanel ProgressionManager gate failed initial lock/unlock check")

	# 2. Recording Ghost S-rank unlocks S-90 Whisper & 7.62 Subsonic; incompatible ammo still rejected
	prog.record_mission_outcome({
		"status": "COMPLETED",
		"mission_id": "op_frostline_relay",
		"grade": "S",
		"secondary_completed": 1,
		"headshots": 2,
		"stealth_ghost": true,
	}, PackedStringArray(["radar_destroyed"]))

	var compat_err: Dictionary = panel.try_select_loadout("mr762_talon", "9mm_subsonic", "optic_ffp_4_16")
	var post_unlock: Dictionary = panel.try_select_loadout("s90_whisper", "762_subsonic", "optic_ffp_4_16")
	var summary: Dictionary = post_unlock.get("summary", {})
	if (
		not bool(compat_err.get("ok", true))
		and bool(post_unlock.get("ok", false))
		and bool(summary.get("is_subsonic", false))
		and float(summary.get("dope_600m_drop_cm", 0.0)) < -300.0
	):
		passed += 1
	else:
		failed += 1
		errors.append("LoadoutCustomizationPanel post-unlock or incompatible caliber rejection failed")

	# 3. Survival ammo reserve cap preview comparison
	var std_reserves: int = int(panel.build_ballistic_summary().get("reserve_rounds", 0))
	panel.toggle_survival_preview()
	var surv_reserves: int = int(panel.build_ballistic_summary().get("reserve_rounds", 0))
	panel.free()
	var max_cap: int = int(SurvivalOpsModifier.SURVIVAL_RESERVE_CAPS.get("s90_whisper", SurvivalOpsModifier.DEFAULT_RESERVE_CAP))
	if surv_reserves <= max_cap and surv_reserves <= std_reserves:
		passed += 1
	else:
		failed += 1
		errors.append("LoadoutCustomizationPanel survival reserve cap preview failed")

	return {"passed": passed, "failed": failed, "errors": errors}
