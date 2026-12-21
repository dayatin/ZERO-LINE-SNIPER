extends RefCounted

## Integration tests for P35.1 — Co-Op Spotter v2
## (3D Avatar/Stance Replication, Deterministic Weather/Wind Seed Sync,
## Quick-Ping Radial Wheel UI, Malformed-Packet Rejection).


func _assert(cond: bool, msg: String, fails: Array[String]) -> void:
	if not cond:
		fails.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var fails: Array[String] = []

	var t1 := await _test_v2_avatar_weather_ping_and_security(host)
	passed += int(t1["passed"])
	fails.append_array(t1["fails"])

	var t2 := _test_ping_wheel_ui_and_hud_integration()
	passed += int(t2["passed"])
	fails.append_array(t2["fails"])

	return {"passed": passed, "failed": fails.size(), "errors": fails}


func _test_v2_avatar_weather_ping_and_security(host: Node) -> Dictionary:
	var p: int = 0
	var f: Array[String] = []

	var test_root := Node3D.new()
	test_root.name = "CoopV2LoopbackRoot"
	host.add_child(test_root)

	var host_sess := SpotterCoopSession.new()
	host_sess.name = "HostV2"
	test_root.add_child(host_sess)

	var client_sess := SpotterCoopSession.new()
	client_sess.name = "ClientV2"
	test_root.add_child(client_sess)

	var hres: Dictionary = host_sess.host_session(24910, "Hawk-Lead")
	_assert(bool(hres.get("ok", false)), "Host v2 ENet bind failed", f)
	var use_port: int = int(hres.get("port", 24910))
	var jres: Dictionary = client_sess.join_session("127.0.0.1", use_port, "Kestrel-Spot")
	_assert(bool(jres.get("ok", false)), "Client v2 ENet connect init failed", f)

	for _t: int in range(80):
		host_sess.poll_session()
		client_sess.poll_session()
		if host_sess.is_connected_to_peer() and client_sess.is_connected_to_peer() and host_sess.remote_callsign == "Kestrel-Spot":
			break
		await host.get_tree().process_frame

	_assert(host_sess.is_connected_to_peer() and client_sess.is_connected_to_peer(), "Co-Op v2 loopback failed to connect", f)

	# 1. Avatar state replication + real Blender CharacterVisualRig spawn & stance transform
	var avatar_pos := Vector3(14.5, 2.0, -32.25)
	_assert(client_sess.send_avatar_state(avatar_pos, 1.2, "CROUCH", true, "subarctic_snow"), "send_avatar_state failed", f)
	_assert(not client_sess.send_avatar_state(Vector3(NAN, 0.0, 0.0), 0.0, "STAND"), "send_avatar_state must reject NaN coords", f)
	_assert(not client_sess.send_avatar_state(avatar_pos, 0.0, "FLYING"), "send_avatar_state must reject invalid stance", f)

	for _t: int in range(60):
		host_sess.poll_session()
		client_sess.poll_session()
		if host_sess.remote_peer_avatars.size() >= 1:
			break
		await host.get_tree().process_frame

	_assert(host_sess.remote_peer_avatars.size() == 1, "Host did not receive spotter avatar state", f)
	if host_sess.remote_peer_avatars.size() >= 1:
		var remote_id: int = int(host_sess.remote_peer_avatars.keys()[0])
		var st: Dictionary = host_sess.remote_peer_avatars[remote_id] as Dictionary
		_assert(str(st.get("stance", "")) == "CROUCH" and bool(st.get("holding_breath", false)), "Replicated stance/breath mismatch", f)
		var rig: CharacterVisualRig = host_sess.spawn_or_update_remote_avatar(remote_id, test_root, "subarctic_snow")
		_assert(rig != null and rig.skeleton != null, "Remote spotter avatar must load real Blender Skeleton3D rig", f)
		if rig != null:
			_assert(is_equal_approx(rig.position.y, avatar_pos.y - 0.35), "CROUCH stance offset must lower avatar rig", f)
			# Update to PRONE and verify pitch tilts cleanly
			client_sess.send_avatar_state(avatar_pos + Vector3(1.0, 0.0, 0.0), 0.5, "PRONE", false, "subarctic_snow")
			for _t2: int in range(60):
				host_sess.poll_session()
				client_sess.poll_session()
				if str((host_sess.remote_peer_avatars.get(remote_id, {}) as Dictionary).get("stance", "")) == "PRONE":
					break
				await host.get_tree().process_frame
			_assert(rig.rotation.x < -0.5, "PRONE stance must tilt remote avatar rig", f)
			p += 1

	# 2. Deterministic weather/wind seed sync
	var host_atmo := AtmosphereController.new()
	var host_wind := WindField3D.new()
	var client_atmo := AtmosphereController.new()
	var client_wind := WindField3D.new()
	var sync_wind := Vector3(4.8, 0.0, -1.5)
	_assert(host_sess.send_weather_sync(7741, "overcast_windy", 16.25, sync_wind, 1.4), "send_weather_sync failed", f)
	_assert(host_sess.apply_weather_sync_to(host_atmo, host_wind), "host apply_weather_sync_to failed", f)

	for _t: int in range(60):
		host_sess.poll_session()
		client_sess.poll_session()
		if not client_sess.synced_weather_state.is_empty():
			break
		await host.get_tree().process_frame

	_assert(client_sess.apply_weather_sync_to(client_atmo, client_wind), "client apply_weather_sync_to failed", f)
	var sample_pt := Vector3(25.0, 12.0, -240.0)
	var w_host: Vector3 = host_wind.sample_wind_at(sample_pt, true)
	var w_client: Vector3 = client_wind.sample_wind_at(sample_pt, true)
	_assert(w_host.distance_to(w_client) < 0.001, "Deterministic weather/wind sync mismatch: %s vs %s" % [str(w_host), str(w_client)], f)
	_assert(client_atmo.current_weather_id == "overcast_windy" and is_equal_approx(client_atmo.time_of_day_hours, 16.25), "Atmosphere weather/time sync mismatch", f)
	if w_host.distance_to(w_client) < 0.001:
		p += 1
	host_atmo.free()
	client_atmo.free()

	# 3. Quick-ping radial wheel relayed over ENet
	var wheel := PingWheelOverlay.new()
	wheel._ready()
	wheel.open_wheel(Vector2(640.0, 360.0))
	_assert(wheel.update_pointer(Vector2(640.0, 300.0)) == "ENEMY", "Top sector must select ENEMY", f)
	_assert(wheel.update_pointer(Vector2(710.0, 360.0)) == "WIND_CALL", "Right sector must select WIND_CALL", f)
	var ping_res: Dictionary = wheel.confirm_selection(client_sess, Vector3(40.0, 1.0, -300.0), 4.8)
	_assert(bool(ping_res.get("ok", false)) and bool(ping_res.get("network_sent", false)), "PingWheel confirm_selection must transmit over ENet", f)

	for _t: int in range(60):
		host_sess.poll_session()
		client_sess.poll_session()
		if host_sess.active_tactical_pings.size() >= 1:
			break
		await host.get_tree().process_frame

	_assert(host_sess.active_tactical_pings.size() == 1, "Host did not replicate tactical ping packet", f)
	if host_sess.active_tactical_pings.size() >= 1:
		var rp: Dictionary = host_sess.active_tactical_pings[0]
		_assert(str(rp.get("ping_type", "")) == "WIND_CALL" and is_equal_approx(float(rp.get("wind_call_mps", 0.0)), 4.8), "Replicated tactical ping fields mismatch", f)
		p += 1
	wheel.free()

	# 4. Malformed packet rejection (security hardening)
	var rej_before: int = host_sess.rejected_packet_count
	var huge := PackedByteArray()
	huge.resize(SpotterCoopSession.MAX_PACKET_BYTES + 128)
	host_sess._on_peer_packet(99, huge)
	host_sess._on_peer_packet(99, var_to_bytes("not_a_dict"))
	host_sess._on_peer_packet(99, var_to_bytes({"type": "avatar_state", "world_pos": [NAN, 0.0, 0.0], "yaw_rad": 0.0, "stance": "STAND"}))
	host_sess._on_peer_packet(99, var_to_bytes({"type": "avatar_state", "world_pos": [0.0, 0.0, 0.0], "yaw_rad": 0.0, "stance": "NOCLIP"}))
	host_sess._on_peer_packet(99, var_to_bytes({"type": "tactical_ping", "ping": {"ping_type": "HACKED", "world_pos": [0.0, 0.0, 0.0]}}))
	host_sess._on_peer_packet(99, var_to_bytes({"type": "weather_sync", "weather": {"base_wind_mps": [INF, 0.0, 0.0], "time_of_day_hours": 12.0, "gust_amplitude_mps": 1.0}}))
	var rej_delta: int = host_sess.rejected_packet_count - rej_before
	_assert(rej_delta == 6, "Expected 6 malformed packets rejected, got %d" % rej_delta, f)
	_assert(not host_sess.remote_peer_avatars.has(99), "Malformed avatar packets must not populate state", f)
	if rej_delta == 6:
		p += 1

	client_sess.close_session()
	host_sess.close_session()
	test_root.queue_free()
	await host.get_tree().process_frame

	return {"passed": p, "fails": f}


func _test_ping_wheel_ui_and_hud_integration() -> Dictionary:
	var p: int = 0
	var f: Array[String] = []

	var hud := TacticalHudController.new()
	hud.auto_listen_events = false
	hud._ready()

	_assert(hud.toggle_ping_wheel(true, Vector2(500.0, 300.0)), "HUD must open PingWheelOverlay", f)
	var pw: PingWheelOverlay = hud.get_ping_wheel()
	_assert(pw != null and pw.is_wheel_open(), "PingWheelOverlay must report open", f)
	_assert(pw.update_pointer(Vector2(500.0, 305.0)) == "", "Inner deadzone must clear sector", f)
	_assert(pw.update_pointer(Vector2(500.0, 380.0)) == "COVER", "Bottom sector must select COVER", f)
	_assert(pw.update_pointer(Vector2(420.0, 300.0)) == "EXFIL", "Left sector must select EXFIL", f)

	var prof := AccessibilityProfile.new()
	prof.reduced_motion = true
	hud.apply_accessibility_settings(prof)
	_assert(pw.reduced_motion, "AccessibilityProfile.reduced_motion must propagate to PingWheelOverlay", f)

	hud.set_cutscene_hidden(true)
	_assert(not pw.is_wheel_open(), "Cutscene must close PingWheelOverlay", f)

	var confirm_local: Dictionary = {}
	pw.open_wheel()
	pw.select_sector(2) # COVER
	confirm_local = pw.confirm_selection()
	_assert(bool(confirm_local.get("ok", false)) and str(confirm_local.get("ping_type", "")) == "COVER", "Sector index selection must confirm COVER", f)

	hud.free()
	if f.is_empty():
		p += 2
	return {"passed": p, "fails": f}
