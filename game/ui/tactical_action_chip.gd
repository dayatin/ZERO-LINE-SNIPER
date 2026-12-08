class_name TacticalActionChip
extends Button

## Dynamic Input-Glyph Tactical Action Button (Stage 8.1).
## Displays hardware-specific glyph badges (LMB / RT / R2 / TOUCH) synced cleanly via EventBus,
## enforces >= 48x48 dp touch minimums, and dispatches action callbacks / InputAdapter touch events.

var action_name: String = "interact"
var action_label: String = "INTERACT"
var glyph_family: String = "kb_mouse"
var touch_mode: bool = false
var tokens: UiDesignTokens = UiDesignTokens.new()
var input_adapter: InputAdapter = null
var auto_listen_events: bool = true

var _badge_text: String = "[F]"


func _ready() -> void:
	tokens.load_tokens()
	focus_mode = Control.FOCUS_ALL
	_refresh_chip()
	if auto_listen_events and EventBus != null:
		if not EventBus.input_device_changed.is_connected(_on_input_device_changed):
			EventBus.input_device_changed.connect(_on_input_device_changed)
		if not EventBus.ui_theme_changed.is_connected(_on_ui_theme_changed):
			EventBus.ui_theme_changed.connect(_on_ui_theme_changed)
	if not button_down.is_connected(_on_chip_down):
		button_down.connect(_on_chip_down)
	if not button_up.is_connected(_on_chip_up):
		button_up.connect(_on_chip_up)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.input_device_changed.is_connected(_on_input_device_changed):
			EventBus.input_device_changed.disconnect(_on_input_device_changed)
		if EventBus.ui_theme_changed.is_connected(_on_ui_theme_changed):
			EventBus.ui_theme_changed.disconnect(_on_ui_theme_changed)


func configure_chip(
	p_action_name: String,
	p_label: String,
	p_tokens: UiDesignTokens = null,
	p_adapter: InputAdapter = null,
	p_touch_mode: bool = false,
	p_glyph_family: String = ""
) -> void:
	action_name = p_action_name
	action_label = p_label
	if p_tokens != null:
		tokens = p_tokens
	if p_adapter != null:
		input_adapter = p_adapter
	touch_mode = p_touch_mode
	if not p_glyph_family.is_empty():
		glyph_family = p_glyph_family
	elif input_adapter != null:
		glyph_family = input_adapter.active_glyph_family
	_refresh_chip()


func set_glyph_family(family: String) -> void:
	glyph_family = family
	touch_mode = (family == "touch")
	_refresh_chip()


func _refresh_chip() -> void:
	var glyph: String = tokens.get_action_glyph(action_name, glyph_family)
	_badge_text = "[%s]" % glyph
	text = "%s %s" % [_badge_text, action_label]
	var min_h: int = tokens.get_min_touch_target_px(true) if touch_mode else maxi(36, roundi(36.0 * tokens.ui_scale))
	var min_w: int = tokens.get_min_touch_target_px(true) if touch_mode else maxi(72, roundi(72.0 * tokens.ui_scale))
	custom_minimum_size = Vector2(float(min_w), float(min_h))
	add_theme_font_size_override("font_size", tokens.get_font_size("body", true))


func _on_input_device_changed(_dev_name: String, new_glyph: String) -> void:
	set_glyph_family(new_glyph)


func _on_ui_theme_changed(palette_id: String, scale_factor: float) -> void:
	tokens.set_palette(palette_id, false)
	tokens.set_ui_scale(scale_factor, false)
	_refresh_chip()


func _on_chip_down() -> void:
	if input_adapter != null:
		input_adapter.feed_touch_action(StringName(action_name), true)


func _on_chip_up() -> void:
	if input_adapter != null:
		input_adapter.feed_touch_action(StringName(action_name), false)
