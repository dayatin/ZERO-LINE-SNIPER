class_name FreeRoamOpsOverlay
extends PanelContainer

## Open-World Sector Map, Opportunistic Contract Dispatch & FOB Fast-Travel UI (Stage 9.1).
## Displays Meridian Borderlands sector telemetry, regional heat, and real actions:
## Cycle Target Sector, Fast-Travel to FOB, Rest & Resupply (+3.5h TOD), and Accept Contract.

var director: OpenWorldDirector = null
var mission_mgr: MissionManager = null
var level_ref: BorealOutpostLevel = null
var player_ref: PlayerController = null

var overlay_open: bool = false
var target_sector_id: String = "sector_boreal_outpost"
var last_status_msg: String = ""

var _header: Label
var _sector_label: Label
var _btn_cycle_sector: Button
var _btn_fast_travel: Button
var _btn_resupply: Button
var _btn_contract: Button
var _btn_close: Button
var _status_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -240.0
	offset_right = 240.0
	offset_top = -190.0
	offset_bottom = 190.0
	visible = false
	_build_ui()


func bind_systems(
	p_dir: OpenWorldDirector,
	p_mgr: MissionManager,
	p_level: BorealOutpostLevel,
	p_player: PlayerController
) -> void:
	director = p_dir
	mission_mgr = p_mgr
	level_ref = p_level
	player_ref = p_player
	if director != null and not director.active_sector_id.is_empty():
		target_sector_id = director.active_sector_id
	_refresh_view()


func toggle_overlay(force_open: Variant = null) -> bool:
	_build_ui()
	overlay_open = not overlay_open if force_open == null else bool(force_open)
	visible = overlay_open
	if overlay_open:
		_refresh_view()
	return overlay_open


func cycle_target_sector() -> String:
	if director == null:
		return ""
	var ids: PackedStringArray = director.list_sector_ids()
	if ids.is_empty():
		return ""
	var idx: int = ids.find(target_sector_id)
	target_sector_id = ids[(idx + 1) % ids.size()]
	_refresh_view()
	return target_sector_id


func action_fast_travel() -> Dictionary:
	if director == null:
		return {"ok": false}
	var res: Dictionary = director.fast_travel_to_fob(target_sector_id, player_ref)
	last_status_msg = "Deployed to %s FOB" % target_sector_id if bool(res.get("ok", false)) else "Blocked: %s" % str(res.get("reason", "error"))
	_refresh_view()
	return res


func action_resupply() -> Dictionary:
	if director == null:
		return {"ok": false}
	var res: Dictionary = director.resupply_at_fob(player_ref, 3.5)
	last_status_msg = "FOB Restored %d reserve rds (+3.5h)" % int(res.get("rounds_restored", 0)) if bool(res.get("ok", false)) else "Blocked: %s" % str(res.get("reason", "error"))
	_refresh_view()
	return res


func action_accept_contract() -> Dictionary:
	if director == null:
		return {"ok": false}
	var res: Dictionary = director.accept_sector_contract(target_sector_id, mission_mgr, level_ref)
	last_status_msg = "Contract Active: %s" % str(res.get("title", "")) if bool(res.get("ok", false)) else "Contract Unavailable: %s" % str(res.get("reason", ""))
	_refresh_view()
	return res


func _build_ui() -> void:
	if _header != null:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_header = Label.new()
	_header.text = "FREE-ROAM SECTOR OPS (M)"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_header)

	_sector_label = Label.new()
	_sector_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_sector_label)

	_btn_cycle_sector = _mk_btn(vb, "Select Sector", func() -> void: cycle_target_sector())
	_btn_fast_travel = _mk_btn(vb, "Fast Travel to Sector FOB", func() -> void: action_fast_travel())
	_btn_resupply = _mk_btn(vb, "FOB Rest & Ammo Resupply (+3.5h)", func() -> void: action_resupply())
	_btn_contract = _mk_btn(vb, "Accept Sector Opportunity Contract", func() -> void: action_accept_contract())
	_btn_close = _mk_btn(vb, "Close Sector Map", func() -> void: toggle_overlay(false))

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_status_label)


func _mk_btn(parent: Container, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(400.0, 36.0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_view() -> void:
	_build_ui()
	if director == null:
		return
	var sec: OpenWorldSectorSpec = director.sectors.get(target_sector_id, null) as OpenWorldSectorSpec
	var active_sec: OpenWorldSectorSpec = director.get_active_sector()
	if sec != null:
		var heat: float = director.regional.get_alert_heat(sec.region_id)
		_sector_label.text = "Current: %s | Selected: %s (%s / %s)\nHeat: %.0f%% | FOB: (%.0f, %.0f) | Discovered: %d/%d" % [
			active_sec.display_name if active_sec != null else director.active_sector_id,
			sec.display_name,
			sec.biome_id,
			sec.default_weather,
			heat * 100.0,
			sec.fob_pos.x,
			sec.fob_pos.z,
			director.discovered_sectors.size(),
			director.sectors.size(),
		]
	_status_label.text = last_status_msg if not last_status_msg.is_empty() else (
		"ALERT LOCKED: Escape combat before FOB Fast-Travel" if director.combat_alert_active else "FOB Channels Open"
	)
