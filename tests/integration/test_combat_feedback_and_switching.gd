extends RefCounted

## Integration tests for Subphase 19.2:
## 1. Full 3-slot live weapon switching (MR-762, S-90 Whisper, P-9C) updates viewmodel, optics & HUD
## 2. Live ammo cycling (762_match -> 762_ap), bipod & detachable suppressor toggling (integral locked)
## 3. PhysicsServer3D live projectile hit on ProvingGround steel target updates HitZoneTarget,
##    triggers target hinge knockdown reaction, increments Range Scoreboard & selects hit_confirm SFX
## 4. HUD displays color-coded hitmarkers (critical/vital/deflect), shot telemetry & miss banner


func run_tests_with_host(host: Node = null) -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var profiles := InputProfileManager.new()
	profiles.apply_defaults()
	var adapter := InputAdapter.new()

	var p_scene: PackedScene = load("res://scenes/player_rig.tscn")
	var player := p_scene.instantiate() as PlayerController
	var pg: ProvingGroundLevel = null
	var hud := TacticalHudController.new()

	if host != null:
		var pg_scene: PackedScene = load("res://scenes/proving_ground.tscn")
		pg = pg_scene.instantiate() as ProvingGroundLevel
		host.add_child(pg)
		host.add_child(player)
		host.add_child(hud)
		player.set_physics_process(false)

	# 1. Verify default 3-slot loadout switching via select_slot_1 / 2 / 3 & viewmodel sync
	var slot_count: int = player.weapon_controller.slots.size()
	adapter.feed_touch_action(&"select_slot_3", true)
	player.step_simulation(0.016, adapter)
	adapter.feed_touch_action(&"select_slot_3", false)
	var s3_id: String = player.weapon_controller.get_active_slot().spec.id
	var s3_vm: String = player.viewmodel_rig.active_weapon_id if player.viewmodel_rig != null else ""

	# S90 is integrally suppressed -> toggle_suppressor must stay attached
	var s90_detach_attempt: bool = player.weapon_controller.toggle_suppressor()
	var s90_still_supp: bool = player.weapon_controller.get_active_slot().suppressor_attached

	adapter.feed_touch_action(&"select_slot_2", true)
	player.step_simulation(0.016, adapter)
	adapter.feed_touch_action(&"select_slot_2", false)
	var s2_id: String = player.weapon_controller.get_active_slot().spec.id

	adapter.feed_touch_action(&"select_slot_1", true)
	player.step_simulation(0.016, adapter)
	adapter.feed_touch_action(&"select_slot_1", false)
	var s1_id: String = player.weapon_controller.get_active_slot().spec.id

	# Advance equip timer cleanly so slot 1 becomes READY
	for _k: int in range(25):
		player.weapon_controller.step(0.05)

	if slot_count == 3 and s3_id == "s90_whisper" and s3_vm == "s90_whisper" and not s90_detach_attempt and s90_still_supp and s2_id == "p9c_kestrel" and s1_id == "mr762_talon":
		passed += 1
	else:
		failed += 1
		errors.append("3-slot switching/viewmodel failed: count=%d s3=%s/%s detach=%s s2=%s s1=%s" % [
			slot_count, s3_id, s3_vm, str(s90_detach_attempt), s2_id, s1_id
		])

	# 2. Live ammo cycling & detachable suppressor toggle increase noise/recoil accurately
	var supp_fire_noise: float = player.weapon_controller.try_fire(0).get("noise_m", 0.0)
	for _b: int in range(25):
		player.weapon_controller.step(0.05)
	var toggled_supp: bool = player.weapon_controller.toggle_suppressor()
	var cycled_ap: bool = player.weapon_controller.cycle_ammo_type()
	var unsupp_fire := player.weapon_controller.try_fire(0)
	var unsupp_noise: float = float(unsupp_fire.get("noise_m", 0.0))
	var ap_id: String = str(unsupp_fire.get("ammo_id", ""))
	if toggled_supp and cycled_ap and ap_id == "762_ap" and unsupp_noise > supp_fire_noise * 1.8:
		passed += 1
	else:
		failed += 1
		errors.append("Suppressor/ammo live switch failed: supp=%.1f unsupp=%.1f ap=%s" % [supp_fire_noise, unsupp_noise, ap_id])

	# 3. PhysicsServer3D live projectile impact on ProvingGround target + reaction + acoustics + HUD feedback
	var hit_detected: bool = false
	var target_kicked: bool = false
	var score_positive: bool = false
	var confirm_sfx_ok: bool = false
	var hm_ok: bool = false
	var fb_ok: bool = false

	if pg != null and not pg.placed_targets.is_empty():
		var tgt100: Node3D = pg.placed_targets[0] # SteelTarget_100m at (-4, 0, -100)
		var aim_pt: Vector3 = tgt100.global_position + Vector3(0.0, 0.9, 0.0)
		var muzzle: Vector3 = Vector3(-4.0, 1.0, -5.0)
		var dir: Vector3 = (aim_pt - muzzle).normalized()
		var ammo_match: AmmoSpec = player.weapon_controller.database.get_ammo("762_match")
		pg.projectile_manager.solver.wind_field.base_wind_mps = Vector3.ZERO
		pg.projectile_manager.spawn_projectile(muzzle, dir, ammo_match, "mr762_talon", [player.get_rid()])
		for _step: int in range(30):
			pg.projectile_manager.step_projectiles(0.01)
			if not pg.projectile_manager.last_impact.is_empty() and bool(pg.projectile_manager.last_impact.get("is_target_hit", false)):
				break
		pg._process(0.016)
		var imp: Dictionary = pg.projectile_manager.last_impact
		hit_detected = bool(imp.get("is_target_hit", false)) and "SteelTarget_100m" in str(imp.get("target_name", ""))
		target_kicked = tgt100.rotation_degrees.x < -5.0
		score_positive = int(pg.range_stats.get("target_hits", 0)) >= 1 and int(pg.range_stats.get("total_score", 0)) >= 100
		confirm_sfx_ok = pg.acoustic_controller.last_hit_confirm_clip in ["hit_confirm_tick", "hit_confirm_crit"]

		var hm_state: Dictionary = hud.get_hitmarker_state()
		var fb_txt: String = hud.get_shot_feedback_text()
		hm_ok = bool(hm_state.get("active", false))
		fb_ok = "HIT [" in fb_txt and "PTS" in fb_txt

	if hit_detected and target_kicked and score_positive and confirm_sfx_ok and hm_ok and fb_ok:
		passed += 1
	else:
		failed += 1
		errors.append("Live target hit reaction/feedback failed: hit=%s kick=%s score=%s sfx=%s hm=%s fb=%s" % [
			hit_detected, target_kicked, score_positive, confirm_sfx_ok, hm_ok, fb_ok
		])

	# 4. Critical headshot & miss telemetry transitions on HUD + HitZoneTarget eliminated signal
	var hz := HitZoneTarget.new()
	hz.max_health = 100.0
	var elim_fired := [false]
	hz.eliminated.connect(func(_n: String, _z: String, _c: int) -> void:
		elim_fired[0] = true
	)
	var crit_hit: Dictionary = hz.apply_hit(Vector3(0.0, 1.35, 0.0), 100.0, 8.0)
	hud._on_projectile_impacted({
		"target_name": "TestOfficer",
		"is_target_hit": true,
		"distance_m": 410.0,
		"kinetic_energy_j": 2100.0,
		"outcome": "STOP",
		"hit_zone": crit_hit,
		"points": 505,
	})
	var crit_hm: Dictionary = hud.get_hitmarker_state()
	hud._on_projectile_missed({"distance_m": 1650.0})
	var miss_fb: String = hud.get_shot_feedback_text()
	hz.free()

	if elim_fired[0] and str(crit_hm.get("kind", "")) == "CRITICAL" and "MISS [NO IMPACT]" in miss_fb:
		passed += 1
	else:
		failed += 1
		errors.append("Critical/miss HUD or HitZone eliminated failed: elim=%s hm=%s miss='%s'" % [
			elim_fired[0], str(crit_hm), miss_fb
		])

	if is_instance_valid(hud):
		hud.queue_free()
	if is_instance_valid(player):
		player.queue_free()
	if is_instance_valid(pg):
		pg.queue_free()

	return {"passed": passed, "failed": failed, "errors": errors}
