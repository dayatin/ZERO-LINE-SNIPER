class_name SpotterCoopSession
extends Node

## Real-Time Co-Op Spotter Networking over ENetMultiplayerPeer / SceneMultiplayer (Stage 25.3).
## Supports isolated Host & Client UDP/ENet peer sessions on LAN or localhost loopback (127.0.0.1),
## replicating 3D LRF target pins, live wind/elevation DOPE callouts, and Spotter Assist hit claims.

signal session_state_changed(state_name: String, peer_count: int, detail: String)
signal peer_target_pin_received(pin: Dictionary)
signal peer_dope_callout_received(callout: Dictionary)
signal spotter_assist_awarded(assist: Dictionary)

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
const MAX_PINS := 16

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
var sent_packet_count: int = 0
var received_packet_count: int = 0
var spotter_assists_count: int = 0
var last_error: String = ""

var _next_pin_uid: int = 1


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
	connected_peer_ids.clear()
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
	session_state_changed.emit(STATE_NAMES[int(conn_state)], connected_peer_ids.size(), "Peer %d joined" % id)


func _on_peer_disconnected(id: int) -> void:
	connected_peer_ids.erase(id)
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
	var decoded: Variant = bytes_to_var(packet)
	if typeof(decoded) != TYPE_DICTIONARY:
		return
	var d := decoded as Dictionary
	received_packet_count += 1
	var ptype: String = str(d.get("type", ""))

	if ptype == "hello":
		remote_callsign = str(d.get("callsign", "Spotter"))
		session_state_changed.emit(STATE_NAMES[int(conn_state)], connected_peer_ids.size(), "Linked with %s" % remote_callsign)
	elif ptype == "target_pin":
		var raw_pin: Dictionary = d.get("pin", {}) as Dictionary
		var coords: Array = raw_pin.get("world_pos", [0.0, 0.0, 0.0]) as Array
		var wpos := Vector3(float(coords[0]), float(coords[1]), float(coords[2])) if coords.size() >= 3 else Vector3.ZERO
		var normalized := {
			"pin_id": int(raw_pin.get("pin_id", 0)),
			"peer_id": peer_id,
			"kind": "SPOTTER_PIN",
			"target_name": str(raw_pin.get("target_name", "SPOTTER PIN")),
			"pos": wpos,
			"world_pos": wpos,
			"distance_m": float(raw_pin.get("distance_m", 0.0)),
			"callsign": str(raw_pin.get("callsign", remote_callsign)),
		}
		active_peer_pins.append(normalized)
		if active_peer_pins.size() > MAX_PINS:
			active_peer_pins.remove_at(0)
		peer_target_pin_received.emit(normalized)
	elif ptype == "dope_callout":
		var callout: Dictionary = (d.get("callout", {}) as Dictionary).duplicate(true)
		callout["peer_id"] = peer_id
		received_callouts.append(callout)
		if received_callouts.size() > 24:
			received_callouts.remove_at(0)
		peer_dope_callout_received.emit(callout)
	elif ptype == "assist_claim":
		spotter_assists_count += 1
		var coords_a: Array = d.get("world_pos", [0.0, 0.0, 0.0]) as Array
		var wpos_a := Vector3(float(coords_a[0]), float(coords_a[1]), float(coords_a[2])) if coords_a.size() >= 3 else Vector3.ZERO
		spotter_assist_awarded.emit({
			"target_name": str(d.get("target_name", "Target")),
			"world_pos": wpos_a,
			"distance_m": float(d.get("distance_m", 0.0)),
			"xp_bonus": int(d.get("xp_bonus", 65)),
			"shooter_peer_id": peer_id,
		})
