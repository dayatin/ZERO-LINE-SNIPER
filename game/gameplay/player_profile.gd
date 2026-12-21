class_name PlayerProfile
extends RefCounted

## Unified Persistent Player Profile & Progression Schema v2 (Subphase P27.1).
## Consolidates operator identity, career progression, medals, skill/perk points,
## requisition economy, career statistics, IntelligenceDatabase, and CampaignDirector
## state with deterministic backward-compatible migration from v3.1.0 (schema v1).

const PROFILE_SCHEMA_VERSION := 2

var profile_schema_version: int = PROFILE_SCHEMA_VERSION
var callsign: String = "ZERO-ONE"
var rank_xp: int = 0
var rank_level: int = 1
var skill_points: int = 0
var requisition_credits: int = 250

var unlocked_perks: PackedStringArray = PackedStringArray()
var owned_equipment: PackedStringArray = PackedStringArray([
	"mr762_talon", "p9c_kestrel", "762_match", "9mm_subsonic", "iron_sights", "optic_ffp_4_16"
])
var earned_medals: Array[Dictionary] = []
var equipped_loadout: Dictionary = {
	"primary_weapon": "mr762_talon",
	"primary_ammo": "762_match",
	"primary_optic": "optic_ffp_4_16",
	"sidearm": "p9c_kestrel",
	"ghillie": "boreal_ghillie",
}
var career_stats: Dictionary = {
	"shots_fired": 0,
	"shots_hit": 0,
	"headshots": 0,
	"longest_kill_m": 0.0,
	"ghost_missions": 0,
	"missions_completed": 0,
	"missions_failed": 0,
	"spotter_assists": 0,
	"injuries_treated": 0,
	"total_play_time_s": 0.0,
}
var intel_state: Dictionary = {}
var campaign_state: Dictionary = {}


func reset() -> void:
	profile_schema_version = PROFILE_SCHEMA_VERSION
	callsign = "ZERO-ONE"
	rank_xp = 0
	rank_level = 1
	skill_points = 0
	requisition_credits = 250
	unlocked_perks = PackedStringArray()
	owned_equipment = PackedStringArray([
		"mr762_talon", "p9c_kestrel", "762_match", "9mm_subsonic", "iron_sights", "optic_ffp_4_16"
	])
	earned_medals.clear()
	equipped_loadout = {
		"primary_weapon": "mr762_talon",
		"primary_ammo": "762_match",
		"primary_optic": "optic_ffp_4_16",
		"sidearm": "p9c_kestrel",
		"ghillie": "boreal_ghillie",
	}
	career_stats = {
		"shots_fired": 0,
		"shots_hit": 0,
		"headshots": 0,
		"longest_kill_m": 0.0,
		"ghost_missions": 0,
		"missions_completed": 0,
		"missions_failed": 0,
		"spotter_assists": 0,
		"injuries_treated": 0,
		"total_play_time_s": 0.0,
	}
	intel_state.clear()
	campaign_state.clear()


func sync_from_progression(prog: ProgressionManager, loadout: Dictionary = {}) -> void:
	if prog == null:
		return
	rank_xp = prog.xp
	rank_level = prog.rank
	skill_points = maxi(skill_points, prog.skill_points_earned)
	requisition_credits = maxi(requisition_credits, 250 + prog.credits_earned)
	if not prog.earned_medals.is_empty():
		earned_medals.clear()
		for mk: Variant in prog.earned_medals.keys():
			if prog.earned_medals[mk] is Dictionary:
				earned_medals.append((prog.earned_medals[mk] as Dictionary).duplicate(true))
	career_stats["headshots"] = maxi(int(career_stats.get("headshots", 0)), prog.headshots_total)
	career_stats["ghost_missions"] = maxi(int(career_stats.get("ghost_missions", 0)), prog.ghost_missions)
	career_stats["missions_completed"] = maxi(int(career_stats.get("missions_completed", 0)), prog.missions_completed)
	career_stats["spotter_assists"] = maxi(int(career_stats.get("spotter_assists", 0)), prog.spotter_assists)
	career_stats["longest_kill_m"] = maxf(float(career_stats.get("longest_kill_m", 0.0)), prog.longest_hit_m)
	for item_k: Variant in prog.unlocked_items.keys():
		var item: String = str(item_k).strip_edges()
		if not item.is_empty() and not (item in owned_equipment):
			owned_equipment.append(item)
	if not loadout.is_empty():
		for k: Variant in loadout.keys():
			equipped_loadout[k] = loadout[k]


func migrate_from_v1(v1_data: Dictionary) -> void:
	reset()
	var prog_d: Variant = v1_data.get("progression", {})
	if prog_d is Dictionary:
		var pd := prog_d as Dictionary
		rank_xp = maxi(int(pd.get("xp", 0)), 0)
		rank_level = maxi(int(pd.get("rank", 1)), 1)
		skill_points = maxi(rank_level - 1, 0)
		requisition_credits = 250 + maxi(rank_level - 1, 0) * 150
		career_stats["headshots"] = maxi(int(pd.get("headshots_total", 0)), 0)
		career_stats["ghost_missions"] = maxi(int(pd.get("ghost_missions", pd.get("ghost_missions_completed", 0))), 0)
		career_stats["spotter_assists"] = maxi(int(pd.get("spotter_assists", 0)), 0)
		career_stats["longest_kill_m"] = maxf(float(pd.get("longest_hit_m", 0.0)), 0.0)
		var cm: Variant = pd.get("completed_mission_ids", pd.get("completed_missions", []))
		if cm is Array:
			career_stats["missions_completed"] = maxi(int(pd.get("missions_completed", 0)), (cm as Array).size())
		var unl: Variant = pd.get("unlocked_items", [])
		if unl is Array:
			for u: Variant in unl as Array:
				var us: String = str(u).strip_edges()
				if not us.is_empty() and not (us in owned_equipment):
					owned_equipment.append(us)
		elif unl is Dictionary:
			for uk: Variant in (unl as Dictionary).keys():
				var us: String = str(uk).strip_edges()
				if not us.is_empty() and not (us in owned_equipment):
					owned_equipment.append(us)
	var sel_loadout: Variant = v1_data.get("selected_loadout", {})
	if sel_loadout is Dictionary:
		for k: Variant in (sel_loadout as Dictionary).keys():
			equipped_loadout[k] = (sel_loadout as Dictionary)[k]


func validate() -> Array[String]:
	var errs: Array[String] = []
	if profile_schema_version != PROFILE_SCHEMA_VERSION:
		errs.append("Unsupported profile_schema_version: %d" % profile_schema_version)
	if callsign.strip_edges().is_empty():
		errs.append("callsign must not be empty")
	if rank_xp < 0 or rank_level < 1:
		errs.append("Invalid rank_xp or rank_level")
	if skill_points < 0 or requisition_credits < 0:
		errs.append("Negative skill_points or requisition_credits")
	return errs


func to_dict() -> Dictionary:
	return {
		"profile_schema_version": PROFILE_SCHEMA_VERSION,
		"callsign": callsign,
		"rank_xp": rank_xp,
		"rank_level": rank_level,
		"skill_points": skill_points,
		"requisition_credits": requisition_credits,
		"unlocked_perks": Array(unlocked_perks),
		"owned_equipment": Array(owned_equipment),
		"earned_medals": earned_medals.duplicate(true),
		"equipped_loadout": equipped_loadout.duplicate(true),
		"career_stats": career_stats.duplicate(true),
		"intel_state": intel_state.duplicate(true),
		"campaign_state": campaign_state.duplicate(true),
	}


func from_dict(d: Dictionary) -> bool:
	if int(d.get("profile_schema_version", 0)) != PROFILE_SCHEMA_VERSION:
		return false
	reset()
	callsign = str(d.get("callsign", "ZERO-ONE")).strip_edges()
	if callsign.is_empty():
		callsign = "ZERO-ONE"
	rank_xp = maxi(int(d.get("rank_xp", 0)), 0)
	rank_level = maxi(int(d.get("rank_level", 1)), 1)
	skill_points = maxi(int(d.get("skill_points", 0)), 0)
	requisition_credits = maxi(int(d.get("requisition_credits", 0)), 0)

	unlocked_perks = PackedStringArray()
	for p: Variant in (d.get("unlocked_perks", []) as Array):
		var ps: String = str(p).strip_edges()
		if not ps.is_empty() and not (ps in unlocked_perks):
			unlocked_perks.append(ps)

	owned_equipment = PackedStringArray()
	for eq: Variant in (d.get("owned_equipment", []) as Array):
		var es: String = str(eq).strip_edges()
		if not es.is_empty() and not (es in owned_equipment):
			owned_equipment.append(es)

	earned_medals.clear()
	for m: Variant in (d.get("earned_medals", []) as Array):
		if m is Dictionary:
			earned_medals.append((m as Dictionary).duplicate(true))

	if d.get("equipped_loadout", null) is Dictionary:
		equipped_loadout = (d["equipped_loadout"] as Dictionary).duplicate(true)
	if d.get("career_stats", null) is Dictionary:
		var cs := d["career_stats"] as Dictionary
		for k: Variant in cs.keys():
			career_stats[k] = cs[k]
	if d.get("intel_state", null) is Dictionary:
		intel_state = (d["intel_state"] as Dictionary).duplicate(true)
	if d.get("campaign_state", null) is Dictionary:
		campaign_state = (d["campaign_state"] as Dictionary).duplicate(true)
	return validate().is_empty()
