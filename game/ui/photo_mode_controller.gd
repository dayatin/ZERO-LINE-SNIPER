class_name PhotoModeController
extends Control

## Bounded Free-Camera Tactical Photo Mode with Composition Grid & Optics Controls (Stage 8.5).
## Supports <= 28m operator tether radius, PhysicsServer3D wall/terrain collision guard,
## FOV (20-85 deg), Dutch roll (±20 deg), aperture bokeh DOF, clean HUD suppression & PlayerCameraRig restore.

const MAX_TETHER_RADIUS_M := 28.0
const FOV_MIN_DEG := 20.0
const FOV_MAX_DEG := 85.0
const MAX_ROLL_DEG := 20.0

var active: bool = false
var grid_visible: bool = true
var fov_deg: float = 50.0
var roll_deg: float = 0.0
var dof_enabled: bool = true
var dof_focus_m: float = 12.0

var anchor_pos: Vector3 = Vector3.ZERO
var camera_pos: Vector3 = Vector3.ZERO
var yaw_rad: float = 0.0
var pitch_rad: float = -0.15

var camera: Camera3D = null
var cam_attributes: CameraAttributesPractical = null
var _player_rig: PlayerCameraRig = null
var _hud: TacticalHudController = null

var _controls_panel: PanelContainer
var _info_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _exit_tree() -> void:
	if active:
		exit_photo_mode()


func enter_photo_mode(
	p_player_rig: PlayerCameraRig,
	p_hud: TacticalHudController = null,
	p_anchor: Vector3 = Vector3.ZERO
) -> bool:
	_ensure_camera()
	_player_rig = p_player_rig
	_hud = p_hud
	anchor_pos = p_player_rig.global_position if is_instance_valid(p_player_rig) else p_anchor
	camera_pos = anchor_pos + Vector3(1.8, 0.9, 2.6)
	yaw_rad = 0.35
	pitch_rad = -0.12
	fov_deg = 50.0
	roll_deg = 0.0

	if is_instance_valid(_player_rig) and is_instance_valid(_player_rig.camera):
		_player_rig.camera.current = false
	camera.current = true
	if _hud != null:
		_hud.set_cutscene_hidden(true)

	active = true
	visible = true
	_sync_camera_transform()
	_refresh_info()
	queue_redraw()
	return true


func exit_photo_mode() -> void:
	active = false
	visible = false
	if is_instance_valid(camera):
		camera.current = false
	if is_instance_valid(_player_rig) and is_instance_valid(_player_rig.camera):
		_player_rig.camera.current = true
	if _hud != null:
		_hud.set_cutscene_hidden(false)


func toggle_photo_mode(p_player_rig: PlayerCameraRig, p_hud: TacticalHudController = null, p_anchor: Vector3 = Vector3.ZERO) -> bool:
	if active:
		exit_photo_mode()
		return false
	enter_photo_mode(p_player_rig, p_hud, p_anchor)
	return true


func move_freecam(delta_world: Vector3, space_state: PhysicsDirectSpaceState3D = null) -> Vector3:
	var candidate: Vector3 = camera_pos + delta_world
	var offset: Vector3 = candidate - anchor_pos
	if offset.length() > MAX_TETHER_RADIUS_M:
		candidate = anchor_pos + offset.normalized() * MAX_TETHER_RADIUS_M
	if candidate.y < anchor_pos.y - 4.0:
		candidate.y = anchor_pos.y - 4.0

	if space_state != null:
		var q := PhysicsRayQueryParameters3D.create(camera_pos, candidate)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit.get("position", candidate)
			var nrm: Vector3 = hit.get("normal", Vector3.UP)
			candidate = hp + nrm * 0.25

	camera_pos = candidate
	_sync_camera_transform()
	_refresh_info()
	return camera_pos


func set_lens_controls(p_fov_deg: float, p_roll_deg: float, p_dof_enabled: bool, p_focus_m: float = 12.0) -> void:
	fov_deg = clampf(p_fov_deg, FOV_MIN_DEG, FOV_MAX_DEG)
	roll_deg = clampf(p_roll_deg, -MAX_ROLL_DEG, MAX_ROLL_DEG)
	dof_enabled = p_dof_enabled
	dof_focus_m = clampf(p_focus_m, 1.5, 500.0)
	_sync_camera_transform()
	_refresh_info()


func toggle_grid() -> bool:
	grid_visible = not grid_visible
	queue_redraw()
	return grid_visible


func _ensure_camera() -> void:
	if camera == null:
		camera = get_node_or_null("PhotoCamera3D") as Camera3D
		if camera == null:
			camera = Camera3D.new()
			camera.name = "PhotoCamera3D"
			add_child(camera)
		camera.near = 0.05
		camera.far = 2000.0
	if cam_attributes == null:
		cam_attributes = CameraAttributesPractical.new()
		camera.attributes = cam_attributes


func _sync_camera_transform() -> void:
	_ensure_camera()
	camera.fov = fov_deg
	var b := Basis.from_euler(Vector3(pitch_rad, yaw_rad, deg_to_rad(roll_deg)), EULER_ORDER_YXZ)
	var xf := Transform3D(b, camera_pos)
	if camera.is_inside_tree():
		camera.global_transform = xf
	else:
		camera.transform = xf
	if cam_attributes != null:
		cam_attributes.dof_blur_far_enabled = dof_enabled
		cam_attributes.dof_blur_far_distance = dof_focus_m
		cam_attributes.dof_blur_amount = 0.08 if dof_enabled else 0.0


func _build_ui() -> void:
	if _controls_panel != null:
		return
	_controls_panel = PanelContainer.new()
	_controls_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_controls_panel.position = Vector2(20.0, 20.0)
	add_child(_controls_panel)

	var vb := VBoxContainer.new()
	_controls_panel.add_child(vb)

	_info_label = Label.new()
	_info_label.text = "PHOTO MODE (P)"
	vb.add_child(_info_label)

	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_mk_btn(hb, "FOV-", func() -> void: set_lens_controls(fov_deg - 8.0, roll_deg, dof_enabled, dof_focus_m))
	_mk_btn(hb, "FOV+", func() -> void: set_lens_controls(fov_deg + 8.0, roll_deg, dof_enabled, dof_focus_m))
	_mk_btn(hb, "Roll+", func() -> void: set_lens_controls(fov_deg, 0.0 if roll_deg >= 12.0 else roll_deg + 6.0, dof_enabled, dof_focus_m))
	_mk_btn(hb, "DOF", func() -> void: set_lens_controls(fov_deg, roll_deg, not dof_enabled, dof_focus_m))
	_mk_btn(hb, "Grid", func() -> void: toggle_grid())
	_mk_btn(hb, "Exit", func() -> void: exit_photo_mode())


func _mk_btn(parent: Container, txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	parent.add_child(b)


func _refresh_info() -> void:
	if _info_label == null:
		return
	var dist: float = camera_pos.distance_to(anchor_pos)
	_info_label.text = "PHOTO MODE | FOV %.0f° | Roll %+.0f° | DOF %s | Tether %.1f/%.0fm" % [
		fov_deg, roll_deg, "ON" if dof_enabled else "OFF", dist, MAX_TETHER_RADIUS_M
	]


func _draw() -> void:
	if not active or not grid_visible:
		return
	var sz: Vector2 = Vector2(1280.0, 720.0) if DisplayServer.get_name() == "headless" else get_viewport_rect().size
	var col := Color(0.95, 0.98, 1.0, 0.28)
	draw_line(Vector2(sz.x / 3.0, 0.0), Vector2(sz.x / 3.0, sz.y), col, 1.0)
	draw_line(Vector2(sz.x * 2.0 / 3.0, 0.0), Vector2(sz.x * 2.0 / 3.0, sz.y), col, 1.0)
	draw_line(Vector2(0.0, sz.y / 3.0), Vector2(sz.x, sz.y / 3.0), col, 1.0)
	draw_line(Vector2(0.0, sz.y * 2.0 / 3.0), Vector2(sz.x, sz.y * 2.0 / 3.0), col, 1.0)
