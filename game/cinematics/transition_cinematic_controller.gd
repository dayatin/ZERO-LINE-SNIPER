class_name TransitionCinematicController
extends CanvasLayer

## Unified Scene Transition & Operation Title-Card Presentation Controller (Subphase P32.4).
## Drives smooth FADE_IN / HOLD / FADE_OUT envelopes across mission intros, checkpoints,
## and exfiltration transitions with reduced-motion accessibility bypass.

enum Phase {
	IDLE = 0,
	FADE_IN = 1,
	HOLD = 2,
	FADE_OUT = 3,
}

var phase: Phase = Phase.IDLE
var overlay_alpha: float = 0.0
var active_title: String = ""
var active_subtitle: String = ""
var reduced_motion: bool = false

var _fade_in_s: float = 0.45
var _hold_s: float = 1.25
var _fade_out_s: float = 0.55
var _timer_s: float = 0.0
var _fade_rect: ColorRect = null
var _title_label: Label = null
var _subtitle_label: Label = null


func _ready() -> void:
	layer = 110
	_build_ui()


func _build_ui() -> void:
	if _fade_rect != null:
		return
	_fade_rect = ColorRect.new()
	_fade_rect.name = "TransitionFadeRect"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.04, 0.05, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98, 0.0))
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 14)
	_subtitle_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.88, 0.0))
	vbox.add_child(_subtitle_label)


func begin_transition(title: String, subtitle: String = "", fade_in_s: float = 0.45, hold_s: float = 1.25, fade_out_s: float = 0.55) -> void:
	_build_ui()
	active_title = title
	active_subtitle = subtitle
	_title_label.text = title
	_subtitle_label.text = subtitle
	if reduced_motion:
		phase = Phase.IDLE
		overlay_alpha = 0.0
		_timer_s = 0.0
		_apply_visuals()
		return
	_fade_in_s = maxf(fade_in_s, 0.05)
	_hold_s = maxf(hold_s, 0.0)
	_fade_out_s = maxf(fade_out_s, 0.05)
	_timer_s = 0.0
	phase = Phase.FADE_IN
	overlay_alpha = 0.0
	_apply_visuals()


func step_transition(delta_s: float) -> void:
	if phase == Phase.IDLE:
		return
	_timer_s += maxf(delta_s, 0.0)
	if phase == Phase.FADE_IN:
		overlay_alpha = clampf(_timer_s / _fade_in_s, 0.0, 1.0)
		if _timer_s >= _fade_in_s:
			_timer_s = 0.0
			phase = Phase.HOLD if _hold_s > 0.0 else Phase.FADE_OUT
			overlay_alpha = 1.0
	elif phase == Phase.HOLD:
		overlay_alpha = 1.0
		if _timer_s >= _hold_s:
			_timer_s = 0.0
			phase = Phase.FADE_OUT
	elif phase == Phase.FADE_OUT:
		overlay_alpha = clampf(1.0 - (_timer_s / _fade_out_s), 0.0, 1.0)
		if _timer_s >= _fade_out_s:
			overlay_alpha = 0.0
			phase = Phase.IDLE
	_apply_visuals()


func _apply_visuals() -> void:
	if _fade_rect != null:
		_fade_rect.color = Color(0.03, 0.04, 0.05, overlay_alpha)
	if _title_label != null:
		_title_label.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98, overlay_alpha))
	if _subtitle_label != null:
		_subtitle_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.88, overlay_alpha))


func get_state_snapshot() -> Dictionary:
	return {
		"phase": int(phase),
		"alpha": snappedf(overlay_alpha, 0.01),
		"title": active_title,
		"subtitle": active_subtitle,
		"reduced_motion": reduced_motion,
	}
