class_name WeaponHandlingFeedback
extends RefCounted

## Tactical Weapon Handling, Recoil Recovery & Hit-Confirmation Feedback Model (Subphase P32.2).
## Drives critically damped recoil impulse recovery, arm-injury/breathing sway scaling,
## and distinct visual/audio pulse signatures for HIT, HEADSHOT, ARMOR_DEFLECT, and KILL.

var recoil_pitch_deg: float = 0.0
var recoil_yaw_deg: float = 0.0
var sway_amplitude_deg: float = 0.15
var hit_confirm_kind: String = ""
var hit_confirm_alpha: float = 0.0
var hit_confirm_scale: float = 1.0
var _sway_phase_rad: float = 0.0


func trigger_shot_recoil(base_kick_deg: float, stance_id: int = 0, suppressed: bool = false) -> void:
	var stance_mult: float = 0.52 if stance_id == 2 else (0.74 if stance_id == 1 else 1.0)
	var supp_mult: float = 0.84 if suppressed else 1.0
	var kick: float = maxf(base_kick_deg, 0.2) * stance_mult * supp_mult
	recoil_pitch_deg = minf(recoil_pitch_deg + kick, 6.5)
	recoil_yaw_deg = clampf(recoil_yaw_deg + kick * 0.22 * (1.0 if int(round(recoil_pitch_deg * 10.0)) % 2 == 0 else -1.0), -2.2, 2.2)


func trigger_hit_confirmation(kind: String) -> Dictionary:
	var k: String = kind.to_upper()
	hit_confirm_kind = k
	hit_confirm_alpha = 1.0
	match k:
		"HEADSHOT":
			hit_confirm_scale = 1.45
			return {"kind": k, "color": Color(0.96, 0.20, 0.18), "audio_pitch": 1.38}
		"KILL":
			hit_confirm_scale = 1.32
			return {"kind": k, "color": Color(0.98, 0.36, 0.16), "audio_pitch": 1.18}
		"ARMOR_DEFLECT":
			hit_confirm_scale = 1.08
			return {"kind": k, "color": Color(0.76, 0.82, 0.88), "audio_pitch": 0.72}
		_:
			hit_confirm_scale = 1.15
			return {"kind": "HIT", "color": Color(0.96, 0.90, 0.62), "audio_pitch": 1.0}


func step(delta_s: float, heart_rate_bpm: float = 68.0, breath_hold: bool = false, arm_injury_severity: float = 0.0, stance_id: int = 0) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	var rec_rate: float = 7.5 if stance_id == 2 else (6.0 if stance_id == 1 else 4.8)
	recoil_pitch_deg = move_toward(recoil_pitch_deg, 0.0, maxf(recoil_pitch_deg * rec_rate, 1.5) * dt)
	recoil_yaw_deg = move_toward(recoil_yaw_deg, 0.0, maxf(absf(recoil_yaw_deg) * rec_rate, 0.8) * dt)

	var rate_hz: float = clampf(heart_rate_bpm / 60.0, 0.8, 3.0) * 0.35
	if not breath_hold:
		_sway_phase_rad = fmod(_sway_phase_rad + dt * rate_hz * TAU, TAU)
	var base_stance_sway: float = 0.06 if stance_id == 2 else (0.11 if stance_id == 1 else 0.18)
	var injury_mult: float = 1.0 + clampf(arm_injury_severity, 0.0, 1.0) * 1.45
	var breath_mult: float = 0.18 if breath_hold else clampf(heart_rate_bpm / 72.0, 0.8, 2.2)
	sway_amplitude_deg = base_stance_sway * injury_mult * breath_mult

	hit_confirm_alpha = maxf(hit_confirm_alpha - dt * 3.2, 0.0)
	hit_confirm_scale = lerpf(hit_confirm_scale, 1.0, minf(dt * 12.0, 1.0))

	return {
		"recoil_pitch_deg": snappedf(recoil_pitch_deg, 0.001),
		"recoil_yaw_deg": snappedf(recoil_yaw_deg, 0.001),
		"sway_offset_pitch": snappedf(sin(_sway_phase_rad) * sway_amplitude_deg, 0.001),
		"sway_offset_yaw": snappedf(cos(_sway_phase_rad * 0.5) * sway_amplitude_deg * 0.7, 0.001),
		"sway_amplitude_deg": snappedf(sway_amplitude_deg, 0.001),
		"hit_confirm_alpha": snappedf(hit_confirm_alpha, 0.01),
		"hit_confirm_kind": hit_confirm_kind,
	}
