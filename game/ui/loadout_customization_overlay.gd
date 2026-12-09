class_name LoadoutCustomizationOverlay
extends PanelContainer

## Standalone Armory Workbench Overlay (Subphase 21.2).
## Accessible directly from Main Menu / Pause Menu (F8) to customize rifles, optics,
## muzzle devices, bipods, and ammunition with live stat bars and immediate player equip.

signal loadout_applied(report: Dictionary)
signal overlay_closed()

var overlay_open: bool = false
var player_ref: PlayerController = null
var save_controller: CampaignSaveController = null
var workbench: LoadoutCustomizationPanel = null

var _status_label: Label
var _btn_apply: Button
var _btn_close: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -295.0
	offset_right = 295.0
	offset_top = -185.0
	offset_bottom = 185.0
	visible = false
	_build_ui()


func bind_systems(
	p_db: WeaponDatabase,
	p_prog: ProgressionManager,
	p_player: PlayerController,
	p_save: CampaignSaveController = null,
	p_planner: ReconPlanner = null,
	p_solver: BallisticsSolver = null
) -> void:
	_build_ui()
	player_ref = p_player
	save_controller = p_save
	workbench.bind_inventory(p_db, p_prog, p_planner, p_solver)
	if player_ref != null and player_ref.tactical_gear != null:
		workbench.tactical_gear = player_ref.tactical_gear
		workbench.selected_ghillie_id = player_ref.tactical_gear.equipped_ghillie_id
		workbench.selected_gadget_id = player_ref.tactical_gear.selected_gadget_id


func toggle_overlay(force_open: Variant = null) -> bool:
	_build_ui()
	overlay_open = not overlay_open if force_open == null else bool(force_open)
	visible = overlay_open
	if overlay_open and workbench != null:
		workbench._refresh_view()
	return overlay_open


func apply_and_save() -> Dictionary:
	_build_ui()
	var res: Dictionary = workbench.apply_to_player(player_ref)
	if save_controller != null:
		var sum: Dictionary = workbench.build_ballistic_summary()
		save_controller.selected_loadout = {
			"primary_weapon_id": str(sum.get("primary_id", "mr762_talon")),
			"sidearm_weapon_id": str(sum.get("sidearm_id", "p9c_kestrel")),
			"primary_ammo_id": str(sum.get("ammo_id", "762_match")),
			"primary_optic_id": str(sum.get("optic_id", "optic_ffp_4_16")),
			"primary_muzzle_id": str(sum.get("muzzle_id", "suppressor")),
			"primary_bipod_attached": bool(sum.get("bipod_attached", true)),
			"ghillie_id": str(sum.get("ghillie_id", "boreal_ghillie")),
			"selected_gadget_id": str(sum.get("gadget_id", "acoustic_decoy")),
			"optic_mode": player_ref.tactical_gear.optic_mode if (player_ref != null and player_ref.tactical_gear != null) else 0,
			"kestrel_active": player_ref.tactical_gear.kestrel_active if (player_ref != null and player_ref.tactical_gear != null) else false,
		}
		save_controller.save_profile()
	_status_label.text = "STATUS: Loadout equipped to operator & saved." if bool(res.get("ok", false)) else "STATUS: Preview updated (unlock or deploy to apply)."
	loadout_applied.emit(res)
	return res


func _build_ui() -> void:
	if workbench != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	workbench = LoadoutCustomizationPanel.new()
	vb.add_child(workbench)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.text = "Select rifle, optic, muzzle device, bipod, and cartridge."
	vb.add_child(_status_label)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	_btn_apply = Button.new()
	_btn_apply.text = "Apply & Save Loadout"
	_btn_apply.custom_minimum_size = Vector2(180.0, 38.0)
	_btn_apply.pressed.connect(func() -> void: apply_and_save())
	btns.add_child(_btn_apply)

	_btn_close = Button.new()
	_btn_close.text = "Close (ESC)"
	_btn_close.custom_minimum_size = Vector2(130.0, 38.0)
	_btn_close.pressed.connect(func() -> void:
		toggle_overlay(false)
		overlay_closed.emit()
	)
	btns.add_child(_btn_close)
