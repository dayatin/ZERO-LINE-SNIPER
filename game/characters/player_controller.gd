class_name PlayerController
extends CharacterBody3D

## Grounded physical CharacterBody3D controller for Zero Line (Stage 1.3).
## Couples stances, overhead clearance, walk/jog/sprint/crawl speeds, stamina,
## heart rate (BPM), breath-hold stability, noise emission, and silhouette profile.

enum Stance {
	STANDING = 0,
	CROUCHING = 1,
	PRONE = 2,
}

enum TraversalState {
	NONE = 0,
	VAULTING = 1,
	MANTLING = 2,
	CLIMBING = 3,
}

const TRAVERSAL_NAMES := ["None", "Vaulting", "Mantling", "Climbing"]
const STANCE_NAMES := ["Standing", "Crouching", "Prone"]
const CAPSULE_RADIUS := 0.34
const STANCE_HEIGHTS := {
	Stance.STANDING: 1.80,
	Stance.CROUCHING: 1.22,
	Stance.PRONE: 0.50,
}
const EYE_HEIGHTS := {
	Stance.STANDING: 1.68,
	Stance.CROUCHING: 1.10,
	Stance.PRONE: 0.38,
}
const STANCE_STABILITY := {
	Stance.STANDING: 1.0,
	Stance.CROUCHING: 0.65,
	Stance.PRONE: 0.35,
}
const SILHOUETTE_PROFILE := {
	Stance.STANDING: 1.0,
	Stance.CROUCHING: 0.55,
	Stance.PRONE: 0.15,
}

const SPEED_WALK := 1.8
const SPEED_JOG := 3.6
const SPEED_SPRINT := 6.2
const SPEED_CROUCH := 2.1
const SPEED_CROUCH_SPRINT := 3.2
const SPEED_PRONE := 0.95
const JUMP_VELOCITY := 4.4
const GRAVITY := 9.80665
const BINOCULAR_ZOOM_STEPS := [6.0, 8.0, 10.0, 12.0]

@export var camera_rig_path: NodePath = NodePath("PlayerCameraRig")
@export var collider_path: NodePath = NodePath("CollisionShape3D")

var stance: Stance = Stance.STANDING
var stamina: float = 100.0
var heart_rate_bpm: float = 62.0
var noise_radius_m: float = 0.4
var current_speed_mps: float = 0.0
var is_sprinting: bool = false
var is_holding_breath: bool = false
var is_walking_slow: bool = false
var breath_exhausted: bool = false
var sway_assist_scale: float = 1.0
var breath_duration_scale: float = 1.0
var traversal_state: TraversalState = TraversalState.NONE
var active_climb_volume: ClimbableVolume = null
var nearby_climb_volume: ClimbableVolume = null
var current_lean_input: float = 0.0

var traversal_probe: TraversalProbe = TraversalProbe.new()
var interaction_scanner: InteractionScanner = InteractionScanner.new()
var weapon_controller: WeaponController = WeaponController.new()
var tactical_gear: TacticalGearController = TacticalGearController.new()
var viewmodel_rig: WeaponViewmodelRig = null
var character_rig: CharacterVisualRig = null
var motion_warper: MotionWarper = MotionWarper.new()
var optic_overlay_active: bool = false
var binoculars_active: bool = false
var binocular_zoom_idx: int = 1
var last_rangefinder_hit: Dictionary = {}
var spotted_targets: Array[Dictionary] = []

var max_health: float = 100.0
var health: float = 100.0
var is_dead: bool = false
var player_hit_zone: HitZoneTarget = null

var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _camera_rig: PlayerCameraRig
var _input_adapter: InputAdapter

var _trav_start: Vector3 = Vector3.ZERO
var _trav_apex: Vector3 = Vector3.ZERO
var _trav_target: Vector3 = Vector3.ZERO
var _trav_duration: float = 0.45
var _trav_elapsed: float = 0.0
var _footstep_phase_acc: float = 0.0


func _ready() -> void:
	floor_max_angle = deg_to_rad(45.0)
	_ensure_collider()
	if has_node(camera_rig_path):
		_camera_rig = get_node(camera_rig_path) as PlayerCameraRig
	if ServiceRegistry != null and ServiceRegistry.has_service(&"input_adapter"):
		_input_adapter = ServiceRegistry.get_service(&"input_adapter") as InputAdapter
	weapon_controller.equip_loadout(["mr762_talon", "p9c_kestrel", "s90_whisper"])
	if ServiceRegistry != null:
		ServiceRegistry.register_service(&"weapon_controller", weapon_controller)
		ServiceRegistry.register_service(&"tactical_gear", tactical_gear)
	_ensure_viewmodel_rig()
	_ensure_character_rig()
	_ensure_hit_zone()


func _exit_tree() -> void:
	if tactical_gear != null:
		tactical_gear.clear_deployed_gadgets()


func _ensure_hit_zone() -> void:
	if player_hit_zone != null:
		return
	player_hit_zone = get_node_or_null("PlayerHitZone") as HitZoneTarget
	if player_hit_zone == null:
		player_hit_zone = HitZoneTarget.new()
		player_hit_zone.name = "PlayerHitZone"
		player_hit_zone.max_health = max_health
		player_hit_zone.armor_rha_mm = 7.0
		add_child(player_hit_zone)
	if not player_hit_zone.damaged.is_connected(_on_player_hit_zone_damaged):
		player_hit_zone.damaged.connect(_on_player_hit_zone_damaged)


func _on_player_hit_zone_damaged(zone_name: String, damage: float, _armor_defeated: bool, _hp_left: float) -> void:
	apply_damage(damage * 0.28, zone_name)


func apply_damage(amount: float, zone_name: String = "TORSO") -> float:
	if is_dead or amount <= 0.0:
		return health
	health = maxf(health - amount, 0.0)
	if EventBus != null:
		EventBus.player_damaged.emit(health, max_health, amount, zone_name)
	if health <= 0.0:
		is_dead = true
		if EventBus != null:
			EventBus.player_killed.emit("kia_" + zone_name.to_lower())
	return health


func reset_vitals_and_health() -> void:
	health = max_health
	stamina = 100.0
	heart_rate_bpm = 62.0
	is_dead = false
	if player_hit_zone != null:
		player_hit_zone.health = player_hit_zone.max_health
		player_hit_zone.is_eliminated = false


func _ensure_character_rig() -> void:
	if character_rig != null:
		return
	var existing := get_node_or_null("CharacterVisualRig") as CharacterVisualRig
	if existing != null:
		character_rig = existing
	else:
		character_rig = CharacterVisualRig.new()
		character_rig.name = "CharacterVisualRig"
		character_rig.character_glb_path = "res://assets/characters/chr_operator_sniper_v1.glb"
		add_child(character_rig)
	character_rig.set_first_person_hidden(true)


func _ensure_viewmodel_rig() -> void:
	if viewmodel_rig != null or _camera_rig == null:
		return
	_camera_rig._ensure_nodes()
	if _camera_rig.camera == null:
		return
	var existing := _camera_rig.camera.get_node_or_null("WeaponViewmodelRig") as WeaponViewmodelRig
	if existing != null:
		viewmodel_rig = existing
	else:
		viewmodel_rig = WeaponViewmodelRig.new()
		viewmodel_rig.name = "WeaponViewmodelRig"
		_camera_rig.camera.add_child(viewmodel_rig)


func _ensure_collider() -> void:
	if _collider == null and has_node(collider_path):
		_collider = get_node(collider_path) as CollisionShape3D
	if _collider == null:
		_collider = CollisionShape3D.new()
		_collider.name = "CollisionShape3D"
		add_child(_collider)
	if _collider.shape is CapsuleShape3D:
		_capsule = _collider.shape as CapsuleShape3D
	else:
		_capsule = CapsuleShape3D.new()
		_collider.shape = _capsule
	_apply_stance_collider(stance)


func _apply_stance_collider(target: Stance) -> void:
	if _capsule == null or _collider == null:
		return
	var h: float = float(STANCE_HEIGHTS[target])
	_capsule.radius = CAPSULE_RADIUS
	_capsule.height = h
	_collider.position = Vector3(0.0, h * 0.5, 0.0)


func can_adopt_stance(target: Stance) -> bool:
	if int(target) >= int(stance):
		return true
	if not is_inside_tree():
		return true
	var world_3d := get_world_3d()
	if world_3d == null:
		return true
	var space_state := world_3d.direct_space_state
	if space_state == null:
		return true

	var target_h: float = float(STANCE_HEIGHTS[target])
	var current_h: float = float(STANCE_HEIGHTS[stance])
	var check_start_y: float = current_h * 0.5
	var check_end_y: float = target_h + 0.05
	var offsets := [
		Vector3.ZERO,
		Vector3(0.22, 0.0, 0.0),
		Vector3(-0.22, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.22),
		Vector3(0.0, 0.0, -0.22),
	]
	for off: Vector3 in offsets:
		var from_pt: Vector3 = global_position + Vector3(off.x, check_start_y, off.z)
		var to_pt: Vector3 = global_position + Vector3(off.x, check_end_y, off.z)
		var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
		query.exclude = [get_rid()]
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			return false
	return true


func request_stance(target: Stance) -> bool:
	if target == stance:
		return true
	if not can_adopt_stance(target):
		return false
	stance = target
	_apply_stance_collider(stance)
	if EventBus != null:
		EventBus.player_stance_changed.emit(int(stance), STANCE_NAMES[int(stance)])
	return true


func get_eye_height() -> float:
	return float(EYE_HEIGHTS[stance])


func get_sway_amplitude() -> float:
	var stance_mult: float = float(STANCE_STABILITY[stance])
	var exertion_mult: float = 1.0 + clampf((heart_rate_bpm - 62.0) / 70.0, 0.0, 1.5)
	return 0.0022 * stance_mult * exertion_mult * sway_assist_scale


func get_silhouette_factor() -> float:
	return float(SILHOUETTE_PROFILE[stance])


func _resolve_desired_stance(input: InputAdapter) -> void:
	var want_prone: bool = input.is_action_active(&"prone")
	var want_crouch: bool = input.is_action_active(&"crouch")
	if want_prone:
		request_stance(Stance.PRONE)
	elif want_crouch:
		request_stance(Stance.CROUCHING)
	else:
		if not request_stance(Stance.STANDING) and stance == Stance.PRONE:
			request_stance(Stance.CROUCHING)


func get_binocular_magnification() -> float:
	return float(BINOCULAR_ZOOM_STEPS[clampi(binocular_zoom_idx, 0, BINOCULAR_ZOOM_STEPS.size() - 1)])


func compute_binocular_fov_deg(base_fov_deg: float = 70.0) -> float:
	var mag: float = maxf(get_binocular_magnification(), 1.0)
	var half_rad: float = atan(tan(deg_to_rad(base_fov_deg * 0.5)) / mag)
	return clampf(rad_to_deg(half_rad * 2.0), 2.5, base_fov_deg)


func cycle_binocular_zoom(direction: int) -> float:
	binocular_zoom_idx = clampi(binocular_zoom_idx + signi(direction), 0, BINOCULAR_ZOOM_STEPS.size() - 1)
	if _camera_rig != null:
		_camera_rig.binoculars_fov = compute_binocular_fov_deg(_camera_rig.base_fov)
	if EventBus != null and binoculars_active:
		EventBus.binoculars_toggled.emit(true, get_binocular_magnification())
	return get_binocular_magnification()


func sample_laser_rangefinder(max_range_m: float = 2000.0) -> Dictionary:
	var fallback := {"hit": false, "distance_m": -1.0, "world_pos": Vector3.ZERO, "target_name": ""}
	if not is_inside_tree() or get_world_3d() == null or _camera_rig == null:
		last_rangefinder_hit = fallback
		return fallback
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		last_rangefinder_hit = fallback
		return fallback
	var eye_origin: Vector3 = global_position + Vector3(0.0, get_eye_height(), 0.0)
	var look_dir: Vector3 = (Basis.from_euler(Vector3(_camera_rig.pitch, _camera_rig.yaw, 0.0)) * Vector3.FORWARD).normalized()
	var query := PhysicsRayQueryParameters3D.create(eye_origin, eye_origin + look_dir * max_range_m)
	query.exclude = [get_rid()]
	var hit: Dictionary = space_state.intersect_ray(query)
	if hit.is_empty():
		last_rangefinder_hit = fallback
		return fallback
	var hit_pos: Vector3 = hit["position"]
	var dist_m: float = eye_origin.distance_to(hit_pos)
	var col: Variant = hit.get("collider", null)
	var col_name: String = "Terrain"
	if col is Node:
		var node := col as Node
		for _step: int in range(5):
			col_name = node.name
			var low := col_name.to_lower()
			if node.get_parent() is TacticalNpcAgent:
				col_name = (node.get_parent() as TacticalNpcAgent).npc_id
				break
			if node is TacticalNpcAgent:
				col_name = (node as TacticalNpcAgent).npc_id
				break
			if low != "staticbody3d" and low != "collisionbody" and low != "col" and not low.ends_with("_col") and not low.ends_with("hitzone") and node.get_parent() != null:
				break
			if node.get_parent() == null:
				break
			node = node.get_parent()
	last_rangefinder_hit = {
		"hit": true,
		"distance_m": dist_m,
		"world_pos": hit_pos,
		"target_name": col_name,
		"normal": hit.get("normal", Vector3.UP),
	}
	return last_rangefinder_hit


func spot_current_binocular_target() -> Dictionary:
	var res: Dictionary = sample_laser_rangefinder(2000.0)
	if not bool(res.get("hit", false)):
		return {}
	var t_name: String = str(res.get("target_name", "Target"))
	var dist_m: float = float(res.get("distance_m", 0.0))
	var w_pos: Vector3 = res.get("world_pos", Vector3.ZERO)
	var entry := {
		"target_name": t_name,
		"distance_m": dist_m,
		"world_pos": w_pos,
	}
	spotted_targets.append(entry)
	if spotted_targets.size() > 16:
		spotted_targets.remove_at(0)
	if EventBus != null:
		EventBus.target_spotted.emit(t_name, w_pos, dist_m)
		EventBus.spotter_callout_received.emit("RECON", dist_m, 0.0, 0.0, "Tagged %s @ %.1f m" % [t_name, dist_m])
	return entry


func is_cinematic_locked() -> bool:
	if ServiceRegistry == null:
		return false
	if ServiceRegistry.has_service(&"bullet_follow_camera"):
		var bfc := ServiceRegistry.get_service(&"bullet_follow_camera") as BulletFollowCamera
		if bfc != null and bfc.phase != BulletFollowCamera.Phase.INACTIVE:
			return true
	if ServiceRegistry.has_service(&"cutscene_director"):
		var cd := ServiceRegistry.get_service(&"cutscene_director") as CutsceneDirector
		if cd != null and cd.sequencer != null and cd.sequencer.is_playing:
			return true
	return false


func step_simulation(delta: float, input: InputAdapter) -> void:
	if input == null or is_dead or is_cinematic_locked():
		return

	if input.consume_just_pressed(&"camera_reset") and _camera_rig != null:
		weapon_controller.recoil_offset_rad = Vector2.ZERO
		_camera_rig.reset_camera()

	if input.consume_just_pressed(&"toggle_camera_view") and _camera_rig != null:
		_camera_rig.third_person_requested = not _camera_rig.third_person_requested

	var ads_active: bool = input.is_action_active(&"ads")
	if ads_active and binoculars_active:
		binoculars_active = false
		if EventBus != null:
			EventBus.binoculars_toggled.emit(false, get_binocular_magnification())
	elif input.consume_just_pressed(&"binoculars") and not ads_active:
		binoculars_active = not binoculars_active
		if EventBus != null:
			EventBus.binoculars_toggled.emit(binoculars_active, get_binocular_magnification())

	var aim_delta: Vector2 = input.consume_aim_delta(delta)
	if _camera_rig != null:
		_camera_rig.binoculars_active = binoculars_active and not ads_active
		_camera_rig.binoculars_fov = compute_binocular_fov_deg(_camera_rig.base_fov)
		var zoom_sens: float = 1.0
		if ads_active:
			zoom_sens = weapon_controller.optic_controller.get_aim_sensitivity_scale()
		elif binoculars_active:
			zoom_sens = 1.0 / sqrt(maxf(get_binocular_magnification(), 1.0))
		_camera_rig.apply_aim_delta(aim_delta * zoom_sens)

	current_lean_input = 0.0
	if traversal_state == TraversalState.NONE and stance != Stance.PRONE:
		var lean_r: float = 1.0 if input.is_action_active(&"lean_right") else 0.0
		var lean_l: float = 1.0 if input.is_action_active(&"lean_left") else 0.0
		current_lean_input = lean_r - lean_l

	# Update eye-ray world interaction scanner & handle interact trigger
	_update_interaction(input)
	_update_weapon_handling(delta, input, ads_active)

	# Active Vault / Mantle curve interpolation
	if traversal_state == TraversalState.VAULTING or traversal_state == TraversalState.MANTLING:
		_step_vault_or_mantle(delta, ads_active)
		return

	# Active Ladder / Anchor Climbing
	if traversal_state == TraversalState.CLIMBING:
		_step_climbing(delta, input, ads_active)
		return

	_resolve_desired_stance(input)

	var move_2d: Vector2 = input.get_move_vector()
	var is_moving: bool = move_2d.length() > 0.05
	var sprint_pressed: bool = input.is_action_active(&"sprint")

	is_sprinting = sprint_pressed and is_moving and not ads_active and stance != Stance.PRONE and stamina > 4.0
	if is_sprinting and stamina <= 0.5:
		is_sprinting = false

	var breath_req: bool = input.is_action_active(&"hold_breath") and ads_active
	if breath_req and not breath_exhausted and stamina > 5.0:
		is_holding_breath = true
	else:
		is_holding_breath = false
		if breath_req and stamina <= 5.0:
			breath_exhausted = true
	if stamina >= 25.0:
		breath_exhausted = false

	# Stamina & Heart-Rate physical coupling
	if is_sprinting:
		stamina = maxf(stamina - 18.0 * delta, 0.0)
	elif is_holding_breath:
		stamina = maxf(stamina - (14.0 / maxf(breath_duration_scale, 0.5)) * delta, 0.0)
	else:
		var regen: float = 18.0 if (not is_moving and stance != Stance.STANDING) else 12.0
		stamina = minf(stamina + regen * delta, 100.0)

	var target_hr: float = 62.0
	if is_sprinting:
		target_hr = 152.0
	elif is_moving:
		target_hr = 88.0 if stance == Stance.STANDING else 76.0
	elif is_holding_breath:
		target_hr = 74.0
	target_hr += (100.0 - stamina) * 0.25
	var hr_rate: float = 18.0 if target_hr > heart_rate_bpm else 8.0
	heart_rate_bpm = move_toward(heart_rate_bpm, target_hr, hr_rate * delta)

	# Determine target movement speed
	var max_speed: float = SPEED_JOG
	match stance:
		Stance.STANDING:
			if is_sprinting:
				max_speed = SPEED_SPRINT
			elif ads_active or is_walking_slow:
				max_speed = SPEED_WALK
			else:
				max_speed = SPEED_JOG
		Stance.CROUCHING:
			max_speed = SPEED_CROUCH_SPRINT if is_sprinting else SPEED_CROUCH
		Stance.PRONE:
			max_speed = SPEED_PRONE

	var yaw_rad: float = _camera_rig.yaw if _camera_rig != null else rotation.y
	var basis_yaw := Basis(Vector3.UP, yaw_rad)
	var wish_dir: Vector3 = (basis_yaw * Vector3(move_2d.x, 0.0, move_2d.y))
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()

	var target_vel_xz := wish_dir * max_speed
	var accel: float = 12.0 if is_on_floor() else 3.5
	velocity.x = move_toward(velocity.x, target_vel_xz.x, accel * maxf(max_speed, 2.0) * delta)
	velocity.z = move_toward(velocity.z, target_vel_xz.z, accel * maxf(max_speed, 2.0) * delta)

	var jump_pressed: bool = input.consume_just_pressed(&"jump_vault")
	if jump_pressed and nearby_climb_volume != null and traversal_state == TraversalState.NONE:
		enter_climb_volume(nearby_climb_volume)
		return
	if jump_pressed and _try_start_vault_or_mantle():
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif jump_pressed and stance == Stance.STANDING:
		velocity.y = JUMP_VELOCITY

	move_and_slide()
	current_speed_mps = Vector2(velocity.x, velocity.z).length()
	if current_speed_mps > 0.35 and is_on_floor() and ServiceRegistry != null and ServiceRegistry.has_service(&"forensic_trace_manager"):
		var ftm := ServiceRegistry.get_service(&"forensic_trace_manager") as ForensicTraceManager
		if ftm != null:
			_footstep_phase_acc += delta * (current_speed_mps / 0.52) * PI
			var step_yaw: float = _camera_rig.yaw if _camera_rig != null else rotation.y
			ftm.record_footstep_phase("player", global_position, step_yaw, current_speed_mps, _footstep_phase_acc, "soil")

	# Acoustic noise radius coupling (meters)
	if current_speed_mps < 0.2:
		noise_radius_m = 0.4
	elif stance == Stance.PRONE:
		noise_radius_m = 2.5
	elif stance == Stance.CROUCHING:
		noise_radius_m = 8.0 if is_sprinting else 5.0
	elif is_sprinting:
		noise_radius_m = 26.0
	elif current_speed_mps <= SPEED_WALK + 0.3:
		noise_radius_m = 7.5
	else:
		noise_radius_m = 14.0

	if _camera_rig != null:
		var sway_mult: float = weapon_controller.get_effective_sway_multiplier()
		_camera_rig.update_camera(
			delta,
			get_eye_height(),
			current_speed_mps,
			get_sway_amplitude() * sway_mult,
			is_holding_breath,
			ads_active,
			current_lean_input,
			weapon_controller.recoil_offset_rad
		)
	_update_viewmodel_rig(delta, ads_active)


func _update_viewmodel_rig(delta: float, ads_active: bool) -> void:
	if _camera_rig == null:
		return
	_ensure_viewmodel_rig()
	if viewmodel_rig == null:
		return
	viewmodel_rig.update_rig(
		delta,
		weapon_controller,
		ads_active,
		optic_overlay_active or binoculars_active,
		current_speed_mps,
		get_sway_amplitude() * weapon_controller.get_effective_sway_multiplier(),
		_camera_rig.is_first_person_active,
		_camera_rig.pip_scope_active
	)
	_ensure_character_rig()
	if character_rig != null:
		character_rig.set_first_person_hidden(_camera_rig.is_first_person_active)
		character_rig.rotation.y = _camera_rig.yaw
		var slot: WeaponController.WeaponSlotInstance = weapon_controller.get_active_slot()
		if slot != null and slot.spec != null:
			var stowed: String = "mr762_talon" if slot.spec.id == "p9c_kestrel" else "p9c_kestrel"
			character_rig.set_equipped_weapon(slot.spec.id, stowed)
		var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
		character_rig.update_locomotion(
			delta,
			int(stance),
			current_speed_mps,
			ads_active,
			traversal_state != TraversalState.NONE,
			_camera_rig.pitch,
			space_state,
			[get_rid()],
			0.0,
			is_holding_breath or is_sprinting
		)


func _update_weapon_handling(delta: float, input: InputAdapter, ads_active: bool) -> void:
	weapon_controller.step(delta)
	if weapon_controller.optic_controller != null:
		weapon_controller.optic_controller.update_eye_box(delta, current_speed_mps, weapon_controller.recoil_offset_rad.length())
	if traversal_state != TraversalState.NONE:
		return

	if is_inside_tree() and get_world_3d() != null and _camera_rig != null:
		var eye_origin: Vector3 = global_position + Vector3(0.0, get_eye_height(), 0.0)
		var look_dir: Vector3 = (Basis.from_euler(Vector3(_camera_rig.pitch, _camera_rig.yaw, 0.0)) * Vector3.FORWARD).normalized()
		weapon_controller.update_environment_contacts(
			get_world_3d().direct_space_state,
			eye_origin,
			look_dir,
			int(stance),
			[get_rid()]
		)

	var opt: OpticController = weapon_controller.optic_controller
	if binoculars_active:
		if input.consume_just_pressed(&"zoom_in"):
			cycle_binocular_zoom(1)
		if input.consume_just_pressed(&"zoom_out"):
			cycle_binocular_zoom(-1)
		if input.consume_just_pressed(&"fire"):
			spot_current_binocular_target()
		if _camera_rig != null:
			_camera_rig.binoculars_fov = compute_binocular_fov_deg(_camera_rig.base_fov)
		return

	if opt != null:
		if input.consume_just_pressed(&"zoom_in"):
			opt.cycle_zoom(1)
		if input.consume_just_pressed(&"zoom_out"):
			opt.cycle_zoom(-1)
		if input.consume_just_pressed(&"zero_up"):
			opt.cycle_zero_distance(1)
		if input.consume_just_pressed(&"zero_down"):
			opt.cycle_zero_distance(-1)
		if input.consume_just_pressed(&"windage_right"):
			opt.adjust_windage_clicks(1)
		if input.consume_just_pressed(&"windage_left"):
			opt.adjust_windage_clicks(-1)
		if input.consume_just_pressed(&"toggle_reticle_illum"):
			opt.toggle_illumination()
		if _camera_rig != null:
			_camera_rig.ads_fov = opt.compute_optical_fov_deg(_camera_rig.base_fov)

	if input.consume_just_pressed(&"select_slot_1"):
		weapon_controller.switch_slot(0)
	if input.consume_just_pressed(&"select_slot_2"):
		weapon_controller.switch_slot(1)
	if input.consume_just_pressed(&"select_slot_3"):
		weapon_controller.switch_slot(2)
	if input.consume_just_pressed(&"switch_weapon"):
		weapon_controller.switch_slot()
	if input.consume_just_pressed(&"cycle_ammo"):
		weapon_controller.cycle_ammo_type()
	if input.consume_just_pressed(&"toggle_bipod"):
		weapon_controller.toggle_bipod()
	if input.consume_just_pressed(&"toggle_suppressor"):
		weapon_controller.toggle_suppressor()
	if input.consume_just_pressed(&"reload"):
		weapon_controller.start_reload()
	if tactical_gear != null:
		if input.consume_just_pressed(&"toggle_optic_mode"):
			var prog: ProgressionManager = ServiceRegistry.get_service(&"progression_manager") as ProgressionManager if (ServiceRegistry != null and ServiceRegistry.has_service(&"progression_manager")) else null
			tactical_gear.cycle_optic_mode(prog)
		if input.consume_just_pressed(&"toggle_kestrel"):
			tactical_gear.toggle_kestrel()
		if input.consume_just_pressed(&"cycle_gadget"):
			tactical_gear.cycle_gadget()
		if input.consume_just_pressed(&"deploy_gadget"):
			var yaw_r: float = _camera_rig.yaw if _camera_rig != null else rotation.y
			var fwd_v: Vector3 = (Basis(Vector3.UP, yaw_r) * Vector3.FORWARD).normalized()
			var parent_n3d: Node3D = get_parent() as Node3D if is_inside_tree() else null
			tactical_gear.deploy_selected_gadget(global_position, fwd_v, parent_n3d)
		var g_agents: Array = []
		var g_atmo: AtmosphereController = null
		var g_ac: AcousticBallisticsController = null
		if ServiceRegistry != null:
			if ServiceRegistry.has_service(&"squad_coordinator"):
				var sq := ServiceRegistry.get_service(&"squad_coordinator") as SquadCoordinator
				if sq != null:
					g_agents = sq.get_all_agents()
			if ServiceRegistry.has_service(&"atmosphere_controller"):
				g_atmo = ServiceRegistry.get_service(&"atmosphere_controller") as AtmosphereController
			if ServiceRegistry.has_service(&"acoustic_controller"):
				g_ac = ServiceRegistry.get_service(&"acoustic_controller") as AcousticBallisticsController
		tactical_gear.step_gadgets(delta, g_agents, g_atmo, g_ac)
	if input.consume_just_pressed(&"fire"):
		# Capture pre-recoil sight line BEFORE try_fire() applies post-shot muzzle kick
		var pre_fire_recoil: Vector2 = weapon_controller.recoil_offset_rad
		var fire_res: Dictionary = weapon_controller.try_fire(int(stance))
		if fire_res.get("fired", false):
			noise_radius_m = maxf(noise_radius_m, float(fire_res.get("noise_m", 25.0)))
			_spawn_ballistic_round(pre_fire_recoil)
			if ServiceRegistry != null and ServiceRegistry.has_service(&"platform"):
				var plat := ServiceRegistry.get_service(&"platform") as PlatformAdapterBase
				if plat != null:
					plat.haptics.trigger_shot_impulse(0.70, 85)
	var _unused_ads := ads_active


func _spawn_ballistic_round(pre_fire_recoil: Vector2 = Vector2.ZERO) -> void:
	if _camera_rig == null:
		return
	var pm: ProjectileManager = null
	if ServiceRegistry != null and ServiceRegistry.has_service(&"projectile_manager"):
		pm = ServiceRegistry.get_service(&"projectile_manager") as ProjectileManager
	if pm == null:
		return

	var aim_basis: Basis = Basis.from_euler(Vector3(
		_camera_rig.pitch + pre_fire_recoil.y,
		_camera_rig.yaw + pre_fire_recoil.x,
		0.0
	))
	var forward_dir: Vector3 = (-aim_basis.z).normalized()
	var up_dir: Vector3 = aim_basis.y.normalized()
	var right_dir: Vector3 = aim_basis.x.normalized()

	var ammo: AmmoSpec = weapon_controller.get_active_ammo()
	var opt: OpticController = weapon_controller.optic_controller
	var zero_pitch: float = opt.compute_zero_pitch_rad(ammo, pm.solver) if opt != null else 0.0
	var windage_rad: float = opt.get_windage_offset_rad() if opt != null else 0.0

	var bore_dir: Vector3 = (forward_dir + up_dir * tan(zero_pitch) + right_dir * tan(windage_rad)).normalized()
	var muzzle_origin: Vector3 = global_position + Vector3(0.0, get_eye_height(), 0.0) + forward_dir * 0.45
	var slot: WeaponController.WeaponSlotInstance = weapon_controller.get_active_slot()
	var wid: String = slot.spec.id if slot != null else ""
	var is_suppressed: bool = slot.suppressor_attached if slot != null else true
	var proj := pm.spawn_projectile(muzzle_origin, bore_dir, ammo, wid, [get_rid()])
	if ServiceRegistry != null:
		if ServiceRegistry.has_service(&"impact_vfx_manager"):
			var vfx := ServiceRegistry.get_service(&"impact_vfx_manager") as ImpactVfxManager
			if vfx != null:
				vfx.spawn_muzzle_flash(muzzle_origin, bore_dir, is_suppressed)
				vfx.spawn_casing_ejection_arc(muzzle_origin - bore_dir * 0.32 + right_dir * 0.08, right_dir, up_dir, bore_dir)
		if ServiceRegistry.has_service(&"acoustic_controller"):
			var ac := ServiceRegistry.get_service(&"acoustic_controller") as AcousticBallisticsController
			if ac != null and proj != null:
				ac.queue_shot_acoustics(muzzle_origin, proj.vel, is_suppressed, wid, muzzle_origin)
		if proj != null and ServiceRegistry.has_service(&"bullet_follow_camera"):
			var bfc := ServiceRegistry.get_service(&"bullet_follow_camera") as BulletFollowCamera
			if bfc != null and bfc.phase == BulletFollowCamera.Phase.INACTIVE and bfc.cin_rig != null and is_inside_tree() and get_world_3d() != null:
				var qual: Dictionary = bfc.evaluate_shot_qualification(
					muzzle_origin,
					bore_dir,
					ammo,
					pm.solver,
					get_world_3d().direct_space_state,
					[get_rid()]
				)
				if bool(qual.get("qualifies", false)):
					bfc.begin_follow(
						proj,
						qual.get("impact_pos", muzzle_origin + bore_dir * 120.0) as Vector3,
						bfc.cin_rig,
						_camera_rig
					)


func _update_interaction(input: InputAdapter) -> void:
	if not is_inside_tree() or get_world_3d() == null or _camera_rig == null:
		return
	var space_state := get_world_3d().direct_space_state
	var eye_origin: Vector3 = global_position + Vector3(0.0, get_eye_height(), 0.0)
	var look_dir: Vector3 = (Basis.from_euler(Vector3(_camera_rig.pitch, _camera_rig.yaw, 0.0)) * Vector3.FORWARD).normalized()
	interaction_scanner.scan(space_state, eye_origin, look_dir, self, [get_rid()])
	if input.consume_just_pressed(&"interact"):
		if binoculars_active:
			spot_current_binocular_target()
		else:
			interaction_scanner.trigger_current(self)


func _try_start_vault_or_mantle() -> bool:
	if not is_inside_tree() or get_world_3d() == null or stance == Stance.PRONE:
		return false
	var yaw_rad: float = _camera_rig.yaw if _camera_rig != null else rotation.y
	var fwd: Vector3 = (Basis(Vector3.UP, yaw_rad) * Vector3.FORWARD).normalized()
	var probe: Dictionary = traversal_probe.detect_traversal(
		get_world_3d().direct_space_state,
		global_position,
		fwd,
		[get_rid()]
	)
	var act: int = int(probe.get("type", TraversalProbe.ActionType.NONE))
	if act == TraversalProbe.ActionType.NONE:
		return false
	var cost: float = float(probe.get("stamina_cost", 12.0))
	if stamina < cost:
		return false
	stamina = maxf(stamina - cost, 0.0)
	_trav_start = global_position
	_trav_apex = probe["apex"]
	_trav_target = probe["target"]
	_trav_duration = float(probe["duration_s"])
	_trav_elapsed = 0.0
	velocity = Vector3.ZERO
	motion_warper.begin_vault_warp(global_position, _trav_apex, _trav_target, yaw_rad, _trav_duration)
	traversal_state = TraversalState.VAULTING if act == TraversalProbe.ActionType.VAULT else TraversalState.MANTLING
	if EventBus != null:
		EventBus.traversal_state_changed.emit(TRAVERSAL_NAMES[int(traversal_state)])
	return true


func _step_vault_or_mantle(delta: float, ads_active: bool) -> void:
	_trav_elapsed += delta
	var warp_res: Dictionary = motion_warper.step_vault_warp(delta)
	global_position = warp_res["pos"]
	current_speed_mps = (_trav_target - _trav_start).length() / maxf(_trav_duration, 0.05)
	noise_radius_m = 10.0
	if _camera_rig != null:
		_camera_rig.update_camera(delta, get_eye_height(), 0.0, get_sway_amplitude(), false, ads_active, 0.0)
	if character_rig != null:
		character_rig.set_first_person_hidden(_camera_rig.is_first_person_active if _camera_rig != null else true)
		character_rig.rotation.y = float(warp_res["yaw_rad"])
		character_rig.update_locomotion(delta, int(stance), current_speed_mps, ads_active, true, 0.0)
	if bool(warp_res.get("done", false)):
		traversal_state = TraversalState.NONE
		if EventBus != null:
			EventBus.traversal_state_changed.emit("None")


func set_nearby_climb_volume(vol: ClimbableVolume) -> void:
	nearby_climb_volume = vol


func clear_nearby_climb_volume(vol: ClimbableVolume) -> void:
	if nearby_climb_volume == vol:
		nearby_climb_volume = null


func enter_climb_volume(vol: ClimbableVolume) -> void:
	if vol == null:
		return
	active_climb_volume = vol
	request_stance(Stance.STANDING)
	traversal_state = TraversalState.CLIMBING
	velocity = Vector3.ZERO
	if EventBus != null:
		EventBus.traversal_state_changed.emit("Climbing")


func exit_climb_volume() -> void:
	active_climb_volume = null
	if traversal_state == TraversalState.CLIMBING:
		traversal_state = TraversalState.NONE
		if EventBus != null:
			EventBus.traversal_state_changed.emit("None")


func _step_climbing(delta: float, input: InputAdapter, ads_active: bool) -> void:
	if active_climb_volume == null:
		exit_climb_volume()
		return
	var move_2d: Vector2 = input.get_move_vector()
	var climb_dir: float = -move_2d.y # Forward (W) -> +1 up, Backward (S) -> -1 down
	var spd: float = active_climb_volume.climb_speed_mps
	velocity = Vector3(0.0, climb_dir * spd, 0.0)
	var warped_xz: Vector3 = MotionWarper.compute_climb_anchor_blend(global_position, active_climb_volume.global_position, delta)
	global_position = Vector3(warped_xz.x, global_position.y + velocity.y * delta, warped_xz.z)
	current_speed_mps = absf(velocity.y)
	if character_rig != null:
		character_rig.set_first_person_hidden(_camera_rig.is_first_person_active if _camera_rig != null else true)
		character_rig.update_locomotion(delta, int(stance), current_speed_mps, ads_active, true, 0.0)
	noise_radius_m = 4.5 if current_speed_mps > 0.1 else 0.4

	if input.consume_just_pressed(&"jump_vault"):
		exit_climb_volume()
	elif global_position.y >= active_climb_volume.get_world_top_y():
		global_position = active_climb_volume.get_top_dismount_position()
		exit_climb_volume()
	elif global_position.y <= active_climb_volume.get_world_bottom_y() and climb_dir < -0.1:
		global_position.y = active_climb_volume.get_world_bottom_y()
		exit_climb_volume()

	if _camera_rig != null:
		_camera_rig.update_camera(delta, get_eye_height(), 0.0, get_sway_amplitude(), false, ads_active, 0.0)


func _physics_process(delta: float) -> void:
	if _input_adapter == null and ServiceRegistry != null and ServiceRegistry.has_service(&"input_adapter"):
		_input_adapter = ServiceRegistry.get_service(&"input_adapter") as InputAdapter
	step_simulation(delta, _input_adapter)
