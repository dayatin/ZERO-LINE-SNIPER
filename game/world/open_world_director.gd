class_name OpenWorldDirector
extends Node

## Open-World Multi-Sector Free-Roam & FOB Operations Director (Stage 9.1).
## Manages sector manifest transitions, bounded WorldLodAndStreamingController updates,
## opportunistic ContractGenerator dispatches, combat-locked FOB fast-travel & resupply.

var sectors: Dictionary = {}
var discovered_sectors: PackedStringArray = PackedStringArray()
var active_sector_id: String = ""
var active_contract_id: String = ""
var combat_alert_active: bool = false
var fob_resupply_count: int = 0
var fast_travel_count: int = 0
var auto_listen_events: bool = true

var contract_gen: ContractGenerator = ContractGenerator.new()
var regional: RegionalPersistence = RegionalPersistence.new()
var atmosphere: AtmosphereController = null
var streaming_controller: WorldLodAndStreamingController = null
var _contract_seed: int = 4100


func _ready() -> void:
	load_world_sectors()
	if auto_listen_events and EventBus != null:
		if not EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.connect(_on_ai_state_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
		EventBus.ai_state_changed.disconnect(_on_ai_state_changed)


func load_world_sectors(path: String = OpenWorldSectorSpec.DEFAULT_MANIFEST_PATH) -> int:
	sectors = OpenWorldSectorSpec.load_manifest(path)
	discovered_sectors.clear()
	if not sectors.is_empty():
		var first_id: String = str(sectors.keys()[0])
		if sectors.has("sector_boreal_outpost"):
			first_id = "sector_boreal_outpost"
		active_sector_id = first_id
		discovered_sectors.append(first_id)
	return sectors.size()


func bind_world_systems(
	p_atmo: AtmosphereController,
	p_stream: WorldLodAndStreamingController = null,
	p_regional: RegionalPersistence = null
) -> void:
	atmosphere = p_atmo
	streaming_controller = p_stream
	if p_regional != null:
		regional = p_regional


func get_active_sector() -> OpenWorldSectorSpec:
	return sectors.get(active_sector_id, null) as OpenWorldSectorSpec


func list_sector_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for k: Variant in sectors.keys():
		ids.append(str(k))
	ids.sort()
	return ids


func step_director(player_pos: Vector3) -> Dictionary:
	var detected_id: String = _find_sector_for_pos(player_pos)
	var changed: bool = false
	var prev_id: String = active_sector_id
	if not detected_id.is_empty() and detected_id != active_sector_id:
		active_sector_id = detected_id
		changed = true
		if not (detected_id in discovered_sectors):
			discovered_sectors.append(detected_id)
		var sec: OpenWorldSectorSpec = get_active_sector()
		var heat: float = regional.get_alert_heat(sec.region_id) if sec != null else 0.0
		if atmosphere != null and sec != null:
			atmosphere.transition_weather(sec.default_weather, 2.0)
		if EventBus != null:
			EventBus.sector_changed.emit(prev_id, active_sector_id, heat)

	if streaming_controller != null:
		streaming_controller.update_streaming(player_pos)

	return {"changed": changed, "prev_sector": prev_id, "active_sector": active_sector_id}


func generate_sector_contract(sector_id: String = "") -> MissionSpec:
	var sid: String = active_sector_id if sector_id.is_empty() else sector_id
	var sec: OpenWorldSectorSpec = sectors.get(sid, null) as OpenWorldSectorSpec
	if sec == null:
		return null
	_contract_seed += 1
	var flags: PackedStringArray = regional.get_region_flags(sec.region_id)
	var arch := sec.contract_archetype as ContractGenerator.Archetype
	var spec: MissionSpec = contract_gen.generate_contract(_contract_seed, arch, flags)
	spec.region_id = sec.region_id
	spec.biome_id = sec.biome_id
	return spec


func accept_sector_contract(
	sector_id: String,
	mgr: MissionManager,
	level_ref: BorealOutpostLevel = null
) -> Dictionary:
	if mgr == null:
		return {"ok": false, "reason": "missing_mission_manager"}
	var spec: MissionSpec = generate_sector_contract(sector_id)
	if spec == null:
		return {"ok": false, "reason": "unknown_sector"}
	var started: bool = mgr.start_mission(spec, level_ref != null, level_ref)
	if started:
		active_contract_id = spec.id
		if EventBus != null:
			EventBus.freeroam_contract_accepted.emit(sector_id, spec.id)
	return {"ok": started, "contract_id": spec.id, "title": spec.title}


func fast_travel_to_fob(target_sector_id: String, player: PlayerController) -> Dictionary:
	if combat_alert_active:
		return {"ok": false, "reason": "combat_alert_active"}
	var sec: OpenWorldSectorSpec = sectors.get(target_sector_id, null) as OpenWorldSectorSpec
	if sec == null:
		return {"ok": false, "reason": "unknown_sector"}
	var prev_id: String = active_sector_id
	active_sector_id = target_sector_id
	if not (target_sector_id in discovered_sectors):
		discovered_sectors.append(target_sector_id)
	if player != null:
		if player.is_inside_tree():
			player.global_position = sec.fob_pos
		else:
			player.position = sec.fob_pos
	if atmosphere != null:
		atmosphere.transition_weather(sec.default_weather, 0.5)
	if streaming_controller != null:
		streaming_controller.update_streaming(sec.fob_pos)
	fast_travel_count += 1
	if EventBus != null and prev_id != active_sector_id:
		EventBus.sector_changed.emit(prev_id, active_sector_id, regional.get_alert_heat(sec.region_id))
	return {"ok": true, "sector_id": active_sector_id, "fob_pos": sec.fob_pos}


func resupply_at_fob(player: PlayerController, advance_hours: float = 3.5) -> Dictionary:
	if combat_alert_active:
		return {"ok": false, "reason": "combat_alert_active"}
	var reloaded_rounds: int = 0
	if player != null and player.weapon_controller != null:
		reloaded_rounds = player.weapon_controller.replenish_all_ammo()
	if atmosphere != null and advance_hours > 0.0:
		atmosphere.set_time_of_day(fmod(atmosphere.time_of_day_hours + advance_hours, 24.0))
	fob_resupply_count += 1
	return {"ok": true, "rounds_restored": reloaded_rounds, "resupply_count": fob_resupply_count}


func _find_sector_for_pos(world_pos: Vector3) -> String:
	for k: String in sectors.keys():
		var sec := sectors[k] as OpenWorldSectorSpec
		if sec.contains_xz(world_pos):
			return sec.id
	return active_sector_id


func _on_ai_state_changed(_npc_id: String, _prev_state: String, new_state: String, _reason: String) -> void:
	combat_alert_active = (new_state == "Combat" or new_state == "Suppressed")
