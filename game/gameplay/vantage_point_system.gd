class_name VantagePointSystem
extends RefCounted

## Dynamic Vantage Point, Nest Heat & Tactical Repositioning System (Subphase P26.4).
## Tracks mission-defined and runtime-registered sniper vantages, computes dynamic
## stance-aware concealment, sway damping, and wind-shelter modifiers, accumulates
## nest heat on shots, and signals tactical repositioning when a nest is compromised.

const COMPROMISE_HEAT_THRESHOLD := 0.75
const RECOVERY_HEAT_THRESHOLD := 0.35
const HEAT_DECAY_UNOCCUPIED_PER_S := 0.045
const HEAT_DECAY_OCCUPIED_PER_S := 0.015


class VantageRuntime extends RefCounted:
	var id: String = ""
	var title: String = ""
	var world_pos: Vector3 = Vector3.ZERO
	var radius_m: float = 5.0
	var elevation_bonus: float = 0.0
	var concealment_bonus: float = 0.25
	var wind_shelter: float = 0.20
	var nest_heat: float = 0.0
	var shots_fired_here: int = 0
	var compromised: bool = false


var vantages: Array[VantageRuntime] = []
var vantage_map: Dictionary = {}
var active_vantage_id: String = ""
var last_state: Dictionary = {
	"vantage_id": "",
	"occupied": false,
	"concealment_bonus": 0.0,
	"sway_multiplier": 1.0,
	"wind_shelter": 0.0,
	"stealth_multiplier": 1.0,
	"nest_heat": 0.0,
	"compromised": false,
}


func clear() -> void:
	vantages.clear()
	vantage_map.clear()
	active_vantage_id = ""
	last_state["vantage_id"] = ""
	last_state["occupied"] = false
	last_state["concealment_bonus"] = 0.0
	last_state["sway_multiplier"] = 1.0
	last_state["wind_shelter"] = 0.0
	last_state["stealth_multiplier"] = 1.0
	last_state["nest_heat"] = 0.0
	last_state["compromised"] = false


func load_from_mission(spec: MissionSpec) -> int:
	clear()
	if spec == null:
		return 0
	for vp: Dictionary in spec.vantage_points:
		register_vantage(vp)
	return vantages.size()


func register_vantage(d: Dictionary) -> VantageRuntime:
	var vid: String = str(d.get("id", "")).strip_edges()
	if vid.is_empty():
		return null
	var rt := VantageRuntime.new()
	rt.id = vid
	rt.title = str(d.get("title", vid)).strip_edges()
	rt.world_pos = MissionSpec._parse_vec3(d.get("world_pos", null), Vector3.ZERO)
	rt.radius_m = maxf(float(d.get("radius_m", 5.0)), 1.5)
	rt.elevation_bonus = clampf(float(d.get("elevation_bonus", 0.0)), 0.0, 0.5)
	rt.concealment_bonus = clampf(float(d.get("concealment_bonus", 0.25)), 0.0, 0.55)
	rt.wind_shelter = clampf(float(d.get("wind_shelter", 0.20)), 0.0, 0.65)
	vantages.append(rt)
	vantage_map[vid] = rt
	return rt


func get_vantage(vantage_id: String) -> VantageRuntime:
	return vantage_map.get(vantage_id, null) as VantageRuntime


func step_vantage(
	delta_s: float,
	actor_pos: Vector3,
	stance_name: String = "Standing",
	move_speed_mps: float = 0.0
) -> Dictionary:
	var prev_id: String = active_vantage_id
	var best_rt: VantageRuntime = null
	var best_dist: float = INF

	for rt: VantageRuntime in vantages:
		var decay: float = HEAT_DECAY_OCCUPIED_PER_S if rt.id == prev_id else HEAT_DECAY_UNOCCUPIED_PER_S
		rt.nest_heat = maxf(rt.nest_heat - decay * maxf(delta_s, 0.0), 0.0)
		if rt.compromised and rt.nest_heat <= RECOVERY_HEAT_THRESHOLD:
			rt.compromised = false

		var flat_d: float = Vector2(actor_pos.x - rt.world_pos.x, actor_pos.z - rt.world_pos.z).length()
		var vert_d: float = absf(actor_pos.y - rt.world_pos.y)
		if flat_d <= rt.radius_m and vert_d <= 4.5 and flat_d < best_dist:
			best_dist = flat_d
			best_rt = rt

	active_vantage_id = best_rt.id if best_rt != null else ""

	var conceal: float = 0.0
	var sway_mult: float = 1.0
	var wind_sh: float = 0.0
	var stealth_mult: float = 1.0
	var heat: float = 0.0
	var is_comp: bool = false

	if best_rt != null:
		heat = best_rt.nest_heat
		is_comp = best_rt.compromised
		var st_low: String = stance_name.to_lower()
		var stance_scale: float = 1.0 if st_low == "prone" else (0.78 if st_low == "crouching" else 0.35)
		var motion_penalty: float = clampf(move_speed_mps * 0.14, 0.0, 0.50)
		conceal = maxf(best_rt.concealment_bonus * stance_scale * (1.0 - motion_penalty) * (1.0 - heat * 0.65), 0.0)
		sway_mult = 0.72 if st_low == "prone" else (0.84 if st_low == "crouching" else 0.96)
		wind_sh = best_rt.wind_shelter * (1.0 if st_low != "standing" else 0.5)
		stealth_mult = clampf(1.0 - conceal + (0.45 if is_comp else heat * 0.25), 0.45, 1.55)

	last_state = {
		"vantage_id": active_vantage_id,
		"occupied": best_rt != null,
		"concealment_bonus": snappedf(conceal, 0.001),
		"sway_multiplier": snappedf(sway_mult, 0.001),
		"wind_shelter": snappedf(wind_sh, 0.001),
		"stealth_multiplier": snappedf(stealth_mult, 0.001),
		"nest_heat": snappedf(heat, 0.001),
		"compromised": is_comp,
	}

	if active_vantage_id != prev_id and EventBus != null:
		if not prev_id.is_empty():
			var prev_rt: VantageRuntime = get_vantage(prev_id)
			var p_heat: float = prev_rt.nest_heat if prev_rt != null else 0.0
			EventBus.vantage_state_changed.emit(prev_id, false, 0.0, 1.0, snappedf(p_heat, 0.001))
		if not active_vantage_id.is_empty():
			EventBus.vantage_state_changed.emit(
				active_vantage_id, true, last_state["concealment_bonus"], last_state["sway_multiplier"], last_state["nest_heat"]
			)

	return last_state


func record_shot_from_position(
	world_pos: Vector3,
	is_suppressed: bool = false,
	is_subsonic: bool = false
) -> Dictionary:
	var target_rt: VantageRuntime = get_vantage(active_vantage_id)
	if target_rt == null:
		for rt: VantageRuntime in vantages:
			if Vector2(world_pos.x - rt.world_pos.x, world_pos.z - rt.world_pos.z).length() <= rt.radius_m + 6.0:
				target_rt = rt
				break
	if target_rt == null:
		return {"vantage_id": "", "nest_heat": 0.0, "compromised": false, "recommended_reposition_id": ""}

	var heat_gain: float = 0.09 if (is_suppressed and is_subsonic) else (0.16 if is_suppressed else 0.38)
	var was_compromised: bool = target_rt.compromised
	target_rt.nest_heat = minf(target_rt.nest_heat + heat_gain, 1.0)
	target_rt.shots_fired_here += 1
	if target_rt.nest_heat >= COMPROMISE_HEAT_THRESHOLD:
		target_rt.compromised = true

	var repo_id: String = get_best_reposition_vantage(target_rt.world_pos, target_rt.id) if target_rt.compromised else ""
	if target_rt.compromised and not was_compromised and EventBus != null:
		EventBus.vantage_compromised.emit(target_rt.id, target_rt.world_pos, snappedf(target_rt.nest_heat, 0.001), repo_id)

	return {
		"vantage_id": target_rt.id,
		"nest_heat": snappedf(target_rt.nest_heat, 0.001),
		"compromised": target_rt.compromised,
		"recommended_reposition_id": repo_id,
	}


func get_best_reposition_vantage(from_pos: Vector3, exclude_id: String = "") -> String:
	var best_id: String = ""
	var best_score: float = -INF
	for rt: VantageRuntime in vantages:
		if rt.id == exclude_id or rt.compromised:
			continue
		var dist: float = from_pos.distance_to(rt.world_pos)
		var score: float = (1.0 - rt.nest_heat) * 100.0 + rt.concealment_bonus * 40.0 - dist * 0.25
		if score > best_score:
			best_score = score
			best_id = rt.id
	return best_id


func get_effective_stealth_modifier() -> float:
	return float(last_state.get("stealth_multiplier", 1.0))


func to_dict() -> Dictionary:
	var entries: Array[Dictionary] = []
	for rt: VantageRuntime in vantages:
		entries.append({
			"id": rt.id,
			"nest_heat": snappedf(rt.nest_heat, 0.001),
			"shots_fired_here": rt.shots_fired_here,
			"compromised": rt.compromised,
		})
	return {"active_vantage_id": active_vantage_id, "vantages": entries}


func from_dict(d: Dictionary) -> void:
	active_vantage_id = str(d.get("active_vantage_id", ""))
	var arr: Variant = d.get("vantages", [])
	if arr is Array:
		for item: Variant in arr as Array:
			if item is Dictionary:
				var rt: VantageRuntime = get_vantage(str((item as Dictionary).get("id", "")))
				if rt != null:
					rt.nest_heat = clampf(float((item as Dictionary).get("nest_heat", 0.0)), 0.0, 1.0)
					rt.shots_fired_here = int((item as Dictionary).get("shots_fired_here", 0))
					rt.compromised = bool((item as Dictionary).get("compromised", false))
