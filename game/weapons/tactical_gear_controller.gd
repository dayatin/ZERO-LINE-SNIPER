class_name TacticalGearController
extends RefCounted

## Tactical Gear, Ghillie Concealment, Thermal/NVG Clip-On, Kestrel Weather Meter & Field Gadgets (Stage 25.2).
## Loads tactical_gear_catalog.json, computes relative wind/air-density telemetry, persists selected gear,
## and drives deployable Acoustic Decoy & Laser Tripwire interactions with AI agents.

const DEFAULT_CATALOG_PATH := "res://data/gear/tactical_gear_catalog.json"

enum OpticMode {
	STANDARD = 0,
	NVG_GREEN = 1,
	THERMAL_WH = 2,
}

const OPTIC_MODE_NAMES := ["DAYLIGHT", "NVG-G3", "THERMAL-WH"]
const OPTIC_MODE_IDS := ["standard", "clipon_nvg", "clipon_thermal"]
const GADGET_ORDER := ["acoustic_decoy", "laser_tripwire"]

var catalog_loaded: bool = false
var ghillie_specs: Dictionary = {}
var ghillie_order: Array[String] = []
var optic_clipon_specs: Dictionary = {}
var weather_meter_specs: Dictionary = {}
var gadget_specs: Dictionary = {}

var equipped_ghillie_id: String = "boreal_ghillie"
var current_biome_id: String = "boreal_alpine"
var optic_mode: int = OpticMode.STANDARD
var kestrel_active: bool = false
var selected_gadget_id: String = "acoustic_decoy"
var gadget_charges: Dictionary = {
	"acoustic_decoy": 2,
	"laser_tripwire": 2,
}

var deployed_gadgets: Array[Dictionary] = []
var last_kestrel_reading: Dictionary = {}
var total_gadgets_deployed: int = 0
var total_decoy_pulses: int = 0
var total_tripwire_detonations: int = 0

var _next_gadget_uid: int = 1


func _init(catalog_path: String = DEFAULT_CATALOG_PATH) -> void:
	load_catalog(catalog_path)


func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	ghillie_specs.clear()
	ghillie_order.clear()
	optic_clipon_specs.clear()
	weather_meter_specs.clear()
	gadget_specs.clear()
	catalog_loaded = false

	if not FileAccess.file_exists(path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var root := parser.data as Dictionary
	if int(root.get("schema_version", 0)) != 1:
		return false

	for item: Variant in root.get("ghillie_suits", []):
		if item is Dictionary:
			var gid: String = str((item as Dictionary).get("id", ""))
			if not gid.is_empty():
				ghillie_specs[gid] = (item as Dictionary).duplicate(true)
				ghillie_order.append(gid)

	for item: Variant in root.get("optic_clipons", []):
		if item is Dictionary:
			var oid: String = str((item as Dictionary).get("id", ""))
			if not oid.is_empty():
				optic_clipon_specs[oid] = (item as Dictionary).duplicate(true)

	for item: Variant in root.get("weather_meters", []):
		if item is Dictionary:
			var wid: String = str((item as Dictionary).get("id", ""))
			if not wid.is_empty():
				weather_meter_specs[wid] = (item as Dictionary).duplicate(true)

	for item: Variant in root.get("field_gadgets", []):
		if item is Dictionary:
			var fid: String = str((item as Dictionary).get("id", ""))
			if not fid.is_empty():
				var fd := (item as Dictionary).duplicate(true)
				gadget_specs[fid] = fd
				gadget_charges[fid] = int(fd.get("default_charges", 2))

	catalog_loaded = not ghillie_specs.is_empty() and not gadget_specs.is_empty()
	return catalog_loaded


func select_ghillie(ghillie_id: String, progression: ProgressionManager = null) -> Dictionary:
	if not ghillie_specs.has(ghillie_id):
		return {"ok": false, "reason": "Unknown ghillie suit '%s'" % ghillie_id}
	if progression != null and not progression.is_unlocked(ghillie_id):
		return {"ok": false, "reason": "LOCKED: Complete campaign milestones to unlock '%s'" % ghillie_id, "locked_item": ghillie_id}
	equipped_ghillie_id = ghillie_id
	return {
		"ok": true,
		"ghillie_id": equipped_ghillie_id,
		"display_name": get_ghillie_display_name(),
		"camo_mult": get_effective_camo_multiplier(current_biome_id),
	}


func cycle_ghillie(progression: ProgressionManager = null) -> Dictionary:
	if ghillie_order.is_empty():
		return {"ok": false}
	var idx: int = ghillie_order.find(equipped_ghillie_id)
	for offset: int in range(1, ghillie_order.size() + 1):
		var cand: String = ghillie_order[(idx + offset) % ghillie_order.size()]
		var res: Dictionary = select_ghillie(cand, progression)
		if bool(res.get("ok", false)):
			return res
	return {"ok": false, "reason": "No other unlocked ghillie suits"}


func get_ghillie_spec(ghillie_id: String = "") -> Dictionary:
	var gid: String = equipped_ghillie_id if ghillie_id.is_empty() else ghillie_id
	if ghillie_specs.has(gid):
		return ghillie_specs[gid] as Dictionary
	return {}


func get_ghillie_display_name(ghillie_id: String = "") -> String:
	var sp: Dictionary = get_ghillie_spec(ghillie_id)
	return str(sp.get("display_name", "Boreal Pine Ghillie"))


func get_effective_camo_multiplier(biome_id: String = "") -> float:
	var b_id: String = current_biome_id if biome_id.is_empty() else biome_id
	var sp: Dictionary = get_ghillie_spec()
	var ratings: Variant = sp.get("biome_ratings", {})
	if ratings is Dictionary and (ratings as Dictionary).has(b_id):
		return float((ratings as Dictionary).get(b_id, 0.85))
	return StealthCamouflageEvaluator.get_camo_multiplier(equipped_ghillie_id, b_id)


func get_thermal_suppression() -> float:
	var sp: Dictionary = get_ghillie_spec()
	return clampf(float(sp.get("thermal_suppression", 0.0)), 0.0, 0.5)


func get_noise_multiplier() -> float:
	var sp: Dictionary = get_ghillie_spec()
	return clampf(float(sp.get("noise_multiplier", 1.0)), 0.5, 1.2)


func get_kit_mass_kg() -> float:
	var sp: Dictionary = get_ghillie_spec()
	var m: float = float(sp.get("mass_kg", 1.0))
	for gid: String in gadget_charges.keys():
		var cnt: int = int(gadget_charges.get(gid, 0))
		var gsp: Dictionary = gadget_specs.get(gid, {}) as Dictionary
		m += float(cnt) * float(gsp.get("mass_kg", 0.3))
	return snappedf(m, 0.1)


func set_optic_mode(mode: int) -> int:
	optic_mode = posmod(mode, OPTIC_MODE_NAMES.size())
	return optic_mode


func cycle_optic_mode(progression: ProgressionManager = null) -> int:
	for step: int in range(1, OPTIC_MODE_NAMES.size() + 1):
		var cand: int = (optic_mode + step) % OPTIC_MODE_NAMES.size()
		var item_id: String = OPTIC_MODE_IDS[cand]
		if progression == null or progression.is_unlocked(item_id):
			optic_mode = cand
			return optic_mode
	optic_mode = OpticMode.STANDARD
	return optic_mode


func get_optic_mode_name() -> String:
	return OPTIC_MODE_NAMES[clampi(optic_mode, 0, OPTIC_MODE_NAMES.size() - 1)]


func toggle_kestrel(force_state: Variant = null) -> bool:
	kestrel_active = (not kestrel_active) if force_state == null else bool(force_state)
	return kestrel_active


func sample_kestrel(
	world_pos: Vector3,
	facing_yaw_rad: float,
	wind_field: WindField3D,
	solver: BallisticsSolver = null
) -> Dictionary:
	var wind_vec := wind_field.sample_wind_at(world_pos, true) if wind_field != null else Vector3.ZERO
	var horiz_wind := Vector2(wind_vec.x, wind_vec.z)
	var wind_speed_mps: float = horiz_wind.length()

	# Forward vector from camera yaw: (-sin(yaw), -cos(yaw)); Right vector: (cos(yaw), -sin(yaw))
	var fwd_xz := Vector2(-sin(facing_yaw_rad), -cos(facing_yaw_rad)).normalized()
	var right_xz := Vector2(cos(facing_yaw_rad), -sin(facing_yaw_rad)).normalized()
	var crosswind_mps: float = horiz_wind.dot(right_xz)
	var headwind_mps: float = -horiz_wind.dot(fwd_xz)

	var wind_dir_deg: float = fposmod(rad_to_deg(atan2(horiz_wind.x, -horiz_wind.y)), 360.0) if wind_speed_mps > 0.05 else 0.0
	var rel_ang_deg: float = fposmod(rad_to_deg(atan2(-crosswind_mps, -headwind_mps)), 360.0) if wind_speed_mps > 0.05 else 0.0
	var clock_hr: int = int(roundi(rel_ang_deg / 30.0)) % 12
	if clock_hr == 0:
		clock_hr = 12

	var temp_c: float = solver.temperature_c if solver != null else 15.0
	var hum_pct: float = solver.humidity_pct if solver != null else 45.0
	var alt_m: float = (solver.altitude_m if solver != null else 350.0) + maxf(world_pos.y, 0.0)
	var rho: float = solver.get_air_density() if solver != null else 1.225
	var density_alt_m: float = alt_m + (temp_c - 15.0) * 36.0 + hum_pct * 1.4

	last_kestrel_reading = {
		"wind_speed_mps": snappedf(wind_speed_mps, 0.1),
		"crosswind_mps": snappedf(crosswind_mps, 0.1),
		"headwind_mps": snappedf(headwind_mps, 0.1),
		"wind_bearing_deg": snappedf(wind_dir_deg, 1.0),
		"wind_clock": clock_hr,
		"temperature_c": snappedf(temp_c, 0.1),
		"humidity_pct": snappedf(hum_pct, 1.0),
		"altitude_m": snappedf(alt_m, 1.0),
		"density_altitude_m": snappedf(density_alt_m, 1.0),
		"air_density_kg_m3": snappedf(rho, 0.001),
	}
	return last_kestrel_reading


func cycle_gadget() -> String:
	var idx: int = GADGET_ORDER.find(selected_gadget_id)
	selected_gadget_id = GADGET_ORDER[(idx + 1) % GADGET_ORDER.size()]
	return selected_gadget_id


func get_gadget_charges(gadget_id: String = "") -> int:
	var gid: String = selected_gadget_id if gadget_id.is_empty() else gadget_id
	return int(gadget_charges.get(gid, 0))


func get_gadget_display_name(gadget_id: String = "") -> String:
	var gid: String = selected_gadget_id if gadget_id.is_empty() else gadget_id
	var sp: Dictionary = gadget_specs.get(gid, {}) as Dictionary
	return str(sp.get("display_name", gid.capitalize()))


func replenish_gadgets() -> void:
	for gid: String in gadget_specs.keys():
		var sp: Dictionary = gadget_specs[gid] as Dictionary
		gadget_charges[gid] = int(sp.get("default_charges", 2))


func deploy_selected_gadget(
	player_pos: Vector3,
	forward_dir: Vector3,
	world_parent: Node3D = null
) -> Dictionary:
	return deploy_gadget(selected_gadget_id, player_pos, forward_dir, world_parent)


func deploy_gadget(
	gadget_id: String,
	player_pos: Vector3,
	forward_dir: Vector3,
	world_parent: Node3D = null
) -> Dictionary:
	var charges: int = get_gadget_charges(gadget_id)
	if charges <= 0:
		return {"ok": false, "reason": "No remaining charges for %s" % get_gadget_display_name(gadget_id)}
	var sp: Dictionary = gadget_specs.get(gadget_id, {}) as Dictionary
	var flat_fwd := Vector3(forward_dir.x, 0.0, forward_dir.z)
	flat_fwd = flat_fwd.normalized() if flat_fwd.length_squared() > 0.001 else Vector3.FORWARD
	var dist_m: float = float(sp.get("deploy_dist_m", 1.5))
	var deploy_pos: Vector3 = player_pos + flat_fwd * dist_m

	gadget_charges[gadget_id] = charges - 1
	total_gadgets_deployed += 1

	var vis_node: Node3D = null
	if world_parent != null and world_parent.is_inside_tree():
		vis_node = _build_gadget_visual(gadget_id, deploy_pos, flat_fwd)
		world_parent.add_child(vis_node)

	var entry := {
		"uid": _next_gadget_uid,
		"gadget_type": gadget_id,
		"world_pos": deploy_pos,
		"forward": flat_fwd,
		"age_s": 0.0,
		"duration_s": float(sp.get("duration_s", 45.0)),
		"lure_radius_m": float(sp.get("lure_radius_m", 120.0)),
		"pulse_interval_s": float(sp.get("pulse_interval_s", 2.5)),
		"pulse_timer_s": 0.0, # Fire initial acoustic ping right away
		"pulses_emitted": 0,
		"arm_delay_s": float(sp.get("arm_delay_s", 0.8)),
		"armed": gadget_id != "laser_tripwire",
		"trigger_radius_m": float(sp.get("trigger_radius_m", 2.0)),
		"damage": float(sp.get("damage", 85.0)),
		"alert_radius_m": float(sp.get("alert_radius_m", 42.0)),
		"triggered": false,
		"cleanup_timer_s": 0.0,
		"visual_node": vis_node,
	}
	_next_gadget_uid += 1
	deployed_gadgets.append(entry)

	return {
		"ok": true,
		"uid": int(entry["uid"]),
		"gadget_type": gadget_id,
		"world_pos": deploy_pos,
		"charges_left": int(gadget_charges[gadget_id]),
	}


func step_gadgets(
	delta_s: float,
	agents: Array = [],
	atmosphere: AtmosphereController = null,
	acoustic_ctrl: AcousticBallisticsController = null
) -> Array[Dictionary]:
	var events_out: Array[Dictionary] = []
	var mask: float = atmosphere.acoustic_masking_factor if atmosphere != null else 1.0
	var i: int = deployed_gadgets.size() - 1
	while i >= 0:
		var g: Dictionary = deployed_gadgets[i]
		g["age_s"] = float(g["age_s"]) + delta_s
		var g_type: String = str(g["gadget_type"])
		var g_pos: Vector3 = g["world_pos"]

		if g_type == "acoustic_decoy":
			if float(g["age_s"]) >= float(g["duration_s"]):
				_free_gadget_visual(g)
				deployed_gadgets.remove_at(i)
				i -= 1
				continue
			g["pulse_timer_s"] = float(g["pulse_timer_s"]) - delta_s
			if float(g["pulse_timer_s"]) <= 0.0:
				g["pulse_timer_s"] = float(g["pulse_interval_s"])
				g["pulses_emitted"] = int(g["pulses_emitted"]) + 1
				total_decoy_pulses += 1
				var radius_m: float = float(g["lure_radius_m"])
				var lured: int = 0
				for ag_var: Variant in agents:
					var ag := ag_var as TacticalNpcAgent
					if ag == null or not is_instance_valid(ag):
						continue
					if ag.visual_rig != null and ag.visual_rig.damage_reactor.is_dead:
						continue
					var ag_pos: Vector3 = ag.global_position if ag.is_inside_tree() else ag.position
					if ag_pos.distance_to(g_pos) <= radius_m:
						ag.receive_acoustic_stimulus(g_pos, "decoy_lure")
						lured += 1
				if acoustic_ctrl != null:
					acoustic_ctrl.queue_shot_acoustics(g_pos, Vector3(0, 0, -280.0), true, "p9c_kestrel")
				if EventBus != null:
					EventBus.acoustic_event_triggered.emit("decoy_lure", g_pos, 0.0, 0.0, false)
				events_out.append({"event": "decoy_pulse", "world_pos": g_pos, "lured_agents": lured})

		elif g_type == "laser_tripwire":
			if bool(g["triggered"]):
				g["cleanup_timer_s"] = float(g["cleanup_timer_s"]) - delta_s
				if float(g["cleanup_timer_s"]) <= 0.0:
					_free_gadget_visual(g)
					deployed_gadgets.remove_at(i)
				i -= 1
				continue
			if not bool(g["armed"]) and float(g["age_s"]) >= float(g["arm_delay_s"]):
				g["armed"] = true
			if bool(g["armed"]):
				var trig_r: float = float(g["trigger_radius_m"])
				var hit_agent: TacticalNpcAgent = null
				for ag_var: Variant in agents:
					var ag := ag_var as TacticalNpcAgent
					if ag == null or not is_instance_valid(ag):
						continue
					if ag.visual_rig != null and ag.visual_rig.damage_reactor.is_dead:
						continue
					var ag_pos: Vector3 = ag.global_position if ag.is_inside_tree() else ag.position
					if Vector2(ag_pos.x - g_pos.x, ag_pos.z - g_pos.z).length() <= trig_r and absf(ag_pos.y - g_pos.y) <= 2.2:
						hit_agent = ag
						break
				if hit_agent != null:
					g["triggered"] = true
					g["cleanup_timer_s"] = 0.25
					total_tripwire_detonations += 1
					var dmg: float = float(g["damage"])
					if hit_agent.visual_rig != null and hit_agent.visual_rig.chest_hit_zone != null:
						hit_agent.visual_rig.chest_hit_zone.apply_hit(g_pos + Vector3(0.0, 0.9, 0.0), dmg, 12.0)
					elif hit_agent.visual_rig != null:
						hit_agent.visual_rig.damage_reactor.apply_hit("CHEST", dmg)
					var alert_r: float = float(g["alert_radius_m"]) / maxf(mask, 1.0)
					for peer_var: Variant in agents:
						var peer := peer_var as TacticalNpcAgent
						if peer == null or not is_instance_valid(peer):
							continue
						if peer.visual_rig != null and peer.visual_rig.damage_reactor.is_dead:
							continue
						var p_pos: Vector3 = peer.global_position if peer.is_inside_tree() else peer.position
						if p_pos.distance_to(g_pos) <= alert_r:
							peer.receive_acoustic_stimulus(g_pos, "tripwire_blast")
					if acoustic_ctrl != null:
						acoustic_ctrl.queue_shot_acoustics(g_pos, Vector3(0, 0, -680.0), false, "mr762_talon")
					if EventBus != null:
						EventBus.impact_vfx_spawned.emit("metal", "tripwire_blast", g_pos + Vector3(0.0, 0.35, 0.0))
					events_out.append({
						"event": "tripwire_detonated",
						"target_npc_id": hit_agent.npc_id,
						"damage": dmg,
						"world_pos": g_pos,
					})
		i -= 1
	return events_out


func clear_deployed_gadgets() -> void:
	for g: Dictionary in deployed_gadgets:
		_free_gadget_visual(g)
	deployed_gadgets.clear()


func _free_gadget_visual(g: Dictionary) -> void:
	var vn: Node3D = g.get("visual_node", null) as Node3D
	if vn != null and is_instance_valid(vn):
		if vn.get_parent() != null:
			vn.get_parent().remove_child(vn)
		if vn.is_inside_tree():
			vn.queue_free()
		else:
			vn.free()
	g["visual_node"] = null


func _build_gadget_visual(gadget_id: String, world_pos: Vector3, flat_fwd: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "FieldGadget_%s_%d" % [gadget_id, _next_gadget_uid]
	root.position = world_pos
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.45
	mat.metallic = 0.65

	var body := MeshInstance3D.new()
	if gadget_id == "acoustic_decoy":
		mat.albedo_color = Color(0.18, 0.24, 0.20)
		mat.emission_enabled = true
		mat.emission = Color(0.20, 0.90, 0.45)
		mat.emission_energy_multiplier = 0.9
		body.mesh = ProceduralMeshLibrary.create_icosphere_mesh(0.075, 4, 8)
		body.position = Vector3(0.0, 0.08, 0.0)
	else:
		mat.albedo_color = Color(0.28, 0.18, 0.14)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.14, 0.12)
		mat.emission_energy_multiplier = 1.4
		body.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.14, 0.18, 0.08), 0.015)
		body.position = Vector3(0.0, 0.09, 0.0)
		var beam := MeshInstance3D.new()
		var right_dir := flat_fwd.cross(Vector3.UP).normalized()
		beam.mesh = ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(3.4, 0.012, 0.012), 0.002)
		beam.material_override = mat
		beam.position = Vector3(0.0, 0.16, 0.0)
		beam.look_at_from_position(Vector3(0.0, 0.16, 0.0), Vector3(0.0, 0.16, 0.0) + right_dir, Vector3.UP)
		root.add_child(beam)
	body.material_override = mat
	root.add_child(body)
	return root


func to_dict() -> Dictionary:
	return {
		"equipped_ghillie_id": equipped_ghillie_id,
		"optic_mode": optic_mode,
		"kestrel_active": kestrel_active,
		"selected_gadget_id": selected_gadget_id,
	}


func from_dict(d: Dictionary) -> void:
	if d.has("equipped_ghillie_id"):
		var gid: String = str(d.get("equipped_ghillie_id", "boreal_ghillie"))
		if ghillie_specs.has(gid):
			equipped_ghillie_id = gid
	if d.has("optic_mode"):
		set_optic_mode(int(d.get("optic_mode", 0)))
	if d.has("kestrel_active"):
		kestrel_active = bool(d.get("kestrel_active", false))
	if d.has("selected_gadget_id"):
		var fg: String = str(d.get("selected_gadget_id", "acoustic_decoy"))
		if fg in GADGET_ORDER:
			selected_gadget_id = fg
