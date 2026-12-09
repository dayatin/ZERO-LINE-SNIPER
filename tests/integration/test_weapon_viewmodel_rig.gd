extends RefCounted

## Integration tests for Stage 2.5 Production Weapon Viewmodels & Procedural Animation:
## 1. Blender-authored .glb weapons load with articulated LOD0 parts and hidden LOD1 fallbacks.
## 2. Firing MR762 Talon drives recoil kick + Talon_Bolt_LOD0 lift/pull/return across BOLT_CYCLING -> READY.
## 3. Reloading drops Talon_Magazine_LOD0 downward mid-cycle and re-seats it on READY.
## 4. Bipod toggle deploys/folds Talon_Bipod_LOD0, and OBSTRUCTED state retracts viewmodel near wall.
## 5. Slot switching activates P9C Kestrel model, firing reciprocates Kestrel_Slide_LOD0, and magnified overlay hides 3D rig.


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	if host == null:
		return {"passed": 0, "failed": 1, "errors": ["Host required for weapon viewmodel integration test"]}

	var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn") as PackedScene
	var pg: ProvingGroundLevel = pg_scene.instantiate() as ProvingGroundLevel
	host.add_child(pg)

	var player_scene: PackedScene = load("res://scenes/player_rig.tscn") as PackedScene
	var player: PlayerController = player_scene.instantiate() as PlayerController
	player.set_physics_process(false)
	pg.add_child(player)

	# Solid wall for obstruction retraction test
	var wall := StaticBody3D.new()
	var wcol := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(4.0, 3.0, 0.4)
	wcol.shape = wbox
	wcol.position = Vector3(10.0, 1.5, -20.0)
	wall.add_child(wcol)
	pg.add_child(wall)

	var tree: SceneTree = host.get_tree()
	await tree.physics_frame
	await tree.physics_frame

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var input := InputAdapter.new()

	player.global_position = Vector3(10.0, 0.0, 0.0)
	player._camera_rig.yaw = 0.0
	player._camera_rig.pitch = 0.0
	player.step_simulation(0.02, input)

	var rig: WeaponViewmodelRig = player.viewmodel_rig
	var parts_ok: bool = rig != null and rig.active_weapon_id == "mr762_talon"
	if parts_ok:
		var bolt := rig.get_part_node("mr762_talon", "Talon_Bolt_LOD0")
		var mag := rig.get_part_node("mr762_talon", "Talon_Magazine_LOD0")
		var bipod := rig.get_part_node("mr762_talon", "Talon_Bipod_LOD0")
		var optic := rig.get_part_node("mr762_talon", "Talon_Optic_LOD0")
		var lod1 := rig.get_part_node("mr762_talon", "Talon_Body_LOD1")
		var k_slide := rig.get_part_node("p9c_kestrel", "Kestrel_Slide_LOD0")
		var k_mag := rig.get_part_node("p9c_kestrel", "Kestrel_Magazine_LOD0")
		var k_lod1 := rig.get_part_node("p9c_kestrel", "Kestrel_Frame_LOD1")
		parts_ok = (bolt != null and mag != null and bipod != null and optic != null
			and lod1 != null and not lod1.visible
			and k_slide != null and k_mag != null
			and k_lod1 != null and not k_lod1.visible)
	if parts_ok:
		passed += 1
	else:
		failed += 1
		errors.append("WeaponViewmodelRig missing articulated LOD0 weapon parts or failed to hide LOD1 meshes")

	# 2. Fire rifle -> check BOLT_CYCLING lifts & retracts Talon_Bolt_LOD0, then returns on READY
	var bolt_node := rig.get_part_node("mr762_talon", "Talon_Bolt_LOD0") if rig != null else null
	var bolt_rest_pos: Vector3 = rig.get_part_rest_position("mr762_talon", "Talon_Bolt_LOD0") if rig != null else Vector3.ZERO
	var bolt_rest_rot: Vector3 = rig.get_part_rest_rotation("mr762_talon", "Talon_Bolt_LOD0") if rig != null else Vector3.ZERO
	var saw_lift: bool = false
	var saw_pull: bool = false
	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.016, input)
	input.feed_touch_action(&"fire", false)
	var pre_step_z: float = rig.position.z if rig != null else 0.0
	for _i: int in range(60):
		player.step_simulation(0.02, input)
		if bolt_node != null and player.weapon_controller.state == WeaponController.State.BOLT_CYCLING:
			if bolt_node.rotation.z > bolt_rest_rot.z + 0.35:
				saw_lift = true
			if bolt_node.position.z > bolt_rest_pos.z + 0.04:
				saw_pull = true
	var bolt_returned: bool = (bolt_node != null
		and player.weapon_controller.state == WeaponController.State.READY
		and bolt_node.position.distance_to(bolt_rest_pos) < 0.002
		and bolt_node.rotation.distance_to(bolt_rest_rot) < 0.01)
	if saw_lift and saw_pull and bolt_returned and pre_step_z != 0.0:
		passed += 1
	else:
		failed += 1
		errors.append("Rifle bolt cycle failed (lift=%s pull=%s returned=%s state=%s)" % [
			str(saw_lift), str(saw_pull), str(bolt_returned), WeaponController.STATE_NAMES[int(player.weapon_controller.state)]
		])

	# 3. Tactical reload drops Talon_Magazine_LOD0 and re-seats on READY
	var mag_node := rig.get_part_node("mr762_talon", "Talon_Magazine_LOD0") if rig != null else null
	var mag_rest_pos: Vector3 = rig.get_part_rest_position("mr762_talon", "Talon_Magazine_LOD0") if rig != null else Vector3.ZERO
	var min_mag_y: float = mag_rest_pos.y
	input.feed_touch_action(&"reload", true)
	player.step_simulation(0.016, input)
	input.feed_touch_action(&"reload", false)
	for _i: int in range(130):
		player.step_simulation(0.02, input)
		if mag_node != null:
			min_mag_y = minf(min_mag_y, mag_node.position.y)
	var mag_dropped: bool = min_mag_y < (mag_rest_pos.y - 0.08)
	var mag_reseated: bool = mag_node != null and mag_node.position.distance_to(mag_rest_pos) < 0.002 and player.weapon_controller.state == WeaponController.State.READY
	if mag_dropped and mag_reseated:
		passed += 1
	else:
		failed += 1
		errors.append("Magazine drop/re-seat animation failed (min_y=%.4f rest_y=%.4f state=%s)" % [
			min_mag_y, mag_rest_pos.y, WeaponController.STATE_NAMES[int(player.weapon_controller.state)]
		])

	# 4. Bipod deploy & barrel obstruction retraction
	var bipod_node := rig.get_part_node("mr762_talon", "Talon_Bipod_LOD0") if rig != null else null
	var stowed_rot_x: float = bipod_node.rotation.x if bipod_node != null else 0.0
	player.weapon_controller.bipod_deployed = true
	for _i: int in range(25):
		player.step_simulation(0.02, input)
	var deployed_rot_x: float = bipod_node.rotation.x if bipod_node != null else 0.0
	player.weapon_controller.bipod_deployed = false
	var clear_pos_z: float = rig.position.z if rig != null else 0.0

	# Move right against wall at Z = -19.5 so barrel ray triggers OBSTRUCTED
	player.global_position = Vector3(10.0, 0.0, -19.5)
	await tree.physics_frame
	for _i: int in range(20):
		player.step_simulation(0.02, input)
	var obs_pos_z: float = rig.position.z if rig != null else 0.0
	if absf(stowed_rot_x - deployed_rot_x) > 0.75 and rig.obstruct_blend > 0.7 and obs_pos_z > clear_pos_z + 0.08:
		passed += 1
	else:
		failed += 1
		errors.append("Bipod/obstruction animation failed (bipod_drot=%.2f obs_blend=%.2f z=%.3f->%.3f)" % [
			absf(stowed_rot_x - deployed_rot_x), rig.obstruct_blend, clear_pos_z, obs_pos_z
		])

	# Move away from wall before slot switch check
	player.global_position = Vector3(10.0, 0.0, 0.0)
	await tree.physics_frame
	for _i: int in range(20):
		player.step_simulation(0.02, input)

	# 5. Switch to P9C Kestrel, verify visibility swap + slide blowback + optic overlay hide gate
	input.feed_touch_action(&"switch_weapon", true)
	player.step_simulation(0.016, input)
	input.feed_touch_action(&"switch_weapon", false)
	for _i: int in range(40):
		player.step_simulation(0.02, input)
	var slide_node := rig.get_part_node("p9c_kestrel", "Kestrel_Slide_LOD0") if rig != null else null
	var slide_rest_pos: Vector3 = rig.get_part_rest_position("p9c_kestrel", "Kestrel_Slide_LOD0") if rig != null else Vector3.ZERO
	input.feed_touch_action(&"fire", true)
	player.step_simulation(0.016, input)
	input.feed_touch_action(&"fire", false)
	var slide_after_shot_z: float = slide_node.position.z if slide_node != null else 0.0

	player.optic_overlay_active = true
	player._camera_rig.pip_scope_active = false
	player.step_simulation(0.016, input)
	var hidden_under_scope: bool = (not rig.visible)
	player.optic_overlay_active = false
	player.step_simulation(0.016, input)

	if rig.active_weapon_id == "p9c_kestrel" and slide_after_shot_z > slide_rest_pos.z + 0.02 and hidden_under_scope and rig.visible:
		passed += 1
	else:
		failed += 1
		errors.append("Sidearm swap / slide blowback / scope hide failed (id=%s slide_z=%.4f>%.4f hidden=%s vis=%s)" % [
			rig.active_weapon_id, slide_after_shot_z, slide_rest_pos.z, str(hidden_under_scope), str(rig.visible)
		])

	# 6. Verify S90 Whisper .glb articulated parts + multi-coated optic ShaderMaterial binding
	var s90_bolt := rig.get_part_node("s90_whisper", "S90_Bolt_LOD0") if rig != null else null
	var s90_mag := rig.get_part_node("s90_whisper", "S90_Magazine_LOD0") if rig != null else null
	var s90_bipod := rig.get_part_node("s90_whisper", "S90_Bipod_LOD0") if rig != null else null
	var s90_optic := rig.get_part_node("s90_whisper", "S90_Optic_LOD0") if rig != null else null
	var s90_lod1 := rig.get_part_node("s90_whisper", "S90_Body_LOD1") if rig != null else null
	var lens_shader_ok: bool = false
	for opt_n: Node3D in [rig.get_part_node("mr762_talon", "Talon_Optic_LOD0"), s90_optic]:
		if opt_n is MeshInstance3D and (opt_n as MeshInstance3D).mesh != null:
			var omi := opt_n as MeshInstance3D
			for si: int in range(omi.mesh.get_surface_count()):
				var ov: Material = omi.get_surface_override_material(si)
				if ov is ShaderMaterial:
					lens_shader_ok = true
	if s90_bolt != null and s90_mag != null and s90_bipod != null and s90_optic != null and s90_lod1 != null and not s90_lod1.visible and lens_shader_ok:
		passed += 1
	else:
		failed += 1
		errors.append("S90 Whisper parts or coated optic ShaderMaterial failed (s90_ok=%s lens_shader=%s)" % [
			str(s90_bolt != null and s90_optic != null), str(lens_shader_ok)
		])

	pg.queue_free()
	await tree.process_frame
	await tree.process_frame

	return {"passed": passed, "failed": failed, "errors": errors}
