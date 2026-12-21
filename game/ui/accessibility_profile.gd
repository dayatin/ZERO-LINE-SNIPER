class_name AccessibilityProfile
extends RefCounted

## Persistent Accessibility Configuration & Runtime System Synchronizer (Stage 8.4, REQ-UIX-002).
## Manages colorblind/high-contrast palettes, scaled UI & subtitle styling, motor hold/toggle overrides,
## reduced screen shake, ballistic/breath assists (preserving pure 1.0x Simulation default), and SHA-256 saves.

enum AssistPreset {
	SIMULATION = 0,
	TACTICAL_ASSIST = 1,
	STORY_FOCUS = 2,
}

const SAVE_SLOT := "accessibility_profile"
const PALETTE_ORDER := [
	"standard_tactical",
	"high_contrast",
	"colorblind_deuteranopia",
	"colorblind_protanopia",
	"colorblind_tritanopia",
]
const PRESET_NAMES := ["SIMULATION", "TACTICAL_ASSIST", "STORY_FOCUS"]

var palette_id: String = "standard_tactical"
var ui_scale: float = 1.0
var ui_text_scale: float = 1.0
var reduced_motion: bool = false
var subtitles_enabled: bool = true
var subtitle_font_size: int = 16
var subtitle_bg_opacity: float = 0.85
var show_speaker_tags: bool = true
var reduced_camera_shake: bool = false

var assist_preset: AssistPreset = AssistPreset.SIMULATION
var sway_reduction_factor: float = 1.0
var breath_duration_scale: float = 1.0
var show_wind_hint: bool = false

var ads_toggle: bool = false
var crouch_toggle: bool = true
var prone_toggle: bool = true
var hold_breath_toggle: bool = false


func reset_defaults() -> void:
	palette_id = "standard_tactical"
	ui_scale = 1.0
	ui_text_scale = 1.0
	reduced_motion = false
	subtitles_enabled = true
	subtitle_font_size = 16
	subtitle_bg_opacity = 0.85
	show_speaker_tags = true
	reduced_camera_shake = false
	set_assist_preset(AssistPreset.SIMULATION)
	ads_toggle = false
	crouch_toggle = true
	prone_toggle = true
	hold_breath_toggle = false


func set_assist_preset(p_preset: AssistPreset) -> void:
	assist_preset = p_preset
	match assist_preset:
		AssistPreset.TACTICAL_ASSIST:
			sway_reduction_factor = 0.60
			breath_duration_scale = 1.75
			show_wind_hint = true
		AssistPreset.STORY_FOCUS:
			sway_reduction_factor = 0.30
			breath_duration_scale = 2.50
			show_wind_hint = true
		_:
			sway_reduction_factor = 1.0
			breath_duration_scale = 1.0
			show_wind_hint = false


func set_palette_id(pid: String) -> bool:
	if not (pid in PALETTE_ORDER):
		return false
	palette_id = pid
	return true


func set_ui_scale(scale_val: float) -> void:
	ui_scale = clampf(scale_val, 0.80, 1.50)


func set_ui_text_scale(scale_val: float) -> void:
	ui_text_scale = clampf(scale_val, 0.85, 1.35)


func apply_to_systems(
	tokens: UiDesignTokens = null,
	bp: UIBreakpointManager = null,
	input_adapter: InputAdapter = null,
	player: PlayerController = null,
	scope_overlay: ScopeOverlay = null,
	hud: TacticalHudController = null
) -> void:
	if tokens != null:
		tokens.set_palette(palette_id, false)
		tokens.set_ui_scale(ui_scale, true)
	if bp != null:
		bp.user_scale_override = ui_scale
	if input_adapter != null:
		input_adapter.set_toggle_mode(&"ads", ads_toggle)
		input_adapter.set_toggle_mode(&"crouch", crouch_toggle)
		input_adapter.set_toggle_mode(&"prone", prone_toggle)
		input_adapter.set_toggle_mode(&"hold_breath", hold_breath_toggle)
	if player != null:
		player.sway_assist_scale = sway_reduction_factor
		player.breath_duration_scale = breath_duration_scale
		if player._camera_rig != null:
			player._camera_rig.camera_shake_enabled = not reduced_camera_shake
	if scope_overlay != null:
		scope_overlay.apply_accessibility_palette(palette_id, tokens)
	if hud != null:
		hud.apply_accessibility_settings(self)


func export_dict() -> Dictionary:
	return {
		"schema_version": 2,
		"palette_id": palette_id,
		"ui_scale": ui_scale,
		"ui_text_scale": ui_text_scale,
		"reduced_motion": reduced_motion,
		"subtitles_enabled": subtitles_enabled,
		"subtitle_font_size": subtitle_font_size,
		"subtitle_bg_opacity": subtitle_bg_opacity,
		"show_speaker_tags": show_speaker_tags,
		"reduced_camera_shake": reduced_camera_shake,
		"assist_preset": int(assist_preset),
		"ads_toggle": ads_toggle,
		"crouch_toggle": crouch_toggle,
		"prone_toggle": prone_toggle,
		"hold_breath_toggle": hold_breath_toggle,
	}


func import_dict(d: Dictionary) -> void:
	var pid: String = str(d.get("palette_id", palette_id))
	if pid in PALETTE_ORDER:
		palette_id = pid
	ui_scale = clampf(float(d.get("ui_scale", ui_scale)), 0.80, 1.50)
	ui_text_scale = clampf(float(d.get("ui_text_scale", ui_text_scale)), 0.85, 1.35)
	reduced_motion = bool(d.get("reduced_motion", reduced_motion))
	subtitles_enabled = bool(d.get("subtitles_enabled", subtitles_enabled))
	subtitle_font_size = clampi(int(d.get("subtitle_font_size", subtitle_font_size)), 12, 32)
	subtitle_bg_opacity = clampf(float(d.get("subtitle_bg_opacity", subtitle_bg_opacity)), 0.35, 0.98)
	show_speaker_tags = bool(d.get("show_speaker_tags", show_speaker_tags))
	reduced_camera_shake = bool(d.get("reduced_camera_shake", reduced_camera_shake))
	var p_idx: int = clampi(int(d.get("assist_preset", int(assist_preset))), 0, 2)
	set_assist_preset(p_idx as AssistPreset)
	ads_toggle = bool(d.get("ads_toggle", ads_toggle))
	crouch_toggle = bool(d.get("crouch_toggle", crouch_toggle))
	prone_toggle = bool(d.get("prone_toggle", prone_toggle))
	hold_breath_toggle = bool(d.get("hold_breath_toggle", hold_breath_toggle))


func save_to_storage(storage: StorageAdapter) -> Dictionary:
	if storage == null:
		return {"ok": false}
	return storage.save_slot(SAVE_SLOT, export_dict())


func load_from_storage(storage: StorageAdapter) -> Dictionary:
	if storage == null:
		return {"ok": false, "used_defaults": true}
	var res: Dictionary = storage.load_slot(SAVE_SLOT)
	if not bool(res.get("ok", false)):
		reset_defaults()
		return {"ok": false, "used_defaults": true}
	import_dict(res["data"] as Dictionary)
	return {"ok": true, "used_defaults": false, "recovered_from_backup": res.get("recovered_from_backup", false)}
