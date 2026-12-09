class_name ResponsiveSafeContainer
extends MarginContainer

## Safe-Area & Ultrawide-Pillar Responsive Container (Stage 8.1).
## Automatically synchronizes MarginContainer offsets and active Theme from UIBreakpointManager snapshots.

var auto_listen_events: bool = true
var respect_ultrawide_bounds: bool = true
var current_margins: Dictionary = {"left": 12, "top": 12, "right": 12, "bottom": 12}
var current_ui_scale: float = 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if auto_listen_events and EventBus != null:
		if not EventBus.ui_layout_changed.is_connected(_on_ui_layout_changed):
			EventBus.ui_layout_changed.connect(_on_ui_layout_changed)


func _exit_tree() -> void:
	if EventBus != null and EventBus.ui_layout_changed.is_connected(_on_ui_layout_changed):
		EventBus.ui_layout_changed.disconnect(_on_ui_layout_changed)


func apply_layout_snapshot(snap: Dictionary, tokens: UiDesignTokens = null) -> void:
	if snap.has("safe_margins") and snap["safe_margins"] is Dictionary:
		var m := (snap["safe_margins"] as Dictionary).duplicate()
		if not respect_ultrawide_bounds and int(snap.get("ultrawide_pillar_x", 0)) > 0:
			var edge: int = tokens.get_spacing("md", true) if tokens != null else 12
			m["left"] = edge
			m["right"] = edge
		_apply_margins(m, float(snap.get("ui_scale", 1.0)))
	if tokens != null:
		theme = tokens.build_godot_theme()


func _on_ui_layout_changed(_layout_name: String, safe_margins: Dictionary, ui_scale: float) -> void:
	_apply_margins(safe_margins, ui_scale)


func _apply_margins(margins: Dictionary, ui_scale: float) -> void:
	current_margins = margins.duplicate()
	current_ui_scale = ui_scale
	add_theme_constant_override("margin_left", int(margins.get("left", 12)))
	add_theme_constant_override("margin_top", int(margins.get("top", 12)))
	add_theme_constant_override("margin_right", int(margins.get("right", 12)))
	add_theme_constant_override("margin_bottom", int(margins.get("bottom", 12)))
