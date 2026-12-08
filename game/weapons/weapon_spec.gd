class_name WeaponSpec
extends Resource

## Data-driven modular firearm specification loaded from game/data/weapons/*.json.

@export var id: String = ""
@export var display_name: String = ""
@export var category: String = "bolt_action_rifle"
@export var slot: String = "primary"
@export var action_type: String = "bolt_action"
@export var barrel_length_m: float = 1.12
@export var mass_kg: float = 5.4
@export var magazine_capacity: int = 5
@export var default_reserve_rounds: int = 30
@export var supported_ammo_ids: Array[String] = []
@export var default_ammo_id: String = ""
@export var bolt_cycle_time_s: float = 0.95
@export var reload_tactical_s: float = 2.20
@export var reload_empty_s: float = 3.05
@export var equip_time_s: float = 0.65
@export var recoil_pitch_deg: float = 2.1
@export var recoil_yaw_deg: float = 0.55
@export var recoil_recovery_rate: float = 6.5
@export var suppressed: bool = true
@export var has_bipod: bool = true
@export var default_optic_id: String = "optic_ffp_4_16"
@export var base_noise_m: float = 45.0


static func from_dict(d: Dictionary) -> WeaponSpec:
	var spec := WeaponSpec.new()
	spec.id = str(d.get("id", ""))
	spec.display_name = str(d.get("display_name", spec.id))
	spec.category = str(d.get("category", "bolt_action_rifle"))
	spec.slot = str(d.get("slot", "primary"))
	spec.action_type = str(d.get("action_type", "bolt_action"))
	spec.barrel_length_m = float(d.get("barrel_length_m", 1.12))
	spec.mass_kg = float(d.get("mass_kg", 5.4))
	spec.magazine_capacity = int(d.get("magazine_capacity", 5))
	spec.default_reserve_rounds = int(d.get("default_reserve_rounds", 30))
	var raw_ammos: Variant = d.get("supported_ammo_ids", [])
	if typeof(raw_ammos) == TYPE_ARRAY:
		for item: Variant in (raw_ammos as Array):
			spec.supported_ammo_ids.append(str(item))
	spec.default_ammo_id = str(d.get("default_ammo_id", ""))
	spec.bolt_cycle_time_s = float(d.get("bolt_cycle_time_s", 0.95))
	spec.reload_tactical_s = float(d.get("reload_tactical_s", 2.20))
	spec.reload_empty_s = float(d.get("reload_empty_s", 3.05))
	spec.equip_time_s = float(d.get("equip_time_s", 0.65))
	spec.recoil_pitch_deg = float(d.get("recoil_pitch_deg", 2.1))
	spec.recoil_yaw_deg = float(d.get("recoil_yaw_deg", 0.55))
	spec.recoil_recovery_rate = float(d.get("recoil_recovery_rate", 6.5))
	spec.suppressed = bool(d.get("suppressed", true))
	spec.has_bipod = bool(d.get("has_bipod", true))
	spec.default_optic_id = str(d.get("default_optic_id", "optic_ffp_4_16"))
	spec.base_noise_m = float(d.get("base_noise_m", 45.0))
	return spec
