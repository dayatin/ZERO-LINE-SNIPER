class_name PlayerSurvivalSystem
extends RefCounted

## Localized Trauma, Bleeding, Medical Recovery & Mission Lives System (Subphase P27.5).
## Models hit-zone injuries (HEAD, TORSO, ARM, LEG), arterial bleed drain scaled by
## SkillPerkController modifiers, timed bandage/medkit treatment, difficulty-scaled
## mission lives with tactical field recovery vs. final KIA, and checkpoint serialization.

const BANDAGE_BASE_DURATION_S := 2.0
const MEDKIT_BASE_DURATION_S := 3.5
const MEDKIT_HEAL_AMOUNT := 45.0

var max_health: float = 100.0
var health: float = 100.0
var max_lives: int = 2
var lives_remaining: int = 2
var is_kia: bool = false

var bleeding_dps: float = 0.0
var zone_trauma: Dictionary = {
	"HEAD": 0.0,
	"TORSO": 0.0,
	"ARM": 0.0,
	"LEG": 0.0,
}

var bandages_count: int = 2
var medkits_count: int = 1
var injuries_treated_count: int = 0
var active_treatment_kind: String = ""
var treatment_remaining_s: float = 0.0


func configure_for_difficulty(tier: int, initial_bandages: int = 2, initial_medkits: int = 1) -> void:
	if tier == DifficultyProfile.Tier.MARKSMAN:
		max_lives = 3
	elif tier == DifficultyProfile.Tier.REALISM:
		max_lives = 1
	else:
		max_lives = 2
	lives_remaining = max_lives
	health = max_health
	is_kia = false
	bleeding_dps = 0.0
	for k: String in ["HEAD", "TORSO", "ARM", "LEG"]:
		zone_trauma[k] = 0.0
	bandages_count = maxi(initial_bandages, 0)
	medkits_count = maxi(initial_medkits, 0)
	active_treatment_kind = ""
	treatment_remaining_s = 0.0
	injuries_treated_count = 0


func apply_hit(
	damage: float,
	zone_name: String = "TORSO",
	perk_mods: Dictionary = {}
) -> Dictionary:
	if is_kia or damage <= 0.0:
		return {"health": health, "kia": is_kia, "revived": false, "bleeding_dps": bleeding_dps}

	var norm_zone: String = _normalize_zone(zone_name)
	var bleed_mult: float = clampf(float(perk_mods.get("bleed_rate_multiplier", 1.0)), 0.5, 1.5)
	health = maxf(health - damage, 0.0)

	var trauma_gain: float = clampf(damage / 75.0, 0.12, 0.85)
	zone_trauma[norm_zone] = clampf(float(zone_trauma.get(norm_zone, 0.0)) + trauma_gain, 0.0, 1.0)

	if norm_zone == "TORSO" and damage >= 18.0:
		bleeding_dps = minf(bleeding_dps + (2.5 + damage * 0.04) * bleed_mult, 12.0)
	elif norm_zone in ["ARM", "LEG"] and damage >= 25.0:
		bleeding_dps = minf(bleeding_dps + 1.5 * bleed_mult, 12.0)

	var revived: bool = false
	if health <= 0.0:
		revived = _handle_zero_health("lethal_" + norm_zone.to_lower())

	if EventBus != null:
		EventBus.player_injury_updated.emit(norm_zone, snappedf(float(zone_trauma[norm_zone]), 0.01), snappedf(bleeding_dps, 0.01), lives_remaining)

	return {
		"zone": norm_zone,
		"health": snappedf(health, 0.1),
		"trauma": snappedf(float(zone_trauma[norm_zone]), 0.01),
		"bleeding_dps": snappedf(bleeding_dps, 0.01),
		"lives_remaining": lives_remaining,
		"revived": revived,
		"kia": is_kia,
	}


func start_treatment(kind: String, perk_mods: Dictionary = {}) -> Dictionary:
	if is_kia:
		return {"ok": false, "reason": "player_kia"}
	if not active_treatment_kind.is_empty():
		return {"ok": false, "reason": "treatment_in_progress"}
	var k_low: String = kind.strip_edges().to_lower()
	var speed_mult: float = clampf(float(perk_mods.get("medkit_speed_multiplier", 1.0)), 0.75, 2.0)

	if k_low == "bandage":
		if bandages_count <= 0:
			return {"ok": false, "reason": "no_bandages"}
		if bleeding_dps <= 0.0:
			return {"ok": false, "reason": "not_bleeding"}
		bandages_count -= 1
		active_treatment_kind = "bandage"
		treatment_remaining_s = snappedf(BANDAGE_BASE_DURATION_S / speed_mult, 0.01)
		return {"ok": true, "kind": "bandage", "duration_s": treatment_remaining_s}
	elif k_low == "medkit":
		if medkits_count <= 0:
			return {"ok": false, "reason": "no_medkits"}
		medkits_count -= 1
		active_treatment_kind = "medkit"
		treatment_remaining_s = snappedf(MEDKIT_BASE_DURATION_S / speed_mult, 0.01)
		return {"ok": true, "kind": "medkit", "duration_s": treatment_remaining_s}
	return {"ok": false, "reason": "unknown_treatment"}


func step_survival(delta_s: float) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	var treatment_completed: String = ""
	var revived: bool = false

	if is_kia:
		return {"health": 0.0, "kia": true, "revived": false, "treatment_completed": ""}

	if not active_treatment_kind.is_empty():
		treatment_remaining_s = maxf(treatment_remaining_s - dt, 0.0)
		if treatment_remaining_s <= 0.0:
			treatment_completed = active_treatment_kind
			active_treatment_kind = ""
			_finish_treatment(treatment_completed)

	if bleeding_dps > 0.0:
		health = maxf(health - bleeding_dps * dt, 0.0)
		if health <= 0.0:
			revived = _handle_zero_health("untreated_bleeding")

	return {
		"health": snappedf(health, 0.1),
		"bleeding_dps": snappedf(bleeding_dps, 0.01),
		"lives_remaining": lives_remaining,
		"revived": revived,
		"kia": is_kia,
		"treatment_completed": treatment_completed,
	}


func get_combat_penalties() -> Dictionary:
	var leg_t: float = float(zone_trauma.get("LEG", 0.0))
	var arm_t: float = float(zone_trauma.get("ARM", 0.0))
	var head_t: float = float(zone_trauma.get("HEAD", 0.0))
	return {
		"move_speed_multiplier": snappedf(clampf(1.0 - leg_t * 0.42, 0.55, 1.0), 0.001),
		"ads_sway_multiplier": snappedf(clampf(1.0 + arm_t * 0.65 + head_t * 0.45, 1.0, 2.0), 0.001),
		"is_bleeding": bleeding_dps > 0.0,
		"bleeding_dps": snappedf(bleeding_dps, 0.01),
	}


func _finish_treatment(kind: String) -> void:
	injuries_treated_count += 1
	bleeding_dps = 0.0
	if kind == "medkit":
		health = minf(health + MEDKIT_HEAL_AMOUNT, max_health)
		for z: String in ["HEAD", "TORSO", "ARM", "LEG"]:
			zone_trauma[z] = maxf(float(zone_trauma.get(z, 0.0)) - 0.65, 0.0)
	if EventBus != null:
		EventBus.player_injury_updated.emit("RECOVERY", 0.0, 0.0, lives_remaining)


func _handle_zero_health(reason: String) -> bool:
	active_treatment_kind = ""
	treatment_remaining_s = 0.0
	if lives_remaining > 1:
		lives_remaining -= 1
		health = max_health * 0.65
		bleeding_dps = 0.0
		for z: String in ["HEAD", "TORSO", "ARM", "LEG"]:
			zone_trauma[z] = float(zone_trauma.get(z, 0.0)) * 0.35
		return true
	lives_remaining = 0
	health = 0.0
	is_kia = true
	if EventBus != null:
		EventBus.player_killed.emit(reason)
	return false


static func _normalize_zone(z: String) -> String:
	var u: String = z.strip_edges().to_upper()
	if "HEAD" in u:
		return "HEAD"
	if "ARM" in u or "HAND" in u:
		return "ARM"
	if "LEG" in u or "FOOT" in u or "LIMB" in u:
		return "LEG"
	return "TORSO"


func to_dict() -> Dictionary:
	return {
		"health": snappedf(health, 0.1),
		"max_health": max_health,
		"max_lives": max_lives,
		"lives_remaining": lives_remaining,
		"is_kia": is_kia,
		"bleeding_dps": snappedf(bleeding_dps, 0.01),
		"zone_trauma": zone_trauma.duplicate(true),
		"bandages_count": bandages_count,
		"medkits_count": medkits_count,
		"injuries_treated_count": injuries_treated_count,
	}


func from_dict(d: Dictionary) -> void:
	max_health = maxf(float(d.get("max_health", 100.0)), 1.0)
	health = clampf(float(d.get("health", max_health)), 0.0, max_health)
	max_lives = maxi(int(d.get("max_lives", 2)), 1)
	lives_remaining = clampi(int(d.get("lives_remaining", max_lives)), 0, max_lives)
	is_kia = bool(d.get("is_kia", false))
	bleeding_dps = maxf(float(d.get("bleeding_dps", 0.0)), 0.0)
	if d.get("zone_trauma", null) is Dictionary:
		var zt := d["zone_trauma"] as Dictionary
		for z: String in ["HEAD", "TORSO", "ARM", "LEG"]:
			zone_trauma[z] = clampf(float(zt.get(z, 0.0)), 0.0, 1.0)
	bandages_count = maxi(int(d.get("bandages_count", 0)), 0)
	medkits_count = maxi(int(d.get("medkits_count", 0)), 0)
	injuries_treated_count = maxi(int(d.get("injuries_treated_count", 0)), 0)
	active_treatment_kind = ""
	treatment_remaining_s = 0.0
