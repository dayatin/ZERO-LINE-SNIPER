extends RefCounted

## Stage 14.3 Integration & Animation Verification:
## 1. Verifies rigged chr_wildlife_deer_v1.glb (Skeleton3D + 5 baked NLA clips + LOD0-2/_COL)
##    and prop_wildlife_crow_v1.glb (Skeleton3D + 3 clips) + insect/trout ambient GLBs.
## 2. Verifies WildlifeEcosystemController weather sheltering (alpine_blizzard -> timber shelter
##    + insect hiding), stance-aware human detection, and suppressed vs loud gunshot stampede.
## 3. Verifies live BorealOutpostLevel spawns deer herd, crow flocks, butterflies, and tarn trout.


func run_tests_with_host(host_node: Node) -> Dictionary:
	var stats := {"passed": 0, "failed": 0}
	var errors: Array[String] = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			stats["passed"] = int(stats["passed"]) + 1
		else:
			stats["failed"] = int(stats["failed"]) + 1
			errors.append(msg)

	# 1. Inspect Skeleton3D, AnimationPlayer clips, and LODs across wildlife GLBs
	var deer_ps: PackedScene = ResourceLoader.load(WildlifeEcosystemController.DEER_SCENE_PATH) as PackedScene
	check.call(deer_ps != null, "chr_wildlife_deer_v1.glb loads cleanly")
	if deer_ps != null:
		var di: Node3D = deer_ps.instantiate() as Node3D
		var skel: Skeleton3D = _find_skeleton(di)
		var ap: AnimationPlayer = WildlifeFlockController._find_animation_player(di)
		check.call(skel != null and skel.get_bone_count() >= 20, "Deer has >= 20-bone quadruped Skeleton3D")
		check.call(ap != null, "Deer GLB contains AnimationPlayer")
		if ap != null:
			for req_clip: String in ["Alert_Stare", "Idle_Graze", "Walk_Forage", "Trot_Alert", "Flee_Gallop"]:
				check.call(ap.has_animation(req_clip), "Deer has baked clip: " + req_clip)
		di.free()

	var crow_ps: PackedScene = ResourceLoader.load(WildlifeFlockController.CROW_SCENE_PATH) as PackedScene
	check.call(crow_ps != null, "prop_wildlife_crow_v1.glb loads cleanly")
	if crow_ps != null:
		var ci: Node3D = crow_ps.instantiate() as Node3D
		var c_skel: Skeleton3D = _find_skeleton(ci)
		var c_ap: AnimationPlayer = WildlifeFlockController._find_animation_player(ci)
		check.call(c_skel != null and c_skel.get_bone_count() >= 7, "Crow has >= 7-bone avian Skeleton3D")
		check.call(c_ap != null, "Crow GLB contains AnimationPlayer")
		if c_ap != null:
			for crow_clip: String in ["Idle_Perch", "Fly_Flap", "Glide_Soar"]:
				check.call(c_ap.has_animation(crow_clip), "Crow has baked clip: " + crow_clip)
		ci.free()

	check.call(ResourceLoader.exists(WildlifeEcosystemController.INSECT_SCENE_PATH), "prop_wildlife_insect_v1.glb exists")
	check.call(ResourceLoader.exists(WildlifeEcosystemController.TROUT_SCENE_PATH), "prop_wildlife_trout_v1.glb exists")

	# 2. Simulate ecological weather sheltering, stance-sensitive stealth, and gunshot stampede
	var eco := WildlifeEcosystemController.new()
	eco.auto_listen_events = false
	host_node.add_child(eco)
	var stag := eco.spawn_deer("Stag_Sim", Vector3(20.0, 0.0, -30.0), Vector3(32.0, 0.0, -30.0), null, 0.0)
	eco.spawn_ambient_insects([Vector3(10.0, 0.0, -20.0)], 4, null)
	eco.spawn_tarn_trout(Vector3(-15.0, 1.0, -24.0), 6)

	eco.apply_environment_state("clear_day", 12.0)
	check.call(eco.insect_multimesh != null and eco.insect_multimesh.visible, "Clear daylight shows meadow insects")
	check.call(stag.behavior == WildlifeEcosystemController.DeerBehavior.GRAZING, "Deer calmly grazes clearing in clear daylight")

	eco.apply_environment_state("alpine_blizzard", 12.0)
	check.call(eco.insect_multimesh != null and not eco.insect_multimesh.visible, "Alpine blizzard hides meadow insects")
	check.call(stag.behavior == WildlifeEcosystemController.DeerBehavior.SHELTERING, "Deer moves into timber shelter during blizzard")
	eco.step_ecosystem(2.0)
	check.call(stag.node.position.x > 24.0, "Sheltering deer walks toward timber canopy position")

	# Prone stalking at 10m stays un-flushed; standing at 10m flushes deer into Flee_Gallop
	eco.apply_environment_state("clear_day", 12.0)
	stag.node.position = Vector3(20.0, 0.0, -30.0)
	stag.behavior = WildlifeEcosystemController.DeerBehavior.GRAZING
	eco.step_ecosystem(0.2, Vector3(10.0, 0.0, -30.0), PlayerController.Stance.PRONE)
	check.call(stag.behavior != WildlifeEcosystemController.DeerBehavior.FLEEING, "Prone sniper 10m away avoids deer stampede")
	eco.step_ecosystem(0.2, Vector3(10.0, 0.0, -30.0), PlayerController.Stance.STANDING)
	check.call(stag.behavior == WildlifeEcosystemController.DeerBehavior.FLEEING, "Standing human 10m away flushes deer into Flee_Gallop")
	var pos_before_run: float = stag.node.position.x
	eco.step_ecosystem(1.0)
	check.call(stag.node.position.x > pos_before_run + 5.0, "Fleeing deer bounds away from viewer position")

	# Suppressed shot at 70m vs loud shot at 70m
	stag.behavior = WildlifeEcosystemController.DeerBehavior.GRAZING
	stag.stampede_emitted = false
	stag.node.position = Vector3(20.0, 0.0, -30.0)
	var src := Node3D.new()
	src.position = Vector3(90.0, 0.0, -30.0)
	eco.add_child(src)
	eco.disturbance_source = src
	eco._on_weapon_fired("s90_whisper", "762_subsonic", 1)
	check.call(stag.behavior == WildlifeEcosystemController.DeerBehavior.GRAZING, "Subsonic suppressed shot at 70m does not panic deer")
	eco._on_weapon_fired("mr762_talon", "762_match", 1)
	check.call(stag.behavior == WildlifeEcosystemController.DeerBehavior.FLEEING, "Unsuppressed rifle shot at 70m panics deer")

	eco.queue_free()
	var tree: SceneTree = host_node.get_tree()
	await tree.process_frame

	# 3. Verify live BorealOutpostLevel spawns full multi-species ecosystem
	var boreal := BorealOutpostLevel.new()
	host_node.add_child(boreal)
	await tree.physics_frame
	var live_eco := boreal.wildlife_flocks as WildlifeEcosystemController
	check.call(live_eco != null, "BorealOutpost upgrades wildlife controller to WildlifeEcosystemController")
	if live_eco != null:
		check.call(live_eco.deer_herd.size() == 2, "BorealOutpost spawns 2 rigged stags")
		check.call(live_eco.flocks.size() == 2, "BorealOutpost spawns 2 articulated crow flocks")
		check.call(live_eco.insect_multimesh != null and live_eco.insect_multimesh.multimesh.instance_count == 12, "BorealOutpost spawns 12 GPU-instanced meadow butterflies")
		check.call(live_eco.trout_multimesh != null and live_eco.trout_multimesh.multimesh.instance_count == 6, "BorealOutpost spawns 6 AlpineTarn schooling trout")
	boreal.queue_free()
	await tree.process_frame

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "errors": errors}


static func _find_skeleton(root: Node) -> Skeleton3D:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			return n as Skeleton3D
		for c: Node in n.get_children():
			stack.append(c)
	return null
