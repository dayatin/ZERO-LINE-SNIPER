class_name SpotterCoopSession
extends Node

## Real-Time Co-Op Spotter Networking over ENetMultiplayerPeer / SceneMultiplayer (Stage 25.3).
## Supports isolated Host & Client UDP/ENet peer sessions on LAN or localhost loopback (127.0.0.1),
## replicating 3D LRF target pins, live wind/elevation DOPE callouts, and Spotter Assist hit claims.

signal session_state_changed(state_name: String, peer_count: int, detail: String)
signal peer_target_pin_received(pin: Dictionary)
signal peer_dope_callout_received(callout: Dictionary)
signal spotter_assist_awarded(assist: Dictionary)
signal peer_avatar_state_received(peer_id: int, state: Dictionary)
signal weather_sync_received(state: Dictionary)
signal tactical_ping_received(ping: Dictionary)

enum Role {
	OFFLINE = 0,
	HOST_SHOOTER = 1,
	CLIENT_SPOTTER = 2,
}

enum ConnState {
	DISCONNECTED = 0,
	LISTENING = 1,
	CONNECTING = 2,
	CONNECTED = 3,
}

const DEFAULT_PORT := 24750
const STATE_NAMES := ["OFFLINE", "LISTENING", "CONNECTING", "CONNECTED"]
const MAX_PEERS := 4
const MAX_PINS := 24
const MAX_PACKET_BYTES := 8192
const MAX_STR_LEN := 64
const MAX_COORD_ABS := 100000.0
const VALID_STANCES := ["STAND", "CROUCH", "PRONE"]
const VALID_PING_TYPES := ["ENEMY", "WIND_CALL", "COVER", "EXFIL"]

var role: Role = Role.OFFLINE
var conn_state: ConnState = ConnState.DISCONNECTED
var local_callsign: String = "Hawk-One"
var remote_callsign: String = "Kestrel-Two"
var bound_port: int = DEFAULT_PORT
var target_host_ip: String = "127.0.0.1"

var enet_peer: ENetMultiplayerPeer = null
var scene_mp: SceneMultiplayer = null
var connected_peer_ids: Array[int] = []
var active_peer_pins: Array[Dictionary] = []
var received_callouts: Array[Dictionary] = []
var remote_peer_avatars: Dictionary = {}
var synced_weather_state: Dictionary = {}
var active_tactical_pings: Array[Dictionary] = []
var sent_packet_count: int = 0
var received_packet_count: int = 0
var rejected_packet_count: int = 0
var spotter_assists_count: int = 0
var last_error: String = ""

var _next_pin_uid: int = 1
var _avatar_seq: int = 0
var _weather_seq: int = 0
var _avatar_nodes: Dictionary = {}


func _process(_delta: float) -> void:
	poll_session()


func _exit_tree() -> void:
	close_session()


func is_network_active() -> bool:
	return conn_state == ConnState.LISTENING or conn_state == ConnState.CONNECTING or conn_state == ConnState.CONNECTED


func is_connected_to_peer() -> bool:
	return conn_state == ConnState.CONNECTED and not connected_peer_ids.is_empty()


func get_status_summary() -> String:
	if conn_state == ConnState.DISCONNECTED:
		return "CO-OP: OFFLINE"
	if role == Role.HOST_SHOOTER:
		return "CO-OP HOST:%d (%d PEER)" % [bound_port, connected_peer_ids.size()]
	if conn_state == ConnState.CONNECTED:
		return "CO-OP SPOTTER (%s)" % remote_callsign
	return "CO-OP CONNECTING (%s:%d)" % [target_host_ip, bound_port]


func host_session(port: int = DEFAULT_PORT, p_callsign: String = "Hawk-One") -> Dictionary:
	close_session()
	local_callsign = p_callsign
	last_error = ""

	var peer := ENetMultiplayerPeer.new()
	var chosen_port: int = port
	var err: Error = ERR_CANT_CREATE
	for offset: int in range(10):
		chosen_port = port + offset
		err = peer.create_server(chosen_port, MAX_PEERS)
		if err == OK:
			break
	if err != OK:
		last_error = "Failed to bind ENet server on port %d..%d (err=%d)" % [port, port + 9, err]
		return {"ok": false, "error": last_error}

	enet_peer = peer
	bound_port = chosen_port
	role = Role.HOST_SHOOTER
	conn_state = ConnState.LISTENING
	_attach_scene_multiplayer(peer)
	session_state_changed.emit(STATE_NAMES[int(conn_state)], 0, "Listening on UDP %d" % bound_port)
	return {"ok": true, "port": bound_port, "role": "HOST"}


func join_session(host_ip: String = "127.0.0.1", port: int = DEFAULT_PORT, p_callsign: String = "Kestrel-Two") -> Dictionary:
	close_session()
	local_callsign = p_callsign
	target_host_ip = host_ip
	bound_port = port
	last_error = ""

	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(host_ip, port)
	if err != OK:
		last_error = "Failed to connect ENet client to %s:%d (err=%d)" % [host_ip, port, err]
		return {"ok": false, "error": last_error}

	enet_peer = peer
	role = Role.CLIENT_SPOTTER
	conn_state = ConnState.CONNECTING
	_attach_scene_multiplayer(peer)
	session_state_changed.emit(STATE_NAMES[int(conn_state)], 0, "Connecting to %s:%d" % [host_ip, port])
	return {"ok": true, "host": host_ip, "port": port, "role": "CLIENT"}


func _attach_scene_multiplayer(peer: ENetMultiplayerPeer) -> void:
	var mp := SceneMultiplayer.new()
	mp.multiplayer_peer = peer
	if is_inside_tree():
		mp.root_path = get_path()
		if get_tree() != null:
			get_tree().set_multiplayer(mp, get_path())
	mp.peer_connected.connect(_on_peer_connected)
	mp.peer_disconnected.connect(_on_peer_disconnected)
	mp.connected_to_server.connect(_on_connected_to_server)
	mp.connection_failed.connect(_on_connection_failed)
	mp.server_disconnected.connect(_on_server_disconnected)
	mp.peer_packet.connect(_on_peer_packet)
	scene_mp = mp


func poll_session() -> void:
	if scene_mp != null:
		scene_mp.poll()


func close_session() -> void:
	if scene_mp != null:
		if scene_mp.peer_connected.is_connected(_on_peer_connected):
			scene_mp.peer_connected.disconnect(_on_peer_connected)
		if scene_mp.peer_disconnected.is_connected(_on_peer_disconnected):
			scene_mp.peer_disconnected.disconnect(_on_peer_disconnected)
		if scene_mp.connected_to_server.is_connected(_on_connected_to_server):
			scene_mp.connected_to_server.disconnect(_on_connected_to_server)
		if scene_mp.connection_failed.is_connected(_on_connection_failed):
			scene_mp.connection_failed.disconnect(_on_connection_failed)
		if scene_mp.server_disconnected.is_connected(_on_server_disconnected):
			scene_mp.server_disconnected.disconnect(_on_server_disconnected)
		if scene_mp.peer_packet.is_connected(_on_peer_packet):
			scene_mp.peer_packet.disconnect(_on_peer_packet)
		scene_mp.multiplayer_peer = null
		scene_mp = null
	if enet_peer != null:
		enet_peer.close()
		enet_peer = null
	if is_inside_tree() and get_tree() != null:
		get_tree().set_multiplayer(null, get_path())
	clear_remote_avatars()
	connected_peer_ids.clear()
	remote_peer_avatars.clear()
	role = Role.OFFLINE
	conn_state = ConnState.DISCONNECTED
	session_state_changed.emit("OFFLINE", 0, "Session closed")


func send_target_pin(target_name: String, world_pos: Vector3, distance_m: float) -> Dictionary:
	var pin := {
		"pin_id": _next_pin_uid,
		"target_name": target_name,
		"world_pos": [world_pos.x, world_pos.y, world_pos.z],
		"distance_m": snappedf(distance_m, 0.5),
		"callsign": local_callsign,
	}
	_next_pin_uid += 1
	var pkt := {
		"type": "target_pin",
		"pin": pin,
	}
	var sent: bool = _broadcast_packet(pkt)
	return {"ok": sent, "pin": pin}


func send_dope_callout(callout: Dictionary) -> bool:
	var pkt := {
		"type": "dope_callout",
		"callout": {
			"callsign": str(callout.get("callsign", local_callsign)),
			"range_m": float(callout.get("range_m", 0.0)),
			"elev_mil": float(callout.get("elev_mil", 0.0)),
			"wind_mil": float(callout.get("wind_mil", 0.0)),
			"wind_mps": float(callout.get("wind_mps", 0.0)),
			"note": str(callout.get("note", "")),
		},
	}
	return _broadcast_packet(pkt)


func send_assist_claim(target_name: String, world_pos: Vector3, distance_m: float, xp_bonus: int) -> bool:
	var pkt := {
		"type": "assist_claim",
		"target_name": target_name,
		"world_pos": [world_pos.x, world_pos.y, world_pos.z],
		"distance_m": snappedf(distance_m, 0.5),
		"xp_bonus": xp_bonus,
	}
	return _broadcast_packet(pkt)


func send_avatar_state(
	world_pos: Vector3,
	yaw_rad: float,
	stance: String = "STAND",
	holding_breath: bool = false,
	biome_id: String = ""
) -> bool:
	var st_norm: String = stance.to_upper().strip_edges()
	if not (st_norm in VALID_STANCES):
		return false
	if not _is_finite_vec3(world_pos) or not is_finite(yaw_rad):
		return false
	_avatar_seq += 1
	var pkt := {
		"type": "avatar_state",
		"seq": _avatar_seq,
		"callsign": local_callsign.left(MAX_STR_LEN),
		"world_pos": [snappedf(world_pos.x, 0.01), snappedf(world_pos.y, 0.01), snappedf(world_pos.z, 0.01)],
		"yaw_rad": snappedf(yaw_rad, 0.001),
		"stance": st_norm,
		"holding_breath": holding_breath,
		"biome_id": biome_id.left(MAX_STR_LEN),
	}
	return _broadcast_packet(pkt)


func send_weather_sync(
	weather_seed: int,
	weather_id: String,
	time_of_day_hours: float,
	base_wind_mps: Vector3,
	gust_amplitude_mps: float
) -> bool:
	if not is_finite(time_of_day_hours) or not _is_finite_vec3(base_wind_mps) or not is_finite(gust_amplitude_mps):
		return false
	_weather_seq += 1
	var state := {
		"seq": _weather_seq,
		"seed": weather_seed,
		"weather_id": weather_id.strip_edges().left(MAX_STR_LEN),
		"time_of_day_hours": fposmod(time_of_day_hours, 24.0),
		"base_wind_mps": [snappedf(base_wind_mps.x, 0.01), snappedf(base_wind_mps.y, 0.01), snappedf(base_wind_mps.z, 0.01)],
		"gust_amplitude_mps": clampf(gust_amplitude_mps, 0.0, 45.0),
	}
	synced_weather_state = {
		"seq": _weather_seq,
		"seed": weather_seed,
		"weather_id": str(state["weather_id"]),
		"time_of_day_hours": float(state["time_of_day_hours"]),
		"base_wind_mps": base_wind_mps,
		"gust_amplitude_mps": float(state["gust_amplitude_mps"]),
	}
	return _broadcast_packet({"type": "weather_sync", "weather": state})


func apply_weather_sync_to(atmo: AtmosphereController = null, wind_field: WindField3D = null) -> bool:
	if synced_weather_state.is_empty():
		return false
	var w_id: String = str(synced_weather_state.get("weather_id", "clear_day"))
	var tod: float = float(synced_weather_state.get("time_of_day_hours", 10.5))
	var b_wind: Vector3 = synced_weather_state.get("base_wind_mps", Vector3.ZERO) as Vector3
	var gust_amp: float = float(synced_weather_state.get("gust_amplitude_mps", 0.0))
	var w_seed: int = int(synced_weather_state.get("seed", 0))
	if atmo != null:
		atmo.time_of_day_hours = tod
		atmo.base_wind_mps = b_wind
		atmo.base_gust_mps = gust_amp
		atmo.current_weather_id = w_id
		atmo.target_weather_id = w_id
		atmo.apply_atmosphere()
	if wind_field != null:
		wind_field.base_wind_mps = b_wind
		wind_field.gust_amplitude_mps = gust_amp
		# Deterministic phase alignment derived from synced seed so host & peer gust identically
		wind_field.time_s = float(abs(w_seed % 3600)) * 0.25
	return true


func send_tactical_ping(
	ping_type: String,
	world_pos: Vector3,
	label: String = "",
	wind_call_mps: float = 0.0
) -> Dictionary:
	var ptype_norm: String = ping_type.to_upper().strip_edges()
	if not (ptype_norm in VALID_PING_TYPES) or not _is_finite_vec3(world_pos) or not is_finite(wind_call_mps):
		return {"ok": false, "error": "invalid_ping"}
	var ping := {
		"ping_id": _next_pin_uid,
		"ping_type": ptype_norm,
		"label": (label if not label.strip_edges().is_empty() else ptype_norm).left(MAX_STR_LEN),
		"world_pos": [snappedf(world_pos.x, 0.05), snappedf(world_pos.y, 0.05), snappedf(world_pos.z, 0.05)],
		"wind_call_mps": clampf(wind_call_mps, -60.0, 60.0),
		"callsign": local_callsign.left(MAX_STR_LEN),
	}
	_next_pin_uid += 1
	var sent: bool = _broadcast_packet({"type": "tactical_ping", "ping": ping})
	return {"ok": sent, "ping": ping}


func spawn_or_update_remote_avatar(peer_id: int, parent_node: Node3D = null, biome_id: String = "boreal_alpine") -> CharacterVisualRig:
	if not remote_peer_avatars.has(peer_id):
		return null
	var st: Dictionary = remote_peer_avatars[peer_id] as Dictionary
	var rig: CharacterVisualRig = _avatar_nodes.get(peer_id, null) as CharacterVisualRig
	if rig == null or not is_instance_valid(rig):
		if parent_node == null:
			return null
		rig = CharacterVisualRig.new()
		rig.name = "SpotterAvatar_%d" % peer_id
		rig.character_glb_path = CharacterVisualRig.CHARACTER_PATHS.get("operator_sniper", "res://assets/characters/chr_operator_sniper_v1.glb")
		rig.enable_hit_zones = false
		parent_node.add_child(rig)
		rig.ensure_loaded()
		var use_biome: String = str(st.get("biome_id", biome_id))
		if use_biome.is_empty():
			use_biome = biome_id
		rig.apply_biome_uniform(use_biome, "operator")
		_avatar_nodes[peer_id] = rig
	var pos: Vector3 = st.get("world_pos", Vector3.ZERO) as Vector3
	var yaw: float = float(st.get("yaw_rad", 0.0))
	var stance: String = str(st.get("stance", "STAND"))
	var crouch_offset_y: float = -0.35 if stance == "CROUCH" else (-0.75 if stance == "PRONE" else 0.0)
	var prone_pitch: float = deg_to_rad(-72.0) if stance == "PRONE" else 0.0
	rig.position = pos + Vector3(0.0, crouch_offset_y, 0.0)
	rig.rotation = Vector3(prone_pitch, yaw, 0.0)
	return rig


func get_remote_avatar_node(peer_id: int) -> CharacterVisualRig:
	var rig: CharacterVisualRig = _avatar_nodes.get(peer_id, null) as CharacterVisualRig
	return rig if (rig != null and is_instance_valid(rig)) else null


func clear_remote_avatars() -> void:
	for k: Variant in _avatar_nodes.keys():
		var rig: Node = _avatar_nodes[k] as Node
		if rig != null and is_instance_valid(rig):
			rig.queue_free()
	_avatar_nodes.clear()


func _is_finite_vec3(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and absf(v.x) <= MAX_COORD_ABS and absf(v.y) <= MAX_COORD_ABS and absf(v.z) <= MAX_COORD_ABS


func _parse_safe_vec3(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY:
		return null
	var arr := raw as Array
	if arr.size() < 3:
		return null
	var x := float(arr[0])
	var y := float(arr[1])
	var z := float(arr[2])
	var v := Vector3(x, y, z)
	return v if _is_finite_vec3(v) else null


func _broadcast_packet(payload: Dictionary) -> bool:
	if scene_mp == null or enet_peer == null or not is_connected_to_peer():
		return false
	var bytes: PackedByteArray = var_to_bytes(payload)
	var err: Error = scene_mp.send_bytes(bytes, 0, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)
	if err == OK:
		sent_packet_count += 1
		return true
	last_error = "send_bytes failed (err=%d)" % err
	return false


func _on_peer_connected(id: int) -> void:
	if not (id in connected_peer_ids):
		connected_peer_ids.append(id)
	if role == Role.HOST_SHOOTER:
		conn_state = ConnState.CONNECTED
	var hello := {"type": "hello", "callsign": local_callsign}
	if scene_mp != null:
		scene_mp.send_bytes(var_to_bytes(hello), id, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)
		sent_packet_count += 1
		if role == Role.HOST_SHOOTER and not synced_weather_state.is_empty():
			var bw: Vector3 = synced_weather_state.get("base_wind_mps", Vector3.ZERO) as Vector3
			var w_pkt := {
				"type": "weather_sync",
				"weather": {
					"seq": int(synced_weather_state.get("seq", 0)),
					"seed": int(synced_weather_state.get("seed", 0)),
					"weather_id": str(synced_weather_state.get("weather_id", "clear_day")),
					"time_of_day_hours": float(synced_weather_state.get("time_of_day_hours", 10.5)),
					"base_wind_mps": [bw.x, bw.y, bw.z],
					"gust_amplitude_mps": float(synced_weather_state.get("gust_amplitude_mps", 0.0)),
				},
			}
			scene_mp.send_bytes(var_to_bytes(w_pkt), id, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)
			sent_packet_count += 1
	session_state_changed.emit(STATE_NAMES[int(conn_state)], connected_peer_ids.size(), "Peer %d joined" % id)


func _on_peer_disconnected(id: int) -> void:
	connected_peer_ids.erase(id)
	remote_peer_avatars.erase(id)
	var rig: Node = _avatar_nodes.get(id, null) as Node
	if rig != null and is_instance_valid(rig):
		rig.queue_free()
	_avatar_nodes.erase(id)
	if role == Role.HOST_SHOOTER and connected_peer_ids.is_empty():
		conn_state = ConnState.LISTENING
	session_state_changed.emit(STATE_NAMES[int(conn_state)], connected_peer_ids.size(), "Peer %d disconnected" % id)


func _on_connected_to_server() -> void:
	conn_state = ConnState.CONNECTED
	if not (1 in connected_peer_ids):
		connected_peer_ids.append(1)
	var hello := {"type": "hello", "callsign": local_callsign}
	if scene_mp != null:
		scene_mp.send_bytes(var_to_bytes(hello), 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)
		sent_packet_count += 1
	session_state_changed.emit("CONNECTED", connected_peer_ids.size(), "Connected to %s:%d" % [target_host_ip, bound_port])


func _on_connection_failed() -> void:
	last_error = "ENet connection failed to %s:%d" % [target_host_ip, bound_port]
	conn_state = ConnState.DISCONNECTED
	session_state_changed.emit("OFFLINE", 0, last_error)


func _on_server_disconnected() -> void:
	connected_peer_ids.clear()
	conn_state = ConnState.DISCONNECTED
	session_state_changed.emit("OFFLINE", 0, "Host disconnected")


func _on_peer_packet(peer_id: int, packet: PackedByteArray) -> void:
	if packet.is_empty() or packet.size() > MAX_PACKET_BYTES:
		rejected_packet_count += 1
		return
	var decoded: Variant = bytes_to_var(packet)
	if typeof(decoded) != TYPE_DICTIONARY:
		rejected_packet_count += 1
		return
	var d := decoded as Dictionary
	var ptype: String = str(d.get("type", "")).left(MAX_STR_LEN)
	if ptype.is_empty():
		rejected_packet_count += 1
		return
	received_packet_count += 1

	if ptype == "hello":
		remote_callsign = str(d.get("callsign", "Spotter")).left(MAX_STR_LEN)
		session_state_changed.emit(STATE_NAMES[int(conn_state)], connected_peer_ids.size(), "Linked with %s" % remote_callsign)
	elif ptype == "target_pin":
		if typeof(d.get("pin", null)) != TYPE_DICTIONARY:
			rejected_packet_count += 1
			return
		var raw_pin: Dictionary = d.get("pin", {}) as Dictionary
		var wpos_v: Variant = _parse_safe_vec3(raw_pin.get("world_pos", null))
		if wpos_v == null:
			rejected_packet_count += 1
			return
		var wpos: Vector3 = wpos_v as Vector3
		var normalized := {
			"pin_id": int(raw_pin.get("pin_id", 0)),
			"peer_id": peer_id,
			"kind": "SPOTTER_PIN",
			"target_name": str(raw_pin.get("target_name", "SPOTTER PIN")).left(MAX_STR_LEN),
			"pos": wpos,
			"world_pos": wpos,
			"distance_m": clampf(float(raw_pin.get("distance_m", 0.0)), 0.0, MAX_COORD_ABS),
			"callsign": str(raw_pin.get("callsign", remote_callsign)).left(MAX_STR_LEN),
		}
		active_peer_pins.append(normalized)
		if active_peer_pins.size() > MAX_PINS:
			active_peer_pins.remove_at(0)
		peer_target_pin_received.emit(normalized)
	elif ptype == "dope_callout":
		if typeof(d.get("callout", null)) != TYPE_DICTIONARY:
			rejected_packet_count += 1
			return
		var callout: Dictionary = (d.get("callout", {}) as Dictionary).duplicate(true)
		callout["peer_id"] = peer_id
		received_callouts.append(callout)
		if received_callouts.size() > 24:
			received_callouts.remove_at(0)
		peer_dope_callout_received.emit(callout)
	elif ptype == "assist_claim":
		var wpos_av: Variant = _parse_safe_vec3(d.get("world_pos", null))
		var wpos_a: Vector3 = (wpos_av as Vector3) if wpos_av != null else Vector3.ZERO
		spotter_assists_count += 1
		spotter_assist_awarded.emit({
			"target_name": str(d.get("target_name", "Target")).left(MAX_STR_LEN),
			"world_pos": wpos_a,
			"distance_m": clampf(float(d.get("distance_m", 0.0)), 0.0, MAX_COORD_ABS),
			"xp_bonus": clampi(int(d.get("xp_bonus", 65)), 0, 1000),
			"shooter_peer_id": peer_id,
		})
	elif ptype == "avatar_state":
		var st_pos_v: Variant = _parse_safe_vec3(d.get("world_pos", null))
		var stance_str: String = str(d.get("stance", "")).to_upper().strip_edges()
		var yaw_v: float = float(d.get("yaw_rad", NAN))
		if st_pos_v == null or not (stance_str in VALID_STANCES) or not is_finite(yaw_v):
			rejected_packet_count += 1
			return
		var seq_in: int = int(d.get("seq", 0))
		if remote_peer_avatars.has(peer_id) and seq_in <= int((remote_peer_avatars[peer_id] as Dictionary).get("seq", -1)):
			return
		var avatar_norm := {
			"peer_id": peer_id,
			"seq": seq_in,
			"callsign": str(d.get("callsign", remote_callsign)).left(MAX_STR_LEN),
			"world_pos": st_pos_v as Vector3,
			"yaw_rad": wrapf(yaw_v, -PI, PI),
			"stance": stance_str,
			"holding_breath": bool(d.get("holding_breath", false)),
			"biome_id": str(d.get("biome_id", "")).left(MAX_STR_LEN),
		}
		remote_peer_avatars[peer_id] = avatar_norm
		if _avatar_nodes.has(peer_id) and is_instance_valid(_avatar_nodes[peer_id]):
			spawn_or_update_remote_avatar(peer_id)
		peer_avatar_state_received.emit(peer_id, avatar_norm)
	elif ptype == "weather_sync":
		if typeof(d.get("weather", null)) != TYPE_DICTIONARY:
			rejected_packet_count += 1
			return
		var rw: Dictionary = d.get("weather", {}) as Dictionary
		var bw_v: Variant = _parse_safe_vec3(rw.get("base_wind_mps", null))
		var tod_v: float = float(rw.get("time_of_day_hours", NAN))
		var gust_v: float = float(rw.get("gust_amplitude_mps", NAN))
		if bw_v == null or not is_finite(tod_v) or not is_finite(gust_v):
			rejected_packet_count += 1
			return
		var w_norm := {
			"seq": int(rw.get("seq", 0)),
			"seed": int(rw.get("seed", 0)),
			"weather_id": str(rw.get("weather_id", "clear_day")).left(MAX_STR_LEN),
			"time_of_day_hours": fposmod(tod_v, 24.0),
			"base_wind_mps": bw_v as Vector3,
			"gust_amplitude_mps": clampf(gust_v, 0.0, 45.0),
		}
		synced_weather_state = w_norm
		weather_sync_received.emit(w_norm)
	elif ptype == "tactical_ping":
		if typeof(d.get("ping", null)) != TYPE_DICTIONARY:
			rejected_packet_count += 1
			return
		var rp: Dictionary = d.get("ping", {}) as Dictionary
		var pt_str: String = str(rp.get("ping_type", "")).to_upper().strip_edges()
		var ppos_v: Variant = _parse_safe_vec3(rp.get("world_pos", null))
		var wc_v: float = float(rp.get("wind_call_mps", 0.0))
		if not (pt_str in VALID_PING_TYPES) or ppos_v == null or not is_finite(wc_v):
			rejected_packet_count += 1
			return
		var p_norm := {
			"ping_id": int(rp.get("ping_id", 0)),
			"peer_id": peer_id,
			"kind": "TACTICAL_PING",
			"ping_type": pt_str,
			"label": str(rp.get("label", pt_str)).left(MAX_STR_LEN),
			"world_pos": ppos_v as Vector3,
			"pos": ppos_v as Vector3,
			"wind_call_mps": clampf(wc_v, -60.0, 60.0),
			"callsign": str(rp.get("callsign", remote_callsign)).left(MAX_STR_LEN),
		}
		active_tactical_pings.append(p_norm)
		if active_tactical_pings.size() > MAX_PINS:
			active_tactical_pings.remove_at(0)
		tactical_ping_received.emit(p_norm)
	else:
		rejected_packet_count += 1
