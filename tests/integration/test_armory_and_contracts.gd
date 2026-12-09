extends RefCounted

## SceneTree & Ballistics Integration Tests for Subphase 21.2:
## 1. LoadoutCustomizationOverlay / Panel attachment customization (Optic/Muzzle/Bipod/Ammo), live WeaponController + WeaponViewmodelRig propagation & acoustic detection impact.
## 2. DifficultyProfile (Marksman/Veteran/Realism) wind scaling, AI acuity, HUD assists gating & XP multipliers.
## 3. 3 Tactical Contracts (Ghost Overwatch fail-on-combat, High-Wind 9.5 m/s ridge gusts, Timed 180s expiry) & BriefingSpecs.
## 4. Branching RegionalPersistence alert heat dynamically spawning extra QRF sentry patrols on subsequent sorties.


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host node required for Stage 21.2 armory/contracts integration test"]}

	var tree: SceneTree = host.get_tree()
	var save_dir := "user://test_21_2_saves"
	_clean_test_dir(save_dir)
	var storage := StorageAdapter.new(save_dir)
	var wdb := WeaponDatabase.new()
	wdb.load_all()
	var mdb := MissionDatabase.new()
	var m_load: Dictionary = mdb.load_all()

	var prog := ProgressionManager.new()
	prog.record_mission_outcome({
		"status": "COMPLETED", "mission_id": "op_frostline_relay", "grade": "S",
		"stealth_ghost": true, "secondary_completed": 1, "headshots": 2,
	}, PackedStringArray(["radar_destroyed"]))

	var reg := RegionalPersistence.new()
	var save_ctrl := CampaignSaveController.new(storage, prog, reg)
	var player := (load("res://scenes/player_rig.tscn") as PackedScene).instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)

	var overlay := LoadoutCustomizationOverlay.new()
	host.add_child(overlay)
	var planner := ReconPlanner.new()
	planner.set_progression_gate(prog)
	overlay.bind_systems(wdb, prog, player, save_ctrl, planner)

	# 1. Armory attachment stats, live WeaponController + ViewmodelRig mesh updates & AI acoustic range delta
	var res_brake_iron: Dictionary = overlay.workbench.try_select_loadout("mr762_talon", "762_ap", "iron_sights", "muzzle_brake", false)
	var sum_brake: Dictionary = res_brake_iron.get("summary", {})
	var app_res: Dictionary = overlay.apply_and_save()
	await tree.process_frame
	var fire_brake: Dictionary = player.weapon_controller.try_fire(0)
	var vm_optic_hidden: bool = not player.viewmodel_rig.get_part_node("mr762_talon", "Talon_Optic_LOD0").visible
	var vm_bipod_hidden: bool = not player.viewmodel_rig.get_part_node("mr762_talon", "Talon_Bipod_LOD0").visible

	var sensor_brake := AcousticPerceptionSensor.new()
	sensor_brake.queue_gunshot(Vector3.ZERO, "mr762_talon", wdb.get_ammo("762_ap"), Vector3(0.0, 0.0, -95.0), 1.0, "sentry_a", 0, 1.0)
	var heard_brake: bool = not sensor_brake.pending_sounds.is_empty()

	var res_supp_6_24: Dictionary = overlay.workbench.try_select_loadout("mr762_talon", "762_subsonic", "optic_sfp_6_24", "suppressor", true)
	var sum_supp: Dictionary = res_supp_6_24.get("summary", {})
	overlay.apply_and_save()
	await tree.process_frame
	var fire_supp: Dictionary = player.weapon_controller.try_fire(0)
	var vm_optic_shown: bool = player.viewmodel_rig.get_part_node("mr762_talon", "Talon_Optic_LOD0").visible
	var vm_bipod_shown: bool = player.viewmodel_rig.get_part_node("mr762_talon", "Talon_Bipod_LOD0").visible

	var sensor_supp := AcousticPerceptionSensor.new()
	sensor_supp.queue_gunshot(Vector3.ZERO, "mr762_talon", wdb.get_ammo("762_subsonic"), Vector3(0.0, 0.0, -95.0), 1.0, "sentry_a", 1, 1.0)
	var unheard_supp: bool = sensor_supp.pending_sounds.is_empty()

	if (
		bool(res_brake_iron.get("ok", false))
		and bool(app_res.get("ok", false))
		and float(sum_brake.get("effective_noise_m", 0.0)) > float(sum_supp.get("effective_noise_m", 999.0)) * 2.0
		and float(fire_brake.get("noise_m", 0.0)) > float(fire_supp.get("noise_m", 999.0)) * 2.0
		and vm_optic_hidden and vm_bipod_hidden
		and vm_optic_shown and vm_bipod_shown
		and is_equal_approx(player.weapon_controller.optic_controller.spec.max_magnification, 24.0)
		and heard_brake and unheard_supp
	):
		passed += 1
	else:
		failed += 1
		errors.append("Armory attachment propagation / acoustic delta check failed: noise_b=%.1f noise_s=%.1f opt_h=%s bip_h=%s" % [
			float(fire_brake.get("noise_m", -1.0)), float(fire_supp.get("noise_m", -1.0)), str(vm_optic_hidden), str(vm_bipod_hidden)
		])

	# 2. Tactical Contracts JSON + Briefings + Timed & Ghost-fail rules + High-Wind garrison
	var bo_scene: PackedScene = load("res://scenes/boreal_outpost.tscn")
	var bo_lvl := bo_scene.instantiate() as BorealOutpostLevel
	host.add_child(bo_lvl)
	var mm := MissionManager.new()
	mm.auto_listen_events = false
	host.add_child(mm)

	var c_ghost: MissionSpec = mdb.get_mission("contract_ghost_overwatch")
	var c_wind: MissionSpec = mdb.get_mission("contract_high_wind_longshot")
	var c_timed: MissionSpec = mdb.get_mission("contract_timed_elimination")
	var b_ghost: BriefingSpec = BriefingSpec.load_for_mission("contract_ghost_overwatch")
	var b_wind: BriefingSpec = BriefingSpec.load_for_mission("contract_high_wind_longshot")
	var b_timed: BriefingSpec = BriefingSpec.load_for_mission("contract_timed_elimination")

	mm.set_difficulty_tier(DifficultyProfile.Tier.REALISM)
	mm.start_mission(c_timed, true, bo_lvl, "contract")
	mm.step_mission(181.0, Vector3.ZERO, true)
	var timed_failed_cleanly: bool = mm.current_state == MissionManager.MissionState.FAILED and str(mm.last_outcome.get("reason", "")) == "contract_time_expired"

	mm.start_mission(c_ghost, false, bo_lvl, "contract")
	mm._on_ai_state_changed("outpost_patrol_1", "Unaware", "Combat", "gunshot")
	var ghost_failed_cleanly: bool = mm.current_state == MissionManager.MissionState.FAILED and str(mm.last_outcome.get("reason", "")) == "stealth_compromised"

	bo_lvl.setup_live_garrison(c_wind, player, DifficultyProfile.Tier.REALISM)
	var realism_wind_x: float = bo_lvl.projectile_manager.solver.wind_field.base_wind_mps.x
	var realism_acuity: float = bo_lvl.garrison_agents[0].acuity_scale if not bo_lvl.garrison_agents.is_empty() else 1.0

	if (
		bool(m_load.get("ok", false))
		and c_ghost != null and c_wind != null and c_timed != null
		and b_ghost != null and b_wind != null and b_timed != null
		and timed_failed_cleanly
		and ghost_failed_cleanly
		and realism_wind_x > 11.5
		and is_equal_approx(realism_acuity, 1.30)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Tactical contracts / Difficulty Realism check failed: timed=%s ghost=%s wind_x=%.2f acuity=%.2f" % [
			str(timed_failed_cleanly), str(ghost_failed_cleanly), realism_wind_x, realism_acuity
		])

	# 3. Difficulty XP multiplier comparison (Realism 1.5x vs Veteran 1.0x)
	var xp_prog := ProgressionManager.new()
	var g_vet: Dictionary = xp_prog.record_mission_outcome({"status": "COMPLETED", "mission_id": "m_v", "grade": "S", "xp_multiplier": 1.0})
	var g_real: Dictionary = xp_prog.record_mission_outcome({"status": "COMPLETED", "mission_id": "m_r", "grade": "S", "xp_multiplier": 1.5})
	if int(g_vet["xp_earned"]) == 400 and int(g_real["xp_earned"]) == 600:
		passed += 1
	else:
		failed += 1
		errors.append("Difficulty XP multiplier check failed: vet=%d real=%d" % [int(g_vet["xp_earned"]), int(g_real["xp_earned"])])

	# 4. Branching Regional Alert Heat injects extra QRF patrol + intel advisory
	reg.apply_outcome({"region_id": "meridian_north_01", "status": "COMPLETED", "stealth_ghost": false, "combat_alerts": 2})
	planner.initialize(c_ghost, b_ghost, wdb, reg.get_region_flags("meridian_north_01"))
	planner.regional_heat = reg.get_alert_heat("meridian_north_01")
	var plan_heat: Dictionary = planner.confirm_and_apply(mm, bo_lvl, player)
	var eff_spec: MissionSpec = plan_heat.get("mission_spec", null) as MissionSpec
	var rd_notes: Array = (plan_heat.get("readiness", {}) as Dictionary).get("dynamic_intel", [])
	var has_heat_note: bool = false
	for n: Variant in rd_notes:
		if "REGIONAL HEAT" in str(n):
			has_heat_note = true
			break
	if eff_spec != null and eff_spec.squad_spawns.size() == (c_ghost.squad_spawns.size() + 1) and has_heat_note:
		passed += 1
	else:
		failed += 1
		errors.append("Branching regional heat QRF patrol check failed: spawns=%d heat=%.2f" % [
			eff_spec.squad_spawns.size() if eff_spec != null else -1, planner.regional_heat
		])

	bo_lvl.queue_free()
	mm.queue_free()
	overlay.queue_free()
	player.queue_free()
	_clean_test_dir(save_dir)
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}


func _clean_test_dir(user_dir: String) -> void:
	var abs_d: String = ProjectSettings.globalize_path(user_dir)
	var da := DirAccess.open(abs_d)
	if da != null:
		da.list_dir_begin()
		var fn: String = da.get_next()
		while not fn.is_empty():
			if not da.current_is_dir():
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
		DirAccess.remove_absolute(abs_d)
