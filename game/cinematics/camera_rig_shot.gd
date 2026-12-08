class_name CameraRigShot
extends Resource

## Typed Multi-Axis Cinematic Camera Shot Specification (Stage 7.1).
## Supports DOLLY_TRACK, ORBIT_ANCHOR, LOOK_AT_TARGET, and HANDHELD_OVERWATCH rigs,
## easing envelopes, rule-of-thirds framing bias, DOF attributes, and transitions.

enum RigMode {
	DOLLY_TRACK = 0,
	ORBIT_ANCHOR = 1,
	LOOK_AT_TARGET = 2,
	HANDHELD_OVERWATCH = 3,
}

enum EaseMode {
	LINEAR = 0,
	SMOOTHSTEP = 1,
	EASE_OUT_CUBIC = 2,
}

enum TransitionMode {
	CUT = 0,
	CROSSFADE = 1,
	DIP_TO_BLACK = 2,
}

const RIG_MAP := {
	"dolly_track": RigMode.DOLLY_TRACK,
	"orbit_anchor": RigMode.ORBIT_ANCHOR,
	"look_at_target": RigMode.LOOK_AT_TARGET,
	"handheld_overwatch": RigMode.HANDHELD_OVERWATCH,
}

const EASE_MAP := {
	"linear": EaseMode.LINEAR,
	"smoothstep": EaseMode.SMOOTHSTEP,
	"ease_out_cubic": EaseMode.EASE_OUT_CUBIC,
}

const TRANS_MAP := {
	"cut": TransitionMode.CUT,
	"crossfade": TransitionMode.CROSSFADE,
	"dip_to_black": TransitionMode.DIP_TO_BLACK,
}

var id: String = ""
var rig_mode: RigMode = RigMode.DOLLY_TRACK
var ease_mode: EaseMode = EaseMode.SMOOTHSTEP
var transition_mode: TransitionMode = TransitionMode.CROSSFADE
var transition_duration_s: float = 0.45
var duration_s: float = 3.0

var start_pos: Vector3 = Vector3.ZERO
var end_pos: Vector3 = Vector3.ZERO
var look_target: Vector3 = Vector3.FORWARD
var end_look_target: Vector3 = Vector3.FORWARD
var has_end_look_target: bool = false

var start_fov_deg: float = 50.0
var end_fov_deg: float = 50.0
var dutch_roll_deg: float = 0.0
var orbit_arc_deg: float = 45.0
var rule_of_thirds_bias: Vector2 = Vector2.ZERO
var dof_blur_distance_m: float = 24.0
var dof_amount: float = 0.0
var dialogue_trigger: String = ""
var weather_id: String = ""
var time_of_day_hours: float = -1.0
var actor_pose: String = ""
var vfx_events: Array[Dictionary] = []
var _valid_rig: bool = true


static func _parse_vec3(v: Variant, fallback: Vector3) -> Vector3:
	if v is Array and (v as Array).size() == 3:
		var a := v as Array
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


static func from_dict(d: Dictionary) -> CameraRigShot:
	var s := CameraRigShot.new()
	s.id = str(d.get("id", "")).strip_edges()
	var r_str: String = str(d.get("rig_mode", "dolly_track")).strip_edges().to_lower()
	s._valid_rig = RIG_MAP.has(r_str)
	if s._valid_rig:
		s.rig_mode = RIG_MAP[r_str]

	var e_str: String = str(d.get("ease_mode", "smoothstep")).strip_edges().to_lower()
	if EASE_MAP.has(e_str):
		s.ease_mode = EASE_MAP[e_str]

	var t_str: String = str(d.get("transition_mode", "crossfade")).strip_edges().to_lower()
	if TRANS_MAP.has(t_str):
		s.transition_mode = TRANS_MAP[t_str]

	s.transition_duration_s = maxf(float(d.get("transition_duration_s", 0.45)), 0.0)
	s.duration_s = maxf(float(d.get("duration_s", 2.5)), 0.1)
	s.start_pos = _parse_vec3(d.get("start_pos", null), Vector3.ZERO)
	s.end_pos = _parse_vec3(d.get("end_pos", null), s.start_pos)
	s.look_target = _parse_vec3(d.get("look_target", null), Vector3.FORWARD)
	if d.has("end_look_target"):
		s.has_end_look_target = true
		s.end_look_target = _parse_vec3(d.get("end_look_target", null), s.look_target)
	else:
		s.end_look_target = s.look_target

	s.start_fov_deg = clampf(float(d.get("start_fov_deg", 50.0)), 12.0, 110.0)
	s.end_fov_deg = clampf(float(d.get("end_fov_deg", s.start_fov_deg)), 12.0, 110.0)
	s.dutch_roll_deg = clampf(float(d.get("dutch_roll_deg", 0.0)), -25.0, 25.0)
	s.orbit_arc_deg = float(d.get("orbit_arc_deg", 45.0))
	var rot_b: Variant = d.get("rule_of_thirds_bias", null)
	if rot_b is Array and (rot_b as Array).size() == 2:
		var ba := rot_b as Array
		s.rule_of_thirds_bias = Vector2(clampf(float(ba[0]), -0.45, 0.45), clampf(float(ba[1]), -0.45, 0.45))
	s.dof_blur_distance_m = maxf(float(d.get("dof_blur_distance_m", 24.0)), 0.5)
	s.dof_amount = clampf(float(d.get("dof_amount", 0.0)), 0.0, 1.0)
	s.dialogue_trigger = str(d.get("dialogue_trigger", "")).strip_edges()
	s.weather_id = str(d.get("weather_id", "")).strip_edges()
	if d.has("time_of_day_hours"):
		s.time_of_day_hours = fposmod(float(d.get("time_of_day_hours", 12.0)), 24.0)
	s.actor_pose = str(d.get("actor_pose", "")).strip_edges()
	var vevs: Variant = d.get("vfx_events", [])
	if vevs is Array:
		for raw_ev: Variant in vevs as Array:
			if raw_ev is Dictionary:
				var ed := (raw_ev as Dictionary).duplicate(true)
				ed["world_pos_vec3"] = _parse_vec3(ed.get("world_pos", null), Vector3.ZERO)
				ed["dir_vec3"] = _parse_vec3(ed.get("dir", null), Vector3.UP)
				s.vfx_events.append(ed)
	return s


func evaluate_ease(raw_t: float) -> float:
	var t: float = clampf(raw_t, 0.0, 1.0)
	match ease_mode:
		EaseMode.LINEAR:
			return t
		EaseMode.SMOOTHSTEP:
			return t * t * (3.0 - 2.0 * t)
		EaseMode.EASE_OUT_CUBIC:
			var inv: float = 1.0 - t
			return 1.0 - inv * inv * inv
	return t


func validate() -> Array[String]:
	var errs: Array[String] = []
	if id.is_empty():
		errs.append("CameraRigShot id must not be empty")
	if not _valid_rig:
		errs.append("CameraRigShot '%s' invalid rig_mode" % id)
	if duration_s <= 0.0:
		errs.append("CameraRigShot '%s' duration_s must be > 0" % id)
	return errs
