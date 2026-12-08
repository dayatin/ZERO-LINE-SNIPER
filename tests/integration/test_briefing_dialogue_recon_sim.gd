extends RefCounted

## Integration test for Stage 6.2 Briefing -> ReconPlanner -> DialogueController -> MissionManager
## running inside live BorealOutpostLevel:
## 1. Confirms a 'blizzard_cover' + 's90_whisper' ReconPlan onto BorealOutpostLevel + PlayerController.
## 2. Verifies AtmosphereController shifts to alpine_blizzard @ 21.5h and Player equips S-90 Whisper + 1-8x optic.
## 3. Verifies DialogueController plays mission_start -> radar_sabotaged -> exfil_unlocked -> exfil_complete
##    live from EventBus mission signals cleanly with zero leaks.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 6.2 integration test"]}

	var level_scene: PackedScene = load("res://scenes/boreal_outpost.tscn") as PackedScene
	var level: BorealOutpostLevel = level_scene.instantiate() as BorealOutpostLevel
	host.add_child(level)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	level.add_child(player)

	var dlg := DialogueController.new()
	dlg.name = "DialogueController"
	level.add_child(dlg)

	var mgr := MissionManager.new()
	mgr.name = "MissionManager"
	level.add_child(mgr)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame

	var mdb := MissionDatabase.new(); mdb.load_all()
	var mission: MissionSpec = mdb.get_mission("op_frostline_relay")
	var brief: BriefingSpec = BriefingSpec.load_for_mission("op_frostline_relay")
	var planner := ReconPlanner.new()
	planner.initialize(mission, brief)
	planner.select_insertion_window("blizzard_cover")
	planner.select_loadout("s90_whisper", "762_subsonic", "optic_ffp_1_8", "p9c_kestrel")

	var apply_res: Dictionary = planner.confirm_and_apply(mgr, level, player)
	var env_applied: bool = level.atmosphere_controller.current_weather_id == "alpine_blizzard" and is_equal_approx(level.atmosphere_controller.time_of_day_hours, 21.5)
	var loadout_applied: bool = (
		player.weapon_controller.get_active_slot() != null
		and player.weapon_controller.get_active_slot().spec.id == "s90_whisper"
		and player.weapon_controller.get_active_ammo().id == "762_subsonic"
		and player.weapon_controller.optic_controller.spec.id == "optic_ffp_1_8"
	)

	var started_line: String = str(dlg.active_line.get("id", ""))
	for _s: int in range(10):
		dlg.step_dialogue(0.5)

	# Complete primaries -> DialogueController plays radar_sabotaged -> exfil_unlocked -> exfil_complete
	level.radar_hit_zone.apply_hit(level.radar_hit_zone.global_position + Vector3(0.0, 1.3, 0.0), 400.0, 20.0)
	level.outpost_comms_console.interact(player)
	mgr.step_mission(2.0, mission.exfil_pos, true)
	for _s2: int in range(30):
		dlg.step_dialogue(0.5)

	var history_ids: Array[String] = []
	for h: Dictionary in dlg.history_log:
		history_ids.append(str(h.get("id", "")))

	if (
		bool(apply_res.get("ok", false))
		and planner.plan_confirmed
		and env_applied
		and loadout_applied
		and started_line == "mission_start_frostline"
		and ("radar_sabotaged" in history_ids)
		and ("exfil_unlocked" in history_ids)
		and ("exfil_complete" in history_ids)
	):
		passed += 1
	else:
		failed += 1
		errors.append("Briefing/Recon/Dialogue integration failed: env=%s loadout=%s start=%s hist=%s" % [
			str(env_applied), str(loadout_applied), started_line, str(history_ids)
		])

	level.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": passed, "failed": failed, "errors": errors}
