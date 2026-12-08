class_name AmmoSpec
extends Resource

## Data-driven ammunition ballistic & terminal specification (Stage 2.1).

@export var id: String = ""
@export var display_name: String = ""
@export var caliber_mm: float = 7.62
@export var bullet_mass_kg: float = 0.01134
@export var ballistic_coefficient_g7: float = 0.245
@export var cross_section_m2: float = 0.000048
@export var muzzle_velocity_mps: float = 860.0
@export var is_subsonic: bool = false
@export var armor_penetration_mm: float = 6.5
@export var base_damage: float = 100.0
@export var recoil_multiplier: float = 1.0
@export var noise_multiplier: float = 1.0


static func from_dict(d: Dictionary) -> AmmoSpec:
	var spec := AmmoSpec.new()
	spec.id = str(d.get("id", ""))
	spec.display_name = str(d.get("display_name", spec.id))
	spec.caliber_mm = float(d.get("caliber_mm", 7.62))
	spec.bullet_mass_kg = float(d.get("bullet_mass_kg", 0.01134))
	spec.ballistic_coefficient_g7 = float(d.get("ballistic_coefficient_g7", 0.245))
	spec.cross_section_m2 = float(d.get("cross_section_m2", 0.000048))
	spec.muzzle_velocity_mps = float(d.get("muzzle_velocity_mps", 860.0))
	spec.is_subsonic = bool(d.get("is_subsonic", false))
	spec.armor_penetration_mm = float(d.get("armor_penetration_mm", 6.5))
	spec.base_damage = float(d.get("base_damage", 100.0))
	spec.recoil_multiplier = float(d.get("recoil_multiplier", 1.0))
	spec.noise_multiplier = float(d.get("noise_multiplier", 1.0))
	return spec
