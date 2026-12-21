extends RefCounted

## Subphase P26.7 Integration Suite — Dedicated Chapter III Subarctic Fortress & Chapter IV Campaign Linkage.
## Verifies:
##   1. campaign_meridian_arc.json links all 4 chapters (op_frostline_relay -> op_glass_watchtower -> op_iron_blizzard -> op_cold_tide).
##   2. op_iron_blizzard.json targets subarctic_snow biome and res://scenes/subarctic_fortress.tscn.
##   3. SubarcticFortressLevel boots cleanly via SceneDirector with alpine_blizzard atmosphere, twin arctic wind corridors,
##      interactive RadarControlConsole, VantagePointSystem ridge nests, and live counter-sniper/radio garrison.
##   4. Full Operation Iron Blizzard objective progression (console sabotage + hunter elimination + exfil) completes cleanly.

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
	_check(bool(db_res.get("ok", false)), "MissionDatabase loads all missions including updated op_iron_blizzard")

	# 1. Verify 4-chapter Meridian Corridor campaign arc
	var arc: CampaignArcSpec = CampaignArcSpec.load_arc()
	_check(arc != null and arc.chapters.size() == 4, "campaign_meridian_arc.json now contains all 4 chapters")
	var dir := CampaignDirector.new()
	var init_res: Dictionary = dir.initialize(arc, db)
	_check(bool(init_res.get("ok", false)), "4-chapter CampaignArcSpec validates cleanly against MissionDatabase")
	_check(str(arc.chapters[2].get("mission_id", "")) == "op_iron_blizzard", "Chapter III is op_iron_blizzard")
	_check(str(arc.chapters[3].get("mission_id", "")) == "op_cold_tide" and str(arc.chapters[3].get("required_previous", "")) == "op_iron_blizzard", "Chapter IV is op_cold_tide linked after op_iron_blizzard")

	# 2. Verify op_iron_blizzard mission spec targets dedicated subarctic scene & biome
	var blizzard_spec: MissionSpec = db.get_mission("op_iron_blizzard")
	_check(blizzard_spec != null, "op_iron_blizzard MissionSpec exists")
	_check(blizzard_spec.biome_id == "subarctic_snow", "op_iron_blizzard uses subarctic_snow biome")
	_check(blizzard_spec.scene_path == "res://scenes/subarctic_fortress.tscn", "op_iron_blizzard points to dedicated subarctic_fortress.tscn")

	# 3. Boot SubarcticFortressLevel via SceneDirector
	var sd := SceneDirector.new()
	var mgr := MissionManager.new()
	host.add_child(mgr)
	var sw: Dictionary = sd.switch_level(host, "subarctic_fortress", null, mgr, "op_iron_blizzard")
	_check(bool(sw.get("ok", false)) and sd.subarctic_fortress_ref != null, "SceneDirector loads SubarcticFortressLevel cleanly")
	var sf: SubarcticFortressLevel = sd.subarctic_fortress_ref
	_check(sf.biome_spec != null and sf.biome_spec.id == "subarctic_snow", "SubarcticFortressLevel loads subarctic_snow biome")
	_check(sf.atmosphere_controller != null and sf.atmosphere_controller.current_weather_id == "alpine_blizzard", "SubarcticFortressLevel initializes alpine_blizzard weather")
	_check(sf.projectile_manager != null and sf.projectile_manager.solver.wind_field.corridors.size() >= 2, "SubarcticFortressLevel configures >= 2 arctic wind corridors")
	_check(sf.radar_console != null and sf.radar_console.name == "RadarControlConsole", "SubarcticFortressLevel includes interactive RadarControlConsole")
	_check(sf.vantage_system != null and sf.vantage_system.vantages.size() >= 2, "SubarcticFortressLevel registers >= 2 sniper vantage nests")
	_check(sf.garrison_agents.size() >= 2, "SubarcticFortressLevel spawns live garrison (hunter_sniper + outpost_radio_lead)")

	# 4. Complete Operation Iron Blizzard objectives -> EXFIL_READY -> COMPLETED
	EventBus.world_interaction_triggered.emit("RadarControlConsole", true)
	EventBus.ai_eliminated.emit("hunter_sniper", true, Vector3(0.0, 0.0, -90.0))
	_check(mgr.current_state == MissionManager.MissionState.EXFIL_READY, "Completing console sabotage + hunter elimination unlocks exfil")
	_check(sf.exfil_beacon != null and sf.exfil_beacon.visible, "Subarctic exfil beacon activates on EXFIL_READY")
	mgr.step_mission(0.1, Vector3(-18.0, 0.0, -8.0), true)
	_check(mgr.current_state == MissionManager.MissionState.COMPLETED, "Operation Iron Blizzard completes cleanly at exfil zone")

	sd.unload_active_level(host)
	mgr.queue_free()
	return {"passed": _passed, "failed": _failed, "errors": _errors}
