class_name TestHarness
extends RefCounted

## Executes unit and integration test suites located under ../tests/{unit,integration}/


func run_all(host_node: Node = null, override_tests_root: String = "") -> int:
	var repo_root: String = override_tests_root.simplify_path() if not override_tests_root.is_empty() else ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	if not FileAccess.file_exists(repo_root.path_join("tests/unit/test_core_and_platform.gd")):
		var exe_root: String = OS.get_executable_path().get_base_dir()
		if FileAccess.file_exists(exe_root.path_join("tests/unit/test_core_and_platform.gd")):
			repo_root = exe_root
	var suite_paths: Array[String] = [
		repo_root.path_join("tests/unit/test_core_and_platform.gd"),
		repo_root.path_join("tests/unit/test_input_adapter.gd"),
		repo_root.path_join("tests/unit/test_locomotion_and_camera.gd"),
		repo_root.path_join("tests/unit/test_traversal_and_interact.gd"),
		repo_root.path_join("tests/unit/test_weapon_architecture.gd"),
		repo_root.path_join("tests/unit/test_optics_and_zeroing.gd"),
		repo_root.path_join("tests/unit/test_ballistics_and_wind.gd"),
		repo_root.path_join("tests/unit/test_terminal_ballistics.gd"),
		repo_root.path_join("tests/unit/test_acoustic_ballistics_and_vfx.gd"),
		repo_root.path_join("tests/unit/test_terrain_pipeline.gd"),
		repo_root.path_join("tests/unit/test_pbr_material_library.gd"),
		repo_root.path_join("tests/unit/test_atmosphere_and_weather.gd"),
		repo_root.path_join("tests/unit/test_forensic_traces_and_wildlife.gd"),
		repo_root.path_join("tests/unit/test_world_streaming_and_hlod.gd"),
		repo_root.path_join("tests/unit/test_tactical_cover_graph.gd"),
		repo_root.path_join("tests/unit/test_perception_models.gd"),
		repo_root.path_join("tests/unit/test_cognitive_fsm_and_memory.gd"),
		repo_root.path_join("tests/unit/test_squad_tactics_and_counter_sniper.gd"),
		repo_root.path_join("tests/unit/test_forensic_discovery_and_morale.gd"),
		repo_root.path_join("tests/unit/test_ai_lod_scheduler.gd"),
		repo_root.path_join("tests/unit/test_mission_framework.gd"),
		repo_root.path_join("tests/unit/test_narrative_and_recon_planning.gd"),
		repo_root.path_join("tests/unit/test_campaign_contracts_and_survival.gd"),
		repo_root.path_join("tests/unit/test_progression_and_save_recovery.gd"),
		repo_root.path_join("tests/unit/test_cinematic_sequencer_and_rigs.gd"),
		repo_root.path_join("tests/unit/test_bullet_follow_and_time_dilation.gd"),
		repo_root.path_join("tests/unit/test_cutscene_director_and_vfx.gd"),
		repo_root.path_join("tests/unit/test_spatial_audio_and_adaptive_music.gd"),
		repo_root.path_join("tests/unit/test_ui_design_system.gd"),
		repo_root.path_join("tests/unit/test_dope_and_menu_logic.gd"),
		repo_root.path_join("tests/unit/test_loadout_and_planning_ui.gd"),
		repo_root.path_join("tests/unit/test_accessibility_suite.gd"),
		repo_root.path_join("tests/unit/test_telemetry_and_photo_mode.gd"),
		repo_root.path_join("tests/unit/test_open_world_sectors.gd"),
		repo_root.path_join("tests/unit/test_range_challenges.gd"),
		repo_root.path_join("tests/unit/test_scenario_editor_and_sdk.gd"),
		repo_root.path_join("tests/unit/test_async_ghost_and_spotter.gd"),
		repo_root.path_join("tests/unit/test_thermal_and_perf_budgets.gd"),
		repo_root.path_join("tests/unit/test_five_platform_parity.gd"),
		repo_root.path_join("tests/unit/test_security_and_accessibility_audit.gd"),
		repo_root.path_join("tests/unit/test_visual_baseline_and_tracker.gd"),
		repo_root.path_join("tests/unit/test_water_and_lighting.gd"),
		repo_root.path_join("tests/unit/test_world_partition_and_horizons.gd"),
		repo_root.path_join("tests/unit/test_sculpted_geology_and_cave.gd"),
		repo_root.path_join("tests/unit/test_terrain_anti_tiling_and_streaming.gd"),
		repo_root.path_join("tests/unit/test_forest_species_and_wind.gd"),
		repo_root.path_join("tests/unit/test_undergrowth_and_stealth.gd"),
		repo_root.path_join("tests/unit/test_road_network_and_infrastructure.gd"),
		repo_root.path_join("tests/unit/test_vehicles_props_and_zero_primitives.gd"),
		repo_root.path_join("tests/unit/test_camera_binoculars_and_hud.gd"),
		repo_root.path_join("tests/integration/test_bootstrap_flow.gd"),
		repo_root.path_join("tests/integration/test_input_persistence.gd"),
		repo_root.path_join("tests/integration/test_player_controller_sim.gd"),
		repo_root.path_join("tests/integration/test_world_interaction_sim.gd"),
		repo_root.path_join("tests/integration/test_proving_ground_level.gd"),
		repo_root.path_join("tests/integration/test_weapon_handling_sim.gd"),
		repo_root.path_join("tests/integration/test_optic_aiming_flow.gd"),
		repo_root.path_join("tests/integration/test_live_shooting_range.gd"),
		repo_root.path_join("tests/integration/test_penetration_and_ricochet_sim.gd"),
		repo_root.path_join("tests/integration/test_weapon_viewmodel_rig.gd"),
		repo_root.path_join("tests/integration/test_impact_vfx_and_audio_sim.gd"),
		repo_root.path_join("tests/integration/test_character_rig_spec.gd"),
		repo_root.path_join("tests/integration/test_production_character_models.gd"),
		repo_root.path_join("tests/integration/test_skeleton_deformation_and_attachments.gd"),
		repo_root.path_join("tests/integration/test_locomotion_state_machine.gd"),
		repo_root.path_join("tests/integration/test_ik_and_motion_warping.gd"),
		repo_root.path_join("tests/integration/test_terrain_and_biome_kit_sim.gd"),
		repo_root.path_join("tests/integration/test_boreal_outpost_environment.gd"),
		repo_root.path_join("tests/integration/test_pbr_terrain_and_materials.gd"),
		repo_root.path_join("tests/integration/test_dynamic_weather_and_lighting.gd"),
		repo_root.path_join("tests/integration/test_vegetation_and_persistent_details.gd"),
		repo_root.path_join("tests/integration/test_navigation_and_cover_sim.gd"),
		repo_root.path_join("tests/integration/test_multi_modal_perception_sim.gd"),
		repo_root.path_join("tests/integration/test_npc_investigation_sim.gd"),
		repo_root.path_join("tests/integration/test_squad_coordination_sim.gd"),
		repo_root.path_join("tests/integration/test_living_world_reactions_sim.gd"),
		repo_root.path_join("tests/integration/test_mission_outcomes_sim.gd"),
		repo_root.path_join("tests/integration/test_briefing_dialogue_recon_sim.gd"),
		repo_root.path_join("tests/integration/test_campaign_and_survival_sim.gd"),
		repo_root.path_join("tests/integration/test_campaign_progression_persistence_sim.gd"),
		repo_root.path_join("tests/integration/test_cinematic_rigs_sim.gd"),
		repo_root.path_join("tests/integration/test_bullet_cam_sim.gd"),
		repo_root.path_join("tests/integration/test_cutscene_vfx_sim.gd"),
		repo_root.path_join("tests/integration/test_spatial_audio_and_acoustics_sim.gd"),
		repo_root.path_join("tests/integration/test_responsive_ui_layouts.gd"),
		repo_root.path_join("tests/integration/test_hud_menus_and_touch_ergonomics.gd"),
		repo_root.path_join("tests/integration/test_armory_and_mission_planning_sim.gd"),
		repo_root.path_join("tests/integration/test_accessibility_controls_and_remapping_sim.gd"),
		repo_root.path_join("tests/integration/test_freeroam_sector_ops_sim.gd"),
		repo_root.path_join("tests/integration/test_firing_range_drills_sim.gd"),
		repo_root.path_join("tests/integration/test_mod_scenario_playtest_sim.gd"),
		repo_root.path_join("tests/integration/test_memory_and_budget_compliance_sim.gd"),
		repo_root.path_join("tests/integration/test_platform_adaptation_sim.gd"),
		repo_root.path_join("tests/integration/test_crash_recovery_and_soak_sim.gd"),
		repo_root.path_join("tests/integration/test_wildlife_ecosystem_sim.gd"),
		repo_root.path_join("tests/integration/test_regional_architecture_and_interiors.gd"),
		repo_root.path_join("tests/integration/test_living_schedules_and_traffic_sim.gd"),
		repo_root.path_join("tests/integration/test_reactive_world_details_sim.gd"),
		repo_root.path_join("tests/integration/test_cinematic_and_spatial_audio_polish_sim.gd"),
		repo_root.path_join("tests/integration/test_combat_feedback_and_switching.gd"),
		repo_root.path_join("tests/integration/test_live_campaign_flow.gd"),
		repo_root.path_join("tests/integration/test_live_ai_combat_loop.gd"),
		repo_root.path_join("tests/integration/test_live_progression_persistence.gd"),
		repo_root.path_join("tests/integration/test_armory_and_contracts.gd"),
		repo_root.path_join("tests/integration/test_tactical_gear_and_thermal.gd"),
		repo_root.path_join("tests/integration/test_coop_spotter_networking.gd"),
		repo_root.path_join("tests/integration/test_coop_spotter_v2.gd"),
		repo_root.path_join("tests/integration/test_mission_variations_and_sdk_v2.gd"),
		repo_root.path_join("tests/integration/test_stage33_functional_regression.gd"),
		repo_root.path_join("tests/integration/test_stage33_ballistics_and_physics_validation.gd"),
		repo_root.path_join("tests/integration/test_stage33_ai_anim_nav_validation.gd"),
		repo_root.path_join("tests/integration/test_stage33_progression_and_persistence_validation.gd"),
		repo_root.path_join("tests/integration/test_stage33_security_and_edge_cases.gd"),
		repo_root.path_join("tests/integration/test_coastal_harbor_campaign.gd"),
		repo_root.path_join("tests/integration/test_advanced_mission_architecture.gd"),
		repo_root.path_join("tests/integration/test_campaign_orchestration.gd"),
		repo_root.path_join("tests/integration/test_vantage_points_and_repositioning.gd"),
		repo_root.path_join("tests/integration/test_branching_adaptive_scenarios.gd"),
		repo_root.path_join("tests/integration/test_mission_checkpoints_and_recovery.gd"),
		repo_root.path_join("tests/integration/test_subarctic_fortress_campaign.gd"),
		repo_root.path_join("tests/integration/test_recon_drone_and_intel_db.gd"),
		repo_root.path_join("tests/integration/test_player_profile_architecture.gd"),
		repo_root.path_join("tests/integration/test_xp_ranks_medals_and_rewards.gd"),
		repo_root.path_join("tests/integration/test_perks_and_skills.gd"),
		repo_root.path_join("tests/integration/test_equipment_economy_and_customization.gd"),
		repo_root.path_join("tests/integration/test_health_injuries_and_lives.gd"),
		repo_root.path_join("tests/integration/test_career_stats_and_persistence.gd"),
		repo_root.path_join("tests/integration/test_ai_behavior_trees.gd"),
		repo_root.path_join("tests/integration/test_ai_perception_and_investigation.gd"),
		repo_root.path_join("tests/integration/test_squad_cover_flanking_and_overwatch.gd"),
		repo_root.path_join("tests/integration/test_counter_sniper_adaptive_tactics.gd"),
		repo_root.path_join("tests/integration/test_ragdolls_ik_and_motion_warping.gd"),
		repo_root.path_join("tests/integration/test_ai_lod_and_nav_optimization.gd"),
		repo_root.path_join("tests/integration/test_wildlife_species_registry.gd"),
		repo_root.path_join("tests/integration/test_wildlife_locomotion.gd"),
		repo_root.path_join("tests/integration/test_wildlife_needs_and_fleeing.gd"),
		repo_root.path_join("tests/integration/test_ecosystem_flocking_and_predator_prey.gd"),
		repo_root.path_join("tests/integration/test_human_wildlife_interactions.gd"),
		repo_root.path_join("tests/integration/test_ecosystem_lod_optimization.gd"),
		repo_root.path_join("tests/unit/test_horizon_and_range_realism.gd"),
		repo_root.path_join("tests/unit/test_photoreal_pbr_maps.gd"),
		repo_root.path_join("tests/integration/test_multi_biome_and_dynamic_world.gd"),
		repo_root.path_join("tests/integration/test_live_cinematics_and_assets.gd"),
		repo_root.path_join("tests/integration/test_settings_remapping_and_tutorial.gd"),
		repo_root.path_join("tests/integration/test_biome_equipment_and_uniforms.gd"),
		repo_root.path_join("tests/integration/test_bunker_and_lighthouse_interiors.gd"),
		repo_root.path_join("tests/integration/test_biome_environmental_assets.gd"),
		repo_root.path_join("tests/integration/test_expanded_animations.gd"),
		repo_root.path_join("tests/integration/test_stage30_pbr_authenticity.gd"),
		repo_root.path_join("tests/integration/test_hlod_visibility_optimization.gd"),
		repo_root.path_join("tests/integration/test_occlusion_culling.gd"),
		repo_root.path_join("tests/integration/test_texture_memory_management.gd"),
		repo_root.path_join("tests/integration/test_lighting_and_shadow_tiers.gd"),
		repo_root.path_join("tests/integration/test_shader_and_scope_optimization.gd"),
		repo_root.path_join("tests/integration/test_simulation_scheduler_and_pooling.gd"),
		repo_root.path_join("tests/integration/test_adaptive_quality_profiles.gd"),
		repo_root.path_join("tests/integration/test_weapon_handling_and_hud_feedback.gd"),
		repo_root.path_join("tests/integration/test_spatial_acoustics.gd"),
		repo_root.path_join("tests/integration/test_cinematics_and_transitions.gd"),
		repo_root.path_join("tests/integration/test_briefings_and_debriefings_v32.gd"),
		repo_root.path_join("tests/integration/test_accessibility_v32.gd"),
		repo_root.path_join("tests/integration/test_immersion_polish_v32.gd"),
		repo_root.path_join("tests/gameplay/test_stage1_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage2_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage3_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage4_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage5_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage6_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage7_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage8_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_stage9_e2e.gd"),
		repo_root.path_join("tests/gameplay/test_v3_complete_game_e2e.gd"),
	]

	var total_passed: int = 0
	var total_failed: int = 0

	for abs_path: String in suite_paths:
		if not FileAccess.file_exists(abs_path):
			push_error("[TEST] Missing test suite: " + abs_path)
			total_failed += 1
			continue
		var code: String = FileAccess.get_file_as_string(abs_path)
		var script := GDScript.new()
		script.source_code = code
		var err: Error = script.reload()
		if err != OK:
			push_error("[TEST] Failed to compile test suite %s (err=%d)" % [abs_path, err])
			total_failed += 1
			continue
		var suite: Object = script.new()
		var res: Dictionary
		if suite.has_method("run_tests_with_host"):
			res = await suite.call("run_tests_with_host", host_node)
		else:
			res = suite.call("run_tests")
		if not (res is Dictionary) or not res.has("passed"):
			push_error("[TEST FAIL] Suite aborted without returning pass/fail dictionary: " + abs_path)
			total_failed += 1
			continue
		total_passed += int(res.get("passed", 0))
		total_failed += int(res.get("failed", 0))
		for msg: String in res.get("errors", []):
			push_error("[TEST FAIL] " + msg)

	print("[TEST SUMMARY] Passed=%d Failed=%d" % [total_passed, total_failed])
	return 0 if total_failed == 0 and total_passed > 0 else 1
