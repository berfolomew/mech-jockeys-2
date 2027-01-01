extends Node

signal session_status_changed(status_text: String)

const DEFAULT_PORT := 24590
var is_online := false
var is_host := false
var status_text := "OFFLINE"
var peer: ENetMultiplayerPeer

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
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client(clean_address, port)
	if result != OK:
		_set_status("CONNECTION FAILED // ERROR %d" % result)
		return false
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = false
	_set_status("CONNECTING TO %s:%d" % [clean_address, port])
	return true

func has_remote_peer() -> bool:
	return is_online and is_host and multiplayer.get_peers().size() > 0

func client_connected() -> bool:
	return is_online and not is_host and peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func close_session() -> void:
	is_online = false
	is_host = false
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_set_status("OFFLINE")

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
	_set_status("CONNECTED // BOUNTY HOST")

func _on_connection_failed() -> void:
	if not is_online:
		return
	is_online = false
	is_host = false
	_set_status("CONNECTION FAILED")

func _on_server_disconnected() -> void:
	if not is_online:
		return
	is_online = false
	is_host = false
	_set_status("SERVER DISCONNECTED")

func _set_status(value: String) -> void:
	status_text = value
	session_status_changed.emit(status_text)
