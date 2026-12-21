extends RefCounted

## AI, Animation & Navigation Validation Suite (Subphase P33.3).
## Validates role-specific behavior tree intent transitions, counter-sniper triangulation
## & relocation counterplay, wildlife EcosystemLodScheduler tiers, humanoid 13-clip NLA
## inventory, and TacticalNavManager bake parameters (NAV-33-01).

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s (%s)" % [label, detail])


func run_tests() -> Dictionary:
	# 1. Behavior tree transitions (patrol -> investigate -> combat -> retreat)
	var mem := AiMemoryBlackboard.new()
	var fsm := AiCognitiveStateMachine.new()
	var bt_patrol: AiBehaviorTree = TacticalDecisionTreeFactory.build_for_role("PATROL_RIFLEMAN")
	var bt_sniper: AiBehaviorTree = TacticalDecisionTreeFactory.build_for_role("COUNTER_SNIPER")
	var ctx := {"memory": mem, "fsm": fsm, "radio_intact": true, "tactical_order": "FLANK"}

	mem.suspicion = 0.0
	mem.has_investigate_target = false
	bt_patrol.step(ctx, 0.1)
	var idle_intent: String = str(ctx.get("intent", ""))

	mem.suspicion = 0.5
	mem.has_investigate_target = true
	bt_patrol.step(ctx, 0.1)
	var inv_intent: String = str(ctx.get("intent", ""))

	fsm.force_state(AiCognitiveStateMachine.State.COMBAT, "test_combat")
	mem.has_known_player_pos = true
	mem.belief_confidence = 0.85
	bt_patrol.step(ctx, 0.1)
	var combat_intent: String = str(ctx.get("intent", ""))
	bt_sniper.step(ctx, 0.1)
	var sniper_intent: String = str(ctx.get("intent", ""))

	mem.morale = 0.10
	bt_patrol.step(ctx, 0.1)
	var broken_intent: String = str(ctx.get("intent", ""))

	_check(not idle_intent.is_empty() and inv_intent != combat_intent and sniper_intent == "COUNTER_SNIPE_OVERWATCH" and broken_intent == "RETREAT", "ai_bt_role_transitions", "idle=%s inv=%s combat=%s sniper=%s broken=%s" % [idle_intent, inv_intent, combat_intent, sniper_intent, broken_intent])

	# 2. Counter-sniper acoustic triangulation & relocation counterplay
	var cs := CounterSniperController.new()
	cs.register_overwatch_nests([Vector3(-30.0, 4.0, -80.0), Vector3(30.0, 4.0, -85.0)])
	var tri1: Dictionary = cs.record_hostile_shot(Vector3(0.0, 0.0, -10.0), 36.0)
	var tri2: Dictionary = cs.record_hostile_shot(Vector3(1.5, 0.0, -10.5), 36.0)
	var tri3: Dictionary = cs.record_hostile_shot(Vector3(0.8, 0.0, -10.2), 36.0)
	_check(float(tri3["triangulated_cone_deg"]) < float(tri1["triangulated_cone_deg"]) and bool(tri3["locked"]), "counter_sniper_triangulates_lock", "t1=%s t2=%s t3=%s" % [str(tri1), str(tri2), str(tri3)])
	cs.shots_from_current_nest = 2
	var reloc: Dictionary = cs.evaluate_relocation(Vector3(0.0, 4.0, -80.0), Vector3(0.0, 0.0, -10.0), 0.2)
	_check(bool(reloc.get("relocate", false)), "counter_sniper_relocates_after_two_shots", str(reloc))

	# 3. Wildlife EcosystemLodScheduler tier hysteresis & culled band
	var eco := EcosystemLodScheduler.new()
	eco.apply_quality_tier(QualityAdapter.Tier.MEDIUM)
	var t_near: int = int(eco.compute_tier(Vector3(15.0, 0.0, 0.0), Vector3.ZERO))
	var t_mid: int = int(eco.compute_tier(Vector3(110.0, 0.0, 0.0), Vector3.ZERO))
	var t_far: int = int(eco.compute_tier(Vector3(210.0, 0.0, 0.0), Vector3.ZERO))
	var t_culled: int = int(eco.compute_tier(Vector3(400.0, 0.0, 0.0), Vector3.ZERO))
	_check(t_near == int(EcosystemLodScheduler.EcoTier.ACTIVE) and t_mid == int(EcosystemLodScheduler.EcoTier.MID) and t_far == int(EcosystemLodScheduler.EcoTier.FAR) and t_culled == int(EcosystemLodScheduler.EcoTier.DORMANT), "ecosystem_lod_tiers_ordered", "near=%d mid=%d far=%d dormant=%d" % [t_near, t_mid, t_far, t_culled])

	# 4. Humanoid 13-clip NLA inventory verification
	var anim_path: String = "res://assets/characters/chr_humanoid_anims_v1.glb"
	var scene: PackedScene = ResourceLoader.load(anim_path) as PackedScene
	_check(scene != null, "humanoid_anims_glb_loads", anim_path)
	if scene != null:
		var inst: Node = scene.instantiate()
		var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var clip_count: int = ap.get_animation_list().size() if ap != null else 0
		_check(clip_count >= 13, "humanoid_anims_has_13_plus_clips", "count=%d" % clip_count)
		inst.free()

	# 5. TacticalNavManager bake parameters verified against NAV-33-01
	var nav := TacticalNavManager.new()
	nav._ensure_region()
	_check(is_equal_approx(nav.nav_mesh.cell_size, 0.35) and is_equal_approx(nav.nav_mesh.agent_radius, nav.nav_mesh.cell_size) and nav.nav_mesh.region_min_size >= 4.0, "navmesh_edge_merge_safe_params", "cell=%.2f rad=%.2f rmin=%.1f" % [nav.nav_mesh.cell_size, nav.nav_mesh.agent_radius, nav.nav_mesh.region_min_size])
	nav.free()

	return {"passed": _passed, "failed": _failed, "errors": _errors}
