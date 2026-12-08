class_name LoadoutCustomizationPanel
extends PanelContainer

## Tactical Armory, Weapon/Optic/Cartridge Customization & RK4 Ballistic Preview (Stage 8.3).
## Validates selections against WeaponDatabase, ProgressionManager unlock gates,
## SurvivalOpsModifier scarce caps, and ReconPlanner readiness advisories.

signal selection_changed(report: Dictionary)

var weapon_db: WeaponDatabase = null
var progression: ProgressionManager = null
var recon_planner: ReconPlanner = null
var solver: BallisticsSolver = BallisticsSolver.new()

var selected_primary_id: String = "mr762_talon"
var selected_ammo_id: String = "762_match"
var selected_optic_id: String = "optic_ffp_4_16"
var selected_sidearm_id: String = "p9c_kestrel"
var survival_preview: bool = false
var last_gate_error: String = ""

var _primary_ids: Array[String] = []
var _optic_ids: Array[String] = []

var _header: Label
var _btn_primary: Button
var _btn_optic: Button
var _btn_ammo: Button
var _btn_survival: Button
var _stats_label: Label
var _dope_preview_label: Label
var _gate_label: Label


func _ready() -> void:
	_build_ui()


func bind_inventory(
	p_db: WeaponDatabase,
	p_prog: ProgressionManager = null,
	p_planner: ReconPlanner = null,
	p_solver: BallisticsSolver = null
) -> void:
	_build_ui()
	weapon_db = p_db if p_db != null else WeaponDatabase.new()
	if weapon_db.weapons.is_empty():
		weapon_db.load_all()
	progression = p_prog
	recon_planner = p_planner
	if recon_planner != null and recon_planner.weapon_db == null:
		recon_planner.weapon_db = weapon_db
	if p_solver != null:
		solver = p_solver

	_primary_ids.clear()
	for wid: String in weapon_db.weapons.keys():
		var w: WeaponSpec = weapon_db.get_weapon(wid)
		if w != null and w.slot == "primary":
			_primary_ids.append(wid)
	_primary_ids.sort()
	_optic_ids.clear()
	for oid: String in weapon_db.optics.keys():
		_optic_ids.append(oid)
	_optic_ids.sort()

	if recon_planner != null:
		selected_primary_id = recon_planner.primary_weapon_id
		selected_ammo_id = recon_planner.primary_ammo_id
		selected_optic_id = recon_planner.primary_optic_id
		selected_sidearm_id = recon_planner.sidearm_weapon_id
	_refresh_view()


func is_item_unlocked(item_id: String) -> bool:
	return progression == null or progression.is_unlocked(item_id)


func try_select_loadout(p_wid: String, p_ammo_id: String, p_optic_id: String) -> Dictionary:
	if weapon_db == null:
		bind_inventory(WeaponDatabase.new(), progression, recon_planner, solver)
	var w: WeaponSpec = weapon_db.get_weapon(p_wid)
	var a: AmmoSpec = weapon_db.get_ammo(p_ammo_id)
	var o: OpticSpec = weapon_db.get_optic(p_optic_id)
	if w == null or a == null or o == null:
		last_gate_error = "Invalid weapon, ammo, or optic ID"
		_refresh_view()
		return {"ok": false, "reason": last_gate_error}
	if not (p_ammo_id in w.supported_ammo_ids):
		last_gate_error = "Incompatible cartridge '%s' for %s" % [p_ammo_id, w.display_name]
		_refresh_view()
		return {"ok": false, "reason": last_gate_error}

	for req_id: String in [p_wid, p_ammo_id, p_optic_id]:
		if not is_item_unlocked(req_id):
			last_gate_error = "LOCKED: Complete campaign milestones to unlock '%s'" % req_id
			_refresh_view()
			return {"ok": false, "reason": last_gate_error, "locked_item": req_id}

	if recon_planner != null:
		var rp: Dictionary = recon_planner.select_loadout(p_wid, p_ammo_id, p_optic_id, selected_sidearm_id)
		if not bool(rp.get("ok", false)):
			last_gate_error = ", ".join(rp.get("errors", []))
			_refresh_view()
			return {"ok": false, "reason": last_gate_error}

	selected_primary_id = p_wid
	selected_ammo_id = p_ammo_id
	selected_optic_id = p_optic_id
	last_gate_error = ""
	var snap: Dictionary = build_ballistic_summary()
	_refresh_view()
	selection_changed.emit(snap)
	return {"ok": true, "summary": snap}


func cycle_primary() -> Dictionary:
	if _primary_ids.is_empty():
		return {"ok": false}
	var idx: int = _primary_ids.find(selected_primary_id)
	var next_id: String = _primary_ids[(idx + 1) % _primary_ids.size()]
	var w: WeaponSpec = weapon_db.get_weapon(next_id)
	var next_ammo: String = w.default_ammo_id if w != null else selected_ammo_id
	var next_optic: String = w.default_optic_id if w != null else selected_optic_id
	return try_select_loadout(next_id, next_ammo, next_optic)


func cycle_optic() -> Dictionary:
	if _optic_ids.is_empty():
		return {"ok": false}
	var idx: int = _optic_ids.find(selected_optic_id)
	var next_id: String = _optic_ids[(idx + 1) % _optic_ids.size()]
	return try_select_loadout(selected_primary_id, selected_ammo_id, next_id)


func cycle_ammo() -> Dictionary:
	var w: WeaponSpec = weapon_db.get_weapon(selected_primary_id) if weapon_db != null else null
	if w == null or w.supported_ammo_ids.is_empty():
		return {"ok": false}
	var idx: int = w.supported_ammo_ids.find(selected_ammo_id)
	var next_id: String = w.supported_ammo_ids[(idx + 1) % w.supported_ammo_ids.size()]
	return try_select_loadout(selected_primary_id, next_id, selected_optic_id)


func toggle_survival_preview() -> void:
	survival_preview = not survival_preview
	_refresh_view()


func build_ballistic_summary() -> Dictionary:
	if weapon_db == null:
		return {}
	var w: WeaponSpec = weapon_db.get_weapon(selected_primary_id)
	var a: AmmoSpec = weapon_db.get_ammo(selected_ammo_id)
	var o: OpticSpec = weapon_db.get_optic(selected_optic_id)
	var s: WeaponSpec = weapon_db.get_weapon(selected_sidearm_id)
	if w == null or a == null or o == null:
		return {}

	var reserve_cnt: int = w.default_reserve_rounds
	if survival_preview:
		reserve_cnt = mini(reserve_cnt, int(SurvivalOpsModifier.SURVIVAL_RESERVE_CAPS.get(w.id, SurvivalOpsModifier.DEFAULT_RESERVE_CAP)))
	var total_kg: float = w.mass_kg + (s.mass_kg if s != null else 0.9)
	var eff_noise_m: float = w.base_noise_m * a.noise_multiplier

	var card := BallisticDopeCard.new()
	var rows: Array[Dictionary] = card.recompute_table(solver, a, 300.0, 4.0)
	card.free()
	var drop_600: float = float(rows[5]["drop_cm"]) if rows.size() >= 6 else 0.0
	var wind_600: float = float(rows[5]["wind_mil"]) if rows.size() >= 6 else 0.0

	return {
		"primary_id": w.id,
		"primary_name": w.display_name,
		"ammo_id": a.id,
		"ammo_name": a.display_name,
		"optic_id": o.id,
		"optic_name": o.display_name,
		"sidearm_id": s.id if s != null else selected_sidearm_id,
		"muzzle_velocity_mps": a.muzzle_velocity_mps,
		"rha_penetration_mm": a.armor_penetration_mm,
		"is_subsonic": a.is_subsonic,
		"effective_noise_m": eff_noise_m,
		"reserve_rounds": reserve_cnt,
		"total_mass_kg": total_kg,
		"dope_600m_drop_cm": drop_600,
		"dope_600m_wind_mil": wind_600,
	}


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "ARMORY & LOADOUT CUSTOMIZATION"
	vb.add_child(_header)

	_btn_primary = _make_btn(vb, "Primary Rifle", func() -> void: cycle_primary())
	_btn_optic = _make_btn(vb, "Optic Sight", func() -> void: cycle_optic())
	_btn_ammo = _make_btn(vb, "Cartridge", func() -> void: cycle_ammo())
	_btn_survival = _make_btn(vb, "Survival Ammo Caps", func() -> void: toggle_survival_preview())

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 13)
	vb.add_child(_stats_label)

	_dope_preview_label = Label.new()
	_dope_preview_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_dope_preview_label)

	_gate_label = Label.new()
	_gate_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_gate_label)


func _make_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(360.0, 38.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_view() -> void:
	_build_ui()
	var sum: Dictionary = build_ballistic_summary()
	if sum.is_empty():
		return
	_btn_primary.text = "Primary: %s" % str(sum["primary_name"])
	_btn_optic.text = "Optic: %s" % str(sum["optic_name"])
	_btn_ammo.text = "Ammo: %s%s" % [str(sum["ammo_name"]), " [SUBSONIC]" if bool(sum["is_subsonic"]) else ""]
	_btn_survival.text = "Supply Mode: %s (%d rds)" % [
		"SURVIVAL SCARCITY" if survival_preview else "STANDARD ISSUE",
		int(sum["reserve_rounds"]),
	]
	_stats_label.text = "Vel: %.0f m/s | RHA Pen: %.1f mm | Acoustic Radius: %.0f m | Kit Mass: %.1f kg" % [
		float(sum["muzzle_velocity_mps"]),
		float(sum["rha_penetration_mm"]),
		float(sum["effective_noise_m"]),
		float(sum["total_mass_kg"]),
	]
	_dope_preview_label.text = "DOPE 600m (300m Zero @ 4m/s X-Wind): Drop %.1f cm | Wind Hold %+.2f MIL" % [
		float(sum["dope_600m_drop_cm"]),
		float(sum["dope_600m_wind_mil"]),
	]
	_gate_label.text = last_gate_error if not last_gate_error.is_empty() else "STATUS: All selected equipment unlocked & flight-cleared."
