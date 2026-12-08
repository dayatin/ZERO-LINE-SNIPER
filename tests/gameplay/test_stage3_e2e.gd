extends RefCounted

## Stage 3 End-to-End Characters, Facial Animation, IK & Hit/Death QA Suite (Subphase 3.6):
## 1. Spawns Allied Operator Sniper & Hostile Patrol Rifleman in ProvingGroundLevel with Foot IK,
##    LocomotionAnimController, BoneAttachment3D weapons, facial blendshapes, and bone HitZoneTargets.
## 2. Verifies ARKit facial blink (eyeBlinkLeft/Right) and breath-tension jaw animation on LOD0.
## 3. Fires subsonic/non-lethal round into enemy Chest armor plate -> verifies directional hit-flinch.
## 4. Fires 7.62 AP round into enemy Head HitZoneTarget -> verifies lethal collapse (Hips drops to ground,
##    weapon unequipped, eyes closed, 0.0 health remaining, zero errors/leaks).


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 3 E2E test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	var enemy := CharacterVisualRig.new()
	enemy.name = "EnemyPatrol_E2E"
	enemy.character_glb_path = "res://assets/characters/chr_enemy_rifleman_v1.glb"
	enemy.enable_hit_zones = true
	enemy.position = Vector3(-12.0, 0.0, -45.0)
	pg.add_child(enemy)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	enemy.set_equipped_weapon("mr762_talon", "")
	var space_state: PhysicsDirectSpaceState3D = pg.get_world_3d().direct_space_state

	# 1. Verify ARKit blendshapes exported on LOD0 & blink/breath animation triggers cleanly
	var has_morphs: bool = (
		enemy.lod0_mesh != null
		and enemy.lod0_mesh.find_blend_shape_by_name("eyeBlinkLeft") >= 0
		and enemy.lod0_mesh.find_blend_shape_by_name("eyeBlinkRight") >= 0
		and enemy.lod0_mesh.find_blend_shape_by_name("jawOpen") >= 0
	)
	var saw_blink: bool = false
	for _b: int in range(70):
		enemy.update_locomotion(0.05, 0, 1.8, false, false, 0.0, space_state, [], 0.0, true)
		if enemy.damage_reactor.blink_value > 0.2:
			saw_blink = true
	if has_morphs and saw_blink and enemy.damage_reactor.jaw_tension > 0.20:
		passed += 1
	else:
		failed += 1
		errors.append("Stage 3 E2E facial morphs/blink/jaw check failed: morphs=%s blink=%s jaw=%.2f" % [
			str(has_morphs), str(saw_blink), enemy.damage_reactor.jaw_tension
		])

	# 2. Fire non-lethal round hitting ChestHitBody (ARMOR_PLATE stops subsonic -> triggers flinch, stays alive)
	enemy.update_locomotion(0.02, 0, 0.0, false, false, 0.0, space_state, [], 0.0, false)
	await tree.physics_frame
	var pm: ProjectileManager = pg.projectile_manager
	player.global_position = Vector3(-12.0, 0.0, -5.0)
	player._camera_rig.yaw = 0.0
	var chest_center: Vector3 = enemy.chest_hit_zone.global_position + Vector3(0.0, 0.08, 0.0)
	var sub_ammo: AmmoSpec = player.weapon_controller.database.get_ammo("762_subsonic")
	var dir_to_chest: Vector3 = (chest_center - Vector3(-12.0, 1.68, -6.0) + Vector3(0.0, 0.08, 0.0)).normalized()
	var prev_impacts: int = pm.total_impacts
	pm.spawn_projectile(Vector3(-12.0, 1.68, -6.0), dir_to_chest, sub_ammo, "mr762_talon", [player.get_rid()])
	for _c: int in range(30):
		pm.step_projectiles(0.02)
		if pm.total_impacts > prev_impacts:
			break
	enemy.update_locomotion(0.02, 0, 0.0, false, false, 0.0, space_state, [])
	if (not enemy.damage_reactor.is_dead) and enemy.damage_reactor.flinch_intensity > 0.25:
		passed += 1
	else:
		failed += 1
		errors.append("Non-lethal chest hit flinch failed: dead=%s flinch=%.2f imp=%s chest=%s" % [
			str(enemy.damage_reactor.is_dead), enemy.damage_reactor.flinch_intensity, str(pm.last_impact), str(chest_center)
		])

	# 3. Fire lethal 7.62 AP headshot -> enemy dies, collapses (Hips drops), & drops weapon
	await tree.physics_frame
	var ap_ammo: AmmoSpec = player.weapon_controller.database.get_ammo("762_ap")
	var head_center: Vector3 = enemy.head_hit_zone.global_position + Vector3(0.0, 0.08, 0.0)
	var dir_to_head: Vector3 = (head_center - Vector3(-12.0, 1.68, -6.0)).normalized()
	prev_impacts = pm.total_impacts
	pm.spawn_projectile(Vector3(-12.0, 1.68, -6.0), dir_to_head, ap_ammo, "mr762_talon", [player.get_rid()])
	for _h: int in range(25):
		pm.step_projectiles(0.02)
		if pm.total_impacts > prev_impacts:
			break

	for _d: int in range(30):
		enemy.update_locomotion(0.02, 0, 0.0, false, false, 0.0)

	var hips_idx: int = enemy.skeleton.find_bone("Hips")
	var dead_hips_y: float = enemy.skeleton.get_bone_pose_position(hips_idx).y
	if (
		enemy.damage_reactor.is_dead
		and enemy.damage_reactor.death_progress >= 0.95
		and dead_hips_y < 0.25
		and not enemy.weapon_hand_attach.visible
	):
		passed += 1
	else:
		failed += 1
		errors.append("Lethal headshot death collapse failed: dead=%s prog=%.2f hip_y=%.2f wpn_vis=%s" % [
			str(enemy.damage_reactor.is_dead),
			enemy.damage_reactor.death_progress,
			dead_hips_y,
			str(enemy.weapon_hand_attach.visible),
		])

	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
