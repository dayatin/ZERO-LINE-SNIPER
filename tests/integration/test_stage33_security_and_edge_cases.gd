extends RefCounted

## Security, Multiplayer Fuzz & Boundary Edge-Case Suite (Subphase P33.7).
## Exercises SpotterCoopSession packet validation & clamping, ModScenarioValidator
## sandbox/injection rejections, StorageAdapter traversal safety, and null/negative edges.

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
	# 1. SpotterCoopSession packet fuzz & clamping
	var sess := SpotterCoopSession.new()
	var awarded_xp: Array[int] = []
	sess.spotter_assist_awarded.connect(func(d: Dictionary) -> void: awarded_xp.append(int(d.get("xp_bonus", -1))))

	var rej0: int = sess.rejected_packet_count
	sess._on_peer_packet(7, PackedByteArray()) # empty
	var oversized := PackedByteArray()
	oversized.resize(SpotterCoopSession.MAX_PACKET_BYTES + 1)
	sess._on_peer_packet(7, oversized) # oversized
	sess._on_peer_packet(7, var_to_bytes(12345)) # non-dict int
	sess._on_peer_packet(7, var_to_bytes(["a", "b"])) # non-dict array
	sess._on_peer_packet(7, var_to_bytes({"type": ""})) # empty type
	sess._on_peer_packet(7, var_to_bytes({"type": "arbitrary_cmd"})) # unknown type
	sess._on_peer_packet(7, var_to_bytes({"type": "target_pin", "pin": "bad"})) # non-dict pin
	sess._on_peer_packet(7, var_to_bytes({"type": "target_pin", "pin": {"world_pos": [1e9, 0.0, 0.0]}})) # huge coord
	sess._on_peer_packet(7, var_to_bytes({"type": "target_pin", "pin": {"world_pos": [INF, 0.0, 0.0]}})) # INF coord
	sess._on_peer_packet(7, var_to_bytes({"type": "dope_callout", "callout": 42})) # non-dict callout
	sess._on_peer_packet(7, var_to_bytes({"type": "weather_sync", "weather": "storm"})) # non-dict weather
	sess._on_peer_packet(7, var_to_bytes({"type": "tactical_ping", "ping": {"ping_type": "EXFIL", "world_pos": [0.0, 0.0, 0.0], "wind_call_mps": NAN}})) # NaN wind
	_check(sess.rejected_packet_count - rej0 == 12, "coop_fuzz_rejects_12_malformed_packets", "rej=%d" % (sess.rejected_packet_count - rej0))

	# Assist XP clamping (no negative XP or > 1000 exploit)
	sess._on_peer_packet(7, var_to_bytes({"type": "assist_claim", "target_name": "T1", "world_pos": [0, 0, 0], "xp_bonus": -500}))
	sess._on_peer_packet(7, var_to_bytes({"type": "assist_claim", "target_name": "T2", "world_pos": [0, 0, 0], "xp_bonus": 999999}))
	_check(awarded_xp.size() == 2 and awarded_xp[0] == 0 and awarded_xp[1] == 1000, "coop_assist_xp_clamped_0_to_1000", str(awarded_xp))

	# String truncation & replay/out-of-order avatar sequence drop
	var long_cs: String = "X".repeat(200)
	sess._on_peer_packet(8, var_to_bytes({"type": "avatar_state", "seq": 10, "callsign": long_cs, "world_pos": [1.0, 0.0, 1.0], "yaw_rad": 0.5, "stance": "STAND"}))
	sess._on_peer_packet(8, var_to_bytes({"type": "avatar_state", "seq": 5, "callsign": "STALE", "world_pos": [9.0, 0.0, 9.0], "yaw_rad": 0.0, "stance": "PRONE"}))
	var av: Dictionary = sess.remote_peer_avatars.get(8, {}) as Dictionary
	_check(str(av.get("callsign", "")).length() == SpotterCoopSession.MAX_STR_LEN, "coop_callsign_truncated", "len=%d" % str(av.get("callsign", "")).length())
	_check(int(av.get("seq", -1)) == 10 and str(av.get("stance", "")) == "STAND", "coop_stale_avatar_seq_dropped", str(av))
	sess.free()

	# 2. ModScenarioValidator sandbox & injection rejections
	var big_payload: String = " ".repeat(ModScenarioValidator.MAX_PAYLOAD_BYTES + 16)
	_check(not bool(ModScenarioValidator.validate_json_text(big_payload)["ok"]), "mod_validator_rejects_oversized_payload", "expected false")
	_check(not bool(ModScenarioValidator.validate_json_text("{bad json")["ok"]), "mod_validator_rejects_malformed_json", "expected false")
	_check(not bool(ModScenarioValidator.load_and_validate_file("../../etc/passwd")["ok"]), "mod_validator_blocks_path_traversal_file", "expected false")

	var inject_res: Dictionary = ModScenarioValidator.validate_json_text('{"schema_version":2,"id":"x","title":"y","biome_id":"boreal_alpine","scene_path":"res://scenes/boreal_outpost.tscn","note":"../evil.gd os.execute fileaccess .pck .exe","squad_spawns":[{"role":"PATROL","pos":[5000,0,0]}],"objectives":[{"id":"o1","title":"O","kind":"reach_exfil","priority":"primary"}]}')
	_check(not bool(inject_res["ok"]) and (inject_res["errors"] as Array).size() >= 4, "mod_validator_blocks_security_tokens_and_bounds", str(inject_res))

	var bad_schema_res: Dictionary = ModScenarioValidator.validate_content_pack({"schema_version": 99, "content_type": "mission"})
	_check(not bool(bad_schema_res["ok"]), "mod_validator_rejects_unsupported_schema_version", str(bad_schema_res))

	# 3. StorageAdapter missing slot & traversal-safe filename
	var storage := StorageAdapter.new()
	var missing_res: Dictionary = storage.load_slot("definitely_missing_p33_7_slot")
	_check(not bool(missing_res.get("ok", true)), "storage_missing_slot_safe_false", str(missing_res))
	var escaped_paths: Dictionary = storage._slot_paths("../../escape_test")
	_check(not (".." in String(escaped_paths["dat"]).get_file()), "storage_sanitizes_traversal_filename", str(escaped_paths["dat"]))

	# 4. MissionVariationGenerator null & negative edges
	_check(not bool(MissionVariationGenerator.generate_variation(null, 1)["ok"]), "variation_rejects_null_spec", "expected false")
	var neg_rew: Dictionary = MissionVariationGenerator.compute_modifier_rewards([], -50, -100)
	_check(int(neg_rew["adjusted_xp"]) == 0 and int(neg_rew["adjusted_credits"]) == 0, "modifier_rewards_clamp_negative_to_zero", str(neg_rew))

	return {"passed": _passed, "failed": _failed, "errors": _errors}
