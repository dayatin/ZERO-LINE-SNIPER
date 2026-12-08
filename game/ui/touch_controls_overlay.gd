class_name TouchControlsOverlay
extends Control

## Native ergonomic Mobile/Tablet Touch HUD (REQ-XPL-002, REQ-XPL-003).
## Features safe-area inset compliance, left virtual thumbstick, right touch-aim pad,
## two-finger pinch-to-zoom optic gesture, and thumb-zone tactical action buttons.

const STICK_RADIUS := 64.0
const BUTTON_DEFINITIONS := [
	{"action": &"fire", "label": "FIRE", "col": 0, "row": 0},
	{"action": &"ads", "label": "ADS", "col": 1, "row": 0},
	{"action": &"hold_breath", "label": "BREATH", "col": 0, "row": 1},
	{"action": &"crouch", "label": "STANCE", "col": 1, "row": 1},
	{"action": &"zoom_in", "label": "ZOOM+", "col": 0, "row": 2},
	{"action": &"interact", "label": "USE", "col": 1, "row": 2},
]

var input_adapter: InputAdapter
var _stick_touch_idx: int = -1
var _stick_origin: Vector2 = Vector2(120.0, 560.0)
var _stick_knob: Vector2 = Vector2(120.0, 560.0)
var _aim_touch_idx: int = -1
var _buttons_root: Control
var _safe_margin_px: Vector2 = Vector2(24.0, 24.0)
var _safe_right_px: float = 24.0
var _min_touch_px: float = 48.0
var _last_viewport_size: Vector2 = Vector2(1280.0, 720.0)


func configure(
	adapter: InputAdapter,
	safe_area: Rect2i,
	viewport_size: Vector2,
	layout_snapshot: Dictionary = {},
	tokens: UiDesignTokens = null
) -> void:
	input_adapter = adapter
	_last_viewport_size = viewport_size
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS

	if tokens != null:
		theme = tokens.build_godot_theme()

	var user_pad: float = adapter.touch_edge_padding_px if adapter != null else 0.0
	var user_scale: float = adapter.touch_scale if adapter != null else 1.0
	modulate = Color(1.0, 1.0, 1.0, adapter.touch_opacity if adapter != null else 0.85)

	# Compute per-edge safe-area margins so notch/home indicators never clip touch buttons
	if layout_snapshot.has("safe_margins") and layout_snapshot["safe_margins"] is Dictionary:
		var m := layout_snapshot["safe_margins"] as Dictionary
		_safe_margin_px = Vector2(maxf(float(m.get("left", 24)), 24.0) + user_pad, maxf(float(m.get("bottom", 24)), 24.0) + user_pad)
		_safe_right_px = maxf(float(m.get("right", 24)), 24.0) + user_pad
	else:
		var left_pad: float = maxf(float(safe_area.position.x), 24.0) + user_pad
		var right_pad: float = maxf(viewport_size.x - float(safe_area.end.x), 24.0) + user_pad
		var bottom_pad: float = maxf(viewport_size.y - float(safe_area.end.y), 24.0) + user_pad
		_safe_margin_px = Vector2(left_pad, bottom_pad)
		_safe_right_px = right_pad
	_min_touch_px = maxf(48.0, float(layout_snapshot.get("min_touch_target_px", 48)) * user_scale)

	_stick_origin = Vector2(_safe_margin_px.x + 96.0, maxf(viewport_size.y - _safe_margin_px.y - 96.0, 200.0))
	_stick_knob = _stick_origin

	_rebuild_action_buttons(viewport_size)
	queue_redraw()


func _rebuild_action_buttons(viewport_size: Vector2) -> void:
	if _buttons_root != null:
		_buttons_root.queue_free()
	_buttons_root = Control.new()
	_buttons_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_buttons_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons_root)

	var right_edge: float = viewport_size.x - _safe_right_px
	var bottom_edge: float = viewport_size.y - _safe_margin_px.y
	var btn_w: float = maxf(88.0, _min_touch_px * 1.75)
	var btn_h: float = maxf(52.0, _min_touch_px)
	var gap: float = 12.0

	for spec: Dictionary in BUTTON_DEFINITIONS:
		var btn := Button.new()
		btn.text = spec["label"]
		btn.focus_mode = Control.FOCUS_NONE
		var col: int = int(spec["col"])
		var row: int = int(spec["row"])
		var act_key: String = String(spec["action"])
		var custom_off := Vector2.ZERO
		if input_adapter != null and input_adapter.touch_button_offsets.has(act_key):
			var raw: Variant = input_adapter.touch_button_offsets[act_key]
			if raw is Array and (raw as Array).size() >= 2:
				custom_off = Vector2(float(raw[0]), float(raw[1]))
		var bx: float = clampf(right_edge - float(col + 1) * btn_w - float(col) * gap + custom_off.x, _safe_margin_px.x, maxf(_safe_margin_px.x, right_edge - btn_w))
		var by: float = clampf(bottom_edge - float(row + 1) * btn_h - float(row) * gap + custom_off.y, 12.0, maxf(12.0, bottom_edge - btn_h))
		btn.position = Vector2(bx, by)
		btn.size = Vector2(btn_w, btn_h)
		var action_name: StringName = spec["action"]
		btn.button_down.connect(func() -> void:
			if input_adapter != null:
				input_adapter.feed_touch_action(action_name, true)
		)
		btn.button_up.connect(func() -> void:
			if input_adapter != null:
				input_adapter.feed_touch_action(action_name, false)
		)
		_buttons_root.add_child(btn)


func _gui_input(event: InputEvent) -> void:
	if input_adapter == null or not visible:
		return

	if event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		input_adapter.feed_pinch_delta(mg.factor)
		accept_event()
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		var vp_half_x: float = get_viewport_rect().size.x * 0.45
		if st.pressed:
			if st.position.x < vp_half_x and _stick_touch_idx == -1:
				_stick_touch_idx = st.index
				_update_stick(st.position)
				accept_event()
			elif st.position.x >= vp_half_x and _aim_touch_idx == -1:
				_aim_touch_idx = st.index
				accept_event()
		else:
			if st.index == _stick_touch_idx:
				_stick_touch_idx = -1
				_stick_knob = _stick_origin
				input_adapter.set_touch_move_vector(Vector2.ZERO)
				queue_redraw()
				accept_event()
			elif st.index == _aim_touch_idx:
				_aim_touch_idx = -1
				accept_event()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _stick_touch_idx:
			_update_stick(sd.position)
			accept_event()
		elif sd.index == _aim_touch_idx:
			var aim_sens: float = input_adapter.touch_aim_sensitivity if input_adapter != null else 1.0
			input_adapter.feed_touch_aim_delta(sd.relative * aim_sens)
			accept_event()


func _update_stick(touch_pos: Vector2) -> void:
	var offset: Vector2 = touch_pos - _stick_origin
	var clamped: Vector2 = offset.limit_length(STICK_RADIUS)
	_stick_knob = _stick_origin + clamped
	input_adapter.set_touch_move_vector(clamped / STICK_RADIUS)
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	draw_circle(_stick_origin, STICK_RADIUS, Color(0.15, 0.18, 0.22, 0.40))
	draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 48, Color(0.75, 0.82, 0.88, 0.55), 2.0)
	draw_circle(_stick_knob, 24.0, Color(0.85, 0.90, 0.95, 0.65))
