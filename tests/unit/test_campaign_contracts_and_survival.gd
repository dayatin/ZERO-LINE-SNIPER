extends RefCounted

## Unit tests for Stage 6.3 Campaign Arc, Seeded Contracts, and Survival Ops Ruleset:
## 1. All 3 campaign operations & briefings load cleanly; CampaignArcSpec sequential unlocking works.
## 2. ContractGenerator deterministically generates valid contracts modulated by regional flags.
## 3. SurvivalOpsModifier caps reserve ammunition on live WeaponController slots safely.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Campaign missions, briefings & progressive chapter unlocks
	var mdb := MissionDatabase.new()
	var m_res: Dictionary = mdb.load_all()
	var arc: CampaignArcSpec = CampaignArcSpec.load_arc()
	var arc_errs: Array[String] = arc.validate_against(mdb) if arc != null else ["missing campaign arc"]
	var u0: PackedStringArray = arc.get_unlocked_missions(PackedStringArray()) if arc != null else PackedStringArray()
	var u1: PackedStringArray = arc.get_unlocked_missions(PackedStringArray(["op_frostline_relay"])) if arc != null else PackedStringArray()
	var u2: PackedStringArray = arc.get_unlocked_missions(PackedStringArray(["op_frostline_relay", "op_glass_watchtower"])) if arc != null else PackedStringArray()
	var b2: BriefingSpec = BriefingSpec.load_for_mission("op_glass_watchtower")
	var b3: BriefingSpec = BriefingSpec.load_for_mission("op_iron_blizzard")
	if (
		bool(m_res["ok"])
		and int(m_res["missions"]) >= 3
		and arc_errs.is_empty()
		and u0.size() == 1 and u1.size() == 2 and u2.size() == 3
		and b2 != null and b2.validate().is_empty()
		and b3 != null and b3.validate().is_empty()
	):
		passed += 1
	else:
		failed += 1
		errors.append("Campaign/briefing validation failed: res=%s arc=%s" % [str(m_res), str(arc_errs)])

	# 2. Deterministic contract generation & regional flag modulation
	var gen := ContractGenerator.new()
	var c1: MissionSpec = gen.generate_contract(4207, ContractGenerator.Archetype.HVT_ELIMINATION)
	var c1_repeat: MissionSpec = gen.generate_contract(4207, ContractGenerator.Archetype.HVT_ELIMINATION)
	var c2_mod: MissionSpec = gen.generate_contract(4207, ContractGenerator.Archetype.HARDWARE_SABOTAGE, PackedStringArray(["radar_destroyed"]))
	var c3: MissionSpec = gen.generate_contract(99, ContractGenerator.Archetype.GHOST_RECON)
	if (
		c1.validate().is_empty()
		and c2_mod.validate().is_empty()
		and c3.validate().is_empty()
		and c1.weather_id == c1_repeat.weather_id
		and is_equal_approx(c1.time_of_day_hours, c1_repeat.time_of_day_hours)
		and c1.squad_spawns.size() == 3
		and c2_mod.squad_spawns.size() == 2
	):
		passed += 1
	else:
		failed += 1
		errors.append("ContractGenerator determinism or flag check failed")

	# 3. SurvivalOpsModifier reserve ammunition cap check
	var p_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = p_scene.instantiate() as PlayerController
	player.weapon_controller.equip_loadout(["mr762_talon", "p9c_kestrel"])
	var surv := SurvivalOpsModifier.new()
	surv.configure(true, 1.4)
	var capped_total: int = surv.apply_to_player(player)
	var slot0_res: int = player.weapon_controller.slots[0].reserve_rounds
	var slot1_res: int = player.weapon_controller.slots[1].reserve_rounds
	player.free()
	if capped_total == 13 and slot0_res == 5 and slot1_res == 8:
		passed += 1
	else:
		failed += 1
		errors.append("SurvivalOpsModifier ammo cap failed (total=%d s0=%d s1=%d)" % [capped_total, slot0_res, slot1_res])

	return {"passed": passed, "failed": failed, "errors": errors}
