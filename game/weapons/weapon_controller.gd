class_name WeaponController
extends RefCounted

## Tactical Weapon Handling State Machine (Stage 2.1).
## Manages weapon slots, chamber + magazine accounting (+1 tactical vs dry reload),
## bolt-action cycling, recoil impulse/recovery, cover/bipod bracing, and barrel clearance.

enum State {
	READY = 0,
	BOLT_CYCLING = 1,
	RELOADING_TACTICAL = 2,
	RELOADING_EMPTY = 3,
	EQUIPPING = 4,
	OBSTRUCTED = 5,
}

const STATE_NAMES := ["READY", "BOLT_CYCLING", "RELOADING_TACTICAL", "RELOADING_EMPTY", "EQUIPPING", "OBSTRUCTED"]

class WeaponSlotInstance extends RefCounted:
	var spec: WeaponSpec
	var ammo_id: String
	var optic_id: String
	var muzzle_id: String = "suppressor"
	var chambered: bool = true
	var mag_rounds: int = 0
	var reserve_rounds: int = 0
	var suppressor_attached: bool = true
	var bipod_attached: bool = true

	func _init(w_spec: WeaponSpec) -> void:
		spec = w_spec
		ammo_id = w_spec.default_ammo_id
		optic_id = w_spec.default_optic_id
		chambered = true
		mag_rounds = w_spec.magazine_capacity
		reserve_rounds = w_spec.default_reserve_rounds
		suppressor_attached = w_spec.suppressed
		if w_spec.category == "integrally_suppressed_rifle":
			muzzle_id = "integral_suppressor"
		elif w_spec.suppressed:
			muzzle_id = "suppressor"
		else:
			muzzle_id = "bare_muzzle"
		bipod_attached = w_spec.has_bipod

var database: WeaponDatabase
var optic_controller: OpticController = OpticController.new()
var slots: Array[WeaponSlotInstance] = []
var active_slot_idx: int = 0
var state: State = State.READY
var state_timer_s: float = 0.0

var is_braced: bool = false
var bipod_deployed: bool = false
var is_barrel_obstructed: bool = false
var recoil_offset_rad: Vector2 = Vector2.ZERO # (yaw_offset, pitch_offset)
var shots_fired_total: int = 0

var _rng := RandomNumberGenerator.new()


func _init(db: WeaponDatabase = null) -> void:
	_rng.seed = 20261208
	database = db if db != null else WeaponDatabase.new()
	if database.weapons.is_empty():
		database.load_all()


func equip_loadout(weapon_ids: Array[String]) -> void:
	slots.clear()
	for wid: String in weapon_ids:
		var w: WeaponSpec = database.get_weapon(wid)
		if w != null:
			slots.append(WeaponSlotInstance.new(w))
	active_slot_idx = 0
	state = State.READY
	state_timer_s = 0.0
	is_braced = false
	bipod_deployed = false
	is_barrel_obstructed = false
	_sync_optic_to_active_slot()
	_emit_ammo_signal()
	_emit_state_signal()


func get_active_slot() -> WeaponSlotInstance:
	if slots.is_empty():
		return null
	return slots[clampi(active_slot_idx, 0, slots.size() - 1)]


func get_active_ammo() -> AmmoSpec:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return null
	return database.get_ammo(slot.ammo_id)


func get_total_rounds_loaded() -> int:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return 0
	return slot.mag_rounds + (1 if slot.chambered else 0)


func replenish_all_ammo() -> int:
	var restored: int = 0
	for slot: WeaponSlotInstance in slots:
		if slot == null or slot.spec == null:
			continue
		var diff: int = maxi(0, slot.spec.default_reserve_rounds - slot.reserve_rounds)
		slot.reserve_rounds = maxi(slot.reserve_rounds, slot.spec.default_reserve_rounds)
		slot.mag_rounds = maxi(slot.mag_rounds, slot.spec.magazine_capacity)
		restored += diff
	_emit_ammo_signal()
	return restored


func get_recoil_stability_multiplier(stance_id: int) -> float:
	if is_braced:
		return 0.28
	match stance_id:
		2: # PRONE
			return 0.50
		1: # CROUCHING
			return 0.75
		_:
			return 1.0


func get_effective_sway_multiplier() -> float:
	return 0.30 if is_braced else 1.0


func can_fire() -> bool:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return false
	return state == State.READY and not is_barrel_obstructed and slot.chambered


func try_fire(stance_id: int = 0) -> Dictionary:
	var slot: WeaponSlotInstance = get_active_slot()
	if not can_fire():
		return {"fired": false, "reason": STATE_NAMES[int(state)] if state != State.READY else ("OBSTRUCTED" if is_barrel_obstructed else "EMPTY")}

	var ammo: AmmoSpec = get_active_ammo()
	slot.chambered = false
	shots_fired_total += 1

	# Calculate stance, muzzle device & ammo-adjusted recoil kick (radians)
	var stab_mult: float = get_recoil_stability_multiplier(stance_id)
	var supp_rec: float = 1.0
	if slot.muzzle_id == "muzzle_brake":
		supp_rec = 0.72
	elif slot.spec.suppressed and not slot.suppressor_attached:
		supp_rec = 1.12
	var ammo_rec: float = ammo.recoil_multiplier if ammo != null else 1.0
	var pitch_kick_rad: float = deg_to_rad(slot.spec.recoil_pitch_deg * stab_mult * ammo_rec * supp_rec)
	var yaw_kick_rad: float = deg_to_rad(slot.spec.recoil_yaw_deg * stab_mult * ammo_rec * supp_rec) * _rng.randf_range(-1.0, 1.0)
	recoil_offset_rad += Vector2(yaw_kick_rad, pitch_kick_rad)

	# Cycle bolt / semi-auto slide if rounds remain in magazine
	if slot.mag_rounds > 0:
		state = State.BOLT_CYCLING
		state_timer_s = slot.spec.bolt_cycle_time_s
	else:
		state = State.READY

	_emit_ammo_signal()
	_emit_state_signal()
	if EventBus != null:
		EventBus.weapon_fired.emit(slot.spec.id, slot.ammo_id, shots_fired_total)

	var supp_noise_mult: float = 1.0
	if slot.muzzle_id == "muzzle_brake":
		supp_noise_mult = 2.40
	elif slot.spec.suppressed and not slot.suppressor_attached:
		supp_noise_mult = 2.25
	return {
		"fired": true,
		"weapon_id": slot.spec.id,
		"ammo_id": slot.ammo_id,
		"muzzle_id": slot.muzzle_id,
		"suppressed": slot.suppressor_attached,
		"recoil_kick_rad": Vector2(yaw_kick_rad, pitch_kick_rad),
		"muzzle_velocity_mps": ammo.muzzle_velocity_mps if ammo != null else 860.0,
		"noise_m": slot.spec.base_noise_m * (ammo.noise_multiplier if ammo != null else 1.0) * supp_noise_mult,
	}


func start_reload() -> bool:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return false
	if state == State.RELOADING_TACTICAL or state == State.RELOADING_EMPTY or state == State.EQUIPPING:
		return false
	if slot.reserve_rounds <= 0:
		return false
	var max_total: int = slot.spec.magazine_capacity + (1 if slot.chambered else 0)
	if get_total_rounds_loaded() >= max_total:
		return false

	if slot.chambered:
		state = State.RELOADING_TACTICAL
		state_timer_s = slot.spec.reload_tactical_s
	else:
		state = State.RELOADING_EMPTY
		state_timer_s = slot.spec.reload_empty_s
	_emit_state_signal()
	return true


func _finish_reload() -> void:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return
	if state == State.RELOADING_TACTICAL:
		# +1 round stays in chamber; top up detachable magazine
		var needed: int = maxi(slot.spec.magazine_capacity - slot.mag_rounds, 0)
		var take: int = mini(needed, slot.reserve_rounds)
		slot.mag_rounds += take
		slot.reserve_rounds -= take
	elif state == State.RELOADING_EMPTY:
		# Fill magazine and rack one round into the chamber
		var needed: int = maxi(slot.spec.magazine_capacity - slot.mag_rounds, 0)
		var take: int = mini(needed, slot.reserve_rounds)
		slot.mag_rounds += take
		slot.reserve_rounds -= take
		if slot.mag_rounds > 0:
			slot.mag_rounds -= 1
			slot.chambered = true
	state = State.READY
	state_timer_s = 0.0
	_emit_ammo_signal()
	_emit_state_signal()


func switch_slot(target_idx: int = -1) -> bool:
	if slots.size() < 2:
		return false
	var next_idx: int = (active_slot_idx + 1) % slots.size() if target_idx < 0 else clampi(target_idx, 0, slots.size() - 1)
	if next_idx == active_slot_idx:
		return false
	active_slot_idx = next_idx
	var slot: WeaponSlotInstance = get_active_slot()
	# Cancel active reload cleanly without losing reserve ammo
	state = State.EQUIPPING
	state_timer_s = slot.spec.equip_time_s
	bipod_deployed = false
	is_braced = false
	_sync_optic_to_active_slot()
	_emit_ammo_signal()
	_emit_state_signal()
	return true


func _sync_optic_to_active_slot() -> void:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null or database == null:
		return
	var oid: String = slot.optic_id if not slot.optic_id.is_empty() else slot.spec.default_optic_id
	var opt: OpticSpec = database.get_optic(oid)
	if opt != null:
		optic_controller.equip_optic(opt)


func apply_armory_configuration(
	p_ammo_id: String,
	p_optic_id: String,
	p_muzzle_id: String = "suppressor",
	p_bipod_enabled: bool = true,
	slot_idx: int = 0
) -> Dictionary:
	if slots.is_empty():
		return {"ok": false, "reason": "no_slots"}
	var s_i: int = clampi(slot_idx, 0, slots.size() - 1)
	var slot: WeaponSlotInstance = slots[s_i]
	if slot == null or slot.spec == null:
		return {"ok": false, "reason": "invalid_slot"}
	if not p_ammo_id.is_empty() and p_ammo_id in slot.spec.supported_ammo_ids:
		slot.ammo_id = p_ammo_id
	if not p_optic_id.is_empty() and database.get_optic(p_optic_id) != null:
		slot.optic_id = p_optic_id
	if slot.spec.category == "integrally_suppressed_rifle":
		slot.muzzle_id = "integral_suppressor"
		slot.suppressor_attached = true
	else:
		var clean_m: String = p_muzzle_id.strip_edges().to_lower()
		if clean_m == "muzzle_brake":
			slot.muzzle_id = "muzzle_brake"
			slot.suppressor_attached = false
		elif clean_m == "bare_muzzle":
			slot.muzzle_id = "bare_muzzle"
			slot.suppressor_attached = false
		else:
			slot.muzzle_id = "suppressor" if slot.spec.suppressed else "bare_muzzle"
			slot.suppressor_attached = slot.spec.suppressed
	slot.bipod_attached = slot.spec.has_bipod and p_bipod_enabled
	if not slot.bipod_attached:
		bipod_deployed = false
	if s_i == active_slot_idx:
		_sync_optic_to_active_slot()
		_emit_ammo_signal()
		_emit_state_signal()
	return {
		"ok": true,
		"ammo_id": slot.ammo_id,
		"optic_id": slot.optic_id,
		"muzzle_id": slot.muzzle_id,
		"suppressor_attached": slot.suppressor_attached,
		"bipod_attached": slot.bipod_attached,
	}


func cycle_ammo_type() -> bool:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null or slot.spec.supported_ammo_ids.size() <= 1:
		return false
	var idx: int = slot.spec.supported_ammo_ids.find(slot.ammo_id)
	var next_idx: int = (idx + 1) % slot.spec.supported_ammo_ids.size()
	slot.ammo_id = slot.spec.supported_ammo_ids[next_idx]
	_emit_ammo_signal()
	return true


func toggle_bipod() -> bool:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null or not slot.bipod_attached:
		bipod_deployed = false
		return false
	bipod_deployed = not bipod_deployed
	_emit_state_signal()
	return true


func toggle_suppressor() -> bool:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null or slot.spec == null or not slot.spec.suppressed:
		return false
	if slot.spec.category == "integrally_suppressed_rifle":
		return false
	slot.suppressor_attached = not slot.suppressor_attached
	slot.muzzle_id = "suppressor" if slot.suppressor_attached else "bare_muzzle"
	_emit_state_signal()
	return true


func update_environment_contacts(
	space_state: PhysicsDirectSpaceState3D,
	eye_world: Vector3,
	look_dir: Vector3,
	stance_id: int,
	exclude_rids: Array[RID] = []
) -> void:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return

	# 1. Barrel wall-clearance probe
	var obstructed_now: bool = false
	if space_state != null and look_dir.length_squared() > 0.001:
		var clearance_dist: float = clampf(slot.spec.barrel_length_m * 0.65, 0.25, 0.82)
		var q := PhysicsRayQueryParameters3D.create(eye_world, eye_world + look_dir.normalized() * clearance_dist)
		q.exclude = exclude_rids
		if not space_state.intersect_ray(q).is_empty():
			obstructed_now = true

	if obstructed_now != is_barrel_obstructed:
		is_barrel_obstructed = obstructed_now
		if is_barrel_obstructed and state == State.READY:
			state = State.OBSTRUCTED
			_emit_state_signal()
		elif not is_barrel_obstructed and state == State.OBSTRUCTED:
			state = State.READY
			_emit_state_signal()

	# 2. Cover / Bipod bracing check (prone with bipod OR waist-high cover rest ahead)
	var braced_now: bool = false
	if slot.bipod_attached and not is_barrel_obstructed:
		if stance_id == 2: # PRONE
			braced_now = true
		elif space_state != null and look_dir.length_squared() > 0.001:
			var flat_fwd := Vector3(look_dir.x, 0.0, look_dir.z).normalized()
			if flat_fwd.length_squared() > 0.01:
				var foot_y: float = eye_world.y - (1.68 if stance_id == 0 else 1.10)
				var cover_from := Vector3(eye_world.x, foot_y + 0.78, eye_world.z)
				var cover_q := PhysicsRayQueryParameters3D.create(cover_from, cover_from + flat_fwd * 1.05)
				cover_q.exclude = exclude_rids
				if not space_state.intersect_ray(cover_q).is_empty():
					braced_now = true

	if braced_now != is_braced:
		is_braced = braced_now
		if EventBus != null:
			EventBus.weapon_braced_changed.emit(is_braced)


func step(delta: float) -> void:
	var slot: WeaponSlotInstance = get_active_slot()
	if slot == null:
		return

	# Smoothly recover recoil offset back toward zero
	recoil_offset_rad = recoil_offset_rad.move_toward(Vector2.ZERO, slot.spec.recoil_recovery_rate * deg_to_rad(1.0) * delta)

	if state == State.READY or state == State.OBSTRUCTED:
		return

	state_timer_s -= delta
	if state_timer_s <= 0.0:
		match state:
			State.BOLT_CYCLING:
				if slot.mag_rounds > 0:
					slot.mag_rounds -= 1
					slot.chambered = true
				state = State.OBSTRUCTED if is_barrel_obstructed else State.READY
				state_timer_s = 0.0
				_emit_ammo_signal()
				_emit_state_signal()
			State.RELOADING_TACTICAL, State.RELOADING_EMPTY:
				_finish_reload()
			State.EQUIPPING:
				state = State.OBSTRUCTED if is_barrel_obstructed else State.READY
				state_timer_s = 0.0
				_emit_state_signal()


func _emit_ammo_signal() -> void:
	var slot: WeaponSlotInstance = get_active_slot()
	if EventBus != null and slot != null:
		EventBus.ammo_changed.emit(slot.spec.id, slot.chambered, slot.mag_rounds, slot.reserve_rounds, slot.ammo_id)


func _emit_state_signal() -> void:
	if EventBus != null:
		EventBus.weapon_state_changed.emit(STATE_NAMES[int(state)])
