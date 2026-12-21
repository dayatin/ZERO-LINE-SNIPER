class_name PingWheelOverlay
extends Control

## Quick-Ping Radial Wheel Overlay (Subphase P35.1).
## Supports desktop mouse/keyboard (1-4, Esc) and touch drag/tap sector selection,
## emitting typed tactical pings (ENEMY, WIND_CALL, COVER, EXFIL) into SpotterCoopSession.

signal ping_selected(ping_type: String, label: String)

const SECTORS := [
	{"type": "ENEMY", "label": "ENEMY", "color": Color(0.98, 0.30, 0.24, 0.94), "angle_deg": -90.0},
	{"type": "WIND_CALL", "label": "WIND CALL", "color": Color(0.22, 0.89, 0.98, 0.94), "angle_deg": 0.0},
	{"type": "COVER", "label": "COVER", "color": Color(0.35, 0.88, 0.61, 0.94), "angle_deg": 90.0},
	{"type": "EXFIL", "label": "EXFIL", "color": Color(0.98, 0.82, 0.25, 0.94), "angle_deg": 180.0},
]

const WHEEL_RADIUS_PX := 112.0
const INNER_DEADZONE_PX := 20.0

var is_open: bool = false
var selected_index: int = -1
var wheel_center: Vector2 = Vector2(640.0, 360.0)
var reduced_motion: bool = false
var last_sent_ping: Dictionary = {}

var _canvas: Control = null
var _center_label: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	if _canvas != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_canvas = Control.new()
	_canvas.name = "PingWheelCanvas"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_wheel)
	add_child(_canvas)

	_center_label = Label.new()
	_center_label.name = "PingWheelLabel"
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_label.size = Vector2(120.0, 32.0)
	_center_label.add_theme_font_size_override("font_size", 13)
	_center_label.add_theme_color_override("font_color", Color(0.95, 0.97, 0.96, 1.0))
	_center_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_center_label.add_theme_constant_override("outline_size", 2)
	add_child(_center_label)


func open_wheel(center_pos: Vector2 = Vector2.ZERO) -> void:
	_build_ui()
	if center_pos == Vector2.ZERO:
		var vp_size: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else get_viewport_rect().size
		if vp_size.y <= 0.0:
			vp_size = Vector2(1280.0, 720.0)
		wheel_center = vp_size * 0.5
	else:
		wheel_center = center_pos
	is_open = true
	selected_index = -1
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh_center_label()
	if _canvas != null:
		_canvas.queue_redraw()


func close_wheel() -> void:
	is_open = false
	selected_index = -1
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_wheel_open() -> bool:
	return is_open and visible


func get_selected_ping_type() -> String:
	if selected_index < 0 or selected_index >= SECTORS.size():
		return ""
	return str(SECTORS[selected_index]["type"])


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled


func apply_accessibility_settings(prof: AccessibilityProfile) -> void:
	if prof != null:
		reduced_motion = prof.reduced_motion


func select_sector(index_or_type: Variant) -> String:
	_build_ui()
	if typeof(index_or_type) == TYPE_INT:
		var idx: int = int(index_or_type)
		selected_index = idx if (idx >= 0 and idx < SECTORS.size()) else -1
	elif typeof(index_or_type) == TYPE_STRING:
		var target_t: String = str(index_or_type).to_upper().strip_edges()
		selected_index = -1
		for i: int in range(SECTORS.size()):
			if str(SECTORS[i]["type"]) == target_t:
				selected_index = i
				break
	_refresh_center_label()
	if _canvas != null:
		_canvas.queue_redraw()
	return get_selected_ping_type()


func update_pointer(pointer_pos: Vector2) -> String:
	_build_ui()
	var delta: Vector2 = pointer_pos - wheel_center
	if delta.length() < INNER_DEADZONE_PX:
		selected_index = -1
	else:
		var ang_deg: float = rad_to_deg(atan2(delta.y, delta.x))
		# Partition around N(-90), E(0), S(90), W(180/-180)
		if ang_deg >= -135.0 and ang_deg < -45.0:
			selected_index = 0 # ENEMY
		elif ang_deg >= -45.0 and ang_deg < 45.0:
			selected_index = 1 # WIND_CALL
		elif ang_deg >= 45.0 and ang_deg < 135.0:
			selected_index = 2 # COVER
		else:
			selected_index = 3 # EXFIL
	_refresh_center_label()
	if _canvas != null:
		_canvas.queue_redraw()
	return get_selected_ping_type()


func confirm_selection(
	coop_session: SpotterCoopSession = null,
	world_pos: Vector3 = Vector3.ZERO,
	wind_call_mps: float = 0.0
) -> Dictionary:
	var ptype: String = get_selected_ping_type()
	if ptype.is_empty():
		close_wheel()
		return {"ok": false, "reason": "no_sector_selected"}
	var label: String = str(SECTORS[selected_index]["label"])
	var res: Dictionary = {"ok": true, "ping_type": ptype, "label": label}
	if coop_session != null and coop_session.is_connected_to_peer():
		var sent: Dictionary = coop_session.send_tactical_ping(ptype, world_pos, label, wind_call_mps)
		res["network_sent"] = bool(sent.get("ok", false))
		res["ping"] = sent.get("ping", {})
	else:
		res["network_sent"] = false
	last_sent_ping = res
	ping_selected.emit(ptype, label)
	close_wheel()
	return res


func _gui_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseMotion:
		update_pointer((event as InputEventMouseMotion).position)
	elif event is InputEventScreenDrag:
		update_pointer((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			update_pointer(mb.position)
			confirm_selection()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			close_wheel()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		update_pointer(st.position)
		if not st.pressed:
			confirm_selection()
	elif event is InputEventKey:
		var ek := event as InputEventKey
		if not ek.pressed:
			return
		if ek.keycode == KEY_ESCAPE:
			close_wheel()
		elif ek.keycode == KEY_1:
			select_sector(0)
			confirm_selection()
		elif ek.keycode == KEY_2:
			select_sector(1)
			confirm_selection()
		elif ek.keycode == KEY_3:
			select_sector(2)
			confirm_selection()
		elif ek.keycode == KEY_4:
			select_sector(3)
			confirm_selection()


func _refresh_center_label() -> void:
	if _center_label == null:
		return
	_center_label.position = wheel_center - _center_label.size * 0.5
	if selected_index >= 0 and selected_index < SECTORS.size():
		_center_label.text = str(SECTORS[selected_index]["label"])
		_center_label.add_theme_color_override("font_color", SECTORS[selected_index]["color"] as Color)
	else:
		_center_label.text = "PING"
		_center_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.90, 0.92))


func _draw_wheel() -> void:
	if not is_open or _canvas == null:
		return
	_canvas.draw_circle(wheel_center, WHEEL_RADIUS_PX + 8.0, Color(0.03, 0.05, 0.06, 0.72))
	for i: int in range(SECTORS.size()):
		var sec: Dictionary = SECTORS[i]
		var center_ang: float = deg_to_rad(float(sec["angle_deg"]))
		var col: Color = sec["color"] as Color
		var active: bool = (i == selected_index)
		var r_out: float = WHEEL_RADIUS_PX + (6.0 if (active and not reduced_motion) else 0.0)
		var draw_col := Color(col.r, col.g, col.b, 0.95 if active else 0.36)
		_canvas.draw_arc(wheel_center, (INNER_DEADZONE_PX + r_out) * 0.5, center_ang - deg_to_rad(41.0), center_ang + deg_to_rad(41.0), 18, draw_col, r_out - INNER_DEADZONE_PX)
		var marker_pos: Vector2 = wheel_center + Vector2(cos(center_ang), sin(center_ang)) * (WHEEL_RADIUS_PX * 0.64)
		_canvas.draw_circle(marker_pos, 5.5 if active else 4.0, Color(col.r, col.g, col.b, 1.0))
	_canvas.draw_circle(wheel_center, INNER_DEADZONE_PX, Color(0.05, 0.07, 0.08, 0.92))
