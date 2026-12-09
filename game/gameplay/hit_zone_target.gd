class_name HitZoneTarget
extends Node3D

## Anatomical / Armor Hit-Zone evaluator attachable to characters or tactical targets (Stage 2.4).
## Distinguishes HEAD (3.0x), VITAL_TORSO (1.5x), TORSO (1.0x), LIMB (0.65x), and ARMOR_PLATE.

signal damaged(zone_name: String, damage: float, armor_defeated: bool, health_remaining: float)
signal eliminated(target_name: String, zone_name: String, total_hits: int)

enum Zone {
	TORSO = 0,
	VITAL_TORSO = 1,
	HEAD = 2,
	LIMB = 3,
	ARMOR_PLATE = 4,
}

const ZONE_NAMES := ["TORSO", "VITAL_TORSO", "HEAD", "LIMB", "ARMOR_PLATE"]
const ZONE_MULTIPLIERS := {
	Zone.TORSO: 1.0,
	Zone.VITAL_TORSO: 1.5,
	Zone.HEAD: 3.0,
	Zone.LIMB: 0.65,
	Zone.ARMOR_PLATE: 1.0,
}

@export var max_health: float = 100.0
@export var armor_rha_mm: float = 0.0 # >0 enables chest armor plate check (e.g. 10.0mm)
@export var head_y_min_local: float = 1.12
@export var armor_y_min_local: float = 0.72
@export var armor_y_max_local: float = 1.10
@export var allow_pass_through: bool = false

var health: float = 100.0
var hit_count: int = 0
var is_eliminated: bool = false
var last_zone_name: String = ""
var last_damage: float = 0.0
var last_armor_defeated: bool = false
var last_hit_impulse_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	health = max_health
	is_eliminated = false


func classify_local_hit(local_pos: Vector3) -> Zone:
	if local_pos.y >= head_y_min_local:
		return Zone.HEAD
	if armor_rha_mm > 0.0 and local_pos.y >= armor_y_min_local and local_pos.y <= armor_y_max_local and absf(local_pos.x) <= 0.22:
		return Zone.ARMOR_PLATE
	if local_pos.y >= 0.80 and local_pos.y < head_y_min_local and absf(local_pos.x) <= 0.14:
		return Zone.VITAL_TORSO
	if local_pos.y < 0.48 or absf(local_pos.x) > 0.20:
		return Zone.LIMB
	return Zone.TORSO


func apply_hit(world_hit_pos: Vector3, base_damage: float, bullet_penetration_mm: float) -> Dictionary:
	var local_pos: Vector3 = to_local(world_hit_pos) if is_inside_tree() else (world_hit_pos - position)
	var zone: Zone = classify_local_hit(local_pos)
	var zone_name: String = ZONE_NAMES[int(zone)]
	var mult: float = float(ZONE_MULTIPLIERS[zone])

	var armor_defeated: bool = true
	var final_damage: float = base_damage * mult
	if zone == Zone.ARMOR_PLATE:
		if bullet_penetration_mm >= armor_rha_mm:
			armor_defeated = true
			final_damage = base_damage * 1.15 # Armor pierced into vitals
		else:
			armor_defeated = false
			final_damage = base_damage * 0.12 # Stopped by plate; blunt trauma only

	health = maxf(health - final_damage, 0.0)
	hit_count += 1
	last_zone_name = zone_name
	last_damage = snappedf(final_damage, 0.1)
	last_armor_defeated = armor_defeated
	last_hit_impulse_pos = world_hit_pos

	damaged.emit(zone_name, last_damage, armor_defeated, health)
	if not is_eliminated and health <= 0.0:
		is_eliminated = true
		eliminated.emit(name, zone_name, hit_count)
	if EventBus != null:
		EventBus.hit_zone_damaged.emit(name, zone_name, last_damage, armor_defeated, health)

	return {
		"zone": zone_name,
		"damage": last_damage,
		"armor_defeated": armor_defeated,
		"health_remaining": snappedf(health, 0.1),
	}
