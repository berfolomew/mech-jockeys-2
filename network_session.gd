extends Node

signal session_status_changed(status_text: String)

const DEFAULT_PORT := 24590
const MAX_RECONNECT_ATTEMPTS := 3
const RECONNECT_DELAY := 1.5
var is_online := false
var is_host := false
var status_text := "OFFLINE"
var peer: ENetMultiplayerPeer
var last_address := ""
var last_port := DEFAULT_PORT
var reconnect_pending := false
var reconnect_attempts := 0
var reconnect_timer := 0.0
var ping_timer := 0.0
var latency_ms := -1
var server_clock_offset_ms := 0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func host(port: int = DEFAULT_PORT) -> bool:
	close_session()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(port, 1)
	if result != OK:
		_set_status("HOST FAILED // PORT %d // ERROR %d" % [port, result])
		return false
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = true
	_set_status("HOSTING BOUNTY // PORT %d // WAITING FOR RIVAL" % port)
	return true

func join(address: String, port: int = DEFAULT_PORT) -> bool:
	var clean_address := address.strip_edges()
	if clean_address.is_empty():
		_set_status("ENTER THE HOST IP ADDRESS")
		return false
	close_session()
	last_address = clean_address
	last_port = port
	return _start_client_connection(false)

func _start_client_connection(is_reconnect: bool) -> bool:
	if peer != null:
		peer.close()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client(last_address, last_port)
	if result != OK:
		is_online = false
		is_host = false
		_set_status("RECONNECT FAILED // ERROR %d" % result if is_reconnect else "CONNECTION FAILED // ERROR %d" % result)
		if is_reconnect:
			reconnect_pending = true
			reconnect_timer = RECONNECT_DELAY
		return false
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = false
	ping_timer = 0.25
	_set_status("RECONNECTING TO %s:%d" % [last_address, last_port] if is_reconnect else "CONNECTING TO %s:%d" % [last_address, last_port])
	return true

func has_remote_peer() -> bool:
	return is_online and is_host and multiplayer.get_peers().size() > 0

func client_connected() -> bool:
	return is_online and not is_host and peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func retry_connection() -> bool:
	if last_address.is_empty():
		_set_status("NO PREVIOUS HOST ADDRESS")
		return false
	reconnect_pending = false
	reconnect_attempts = 0
	return _start_client_connection(true)

func connection_quality_text() -> String:
	if not is_online:
		return status_text
	if is_host:
		return status_text
	return "%s // RTT %s" % [status_text, ("%dms" % latency_ms) if latency_ms >= 0 else "MEASURING"]

func close_session() -> void:
	is_online = false
	is_host = false
	reconnect_pending = false
	reconnect_attempts = 0
	reconnect_timer = 0.0
	last_address = ""
	last_port = DEFAULT_PORT
	latency_ms = -1
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_set_status("OFFLINE")

func _process(delta: float) -> void:
	if reconnect_pending and not is_online:
		reconnect_timer -= delta
		if reconnect_timer <= 0.0:
			if reconnect_attempts >= MAX_RECONNECT_ATTEMPTS:
				reconnect_pending = false
				_set_status("RECONNECT FAILED // %d ATTEMPTS EXHAUSTED" % MAX_RECONNECT_ATTEMPTS)
			else:
				reconnect_attempts += 1
				_start_client_connection(true)
	if is_online and not is_host and client_connected():
		ping_timer -= delta
		if ping_timer <= 0.0:
			ping_timer = 1.0
			rpc_id(1, "_ping_server", Time.get_ticks_msec())

@rpc("any_peer", "call_remote", "unreliable")
func _ping_server(client_sent_ms: int) -> void:
	if not is_online or not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	rpc_id(sender, "_pong_client", client_sent_ms, Time.get_ticks_msec())

@rpc("authority", "call_remote", "unreliable")
func _pong_client(client_sent_ms: int, server_sent_ms: int) -> void:
	if is_host or not is_online:
		return
	var now_ms := Time.get_ticks_msec()
	latency_ms = maxi(0, now_ms - client_sent_ms)
	server_clock_offset_ms = server_sent_ms - int((client_sent_ms + now_ms) / 2)

func _on_peer_connected(peer_id: int) -> void:
	if not is_online or not is_host:
		return
	_set_status("RIVAL CONNECTED // PEER %d // AUTHORITATIVE BOUNTY ACTIVE" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if not is_online or not is_host:
		return
	_set_status("RIVAL DISCONNECTED // PEER %d // LOCAL RIVAL ACTIVE" % peer_id)

func _on_connected_to_server() -> void:
	if not is_online or is_host:
		return
	var was_reconnecting := reconnect_attempts > 0 or reconnect_pending
	reconnect_pending = false
	reconnect_attempts = 0
	latency_ms = -1
	_set_status("RECONNECTED // BOUNTY HOST" if was_reconnecting else "CONNECTED // BOUNTY HOST")

func _schedule_reconnect(reason: String) -> void:
	is_online = false
	is_host = false
	if last_address.is_empty():
		_set_status(reason)
		return
	reconnect_pending = true
	reconnect_timer = RECONNECT_DELAY
	_set_status("%s // AUTO-RECONNECT %d/%d" % [reason, reconnect_attempts, MAX_RECONNECT_ATTEMPTS])

func _on_connection_failed() -> void:
	if not is_online and not reconnect_pending:
		return
	_schedule_reconnect("CONNECTION LOST")

func _on_server_disconnected() -> void:
	if not is_online and not reconnect_pending:
		return
	_schedule_reconnect("SERVER DISCONNECTED")

func _set_status(value: String) -> void:
	status_text = value
	session_status_changed.emit(status_text)
