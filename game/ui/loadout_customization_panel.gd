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
var tactical_gear: TacticalGearController = TacticalGearController.new()

var selected_primary_id: String = "mr762_talon"
var selected_ammo_id: String = "762_match"
var selected_optic_id: String = "optic_ffp_4_16"
var selected_sidearm_id: String = "p9c_kestrel"
var selected_muzzle_id: String = "suppressor"
var selected_bipod_attached: bool = true
var selected_ghillie_id: String = "boreal_ghillie"
var selected_gadget_id: String = "acoustic_decoy"
var survival_preview: bool = false
var last_gate_error: String = ""

var _primary_ids: Array[String] = []
var _optic_ids: Array[String] = []

var _header: Label
var _btn_primary: Button
var _btn_optic: Button
var _btn_muzzle: Button
var _btn_bipod: Button
var _btn_ammo: Button
var _btn_ghillie: Button
var _btn_gadget: Button
var _btn_survival: Button
var _bars_label: Label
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
		selected_muzzle_id = recon_planner.primary_muzzle_id
		selected_bipod_attached = recon_planner.primary_bipod_attached
	_normalize_attachments_for_weapon()
	_refresh_view()


func _normalize_attachments_for_weapon() -> void:
	if weapon_db == null:
		return
	var w: WeaponSpec = weapon_db.get_weapon(selected_primary_id)
	if w == null:
		return
	if w.category == "integrally_suppressed_rifle":
		selected_muzzle_id = "integral_suppressor"
	elif not (selected_muzzle_id in ["suppressor", "muzzle_brake", "bare_muzzle"]):
		selected_muzzle_id = "suppressor" if w.suppressed else "bare_muzzle"
	if not w.has_bipod:
		selected_bipod_attached = false


func is_item_unlocked(item_id: String) -> bool:
	return progression == null or progression.is_unlocked(item_id)


func try_select_loadout(
	p_wid: String,
	p_ammo_id: String,
	p_optic_id: String,
	p_muzzle_id: String = "",
	p_bipod: Variant = null
) -> Dictionary:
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

	var next_muzzle: String = p_muzzle_id if not p_muzzle_id.is_empty() else selected_muzzle_id
	if w.category == "integrally_suppressed_rifle":
		next_muzzle = "integral_suppressor"
	elif not (next_muzzle in ["suppressor", "muzzle_brake", "bare_muzzle"]):
		next_muzzle = "suppressor" if w.suppressed else "bare_muzzle"
	var next_bipod: bool = selected_bipod_attached if p_bipod == null else bool(p_bipod)
	if not w.has_bipod:
		next_bipod = false

	if recon_planner != null:
		recon_planner.primary_muzzle_id = next_muzzle
		recon_planner.primary_bipod_attached = next_bipod
		var rp: Dictionary = recon_planner.select_loadout(p_wid, p_ammo_id, p_optic_id, selected_sidearm_id)
		if not bool(rp.get("ok", false)):
			last_gate_error = ", ".join(rp.get("errors", []))
			_refresh_view()
			return {"ok": false, "reason": last_gate_error}

	selected_primary_id = p_wid
	selected_ammo_id = p_ammo_id
	selected_optic_id = p_optic_id
	selected_muzzle_id = next_muzzle
	selected_bipod_attached = next_bipod
	last_gate_error = ""
	var snap: Dictionary = build_ballistic_summary()
	_refresh_view()
	selection_changed.emit(snap)
	return {"ok": true, "summary": snap}


func cycle_muzzle() -> Dictionary:
	var w: WeaponSpec = weapon_db.get_weapon(selected_primary_id) if weapon_db != null else null
	if w == null or w.category == "integrally_suppressed_rifle":
		return try_select_loadout(selected_primary_id, selected_ammo_id, selected_optic_id, "integral_suppressor", selected_bipod_attached)
	var pool: Array[String] = ["suppressor", "muzzle_brake", "bare_muzzle"]
	var idx: int = pool.find(selected_muzzle_id)
	var next_m: String = pool[(idx + 1) % pool.size()]
	return try_select_loadout(selected_primary_id, selected_ammo_id, selected_optic_id, next_m, selected_bipod_attached)


func try_select_ghillie(ghillie_id: String) -> Dictionary:
	if tactical_gear == null:
		tactical_gear = TacticalGearController.new()
	var res: Dictionary = tactical_gear.select_ghillie(ghillie_id, progression)
	if not bool(res.get("ok", false)):
		last_gate_error = str(res.get("reason", "Locked ghillie"))
		_refresh_view()
		return res
	selected_ghillie_id = ghillie_id
	last_gate_error = ""
	var snap: Dictionary = build_ballistic_summary()
	_refresh_view()
	selection_changed.emit(snap)
	return {"ok": true, "summary": snap}


func cycle_ghillie() -> Dictionary:
	if tactical_gear == null:
		tactical_gear = TacticalGearController.new()
	var order: Array[String] = tactical_gear.ghillie_order
	if order.is_empty():
		return {"ok": false}
	var idx: int = order.find(selected_ghillie_id)
	var next_id: String = order[(idx + 1) % order.size()]
	return try_select_ghillie(next_id)


func cycle_gadget() -> Dictionary:
	if tactical_gear == null:
		tactical_gear = TacticalGearController.new()
	var next_g: String = tactical_gear.cycle_gadget()
	selected_gadget_id = next_g
	last_gate_error = ""
	var snap: Dictionary = build_ballistic_summary()
	_refresh_view()
	selection_changed.emit(snap)
	return {"ok": true, "gadget_id": next_g, "summary": snap}


func toggle_bipod_attachment() -> Dictionary:
	return try_select_loadout(selected_primary_id, selected_ammo_id, selected_optic_id, selected_muzzle_id, not selected_bipod_attached)


func apply_to_player(player: PlayerController) -> Dictionary:
	if player == null or player.weapon_controller == null:
		return {"ok": false, "reason": "no_player_weapon"}
	var wc: WeaponController = player.weapon_controller
	var order: Array[String] = [selected_primary_id, selected_sidearm_id]
	for extra_id: String in ["s90_whisper", "mr762_talon"]:
		if extra_id != selected_primary_id and is_item_unlocked(extra_id) and wc.database.get_weapon(extra_id) != null:
			order.append(extra_id)
	wc.equip_loadout(order)
	var cfg: Dictionary = wc.apply_armory_configuration(selected_ammo_id, selected_optic_id, selected_muzzle_id, selected_bipod_attached, 0)
	if player.tactical_gear != null:
		player.tactical_gear.select_ghillie(selected_ghillie_id, progression)
		player.tactical_gear.selected_gadget_id = selected_gadget_id
		player.tactical_gear.replenish_gadgets()
	if player.viewmodel_rig != null:
		player.viewmodel_rig.update_rig(0.016, wc, false, player.optic_overlay_active, 0.0, 0.002, true, false)
	return {"ok": bool(cfg.get("ok", false)), "config": cfg, "summary": build_ballistic_summary()}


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
	var muzzle_mass: float = 0.35 if (selected_muzzle_id in ["suppressor", "integral_suppressor"]) else (0.18 if selected_muzzle_id == "muzzle_brake" else 0.0)
	var bipod_mass: float = 0.0 if (not selected_bipod_attached and w.has_bipod) else 0.0
	var bipod_save: float = 0.45 if (w.has_bipod and not selected_bipod_attached) else 0.0
	var total_kg: float = w.mass_kg + muzzle_mass - bipod_save + (s.mass_kg if s != null else 0.9)
	var muzzle_noise_mult: float = 2.40 if selected_muzzle_id == "muzzle_brake" else (2.25 if selected_muzzle_id == "bare_muzzle" else 1.0)
	var eff_noise_m: float = w.base_noise_m * a.noise_multiplier * muzzle_noise_mult
	var muzzle_rec_mult: float = 0.72 if selected_muzzle_id == "muzzle_brake" else (1.12 if selected_muzzle_id == "bare_muzzle" else 1.0)
	var bipod_rec_mult: float = 0.78 if selected_bipod_attached else 1.0
	var eff_recoil_deg: float = w.recoil_pitch_deg * a.recoil_multiplier * muzzle_rec_mult * bipod_rec_mult

	var card := BallisticDopeCard.new()
	var rows: Array[Dictionary] = card.recompute_table(solver, a, 300.0, 4.0)
	card.free()
	var drop_600: float = float(rows[5]["drop_cm"]) if rows.size() >= 6 else 0.0
	var wind_600: float = float(rows[5]["wind_mil"]) if rows.size() >= 6 else 0.0

	var ghillie_name: String = tactical_gear.get_ghillie_display_name(selected_ghillie_id) if tactical_gear != null else "Boreal Pine Ghillie"
	var camo_mult: float = tactical_gear.get_effective_camo_multiplier(tactical_gear.current_biome_id) if tactical_gear != null else 0.40
	var gadget_name: String = tactical_gear.get_gadget_display_name(selected_gadget_id) if tactical_gear != null else "Acoustic Decoy Emitter"
	return {
		"primary_id": w.id,
		"primary_name": w.display_name,
		"ammo_id": a.id,
		"ammo_name": a.display_name,
		"optic_id": o.id,
		"optic_name": o.display_name,
		"optic_max_zoom": o.max_magnification,
		"muzzle_id": selected_muzzle_id,
		"bipod_attached": selected_bipod_attached,
		"ghillie_id": selected_ghillie_id,
		"ghillie_name": ghillie_name,
		"camo_mult": camo_mult,
		"gadget_id": selected_gadget_id,
		"gadget_name": gadget_name,
		"sidearm_id": s.id if s != null else selected_sidearm_id,
		"muzzle_velocity_mps": a.muzzle_velocity_mps,
		"rha_penetration_mm": a.armor_penetration_mm,
		"is_subsonic": a.is_subsonic,
		"effective_noise_m": eff_noise_m,
		"effective_recoil_deg": snappedf(eff_recoil_deg, 0.02),
		"reserve_rounds": reserve_cnt,
		"total_mass_kg": snappedf(total_kg + bipod_mass, 0.1),
		"dope_600m_drop_cm": drop_600,
		"dope_600m_wind_mil": wind_600,
	}


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	add_child(vb)

	_header = Label.new()
	_header.text = "ARMORY WORKBENCH & LOADOUT CUSTOMIZATION"
	vb.add_child(_header)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(grid)

	_btn_primary = _make_btn(grid, "Primary Rifle", func() -> void: cycle_primary())
	_btn_optic = _make_btn(grid, "Optic Sight", func() -> void: cycle_optic())
	_btn_muzzle = _make_btn(grid, "Muzzle Device", func() -> void: cycle_muzzle())
	_btn_bipod = _make_btn(grid, "Underbarrel Bipod", func() -> void: toggle_bipod_attachment())
	_btn_ammo = _make_btn(grid, "Cartridge", func() -> void: cycle_ammo())
	_btn_ghillie = _make_btn(grid, "Camo / Ghillie Suit", func() -> void: cycle_ghillie())
	_btn_gadget = _make_btn(grid, "Field Gadget", func() -> void: cycle_gadget())
	_btn_survival = _make_btn(grid, "Survival Ammo Caps", func() -> void: toggle_survival_preview())

	_bars_label = Label.new()
	_bars_label.add_theme_font_size_override("font_size", 12)
	_bars_label.add_theme_color_override("font_color", Color(0.78, 0.90, 0.76))
	vb.add_child(_bars_label)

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
	b.custom_minimum_size = Vector2(275.0, 32.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _bar_str(val: float, max_val: float, width: int = 10) -> String:
	var n: int = clampi(roundi((val / maxf(max_val, 0.01)) * float(width)), 0, width)
	return "[" + "|".repeat(n) + "-".repeat(width - n) + "]"


func _refresh_view() -> void:
	_build_ui()
	var sum: Dictionary = build_ballistic_summary()
	if sum.is_empty():
		return
	_btn_primary.text = "Primary: %s" % str(sum["primary_name"])
	_btn_optic.text = "Optic: %s (Max %.0fx)" % [str(sum["optic_name"]), float(sum["optic_max_zoom"])]
	var muz_label: String = "Integral Suppressor" if str(sum["muzzle_id"]) == "integral_suppressor" else ("Tactical Suppressor" if str(sum["muzzle_id"]) == "suppressor" else ("Recoil Muzzle Brake" if str(sum["muzzle_id"]) == "muzzle_brake" else "Bare Crown"))
	_btn_muzzle.text = "Muzzle: %s" % muz_label
	_btn_bipod.text = "Underbarrel: %s" % ("Heavy Bipod" if bool(sum["bipod_attached"]) else "Match Forend (No Bipod)")
	_btn_ammo.text = "Ammo: %s%s" % [str(sum["ammo_name"]), " [SUBSONIC]" if bool(sum["is_subsonic"]) else ""]
	if _btn_ghillie != null:
		_btn_ghillie.text = "Ghillie: %s (Vis %.0f%%)" % [str(sum.get("ghillie_name", "Boreal Pine Ghillie")), float(sum.get("camo_mult", 0.40)) * 100.0]
	if _btn_gadget != null:
		_btn_gadget.text = "Gadget: %s" % str(sum.get("gadget_name", "Acoustic Decoy Emitter"))
	_btn_survival.text = "Supply Mode: %s (%d rds)" % [
		"SURVIVAL SCARCITY" if survival_preview else "STANDARD ISSUE",
		int(sum["reserve_rounds"]),
	]
	var vel: float = float(sum["muzzle_velocity_mps"])
	var pen: float = float(sum["rha_penetration_mm"])
	var zoom: float = float(sum["optic_max_zoom"])
	var stab: float = clampf(3.0 - float(sum["effective_recoil_deg"]), 0.2, 3.0)
	var stealth_score: float = clampf(120.0 - float(sum["effective_noise_m"]), 10.0, 120.0)
	_bars_label.text = (
		"VEL   %s %4.0f m/s   |  PEN     %s %4.1f mm\n"
		+ "ZOOM  %s %4.0fx     |  CONTROL %s %.2f deg\n"
		+ "QUIET %s %4.0f m"
	) % [
		_bar_str(vel, 950.0), vel, _bar_str(pen, 18.0), pen,
		_bar_str(zoom, 24.0), zoom, _bar_str(stab, 3.0), float(sum["effective_recoil_deg"]),
		_bar_str(stealth_score, 120.0), float(sum["effective_noise_m"]),
	]
	_stats_label.text = "Acoustic Radius: %.0f m | Recoil: %.2f deg | Kit Mass: %.1f kg" % [
		float(sum["effective_noise_m"]),
		float(sum["effective_recoil_deg"]),
		float(sum["total_mass_kg"]),
	]
	_dope_preview_label.text = "DOPE 600m (300m Zero @ 4m/s X-Wind): Drop %.1f cm | Wind Hold %+.2f MIL" % [
		float(sum["dope_600m_drop_cm"]),
		float(sum["dope_600m_wind_mil"]),
	]
	_gate_label.text = last_gate_error if not last_gate_error.is_empty() else "STATUS: All selected equipment unlocked & flight-cleared."
