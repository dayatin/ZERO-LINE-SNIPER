class_name ReconPlanner
extends RefCounted

## Pre-Mission Recon Planning & Loadout Validation Controller (Stage 6.2).
## Validates player rifle/sidearm/optic/ammo selections against WeaponDatabase, tracks pinned
## recon POIs & regional persistence notes, projects stealth/ballistic advisories, and
## applies finalized insertion/loadout settings onto MissionManager, AtmosphereController & PlayerController.

var mission_spec: MissionSpec = null
var briefing_spec: BriefingSpec = null
var weapon_db: WeaponDatabase = null
var progression_gate: ProgressionManager = null

var selected_window_id: String = ""
var primary_weapon_id: String = "mr762_talon"
var primary_ammo_id: String = "762_match"
var primary_optic_id: String = "optic_ffp_4_16"
var primary_muzzle_id: String = "suppressor"
var primary_bipod_attached: bool = true
var sidearm_weapon_id: String = "p9c_kestrel"
var difficulty_tier: int = DifficultyProfile.Tier.VETERAN
var regional_heat: float = 0.0
var pinned_poi_ids: PackedStringArray = PackedStringArray()
var regional_flags: PackedStringArray = PackedStringArray()
var advisories: Array[String] = []
var plan_confirmed: bool = false


func initialize(
	p_mission: MissionSpec,
	p_briefing: BriefingSpec,
	p_db: WeaponDatabase = null,
	p_regional_flags: PackedStringArray = PackedStringArray()
) -> bool:
	mission_spec = p_mission
	briefing_spec = p_briefing
	weapon_db = p_db if p_db != null else WeaponDatabase.new()
	if weapon_db.weapons.is_empty():
		weapon_db.load_all()
	regional_flags = p_regional_flags
	pinned_poi_ids = PackedStringArray()
	plan_confirmed = false

	if briefing_spec != null and not briefing_spec.insertion_windows.is_empty():
		selected_window_id = str(briefing_spec.insertion_windows[0].get("id", ""))
	if mission_spec != null and not mission_spec.recommended_weapons.is_empty():
		var w0: WeaponSpec = weapon_db.get_weapon(mission_spec.recommended_weapons[0])
		if w0 != null:
			primary_weapon_id = w0.id
			primary_ammo_id = w0.default_ammo_id
			primary_optic_id = w0.default_optic_id
	if EventBus != null and mission_spec != null and briefing_spec != null:
		EventBus.briefing_loaded.emit(mission_spec.id, briefing_spec.id, briefing_spec.recon_pois.size())
	evaluate_readiness()
	return mission_spec != null and briefing_spec != null


func select_insertion_window(window_id: String) -> bool:
	if briefing_spec == null or briefing_spec.get_insertion_window(window_id).is_empty():
		return false
	selected_window_id = window_id
	evaluate_readiness()
	return true


func toggle_pin_poi(poi_id: String) -> bool:
	if briefing_spec == null:
		return false
	var exists: bool = false
	for p: Dictionary in briefing_spec.recon_pois:
		if str(p.get("id", "")) == poi_id:
			exists = true
			break
	if not exists:
		return false
	var idx: int = pinned_poi_ids.find(poi_id)
	if idx >= 0:
		pinned_poi_ids.remove_at(idx)
		return false
	pinned_poi_ids.append(poi_id)
	return true


func set_progression_gate(p_prog: ProgressionManager) -> void:
	progression_gate = p_prog


func set_difficulty_tier(tier: int) -> int:
	difficulty_tier = clampi(tier, DifficultyProfile.Tier.MARKSMAN, DifficultyProfile.Tier.REALISM)
	evaluate_readiness()
	return difficulty_tier


func cycle_difficulty() -> int:
	return set_difficulty_tier((difficulty_tier + 1) % 3)


func select_loadout(p_wid: String, p_ammo_id: String, p_optic_id: String, p_sidearm_id: String = "p9c_kestrel") -> Dictionary:
	var errs: Array[String] = []
	var w: WeaponSpec = weapon_db.get_weapon(p_wid)
	var a: AmmoSpec = weapon_db.get_ammo(p_ammo_id)
	var o: OpticSpec = weapon_db.get_optic(p_optic_id)
	var s: WeaponSpec = weapon_db.get_weapon(p_sidearm_id)

	if w == null:
		errs.append("Unknown primary weapon '%s'" % p_wid)
	if a == null:
		errs.append("Unknown ammo '%s'" % p_ammo_id)
	if o == null:
		errs.append("Unknown optic '%s'" % p_optic_id)
	if s == null:
		errs.append("Unknown sidearm '%s'" % p_sidearm_id)
	if progression_gate != null:
		for req_id: String in [p_wid, p_ammo_id, p_optic_id, p_sidearm_id]:
			if not progression_gate.is_unlocked(req_id):
				errs.append("Locked equipment '%s'" % req_id)
	if not errs.is_empty():
		return {"ok": false, "errors": errs}

	primary_weapon_id = p_wid
	primary_ammo_id = p_ammo_id
	primary_optic_id = p_optic_id
	sidearm_weapon_id = p_sidearm_id
	var rd: Dictionary = evaluate_readiness()
	return {"ok": true, "errors": [], "readiness": rd}


func evaluate_readiness() -> Dictionary:
	advisories.clear()
	var w_info: Dictionary = briefing_spec.get_insertion_window(selected_window_id) if briefing_spec != null else {}
	var weather_id: String = str(w_info.get("weather_id", mission_spec.weather_id if mission_spec != null else "clear_day"))
	var tod_h: float = float(w_info.get("time_of_day_hours", mission_spec.time_of_day_hours if mission_spec != null else 12.0))

	var ammo: AmmoSpec = weapon_db.get_ammo(primary_ammo_id) if weapon_db != null else null
	var has_ghost_bonus: bool = false
	if mission_spec != null:
		for obj: ObjectiveSpec in mission_spec.objectives:
			if obj.kind == ObjectiveSpec.Kind.STEALTH_GHOST:
				has_ghost_bonus = true
				break

	if has_ghost_bonus and ammo != null and not ammo.is_subsonic and weather_id != "alpine_blizzard":
		advisories.append("STEALTH_RISK: Supersonic ammo crack travels >150m in calm/mist weather; consider subsonic or blizzard cover.")
	if ammo != null and ammo.is_subsonic and weather_id == "alpine_blizzard":
		advisories.append("SYNERGY: Subsonic stealth + storm masking keeps signature near zero; compensate heavy drop beyond 200m.")

	var intel_notes: Array[String] = []
	if briefing_spec != null:
		intel_notes = briefing_spec.resolve_dynamic_intel(regional_flags)
	if regional_heat >= 0.35:
		intel_notes.append("REGIONAL HEAT %.0f%%: Enemy deployed extra QRF sentry patrol." % (regional_heat * 100.0))
	elif "ghost_extract" in regional_flags:
		intel_notes.append("LOW GARRISON ALERT: Prior Ghost infiltration weakened sentry vigilance.")
	if mission_spec != null and mission_spec.wind_speed_override_mps > 0.0:
		advisories.append("HIGH_WIND_ALERT: Sustained %.1f m/s crosswinds — prefer supersonic Match/AP & DOPE holds." % mission_spec.wind_speed_override_mps)
	if mission_spec != null and mission_spec.time_limit_s > 0.0:
		advisories.append("TIMED_CONTRACT: Complete all targets & exfiltrate within %.0f s." % mission_spec.time_limit_s)
	return {
		"weather_id": weather_id,
		"time_of_day_hours": tod_h,
		"difficulty_tier": difficulty_tier,
		"difficulty_spec": DifficultyProfile.get_spec(difficulty_tier),
		"regional_heat": regional_heat,
		"advisories": advisories.duplicate(),
		"dynamic_intel": intel_notes,
		"pinned_pois": pinned_poi_ids,
	}


func confirm_and_apply(
	mgr: MissionManager,
	level_ref: BorealOutpostLevel = null,
	player: PlayerController = null
) -> Dictionary:
	if mission_spec == null or mgr == null:
		return {"ok": false, "reason": "missing_mission_or_manager"}

	var rd: Dictionary = evaluate_readiness()
	var effective := MissionSpec.new()
	effective.schema_version = mission_spec.schema_version
	effective.id = mission_spec.id
	effective.title = mission_spec.title
	effective.mission_kind = mission_spec.mission_kind
	effective.region_id = mission_spec.region_id
	effective.biome_id = mission_spec.biome_id
	effective.scene_path = mission_spec.scene_path
	effective.insertion_pos = mission_spec.insertion_pos
	effective.exfil_pos = mission_spec.exfil_pos
	effective.exfil_radius_m = mission_spec.exfil_radius_m
	effective.time_limit_s = mission_spec.time_limit_s
	effective.wind_speed_override_mps = mission_spec.wind_speed_override_mps
	effective.recommended_weapons = mission_spec.recommended_weapons.duplicate()
	effective.squad_spawns = mission_spec.squad_spawns.duplicate(true)
	if regional_heat >= 0.35:
		var has_qrf: bool = false
		for sp: Dictionary in effective.squad_spawns:
			if str(sp.get("npc_id", "")) == "qrf_heat_sentry":
				has_qrf = true
				break
		if not has_qrf:
			effective.squad_spawns.append({"npc_id": "qrf_heat_sentry", "role": "PATROL", "pos": [-9.5, 0.0, -44.0]})
	effective.objectives = mission_spec.objectives.duplicate()
	effective.weather_id = str(rd.get("weather_id", mission_spec.weather_id))
	effective.time_of_day_hours = float(rd.get("time_of_day_hours", mission_spec.time_of_day_hours))

	mgr.set_difficulty_tier(difficulty_tier)
	var op_mode: String = "contract" if effective.mission_kind == "contract" else "campaign"
	var ok: bool = mgr.start_mission(effective, level_ref != null, level_ref, op_mode)
	if not ok:
		return {"ok": false, "reason": "mission_start_failed"}

	if player != null and player.weapon_controller != null:
		player.weapon_controller.equip_loadout([primary_weapon_id, sidearm_weapon_id])
		player.weapon_controller.apply_armory_configuration(primary_ammo_id, primary_optic_id, primary_muzzle_id, primary_bipod_attached, 0)

	plan_confirmed = true
	if EventBus != null:
		EventBus.recon_plan_confirmed.emit(effective.id, selected_window_id, primary_weapon_id, primary_ammo_id)
	return {
		"ok": true,
		"mission_id": effective.id,
		"mission_spec": effective,
		"primary_weapon_id": primary_weapon_id,
		"sidearm_weapon_id": sidearm_weapon_id,
		"primary_ammo_id": primary_ammo_id,
		"primary_optic_id": primary_optic_id,
		"primary_muzzle_id": primary_muzzle_id,
		"primary_bipod_attached": primary_bipod_attached,
		"difficulty_tier": difficulty_tier,
		"readiness": rd,
	}
