class_name MissionRecoveryController
extends Node

## Mid-Mission Auto-Checkpoint, Failure Recovery & Operation Replay Controller (Subphase P26.6).
## Connects MissionManager checkpoint signals to crash-safe CampaignSaveController slots,
## restores full MissionManager + VantagePointSystem + AdaptiveScenarioDirector state after
## KIA/timeout failure, and supports clean full-operation replay.

var auto_listen_events: bool = true
var save_controller: CampaignSaveController = null
var mission_manager: MissionManager = null
var mission_db: MissionDatabase = null
var vantage_system: VantagePointSystem = null
var adaptive_director: AdaptiveScenarioDirector = null
var checkpoint_slot: String = CampaignSaveController.CHECKPOINT_SLOT

var attempt_count: int = 1
var replay_count: int = 0
var checkpoints_saved_count: int = 0
var last_checkpoint_id: String = ""
var last_actor_pos: Vector3 = Vector3.ZERO
var last_mag_rounds: int = 10
var last_player_health: float = 100.0


func _ready() -> void:
	if auto_listen_events and EventBus != null:
		if not EventBus.mission_checkpoint_reached.is_connected(_on_mission_checkpoint_reached):
			EventBus.mission_checkpoint_reached.connect(_on_mission_checkpoint_reached)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.mission_checkpoint_reached.is_connected(_on_mission_checkpoint_reached):
			EventBus.mission_checkpoint_reached.disconnect(_on_mission_checkpoint_reached)


func configure(
	p_save: CampaignSaveController,
	p_mgr: MissionManager,
	p_db: MissionDatabase = null,
	p_vantage: VantagePointSystem = null,
	p_adaptive: AdaptiveScenarioDirector = null,
	p_slot: String = CampaignSaveController.CHECKPOINT_SLOT
) -> void:
	save_controller = p_save
	mission_manager = p_mgr
	mission_db = p_db
	vantage_system = p_vantage
	adaptive_director = p_adaptive
	checkpoint_slot = p_slot
	attempt_count = 1
	checkpoints_saved_count = 0
	last_checkpoint_id = ""


func update_player_state(actor_pos: Vector3, mag_rounds: int, player_health: float = 100.0) -> void:
	last_actor_pos = actor_pos
	last_mag_rounds = maxi(mag_rounds, 0)
	last_player_health = clampf(player_health, 1.0, 200.0)


func capture_checkpoint(
	checkpoint_id: String,
	actor_pos: Vector3,
	mag_rounds: int,
	player_health: float = 100.0
) -> Dictionary:
	if save_controller == null or mission_manager == null or mission_manager.active_mission == null:
		return {"ok": false, "error": "recovery_not_configured"}
	update_player_state(actor_pos, mag_rounds, player_health)
	var extra := {
		"checkpoint_id": checkpoint_id,
		"player_health": snappedf(last_player_health, 0.1),
		"attempt_count": attempt_count,
		"vantage_state": vantage_system.to_dict() if vantage_system != null else {},
		"adaptive_state": adaptive_director.to_dict() if adaptive_director != null else {},
	}
	var res: Dictionary = save_controller.save_checkpoint(mission_manager, last_actor_pos, last_mag_rounds, checkpoint_slot, extra)
	if bool(res.get("ok", false)):
		checkpoints_saved_count += 1
		last_checkpoint_id = checkpoint_id
	return res


func retry_from_checkpoint(spec_override: MissionSpec = null) -> Dictionary:
	if save_controller == null or mission_manager == null:
		return {"ok": false, "error": "recovery_not_configured"}
	var loaded: Dictionary = save_controller.load_checkpoint(checkpoint_slot)
	if not bool(loaded.get("ok", false)):
		return loaded
	var data: Dictionary = loaded.get("data", {}) as Dictionary
	var mid: String = str(data.get("mission_id", "")).strip_edges()
	var spec: MissionSpec = spec_override
	if spec == null and mission_manager.active_mission != null and mission_manager.active_mission.id == mid:
		spec = mission_manager.active_mission
	if spec == null and mission_db != null:
		spec = mission_db.get_mission(mid)
	if spec == null:
		return {"ok": false, "error": "mission_spec_unavailable"}

	if not mission_manager.start_mission(spec):
		return {"ok": false, "error": "mission_restart_failed"}

	var snap: Dictionary = data.get("mission_snapshot", data) as Dictionary
	if not mission_manager.restore_from_checkpoint(snap):
		return {"ok": false, "error": "checkpoint_restore_failed"}

	var extra: Dictionary = data.get("extra_state", {}) as Dictionary
	if vantage_system != null and extra.get("vantage_state", null) is Dictionary:
		vantage_system.load_from_mission(spec)
		vantage_system.from_dict(extra["vantage_state"] as Dictionary)
	if adaptive_director != null and extra.get("adaptive_state", null) is Dictionary:
		adaptive_director.from_dict(extra["adaptive_state"] as Dictionary)

	attempt_count += 1
	var cp_id: String = str(extra.get("checkpoint_id", last_checkpoint_id))
	var actor_pos: Vector3 = MissionSpec._parse_vec3(data.get("actor_pos", null), spec.insertion_pos)
	var mag_rounds: int = int(data.get("mag_rounds", 10))
	var hp: float = float(extra.get("player_health", 100.0))
	update_player_state(actor_pos, mag_rounds, hp)

	if EventBus != null:
		EventBus.mission_checkpoint_restored.emit(spec.id, cp_id, attempt_count)

	return {
		"ok": true,
		"mission_id": spec.id,
		"checkpoint_id": cp_id,
		"attempt_count": attempt_count,
		"actor_pos": actor_pos,
		"mag_rounds": mag_rounds,
		"player_health": hp,
		"recovered_from_backup": bool(loaded.get("recovered_from_backup", false)),
	}


func restart_mission(
	spec: MissionSpec,
	apply_world_env: bool = false,
	level_ref: Node = null
) -> Dictionary:
	if mission_manager == null or spec == null:
		return {"ok": false, "error": "invalid_restart_request"}
	if not mission_manager.start_mission(spec, apply_world_env, level_ref):
		return {"ok": false, "error": "mission_start_failed"}
	if vantage_system != null:
		vantage_system.load_from_mission(spec)
	if adaptive_director != null:
		adaptive_director.configure(spec.id, adaptive_director.squad_coordinator, adaptive_director.operational_modifiers)
	replay_count += 1
	attempt_count = 1
	last_checkpoint_id = ""
	update_player_state(spec.insertion_pos, 10, 100.0)
	return {"ok": true, "mission_id": spec.id, "replay_count": replay_count}


func _on_mission_checkpoint_reached(_mission_id: String, checkpoint_id: String, world_pos: Vector3) -> void:
	if save_controller == null or mission_manager == null or mission_manager.active_mission == null:
		return
	var save_pos: Vector3 = last_actor_pos if last_actor_pos != Vector3.ZERO else world_pos
	capture_checkpoint(checkpoint_id, save_pos, last_mag_rounds, last_player_health)
