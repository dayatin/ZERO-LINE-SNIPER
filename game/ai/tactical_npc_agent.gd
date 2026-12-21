class_name TacticalNpcAgent
extends Node3D

## Runnable Tactical AI Actor Coupling Visual Rig, Perception, Cognitive FSM,
## Navigation Path Following & Cover Reservation (Stage 5.3).

@export var npc_id: String = "rifleman_1"
@export var character_glb_path: String = "res://assets/characters/chr_enemy_rifleman_v1.glb"
@export var equipped_weapon_id: String = "mr762_talon"

var numeric_id: int = 1
var visual_rig: CharacterVisualRig = null
var vision: VisionPerceptionSensor = VisionPerceptionSensor.new()
var acoustics: AcousticPerceptionSensor = AcousticPerceptionSensor.new()
var memory: AiMemoryBlackboard = AiMemoryBlackboard.new()
var fsm: AiCognitiveStateMachine = AiCognitiveStateMachine.new()
var behavior_tree: AiBehaviorTree = null
var bt_context: Dictionary = {}
var bt_role_name: String = ""
var current_bt_intent: String = "PATROL_ROUTINE"

var nav_manager: TacticalNavManager = null
var cover_graph: TacticalCoverGraph = null
var terrain_chunk: TerrainChunkBuilder = null
var atmosphere: AtmosphereController = null

var patrol_waypoints: Array[Vector3] = []
var home_position: Vector3 = Vector3.ZERO
var current_move_target: Vector3 = Vector3.ZERO
var has_move_target: bool = false
var current_speed_mps: float = 0.0
var tactical_order: String = "PATROL"
var tactical_goal_pos: Vector3 = Vector3.ZERO
var has_tactical_goal: bool = false
var counter_sniper: CounterSniperController = CounterSniperController.new()
var combat_pm: ProjectileManager = null
var combat_ammo: AmmoSpec = null
var is_counter_sniper_role: bool = false
var squad_coordinator: SquadCoordinator = null
var forensic_sensor: ForensicDiscoverySensor = ForensicDiscoverySensor.new()
var forensic_traces: ForensicTraceManager = null
var schedule_mode: String = "day_patrol"
var shelter_position: Vector3 = Vector3.ZERO
var has_shelter_position: bool = false
var acuity_scale: float = 1.0
var damage_scale: float = 1.0

var _patrol_idx: int = 0
var _path_points: PackedVector3Array = PackedVector3Array()
var _path_cursor: int = 0
var _path_target_pos: Vector3 = Vector3.ZERO
var _reserved_cover: TacticalCoverGraph.CoverNode = null
var _scan_phase: float = 0.0
var _elimination_reported: bool = false


func _ready() -> void:
	fsm.npc_id = npc_id
	home_position = position
	_ensure_rig()


func _exit_tree() -> void:
	if cover_graph != null:
		cover_graph.release_npc_reservations(numeric_id)
	_reserved_cover = null


func _ensure_rig() -> void:
	if visual_rig != null:
		return
	if is_counter_sniper_role and character_glb_path == "res://assets/characters/chr_enemy_rifleman_v1.glb":
		character_glb_path = CharacterVisualRig.CHARACTER_PATHS["counter_sniper"]
	visual_rig = CharacterVisualRig.new()
	visual_rig.name = "NpcVisualRig"
	visual_rig.character_glb_path = character_glb_path
	visual_rig.enable_hit_zones = true
	add_child(visual_rig)
	visual_rig.set_equipped_weapon(equipped_weapon_id, "")
	if visual_rig.chest_hit_zone != null and not visual_rig.chest_hit_zone.damaged.is_connected(_on_hit_zone_damaged):
		visual_rig.chest_hit_zone.damaged.connect(_on_hit_zone_damaged)
	if visual_rig.head_hit_zone != null and not visual_rig.head_hit_zone.damaged.is_connected(_on_hit_zone_damaged):
		visual_rig.head_hit_zone.damaged.connect(_on_hit_zone_damaged)


func bind_world(
	p_nav: TacticalNavManager,
	p_cover: TacticalCoverGraph,
	p_terrain: TerrainChunkBuilder,
	p_atmo: AtmosphereController = null,
	p_traces: ForensicTraceManager = null
) -> void:
	nav_manager = p_nav
	cover_graph = p_cover
	terrain_chunk = p_terrain
	atmosphere = p_atmo
	forensic_traces = p_traces


func receive_acoustic_stimulus(
	origin: Vector3,
	kind: String,
	weapon_id: String = "",
	ammo: AmmoSpec = null,
	suppressed_override: int = -1
) -> void:
	var mask: float = atmosphere.acoustic_masking_factor if atmosphere != null else 1.0
	if kind == "gunshot":
		acoustics.queue_gunshot(origin, weapon_id, ammo, global_position if is_inside_tree() else position, mask, npc_id, suppressed_override, acuity_scale)
	elif kind == "wildlife_alarm":
		acoustics.queue_wildlife_alarm(origin, global_position if is_inside_tree() else position, mask, npc_id)
	elif kind == "decoy_lure":
		acoustics.queue_decoy_lure(origin, global_position if is_inside_tree() else position, mask, npc_id)
	elif kind == "tripwire_blast":
		acoustics.queue_tripwire_blast(origin, global_position if is_inside_tree() else position, mask, npc_id)
	elif kind == "footstep":
		acoustics.queue_footstep(origin, 14.0, global_position if is_inside_tree() else position, mask, npc_id)


func step_agent(
	delta_s: float,
	player_node: PlayerController = null,
	foliage: FoliageField = null
) -> void:
	_ensure_rig()
	var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
	if visual_rig.damage_reactor.is_dead:
		if cover_graph != null and _reserved_cover != null:
			cover_graph.release_npc_reservations(numeric_id)
			_reserved_cover = null
		visual_rig.update_locomotion(delta_s, 0, 0.0, false, false, 0.0, sp, [])
		return

	# 1. Step sensory memory decay & pending 343 m/s acoustic events
	memory.step_decay(delta_s)
	var arrived_sounds: Array[Dictionary] = acoustics.step_acoustics(delta_s)
	for ev: Dictionary in arrived_sounds:
		memory.record_acoustic_stimulus(ev)

	# 2. Step visual perception against player if provided
	var npc_eye: Vector3 = (global_position if is_inside_tree() else position) + Vector3(0.0, 1.62, 0.0)
	var fwd: Vector3 = -global_transform.basis.z if is_inside_tree() else Vector3(0.0, 0.0, -1.0)
	var exclude_rids: Array[RID] = []
	if visual_rig.head_hit_zone != null and visual_rig.head_hit_zone.get_child_count() > 0:
		var hb: CollisionObject3D = visual_rig.head_hit_zone.get_child(0) as CollisionObject3D
		if hb != null:
			exclude_rids.append(hb.get_rid())
	if visual_rig.chest_hit_zone != null and visual_rig.chest_hit_zone.get_child_count() > 0:
		var cb: CollisionObject3D = visual_rig.chest_hit_zone.get_child(0) as CollisionObject3D
		if cb != null:
			exclude_rids.append(cb.get_rid())

	if player_node != null:
		var p_pos: Vector3 = player_node.global_position if player_node.is_inside_tree() else player_node.position
		var eye_h: float = float(PlayerController.EYE_HEIGHTS.get(player_node.stance, 1.68))
		var foliage_cov: float = StealthCamouflageEvaluator.measure_foliage_concealment(p_pos, foliage, player_node.stance)
		var w_vis: float = atmosphere.visibility_factor if atmosphere != null else 1.0
		var w_glint: float = atmosphere.solar_glint_multiplier if atmosphere != null else 1.0
		var glint_val: float = 0.0
		if player_node._camera_rig != null and player_node.weapon_controller != null and player_node.weapon_controller.optic_controller != null:
			var aim_dir: Vector3 = -player_node._camera_rig.global_transform.basis.z if player_node._camera_rig.is_inside_tree() else Vector3.FORWARD
			glint_val = player_node.weapon_controller.optic_controller.get_glint_intensity(aim_dir, (npc_eye - p_pos).normalized(), player_node.optic_overlay_active)
		var camo_id: String = player_node.tactical_gear.equipped_ghillie_id if player_node.tactical_gear != null else "boreal_ghillie"
		var biome_id: String = terrain_chunk.biome_id if terrain_chunk != null else (player_node.tactical_gear.current_biome_id if player_node.tactical_gear != null else "boreal_alpine")
		var therm_supp: float = player_node.tactical_gear.get_thermal_suppression() if player_node.tactical_gear != null else 0.0
		var vis_info: Dictionary = StealthCamouflageEvaluator.evaluate_visibility(
			player_node.stance, player_node.current_speed_mps, camo_id, biome_id,
			foliage_cov, w_vis, glint_val, w_glint, therm_supp
		)
		var smoke_vols: Array[Dictionary] = []
		if squad_coordinator != null:
			smoke_vols = squad_coordinator.get_smoke_volumes()
		var vres: Dictionary = vision.step_vision(npc_eye, fwd, p_pos + Vector3(0.0, eye_h, 0.0), vis_info, delta_s * acuity_scale, sp, exclude_rids, npc_id, smoke_vols)
		if bool(vres["has_los"]) and float(vres["awareness"]) >= 0.30:
			memory.record_visual_contact(p_pos, float(vres["awareness"]), bool(vres["glint_spotted"]))

	counter_sniper.step(delta_s)

	# 2b. Scan nearby forensic traces (footprints/casings/scars) and downed squadmates
	var w_vis_scan: float = atmosphere.visibility_factor if atmosphere != null else 1.0
	var peers: Array[TacticalNpcAgent] = []
	if squad_coordinator != null:
		peers = squad_coordinator.get_all_agents()
	if forensic_traces != null or not peers.is_empty():
		var f_list: Array[Dictionary] = forensic_sensor.scan_environment(
			position, npc_eye, forensic_traces, peers, self, w_vis_scan, sp, exclude_rids
		)
		for f_item: Dictionary in f_list:
			var kind: String = str(f_item.get("clue_kind", ""))
			if kind == "downed_ally":
				memory.record_body_discovered(str(f_item.get("ally_id", "")), f_item["world_pos"], float(f_item.get("morale_hit", 0.32)))
				if EventBus != null:
					EventBus.ai_morale_changed.emit(npc_id, memory.morale, fsm.get_state_name(), "downed_ally_discovered")
			else:
				memory.record_forensic_trace(f_item)
			if squad_coordinator != null:
				squad_coordinator.relay_forensic_discovery(self, kind, f_item["world_pos"], f_item["inferred_target"])

	# 2c. Step gradual morale stabilization / officer rallying when out of immediate fire
	var has_rally: bool = squad_coordinator != null and squad_coordinator.has_intact_leadership(self)
	var in_danger: bool = vision.has_line_of_sight and vision.awareness >= 0.45
	memory.step_morale_recovery(delta_s, has_rally, in_danger)

	# 3. Evaluate Cognitive FSM state
	var prev_state: AiCognitiveStateMachine.State = fsm.current_state
	var st: AiCognitiveStateMachine.State = fsm.evaluate_transitions(delta_s, memory, vision.awareness, vision.has_line_of_sight)
	if st != prev_state:
		_on_state_entered(st)

	# 3b. Evaluate role-specific Behavior Tree (Subphase P28.2)
	if behavior_tree == null:
		var resolved_role: String = bt_role_name if not bt_role_name.is_empty() else ("COUNTER_SNIPER" if is_counter_sniper_role else "PATROL_RIFLEMAN")
		behavior_tree = TacticalDecisionTreeFactory.build_for_role(resolved_role)
	bt_context["memory"] = memory
	bt_context["fsm"] = fsm
	bt_context["tactical_order"] = tactical_order
	bt_context["radio_intact"] = squad_coordinator.is_radio_network_active() if squad_coordinator != null else true
	behavior_tree.step(bt_context, delta_s)
	current_bt_intent = str(bt_context.get("intent", "PATROL_ROUTINE"))

	# 4. Select state-appropriate target & speed
	var stance_id: int = PlayerController.Stance.STANDING
	var move_speed: float = 0.0
	var ads_pose: bool = false
	var scan_yaw_offset: float = 0.0

	match st:
		AiCognitiveStateMachine.State.UNAWARE:
			if schedule_mode == "shelter_storm" and has_shelter_position:
				if position.distance_to(shelter_position) > 1.8:
					set_move_target(shelter_position)
					move_speed = 1.95
				else:
					has_move_target = false
					move_speed = 0.0
					_scan_phase += delta_s * 0.9
					scan_yaw_offset = sin(_scan_phase) * 0.25
			elif not patrol_waypoints.is_empty():
				var wp: Vector3 = patrol_waypoints[_patrol_idx % patrol_waypoints.size()]
				if position.distance_to(wp) < 1.2:
					_patrol_idx = (_patrol_idx + 1) % patrol_waypoints.size()
					wp = patrol_waypoints[_patrol_idx]
				set_move_target(wp)
				move_speed = 1.15 if schedule_mode == "night_watch" else 1.45
				if schedule_mode == "night_watch":
					_scan_phase += delta_s * 1.2
					scan_yaw_offset = sin(_scan_phase) * 0.30
		AiCognitiveStateMachine.State.CURIOUS:
			has_move_target = false
			move_speed = 0.0
			_scan_phase += delta_s * 1.4
			scan_yaw_offset = sin(_scan_phase) * 0.35
			if memory.has_investigate_target:
				_turn_toward(memory.investigate_target, delta_s * 3.5)
		AiCognitiveStateMachine.State.INVESTIGATING, AiCognitiveStateMachine.State.ALERTED_SEARCHING:
			if memory.has_investigate_target:
				set_move_target(memory.investigate_target)
				move_speed = 2.6 if st == AiCognitiveStateMachine.State.INVESTIGATING else 3.4
				ads_pose = true
				_scan_phase += delta_s * 2.1
				scan_yaw_offset = sin(_scan_phase) * 0.45
		AiCognitiveStateMachine.State.SUPPRESSED:
			stance_id = PlayerController.Stance.CROUCHING
			ads_pose = true
			if _reserved_cover != null:
				set_move_target(_reserved_cover.world_pos)
				move_speed = 3.2 if position.distance_to(_reserved_cover.world_pos) > 0.8 else 0.0
			else:
				move_speed = 0.0
		AiCognitiveStateMachine.State.COMBAT:
			ads_pose = true
			if has_tactical_goal and tactical_order == "FLANK":
				set_move_target(tactical_goal_pos)
				move_speed = 4.6 if position.distance_to(tactical_goal_pos) > 1.4 else 0.0
				if move_speed <= 0.01 and memory.has_known_player_pos:
					_turn_toward(memory.last_known_player_pos, delta_s * 5.0)
			elif _reserved_cover != null and position.distance_to(_reserved_cover.world_pos) > 0.9:
				set_move_target(_reserved_cover.world_pos)
				move_speed = 4.2
			else:
				has_move_target = false
				move_speed = 0.0
				if memory.has_known_player_pos:
					_turn_toward(memory.last_known_player_pos, delta_s * 6.0)
			if is_counter_sniper_role and memory.has_known_player_pos:
				_turn_toward(memory.last_known_player_pos, delta_s * 6.0)
			if combat_pm != null and player_node != null and not player_node.is_dead:
				var can_engage: bool = vision.has_line_of_sight or acoustics.current_bearing_cone_deg <= 18.0 or (is_counter_sniper_role and memory.has_known_player_pos and memory.suspicion >= 0.95)
				if can_engage and counter_sniper.can_fire():
					var p_wpos: Vector3 = player_node.global_position if player_node.is_inside_tree() else player_node.position
					var tgt_chest: Vector3 = p_wpos + Vector3(0.0, maxf(player_node.get_eye_height() * 0.72, 0.25), 0.0)
					var cone: float = (2.2 if vision.has_line_of_sight else minf(acoustics.current_bearing_cone_deg, 14.0)) / clampf(acuity_scale, 0.65, 1.65)
					counter_sniper.attempt_counter_fire(self, tgt_chest, cone, combat_pm, combat_ammo, is_counter_sniper_role)
		AiCognitiveStateMachine.State.RETREATING:
			if squad_coordinator != null and squad_coordinator.has_rally_point:
				set_move_target(squad_coordinator.rally_point)
				move_speed = 5.4 if position.distance_to(squad_coordinator.rally_point) > 1.6 else 0.0
			elif has_shelter_position:
				set_move_target(shelter_position)
				move_speed = 5.4 if position.distance_to(shelter_position) > 1.6 else 0.0
			elif memory.has_known_player_pos:
				var away: Vector3 = (position - memory.last_known_player_pos)
				away.y = 0.0
				var flee_pt: Vector3 = position + (away.normalized() if away.length_squared() > 0.01 else Vector3.BACK) * 22.0
				set_move_target(flee_pt)
				move_speed = 5.4

	# 5. Execute NavMesh path movement & animation
	_advance_navigation(delta_s, move_speed)
	visual_rig.update_locomotion(delta_s, stance_id, current_speed_mps, ads_pose, false, 0.0, sp, exclude_rids, scan_yaw_offset, false)


func set_move_target(target_pos: Vector3) -> void:
	current_move_target = target_pos
	has_move_target = true
	if _path_target_pos.distance_to(target_pos) > 1.2 or _path_cursor >= _path_points.size():
		_path_target_pos = target_pos
		if nav_manager != null and nav_manager.is_baked and is_inside_tree():
			var from_pt: Vector3 = nav_manager.get_closest_nav_point(position)
			var to_pt: Vector3 = nav_manager.get_closest_nav_point(target_pos)
			_path_points = nav_manager.find_path(from_pt, to_pt)
			_path_cursor = 1 if _path_points.size() > 1 else 0
		if _path_points.is_empty() or (_path_points.size() == 1 and position.distance_to(target_pos) > 1.0):
			_path_points = PackedVector3Array([target_pos])
			_path_cursor = 0


func _advance_navigation(delta_s: float, max_speed_mps: float) -> void:
	if not has_move_target or max_speed_mps <= 0.01 or _path_points.is_empty():
		current_speed_mps = 0.0
		return

	while _path_cursor < _path_points.size() - 1 and Vector2(position.x - _path_points[_path_cursor].x, position.z - _path_points[_path_cursor].z).length() < 0.65:
		_path_cursor += 1

	var wp: Vector3 = _path_points[clampi(_path_cursor, 0, _path_points.size() - 1)]
	if nav_manager != null:
		wp = nav_manager.steer_avoidance_check(position, wp)

	var flat_delta := Vector3(wp.x - position.x, 0.0, wp.z - position.z)
	var dist_rem: float = flat_delta.length()
	if dist_rem < 0.35 and _path_cursor >= _path_points.size() - 1:
		current_speed_mps = 0.0
		has_move_target = false
		return

	var move_dir: Vector3 = flat_delta / maxf(dist_rem, 0.001)
	var step_m: float = minf(max_speed_mps * delta_s, dist_rem)
	position += move_dir * step_m
	if terrain_chunk != null:
		position.y = terrain_chunk.sample_height_at(position.x, position.z)
	current_speed_mps = step_m / maxf(delta_s, 0.0001)
	_turn_toward(position + move_dir, delta_s * 6.0)


func _turn_toward(target_pos: Vector3, max_step: float) -> void:
	var dir := Vector3(target_pos.x - position.x, 0.0, target_pos.z - position.z)
	if dir.length_squared() < 0.001:
		return
	var desired_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(max_step, 0.0, 1.0))


func _on_state_entered(new_state: AiCognitiveStateMachine.State) -> void:
	if new_state in [AiCognitiveStateMachine.State.SUPPRESSED, AiCognitiveStateMachine.State.COMBAT]:
		if new_state == AiCognitiveStateMachine.State.COMBAT and squad_coordinator != null:
			var t_pos: Vector3 = memory.last_known_player_pos if memory.has_known_player_pos else memory.investigate_target
			squad_coordinator.broadcast_threat_intel(self, t_pos, 0.90)
		if cover_graph != null:
			var threat: Vector3 = memory.last_known_player_pos if memory.has_known_player_pos else memory.investigate_target
			var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
			var best: TacticalCoverGraph.CoverNode = cover_graph.find_best_cover(position, threat, numeric_id, sp)
			if best != null and cover_graph.reserve_cover(best, numeric_id):
				_reserved_cover = best
	elif new_state == AiCognitiveStateMachine.State.RETREATING:
		if squad_coordinator != null and squad_coordinator.retreat_smoke_cooldown_s <= 0.0:
			squad_coordinator.deploy_smoke_screen(global_position if is_inside_tree() else position, 6.5, 16.0)
			squad_coordinator.retreat_smoke_cooldown_s = 12.0
		if EventBus != null:
			EventBus.ai_morale_changed.emit(npc_id, memory.morale, fsm.get_state_name(new_state), fsm.last_transition_reason)
	elif new_state == AiCognitiveStateMachine.State.UNAWARE:
		if cover_graph != null:
			cover_graph.release_npc_reservations(numeric_id)
		_reserved_cover = null


func _on_hit_zone_damaged(_zone_name: String, damage: float, _armor_defeated: bool, hp_left: float) -> void:
	if hp_left <= 0.0:
		if cover_graph != null:
			cover_graph.release_npc_reservations(numeric_id)
		_reserved_cover = null
		if not _elimination_reported:
			_elimination_reported = true
			if EventBus != null:
				EventBus.ai_eliminated.emit(npc_id, _zone_name == "HEAD", global_position if is_inside_tree() else position)
		return
	memory.suppression_level = clampf(memory.suppression_level + 0.72, 0.0, 1.0)
	memory.morale = maxf(memory.morale - damage * 0.004, 0.0)
	memory.suspicion = 1.0
