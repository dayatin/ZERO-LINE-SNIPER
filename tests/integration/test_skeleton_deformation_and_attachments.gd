extends RefCounted

## Integration tests for Stage 3.3 Skeletons, Rigging, Skin Weights & Deformation QA:
## 1. CharacterVisualRig mounts Skeleton3D, BoneAttachment3D (WeaponMount_R & BackSlingMount), and bone HitZoneTargets.
## 2. Distance LOD controller swaps cleanly across LOD0 (<25m) / LOD1 (25-75m) / LOD2 (>=75m).
## 3. Skeletal stance posing (Standing/Crouch/Prone) rotates Skeleton3D bones cleanly without NaN/Inf.
## 4. Toggling PlayerController 1st/3rd person view swaps 3rd-person CharacterVisualRig and WeaponViewmodelRig visibility & equips weapon slots.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for Stage 3.3 rig test"]}

	var tree: SceneTree = host.get_tree()

	# 1. Enemy Rifleman CharacterVisualRig with hitboxes + BoneAttachment3D + LODs
	var enemy_rig := CharacterVisualRig.new()
	enemy_rig.character_glb_path = "res://assets/characters/chr_enemy_rifleman_v1.glb"
	enemy_rig.enable_hit_zones = true
	host.add_child(enemy_rig)
	await tree.process_frame

	var att_ok: bool = (
		enemy_rig.skeleton != null
		and enemy_rig.weapon_hand_attach != null
		and enemy_rig.back_sling_attach != null
		and enemy_rig.head_hit_zone != null
		and enemy_rig.chest_hit_zone != null
	)
	if att_ok:
		passed += 1
	else:
		failed += 1
		errors.append("CharacterVisualRig missing BoneAttachment3D or bone HitZoneTarget")

	# Verify HitZoneTarget Head (3.0x) vs Chest Plate (ARMOR_PLATE)
	var head_eval: Dictionary = enemy_rig.head_hit_zone.apply_hit(enemy_rig.head_hit_zone.global_position, 100.0, 20.0)
	var chest_stop: Dictionary = enemy_rig.chest_hit_zone.apply_hit(enemy_rig.chest_hit_zone.global_position, 100.0, 5.0)
	if float(head_eval.get("damage", 0.0)) >= 299.0 and not bool(chest_stop.get("armor_defeated", true)):
		passed += 1
	else:
		failed += 1
		errors.append("Bone-linked HitZoneTarget multipliers/armor check failed: head=%s chest=%s" % [str(head_eval), str(chest_stop)])

	# 2. Distance LOD transitions
	enemy_rig.set_lod_distance(12.0)
	var lod0_ok: bool = enemy_rig.current_lod == 0 and enemy_rig.lod0_mesh.visible and not enemy_rig.lod1_mesh.visible
	enemy_rig.set_lod_distance(45.0)
	var lod1_ok: bool = enemy_rig.current_lod == 1 and enemy_rig.lod1_mesh.visible and not enemy_rig.lod0_mesh.visible
	enemy_rig.set_lod_distance(110.0)
	var lod2_ok: bool = enemy_rig.current_lod == 2 and enemy_rig.lod2_mesh.visible and not enemy_rig.lod1_mesh.visible
	if lod0_ok and lod1_ok and lod2_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Character LOD distance switching failed")

	# 3. Pose CROUCH & PRONE on Skeleton3D cleanly (drops from 0.94 m standing pelvis height)
	enemy_rig.apply_stance_pose(1, -0.25)
	var hips_idx: int = enemy_rig.skeleton.find_bone("Hips")
	var crouch_hip_y: float = enemy_rig.skeleton.get_bone_pose_position(hips_idx).y
	enemy_rig.apply_stance_pose(2, 0.10)
	var prone_hip_y: float = enemy_rig.skeleton.get_bone_pose_position(hips_idx).y
	if crouch_hip_y < 0.70 and prone_hip_y < crouch_hip_y and prone_hip_y < 0.25 and not is_nan(prone_hip_y):
		passed += 1
	else:
		failed += 1
		errors.append("Skeletal pose crouch/prone hip offsets invalid: crouch=%.2f prone=%.2f" % [crouch_hip_y, prone_hip_y])

	enemy_rig.queue_free()
	await tree.process_frame

	# 4. PlayerController 1st-person <-> 3rd-person rig swap & BoneAttachment3D weapon sync
	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	host.add_child(player)
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()
	player.step_simulation(0.02, input)
	var fp_ok: bool = player.character_rig != null and player.character_rig.first_person_hidden and not player.character_rig.visible and player.viewmodel_rig.visible

	# Toggle 3rd-person view & step simulation
	player._camera_rig.third_person_requested = true
	for _i: int in range(30):
		player.step_simulation(0.02, input)
	var tp_ok: bool = (
		not player._camera_rig.is_first_person_active
		and player.character_rig.visible
		and not player.viewmodel_rig.visible
		and player.character_rig.active_weapon_id == "mr762_talon"
	)
	if fp_ok and tp_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Player FP/TP CharacterVisualRig toggle failed: fp=%s tp=%s id=%s" % [
			str(fp_ok), str(tp_ok), player.character_rig.active_weapon_id if player.character_rig != null else ""
		])

	player.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
