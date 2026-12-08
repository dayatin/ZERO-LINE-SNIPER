class_name ScenarioEditorController
extends RefCounted

## Custom Scenario Composer, Sandboxed Storage Serializer & Playtest Launcher (Stage 9.3).
## Authorizes schema_version: 1 MissionSpec dictionaries, validates via ModScenarioValidator,
## persists via StorageAdapter, and launches live playtests cleanly onto MissionManager.

const DEFAULT_SLOT := "custom_scenario_draft"

var draft: Dictionary = {}
var last_errors: Array[String] = []
var primary_preset: String = "sabotage_radar"


func _init() -> void:
	reset_draft()


func reset_draft(title: String = "Custom Night Overwatch", weather_id: String = "alpine_blizzard", hour_24: float = 22.0) -> void:
	last_errors.clear()
	primary_preset = "sabotage_radar"
	draft = {
		"schema_version": 1,
		"id": "mod_night_overwatch",
		"title": title,
		"region_id": "meridian_north_01",
		"biome_id": "boreal_alpine",
		"scene_path": "res://scenes/boreal_outpost.tscn",
		"weather_id": weather_id,
		"time_of_day_hours": hour_24,
		"insertion_pos": [0.0, 0.0, 0.0],
		"exfil_pos": [-18.0, 0.0, -8.0],
		"exfil_radius_m": 6.5,
		"recommended_weapons": ["mr762_talon", "s90_whisper", "p9c_kestrel"],
		"squad_spawns": [
			{"npc_id": "mod_guard_1", "role": "PATROL", "pos": [-4.0, 0.0, -54.0]},
			{"npc_id": "mod_radio_1", "role": "RADIO_OPERATOR", "pos": [6.0, 0.0, -58.0]},
		],
		"objectives": _build_objectives(primary_preset),
	}


func set_weather_and_time(weather_id: String, hour_24: float) -> void:
	draft["weather_id"] = weather_id
	draft["time_of_day_hours"] = fposmod(hour_24, 24.0)


func add_squad_spawn(role: String, pos: Vector3) -> Dictionary:
	var list: Array = draft.get("squad_spawns", []) as Array
	if list.size() >= ModScenarioValidator.MAX_SQUAD_NPCS:
		return {"ok": false, "reason": "max_squad_reached"}
	var idx: int = list.size() + 1
	list.append({
		"npc_id": "mod_unit_%d" % idx,
		"role": role,
		"pos": [snappedf(pos.x, 0.1), snappedf(pos.y, 0.1), snappedf(pos.z, 0.1)],
	})
	draft["squad_spawns"] = list
	return validate_draft()


func remove_last_squad_spawn() -> bool:
	var list: Array = draft.get("squad_spawns", []) as Array
	if list.size() <= 1:
		return false
	list.pop_back()
	draft["squad_spawns"] = list
	return true


func set_primary_objective_preset(preset_id: String) -> Dictionary:
	primary_preset = preset_id
	draft["objectives"] = _build_objectives(preset_id)
	return validate_draft()


func validate_draft() -> Dictionary:
	var json_str: String = JSON.stringify(draft, "  ")
	var res: Dictionary = ModScenarioValidator.validate_json_text(json_str)
	last_errors = res.get("errors", [])
	return res


func validate_and_save(storage: StorageAdapter, slot_name: String = DEFAULT_SLOT) -> Dictionary:
	var res: Dictionary = validate_draft()
	if not bool(res.get("ok", false)) or storage == null:
		return {"ok": false, "errors": last_errors}
	var save_res: Dictionary = storage.save_slot(slot_name, draft)
	return {"ok": bool(save_res.get("ok", false)), "errors": [], "slot": slot_name}


func load_from_storage(storage: StorageAdapter, slot_name: String = DEFAULT_SLOT) -> Dictionary:
	if storage == null:
		return {"ok": false, "errors": ["missing_storage"]}
	var loaded: Dictionary = storage.load_slot(slot_name)
	if not bool(loaded.get("ok", false)):
		return {"ok": false, "errors": ["slot_not_found"]}
	var d := loaded.get("data", {}) as Dictionary
	var val: Dictionary = ModScenarioValidator.validate_dict(d)
	if bool(val.get("ok", false)):
		draft = d.duplicate(true)
	last_errors = val.get("errors", [])
	return val


func validate_and_launch(mgr: MissionManager, level_ref: BorealOutpostLevel = null) -> Dictionary:
	var res: Dictionary = validate_draft()
	if not bool(res.get("ok", false)) or mgr == null:
		return {"ok": false, "errors": last_errors}
	var spec := res.get("spec", null) as MissionSpec
	if spec == null:
		return {"ok": false, "errors": ["missing_parsed_spec"]}
	var started: bool = mgr.start_mission(spec, level_ref != null, level_ref)
	if started and EventBus != null:
		EventBus.mod_scenario_launched.emit(spec.id, spec.squad_spawns.size())
	return {"ok": started, "errors": [] if started else ["mission_start_failed"], "spec": spec}


func _build_objectives(preset_id: String) -> Array[Dictionary]:
	var p_obj: Dictionary = {}
	if preset_id == "eliminate_hvt":
		p_obj = {
			"id": "mod_elim_lead",
			"title": "Eliminate Vanguard Detachment Lead",
			"kind": "eliminate_target",
			"priority": "primary",
			"target_key": "mod_guard_1",
			"required_count": 1,
			"consequence_flag": "mod_hvt_down",
		}
	elif preset_id == "download_telemetry":
		p_obj = {
			"id": "mod_intel_hack",
			"title": "Pull Outpost Signals Terminal",
			"kind": "interact_object",
			"priority": "primary",
			"target_key": "OutpostCommsInteractable",
			"required_count": 1,
			"consequence_flag": "mod_intel_secured",
		}
	else:
		p_obj = {
			"id": "mod_radar_hit",
			"title": "Sabotage Telemetry Radar Array",
			"kind": "destroy_hitzone",
			"priority": "primary",
			"target_key": "ObjectiveRadarDish_HitZone",
			"required_count": 1,
			"consequence_flag": "mod_radar_cut",
		}
	var pid: String = str(p_obj["id"])
	return [
		p_obj,
		{
			"id": "mod_exfil",
			"title": "Extract to West Ridge Exfiltration Point",
			"kind": "reach_exfil",
			"priority": "primary",
			"target_key": "exfil_zone",
			"required_count": 1,
			"zone_radius_m": 6.5,
			"world_pos": [-18.0, 0.0, -8.0],
			"unlocks_on_objectives": [pid],
			"consequence_flag": "mod_extracted",
		},
	]
