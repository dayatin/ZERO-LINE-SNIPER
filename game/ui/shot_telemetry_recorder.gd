class_name ShotTelemetryRecorder
extends PanelContainer

## Tactical Shot Replay Telemetry Recorder & Ballistic Debrief Viewer (Stage 8.5).
## Records launch velocity, RK4 predicted trajectory breadcrumbs, wind vector, distance,
## kinetic energy decay, terminal surface/armor outcome, and hit-zone damage per shot.

const MAX_RECORDS := 32

var weapon_db: WeaponDatabase = null
var solver: BallisticsSolver = null
var auto_listen_events: bool = true

var records: Array[Dictionary] = []
var selected_idx: int = -1
var debrief_open: bool = false

var _header: Label
var _body: Label
var _btn_prev: Button
var _btn_next: Button
var _btn_close: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -430.0
	offset_right = -16.0
	offset_top = -250.0
	offset_bottom = -16.0
	visible = false
	_build_ui()
	if auto_listen_events and EventBus != null:
		if not EventBus.projectile_launched.is_connected(_on_projectile_launched):
			EventBus.projectile_launched.connect(_on_projectile_launched)
		if not EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.connect(_on_projectile_impacted)
		if not EventBus.hit_zone_damaged.is_connected(_on_hit_zone_damaged):
			EventBus.hit_zone_damaged.connect(_on_hit_zone_damaged)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.projectile_launched.is_connected(_on_projectile_launched):
			EventBus.projectile_launched.disconnect(_on_projectile_launched)
		if EventBus.projectile_impacted.is_connected(_on_projectile_impacted):
			EventBus.projectile_impacted.disconnect(_on_projectile_impacted)
		if EventBus.hit_zone_damaged.is_connected(_on_hit_zone_damaged):
			EventBus.hit_zone_damaged.disconnect(_on_hit_zone_damaged)


func bind_ballistics(p_solver: BallisticsSolver, p_db: WeaponDatabase = null) -> void:
	solver = p_solver
	weapon_db = p_db


func toggle_debrief(force_open: Variant = null) -> bool:
	_build_ui()
	debrief_open = not debrief_open if force_open == null else bool(force_open)
	visible = debrief_open
	if debrief_open:
		_refresh_view()
	return debrief_open


func select_shot(idx: int) -> Dictionary:
	if records.is_empty():
		selected_idx = -1
		_refresh_view()
		return {}
	selected_idx = clampi(idx, 0, records.size() - 1)
	_refresh_view()
	return records[selected_idx]


func export_replay_json() -> String:
	var serializable: Array[Dictionary] = []
	for r: Dictionary in records:
		serializable.append({
			"shot_number": r["shot_number"],
			"weapon_id": r["weapon_id"],
			"ammo_id": r["ammo_id"],
			"launch_speed_mps": r["launch_speed_mps"],
			"distance_m": r["distance_m"],
			"impact_speed_mps": r["impact_speed_mps"],
			"energy_j": r["energy_j"],
			"outcome": r["outcome"],
			"surface": r["surface"],
			"target_name": r["target_name"],
			"hit_zone": r["hit_zone"],
			"damage": r["damage"],
			"armor_defeated": r["armor_defeated"],
			"arc_samples": (r["arc_points"] as Array).size(),
		})
	return JSON.stringify({"schema_version": 1, "shots": serializable}, "  ")


func _on_projectile_launched(weapon_id: String, ammo_id: String, origin: Vector3, velocity: Vector3) -> void:
	var arc: Array[Vector3] = [origin]
	if solver != null:
		var ammo: AmmoSpec = weapon_db.get_ammo(ammo_id) if weapon_db != null else null
		var pos: Vector3 = origin
		var vel: Vector3 = velocity
		var dt: float = 0.04
		var t: float = 0.0
		for _step: int in range(15):
			var st: Dictionary = solver.step_rk4(pos, vel, dt, ammo, null, t)
			pos = st["pos"]
			vel = st["vel"]
			t += dt
			arc.append(pos)

	var wind_sample: Vector3 = solver.wind_field.sample_wind_at(origin, true) if (solver != null and solver.wind_field != null) else Vector3.ZERO
	var entry := {
		"shot_number": records.size() + 1,
		"weapon_id": weapon_id,
		"ammo_id": ammo_id,
		"origin": origin,
		"launch_speed_mps": velocity.length(),
		"wind_mps": wind_sample,
		"arc_points": arc,
		"distance_m": 0.0,
		"impact_speed_mps": velocity.length(),
		"energy_j": 0.0,
		"outcome": "IN_FLIGHT",
		"surface": "none",
		"target_name": "",
		"hit_zone": "",
		"damage": 0.0,
		"armor_defeated": false,
	}
	records.append(entry)
	while records.size() > MAX_RECORDS:
		records.pop_front()
	selected_idx = records.size() - 1
	_refresh_view()


func _on_projectile_impacted(impact: Dictionary) -> void:
	if records.is_empty():
		return
	var r: Dictionary = records[records.size() - 1]
	r["distance_m"] = float(impact.get("distance_m", 0.0))
	r["impact_speed_mps"] = float(impact.get("impact_speed_mps", r["impact_speed_mps"]))
	r["energy_j"] = float(impact.get("energy_j", 0.0))
	r["outcome"] = str(impact.get("outcome", "STOP"))
	r["surface"] = str(impact.get("surface_material", "unknown"))
	var hp: Variant = impact.get("hit_pos", null)
	if hp is Vector3:
		(r["arc_points"] as Array).append(hp as Vector3)
	_refresh_view()


func _on_hit_zone_damaged(target_name: String, zone_name: String, damage: float, armor_defeated: bool, _health_remaining: float) -> void:
	if records.is_empty():
		return
	var r: Dictionary = records[records.size() - 1]
	r["target_name"] = target_name
	r["hit_zone"] = zone_name
	r["damage"] = damage
	r["armor_defeated"] = armor_defeated
	_refresh_view()


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "SHOT TELEMETRY DEBRIEF (U)"
	vb.add_child(_header)

	_body = Label.new()
	_body.text = "No shots fired yet."
	_body.add_theme_font_size_override("font_size", 12)
	vb.add_child(_body)

	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_btn_prev = Button.new(); _btn_prev.text = "< Prev"; _btn_prev.pressed.connect(func() -> void: select_shot(selected_idx - 1)); hb.add_child(_btn_prev)
	_btn_next = Button.new(); _btn_next.text = "Next >"; _btn_next.pressed.connect(func() -> void: select_shot(selected_idx + 1)); hb.add_child(_btn_next)
	_btn_close = Button.new(); _btn_close.text = "Close"; _btn_close.pressed.connect(func() -> void: toggle_debrief(false)); hb.add_child(_btn_close)


func _refresh_view() -> void:
	_build_ui()
	if records.is_empty() or selected_idx < 0 or selected_idx >= records.size():
		_header.text = "SHOT TELEMETRY DEBRIEF (0/0)"
		_body.text = "Fire any round to capture ballistic telemetry & terminal impact arc."
		return
	var r: Dictionary = records[selected_idx]
	_header.text = "SHOT #%d (%d/%d) — %s [%s]" % [
		int(r["shot_number"]), selected_idx + 1, records.size(), str(r["weapon_id"]).to_upper(), str(r["ammo_id"])
	]
	var hz_str: String = "%s / %s (%.0f dmg%s)" % [
		str(r["target_name"]), str(r["hit_zone"]), float(r["damage"]),
		" ARMOR DEFEATED" if bool(r["armor_defeated"]) else ""
	] if not str(r["target_name"]).is_empty() else "Non-vital / Env Surface"
	_body.text = (
		"Range: %.1f m | Launch: %.0f m/s -> Impact: %.0f m/s (%.0f J)\n"
		+ "Wind: (%.1f, %.1f) m/s | Outcome: %s (%s)\n"
		+ "Terminal: %s | RK4 Breadcrumbs: %d pts"
	) % [
		float(r["distance_m"]), float(r["launch_speed_mps"]), float(r["impact_speed_mps"]), float(r["energy_j"]),
		(r["wind_mps"] as Vector3).x, (r["wind_mps"] as Vector3).z, str(r["outcome"]), str(r["surface"]),
		hz_str, (r["arc_points"] as Array).size(),
	]
