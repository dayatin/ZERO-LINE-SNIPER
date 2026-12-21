class_name CampaignSaveController
extends RefCounted

## Crash-Safe Atomic Campaign Profile & Mid-Mission Checkpoint Controller (Stage 6.4).
## Serializes progression, equipment unlocks, and regional persistence over StorageAdapter
## (SHA-256 verification + automatic .bak recovery on corrupt .dat files).

const SAVE_VERSION := 1
const SUPPORTED_SAVE_VERSIONS := [1, 2]
const PROFILE_SLOT := "campaign_profile"
const CHECKPOINT_SLOT := "mission_checkpoint"

var storage: StorageAdapter = null
var progression: ProgressionManager = null
var regional: RegionalPersistence = null
var profile: PlayerProfile = null
var selected_loadout: Dictionary = {
	"primary_weapon_id": "mr762_talon",
	"primary_ammo_id": "762_match",
	"primary_optic_id": "optic_ffp_4_16",
	"sidearm_weapon_id": "p9c_kestrel",
}


func _init(
	p_storage: StorageAdapter = null,
	p_progression: ProgressionManager = null,
	p_regional: RegionalPersistence = null,
	p_profile: PlayerProfile = null
) -> void:
	storage = p_storage if p_storage != null else StorageAdapter.new()
	progression = p_progression if p_progression != null else ProgressionManager.new()
	regional = p_regional if p_regional != null else RegionalPersistence.new()
	profile = p_profile if p_profile != null else PlayerProfile.new()


func save_profile(slot_name: String = PROFILE_SLOT) -> Dictionary:
	profile.sync_from_progression(progression, selected_loadout)
	var payload := {
		"save_version": SAVE_VERSION,
		"progression": progression.to_dict(),
		"regional": regional.to_dict(),
		"selected_loadout": selected_loadout.duplicate(true),
		"profile_v2": profile.to_dict(),
	}
	var res: Dictionary = storage.save_slot(slot_name, payload)
	if EventBus != null:
		if bool(res.get("ok", false)):
			EventBus.save_completed.emit(slot_name, false)
		else:
			EventBus.save_failed.emit(slot_name, str(res.get("error", "save_error")))
	return res


func load_profile(slot_name: String = PROFILE_SLOT) -> Dictionary:
	var res: Dictionary = storage.load_slot(slot_name)
	if not bool(res.get("ok", false)):
		return res
	var data: Dictionary = res.get("data", {}) as Dictionary
	var sv: int = int(data.get("save_version", 0))
	if not (sv in SUPPORTED_SAVE_VERSIONS):
		return {"ok": false, "recovered_from_backup": false, "error": "Unsupported save_version"}

	progression.from_dict(data.get("progression", {}) as Dictionary)
	regional.from_dict(data.get("regional", {}) as Dictionary)
	if data.has("selected_loadout") and data["selected_loadout"] is Dictionary:
		selected_loadout = (data["selected_loadout"] as Dictionary).duplicate(true)

	var migrated_v1: bool = false
	if data.has("profile_v2") and data["profile_v2"] is Dictionary:
		if not profile.from_dict(data["profile_v2"] as Dictionary):
			profile.migrate_from_v1(data)
			migrated_v1 = true
	else:
		profile.migrate_from_v1(data)
		migrated_v1 = true

	var recovered: bool = bool(res.get("recovered_from_backup", false))
	if EventBus != null:
		EventBus.save_completed.emit(slot_name, recovered)
		EventBus.progression_updated.emit(progression.xp, progression.rank, progression.unlocked_items.size())
	return {"ok": true, "recovered_from_backup": recovered, "migrated_from_v1": migrated_v1, "data": data}


func save_checkpoint(
	mgr: MissionManager,
	actor_pos: Vector3,
	mag_rounds: int,
	slot_name: String = CHECKPOINT_SLOT,
	extra_state: Dictionary = {}
) -> Dictionary:
	if mgr == null or mgr.active_mission == null:
		return {"ok": false, "error": "no_active_mission"}
	var mgr_snap: Dictionary = mgr.export_checkpoint_state()
	var payload := {
		"save_version": SAVE_VERSION,
		"mission_id": mgr.active_mission.id,
		"elapsed_s": snappedf(mgr.elapsed_s, 0.01),
		"combat_alerts": mgr.combat_alerts_triggered,
		"actor_pos": [actor_pos.x, actor_pos.y, actor_pos.z],
		"mag_rounds": mag_rounds,
		"objectives": mgr_snap.get("objectives", {}),
		"mission_snapshot": mgr_snap,
		"extra_state": extra_state.duplicate(true),
	}
	return storage.save_slot(slot_name, payload)


func load_checkpoint(slot_name: String = CHECKPOINT_SLOT) -> Dictionary:
	var res: Dictionary = storage.load_slot(slot_name)
	if not bool(res.get("ok", false)):
		return res
	var data: Dictionary = res.get("data", {}) as Dictionary
	if int(data.get("save_version", 0)) != SAVE_VERSION:
		return {"ok": false, "error": "Unsupported checkpoint version"}
	return {"ok": true, "recovered_from_backup": bool(res.get("recovered_from_backup", false)), "data": data}
