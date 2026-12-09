extends RefCounted

## Integration Tests for Subphase 25.3 — Real-Time Co-Op Spotter Networking
## (ENetMultiplayerPeer Loopback Handshake, Target Pin & DOPE Sync, HUD Compass & Assist XP).


func _assert(cond: bool, msg: String, fails: Array[String]) -> void:
	if not cond:
		fails.append(msg)


func run_tests_with_host(host: Node) -> Dictionary:
	var passed: int = 0
	var fails: Array[String] = []

	var t1 := await _test_enet_loopback_handshake_and_replication(host)
	passed += int(t1["passed"])
	fails.append_array(t1["fails"])

	var t2 := _test_menu_coop_buttons_and_progression_roundtrip()
	passed += int(t2["passed"])
	fails.append_array(t2["fails"])

	return {"passed": passed, "failed": fails.size(), "errors": fails}


func _test_enet_loopback_handshake_and_replication(host: Node) -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var test_root := Node.new()
	test_root.name = "CoopLoopbackRoot"
	host.add_child(test_root)

	var host_sess := SpotterCoopSession.new()
	host_sess.name = "HostSession"
	test_root.add_child(host_sess)

	var client_sess := SpotterCoopSession.new()
	client_sess.name = "ClientSession"
	test_root.add_child(client_sess)

	var host_res: Dictionary = host_sess.host_session(24850, "Hawk-One")
	_assert(bool(host_res.get("ok", false)), "ENet server failed to bind loopback port: %s" % str(host_res.get("error", "")), f)
	var use_port: int = int(host_res.get("port", 24850))

	var join_res: Dictionary = client_sess.join_session("127.0.0.1", use_port, "Kestrel-Two")
	_assert(bool(join_res.get("ok", false)), "ENet client failed to initiate loopback connection", f)

	# Pump both isolated SceneMultiplayers over UDP loopback until connected & hello exchanged
	for _tick: int in range(80):
		host_sess.poll_session()
		client_sess.poll_session()
		if host_sess.is_connected_to_peer() and client_sess.is_connected_to_peer() and host_sess.remote_callsign == "Kestrel-Two" and client_sess.remote_callsign == "Hawk-One":
			break
		await host.get_tree().process_frame

	_assert(host_sess.is_connected_to_peer(), "Host ENetMultiplayerPeer did not accept loopback client", f)
	_assert(client_sess.is_connected_to_peer(), "Client ENetMultiplayerPeer did not connect to loopback server", f)
	_assert(host_sess.remote_callsign == "Kestrel-Two", "Host did not receive client callsign hello", f)
	_assert(client_sess.remote_callsign == "Hawk-One", "Client did not receive host callsign hello", f)

	# Spotter broadcasts LRF target pin + RK4 wind/elevation DOPE callout
	var client_relay := SpotterCoopRelay.new()
	client_relay.callsign = "Kestrel-Two"
	client_relay.coop_session = client_sess
	test_root.add_child(client_relay)

	var host_relay := SpotterCoopRelay.new()
	host_relay.callsign = "Hawk-One"
	host_relay.coop_session = host_sess
	test_root.add_child(host_relay)

	var solver := BallisticsSolver.new()
	solver.wind_field.base_wind_mps = Vector3(3.6, 0.0, 0.0)
	solver.wind_field.gust_amplitude_mps = 0.0
	var ammo := AmmoSpec.new()
	ammo.id = "762_match"
	ammo.muzzle_velocity_mps = 860.0
	ammo.ballistic_coefficient_g7 = 0.245
	ammo.bullet_mass_kg = 0.01134

	var pin_pos := Vector3(12.0, 2.0, -420.0)
	var bcast: Dictionary = client_relay.broadcast_target_pin("VanguardOfficer_420m", pin_pos, 420.0, solver, ammo, Vector3.ZERO)
	_assert(bool(bcast.get("ok", false)), "Spotter failed to transmit LRF target pin over ENet", f)

	for _tick: int in range(60):
		host_sess.poll_session()
		client_sess.poll_session()
		if host_sess.active_peer_pins.size() >= 1 and host_sess.received_callouts.size() >= 1:
			break
		await host.get_tree().process_frame

	_assert(host_sess.active_peer_pins.size() == 1, "Host did not replicate Spotter LRF pin packet", f)
	if host_sess.active_peer_pins.size() >= 1:
		var rp: Dictionary = host_sess.active_peer_pins[0]
		_assert(str(rp.get("target_name", "")) == "VanguardOfficer_420m", "Replicated pin target_name mismatch", f)
		_assert(is_equal_approx(float(rp.get("distance_m", 0.0)), 420.0), "Replicated pin distance mismatch", f)
		_assert((rp.get("world_pos", Vector3.ZERO) as Vector3).distance_to(pin_pos) < 0.05, "Replicated pin world_pos mismatch", f)

	_assert(host_sess.received_callouts.size() == 1, "Host did not receive replicated DOPE callout packet", f)
	if host_sess.received_callouts.size() >= 1:
		var rc: Dictionary = host_sess.received_callouts[0]
		_assert(float(rc.get("elev_mil", 0.0)) > 1.0, "Replicated DOPE elevation MIL should be positive at 420m", f)
		_assert(absf(float(rc.get("wind_mil", 0.0))) > 0.1, "Replicated DOPE windage MIL should reflect 3.6 m/s crosswind", f)

	# Verify HUD compass integration
	var hud := TacticalHudController.new()
	hud._build_clusters()
	hud.set_coop_state(host_sess.get_status_summary(), host_sess.active_peer_pins)
	hud._rebuild_compass_markers(null)
	var has_spotter_marker: bool = false
	for mk: Dictionary in hud._compass_markers:
		if str(mk.get("kind", "")) == "SPOTTER_PIN":
			has_spotter_marker = true
			break
	_assert(has_spotter_marker, "TacticalHudController must inject SPOTTER_PIN into compass markers", f)
	_assert("CO-OP HOST" in hud._stealth_label.text, "Stealth status bar must show CO-OP HOST connection state", f)
	hud.free()

	# Verify Spotter Assist credit + remote assist_claim sync back to spotter peer
	var prog := ProgressionManager.new()
	var assist_res: Dictionary = host_relay.check_spotter_assist({
		"is_target_hit": true,
		"hit_pos": pin_pos + Vector3(0.4, 0.2, 0.0),
		"target_name": "VanguardOfficer_420m",
		"distance_m": 420.0,
	}, prog)
	_assert(bool(assist_res.get("awarded", false)), "Eliminating spotter-pinned target must award Spotter Assist", f)
	_assert(int(assist_res.get("xp_bonus", 0)) >= 90, "Long-range >=300m Spotter Assist bonus should award >= 90 XP", f)
	_assert(prog.spotter_assists == 1, "ProgressionManager must track spotter_assists increment", f)

	for _tick: int in range(50):
		host_sess.poll_session()
		client_sess.poll_session()
		if client_sess.spotter_assists_count >= 1:
			break
		await host.get_tree().process_frame
	_assert(client_sess.spotter_assists_count == 1, "Spotter client peer must receive assist_claim confirmation over ENet", f)

	# Clean close before queue_free
	client_sess.close_session()
	host_sess.close_session()
	test_root.queue_free()
	await host.get_tree().process_frame

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}


func _test_menu_coop_buttons_and_progression_roundtrip() -> Dictionary:
	var p := 0
	var f: Array[String] = []

	var menu := MainMenuAndPauseController.new()
	var sess := SpotterCoopSession.new()
	menu.bind_systems(null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, sess)
	_assert(menu.btn_coop_host != null and menu.btn_coop_join != null, "MainMenuAndPauseController must build Host/Join Co-Op buttons", f)

	# Toggle Host button cleanly and disconnect
	menu.btn_coop_host.pressed.emit()
	_assert(sess.is_network_active() and sess.role == SpotterCoopSession.Role.HOST_SHOOTER, "Clicking Host button must start ENet server", f)
	_assert("Stop Co-Op Host" in menu.btn_coop_host.text, "Host button label must reflect active host state", f)
	menu.btn_coop_host.pressed.emit()
	_assert(not sess.is_network_active(), "Second Host button click must cleanly close ENet session", f)

	sess.free()
	menu.free()

	# Verify ProgressionManager spotter_assists round-trip
	var prog1 := ProgressionManager.new()
	prog1.record_spotter_assist("RadarGuard", 350.0, 90)
	var serialized: Dictionary = prog1.to_dict()
	var prog2 := ProgressionManager.new()
	prog2.from_dict(serialized)
	_assert(prog2.spotter_assists == 1 and prog2.xp == 90, "ProgressionManager must serialize/deserialize spotter_assists cleanly", f)

	if f.is_empty():
		p += 1
	return {"passed": p, "fails": f}
