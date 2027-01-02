extends Node

signal session_status_changed(status_text: String)
signal lan_hosts_updated(hosts: Array)

const DEFAULT_PORT := 24590
const DISCOVERY_PORT := 24591
const DISCOVERY_PROTOCOL := 1
const DISCOVERY_GAME := "MECH_JOCKEYS_BOUNTY"
const MAX_RECONNECT_ATTEMPTS := 3
const RECONNECT_DELAY := 1.5
const RELAY_PACKET_MAGIC := "MJE1"
const RELAY_PACKET_HEADER_SIZE := 29
const RELAY_PACKET_MAC_SIZE := 32
const RELAY_PACKET_MAX_SIZE := 1472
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
var last_server_ping_ms := -1
var discovery_socket: PacketPeerUDP
var host_beacon_socket: PacketPeerUDP
var discovery_active := false
var host_advertise_timer := 0.0
var discovered_hosts: Array[Dictionary] = []
var peer_ping_timestamps: Dictionary = {}
var relay_bridge_socket: PacketPeerUDP
var relay_bridge_role := ""
var relay_bridge_address := ""
var relay_bridge_port := 0
var relay_game_port := DEFAULT_PORT
var relay_game_peer_address := ""
var relay_game_peer_port := 0
var relay_session_id := ""
var relay_session_token := ""
var relay_registration_timer := 0.0
var relay_encryption_key: PackedByteArray = PackedByteArray()
var relay_authentication_key: PackedByteArray = PackedByteArray()
var relay_send_sequence := 0
var relay_receive_windows: Dictionary = {}
var relay_crypto := Crypto.new()
const RELAY_REGISTRATION_INTERVAL := 5.0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func host(port: int = DEFAULT_PORT) -> bool:
	if not _valid_port(port):
		_set_status("HOST FAILED // PORT MUST BE BETWEEN 1 AND 65535")
		return false
	close_session()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(port, 1)
	if result != OK:
		_set_status("HOST FAILED // PORT %d // ERROR %d" % [port, result])
		return false
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = true
	last_port = port
	_start_host_advertising()
	_set_status("HOSTING BOUNTY // PORT %d // WAITING FOR RIVAL" % port)
	return true

func join(address: String, port: int = DEFAULT_PORT) -> bool:
	var clean_address := address.strip_edges()
	if not _valid_host_address(clean_address):
		_set_status("INVALID HOST ADDRESS // ENTER AN IP ADDRESS OR HOSTNAME")
		return false
	if not _valid_port(port):
		_set_status("INVALID HOST PORT // USE 1 TO 65535")
		return false
	close_session()
	last_address = clean_address
	last_port = port
	return _start_client_connection(false)

func get_local_ipv4_addresses() -> PackedStringArray:
	var addresses := PackedStringArray()
	for value in IP.get_local_addresses():
		var address := str(value).strip_edges()
		if not _is_valid_ipv4_address(address):
			continue
		if address.begins_with("127.") or address.begins_with("169.254."):
			continue
		if not addresses.has(address):
			addresses.append(address)
	return addresses

func _valid_port(port: int) -> bool:
	return port >= 1 and port <= 65535

func _is_valid_ipv4_address(address: String) -> bool:
	var octets := address.split(".")
	if octets.size() != 4:
		return false
	for octet in octets:
		if octet.is_empty() or octet.length() > 3 or not octet.is_valid_int():
			return false
		var value := octet.to_int()
		if value < 0 or value > 255:
			return false
	return true

func _is_valid_ipv6_group(group: String) -> bool:
	if group.is_empty() or group.length() > 4:
		return false
	for index in range(group.length()):
		var code := group.to_lower().unicode_at(index)
		var is_hex := (code >= 48 and code <= 57) or (code >= 97 and code <= 102)
		if not is_hex:
			return false
	return true

func _is_valid_ipv6_address(address: String) -> bool:
	var candidate := address.to_lower()
	if not candidate.contains(":") or candidate.contains("%") or candidate.count("::") > 1:
		return false
	var groups: Array = []
	if candidate.contains("::"):
		var halves := candidate.split("::")
		if halves.size() != 2:
			return false
		var left: Array = [] if halves[0].is_empty() else halves[0].split(":")
		var right: Array = [] if halves[1].is_empty() else halves[1].split(":")
		groups.append_array(left)
		groups.append_array(right)
		if groups.size() >= 8:
			return false
	else:
		groups = candidate.split(":")
		if groups.size() != 8:
			return false
	for group in groups:
		if not _is_valid_ipv6_group(str(group)):
			return false
	return true

func _valid_host_address(address: String) -> bool:
	var candidate := address.strip_edges()
	if candidate.is_empty() or candidate.length() > 253:
		return false
	if candidate.to_lower() == "localhost" or _is_valid_ipv4_address(candidate) or _is_valid_ipv6_address(candidate):
		return true
	if candidate.contains(" ") or candidate.contains("/") or candidate.contains("\\") or candidate.contains(":"):
		return false
	var labels := candidate.split(".")
	if labels.is_empty():
		return false
	for label in labels:
		if label.is_empty() or label.length() > 63 or label.begins_with("-") or label.ends_with("-"):
			return false
		for index in range(label.length()):
			var code := label.unicode_at(index)
			var valid_character := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 45
			if not valid_character:
				return false
	return true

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
	_stop_relay_bridge()
	stop_lan_discovery()
	_stop_host_advertising()
	is_online = false
	is_host = false
	reconnect_pending = false
	reconnect_attempts = 0
	reconnect_timer = 0.0
	last_address = ""
	last_port = DEFAULT_PORT
	latency_ms = -1
	server_clock_offset_ms = 0
	last_server_ping_ms = -1
	peer_ping_timestamps.clear()
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_set_status("OFFLINE")

func _process(delta: float) -> void:
	_process_relay_bridge(delta)
	_process_lan_discovery(delta)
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
			ping_timer = 0.2
			rpc_id(1, "_ping_server", Time.get_ticks_msec())

func start_lan_discovery() -> bool:
	stop_lan_discovery()
	discovered_hosts.clear()
	discovery_socket = PacketPeerUDP.new()
	var bind_result := discovery_socket.bind(DISCOVERY_PORT, "*")
	if bind_result != OK:
		discovery_socket.close()
		discovery_socket = null
		_set_status("LAN DISCOVERY UNAVAILABLE // ENTER HOST IP MANUALLY")
		return false
	discovery_socket.set_broadcast_enabled(true)
	discovery_active = true
	lan_hosts_updated.emit(discovered_hosts.duplicate(true))
	_set_status("SCANNING LOCAL NETWORK // MANUAL IP ENTRY REMAINS AVAILABLE")
	return true

func stop_lan_discovery() -> void:
	if discovery_socket != null:
		discovery_socket.close()
		discovery_socket = null
	discovery_active = false
	discovered_hosts.clear()
	lan_hosts_updated.emit(discovered_hosts.duplicate(true))

func get_discovered_hosts() -> Array[Dictionary]:
	return discovered_hosts.duplicate(true)

func _start_host_advertising() -> void:
	_stop_host_advertising()
	host_beacon_socket = PacketPeerUDP.new()
	var bind_result := host_beacon_socket.bind(0, "*")
	if bind_result != OK:
		host_beacon_socket.close()
		host_beacon_socket = null
		return
	host_beacon_socket.set_broadcast_enabled(true)
	host_beacon_socket.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	host_advertise_timer = 0.0

func _stop_host_advertising() -> void:
	if host_beacon_socket != null:
		host_beacon_socket.close()
		host_beacon_socket = null
	host_advertise_timer = 0.0

func _process_lan_discovery(delta: float) -> void:
	if is_host and host_beacon_socket != null:
		host_advertise_timer -= delta
		if host_advertise_timer <= 0.0:
			host_advertise_timer = 1.5
			var beacon := {"game":DISCOVERY_GAME,"protocol":DISCOVERY_PROTOCOL,"port":last_port,"host":OS.get_name()}
			host_beacon_socket.put_packet(JSON.stringify(beacon).to_utf8_buffer())
	if not discovery_active or discovery_socket == null:
		return
	var changed := false
	while discovery_socket.get_available_packet_count() > 0:
		var packet_text := discovery_socket.get_packet().get_string_from_utf8()
		var parsed := _parse_lan_beacon(packet_text, discovery_socket.get_packet_ip())
		if parsed.is_empty():
			continue
		changed = _upsert_discovered_host(parsed) or changed
	var now_ms := Time.get_ticks_msec()
	for index in range(discovered_hosts.size() - 1, -1, -1):
		if now_ms - int(discovered_hosts[index].get("last_seen_ms", now_ms)) > 6500:
			discovered_hosts.remove_at(index)
			changed = true
	if changed:
		lan_hosts_updated.emit(discovered_hosts.duplicate(true))

func _upsert_discovered_host(host: Dictionary) -> bool:
	var address := str(host.get("address", ""))
	var port := int(host.get("port", 0))
	if address.is_empty() or port < 1 or port > 65535:
		return false
	var entry := {"address":address,"port":port,"host":str(host.get("host", "LOCAL HOST")),"last_seen_ms":Time.get_ticks_msec()}
	for index in range(discovered_hosts.size()):
		if str(discovered_hosts[index].get("address", "")) != address:
			continue
		var previous: Dictionary = discovered_hosts[index]
		var changed := int(previous.get("port", 0)) != port or str(previous.get("host", "")) != str(entry["host"])
		discovered_hosts[index] = entry
		return changed
	discovered_hosts.append(entry)
	return true

func _parse_lan_beacon(packet_text: String, sender_ip: String) -> Dictionary:
	if sender_ip.strip_edges().is_empty():
		return {}
	var payload: Variant = JSON.parse_string(packet_text)
	if typeof(payload) != TYPE_DICTIONARY:
		return {}
	var beacon: Dictionary = payload
	if str(beacon.get("game", "")) != DISCOVERY_GAME or int(beacon.get("protocol", 0)) != DISCOVERY_PROTOCOL:
		return {}
	var advertised_port := int(beacon.get("port", 0))
	if advertised_port < 1 or advertised_port > 65535:
		return {}
	return {"address":sender_ip,"port":advertised_port,"host":str(beacon.get("host", "LOCAL HOST"))}

@rpc("any_peer", "call_remote", "unreliable")
func _ping_server(client_sent_ms: int) -> void:
	if not is_online or not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	var now_ms := Time.get_ticks_msec()
	if not _ping_request_allowed(sender, now_ms):
		return
	rpc_id(sender, "_pong_client", client_sent_ms, now_ms)

func _ping_request_allowed(peer_id: int, now_ms: int) -> bool:
	if peer_id <= 0:
		return false
	var previous_ms := int(peer_ping_timestamps.get(peer_id, -1000000))
	if now_ms - previous_ms < 150:
		return false
	peer_ping_timestamps[peer_id] = now_ms
	return true

func remote_timestamp_is_valid(peer_id: int, challenge_ms: int, timestamp_ms: int) -> bool:
	if not is_host or peer_id <= 0 or challenge_ms <= 0 or timestamp_ms < challenge_ms:
		return false
	var now_ms := Time.get_ticks_msec()
	var latest_challenge := int(peer_ping_timestamps.get(peer_id, -1))
	return challenge_ms == latest_challenge and now_ms - challenge_ms <= 250 and timestamp_ms <= now_ms + 100 and now_ms - timestamp_ms <= 350

@rpc("authority", "call_remote", "unreliable")
func _pong_client(client_sent_ms: int, server_sent_ms: int) -> void:
	if is_host or not is_online:
		return
	var now_ms := Time.get_ticks_msec()
	latency_ms = maxi(0, now_ms - client_sent_ms)
	server_clock_offset_ms = server_sent_ms - int((client_sent_ms + now_ms) / 2)
	last_server_ping_ms = server_sent_ms

func _on_peer_connected(peer_id: int) -> void:
	if not is_online or not is_host:
		return
	_set_status("RIVAL CONNECTED // PEER %d // AUTHORITATIVE BOUNTY ACTIVE" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	peer_ping_timestamps.erase(peer_id)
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
	server_clock_offset_ms = 0
	last_server_ping_ms = -1
	ping_timer = 0.0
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

func start_relayed_host(game_port: int, relay_address: String, relay_port: int, session_id: String, relay_token: String, transport_key: String) -> bool:
	if not _valid_port(game_port) or not _valid_host_address(relay_address) or not _valid_port(relay_port):
		_set_status("RELAY HOST FAILED // INVALID GAME OR RELAY ENDPOINT")
		return false
	close_session()
	peer = ENetMultiplayerPeer.new()
	peer.set_bind_ip("127.0.0.1")
	var result := peer.create_server(game_port, 1)
	if result != OK:
		_set_status("RELAY HOST FAILED // ENET ERROR %d" % result)
		return false
	multiplayer.multiplayer_peer = peer
	if not _start_relay_bridge("host", game_port, relay_address, relay_port, session_id, relay_token, transport_key):
		peer.close()
		peer = null
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		return false
	is_online = true
	is_host = true
	last_port = game_port
	_start_host_advertising()
	_set_status("PUBLIC RELAY HOST // REGISTERING SESSION")
	return true

func start_relayed_client(relay_address: String, relay_port: int, session_id: String, relay_token: String, transport_key: String) -> bool:
	if not _valid_host_address(relay_address) or not _valid_port(relay_port):
		_set_status("RELAY JOIN FAILED // INVALID RELAY ENDPOINT")
		return false
	close_session()
	if not _start_relay_bridge("client", 0, relay_address, relay_port, session_id, relay_token, transport_key):
		return false
	var local_port := relay_bridge_socket.get_local_port()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client("127.0.0.1", local_port)
	if result != OK:
		_stop_relay_bridge()
		_set_status("RELAY JOIN FAILED // ENET ERROR %d" % result)
		return false
	multiplayer.multiplayer_peer = peer
	last_address = "127.0.0.1"
	last_port = local_port
	is_online = true
	is_host = false
	ping_timer = 0.25
	_set_status("PUBLIC RELAY CLIENT // CONNECTING")
	return true

func _start_relay_bridge(role: String, game_port: int, relay_address: String, relay_port: int, session_id: String, relay_token: String, transport_key: String) -> bool:
	if not ["host", "client"].has(role) or not _is_uuid(session_id) or not _is_hex_string(relay_token, 64) or not _is_hex_string(transport_key, 64):
		_set_status("RELAY REGISTRATION FAILED // INVALID SESSION CREDENTIALS")
		return false
	relay_bridge_socket = PacketPeerUDP.new()
	var bind_result := relay_bridge_socket.bind(0, "*")
	if bind_result != OK:
		relay_bridge_socket.close()
		relay_bridge_socket = null
		_set_status("RELAY SOCKET FAILED // ERROR %d" % bind_result)
		return false
	relay_bridge_role = role
	relay_game_port = game_port
	relay_bridge_address = IP.resolve_hostname(relay_address, IP.TYPE_IPV4)
	if relay_bridge_address.is_empty():
		relay_bridge_socket.close()
		relay_bridge_socket = null
		relay_bridge_role = ""
		_set_status("RELAY DNS LOOKUP FAILED")
		return false
	relay_bridge_port = relay_port
	relay_session_id = session_id
	relay_session_token = relay_token
	var master_key := _decode_hex_key(transport_key)
	if master_key.size() != 32:
		_stop_relay_bridge()
		_set_status("RELAY ENCRYPTION KEY INVALID")
		return false
	relay_encryption_key = relay_crypto.hmac_digest(HashingContext.HASH_SHA256, master_key, "MJ-BOUNTY-ENC-V1".to_utf8_buffer())
	relay_authentication_key = relay_crypto.hmac_digest(HashingContext.HASH_SHA256, master_key, "MJ-BOUNTY-MAC-V1".to_utf8_buffer())
	relay_send_sequence = 0
	relay_receive_windows.clear()
	relay_registration_timer = 0.0
	relay_game_peer_address = ""
	relay_game_peer_port = 0
	relay_bridge_socket.set_dest_address(relay_bridge_address, relay_bridge_port)
	if not _send_relay_registration():
		_stop_relay_bridge()
		_set_status("RELAY REGISTRATION SEND FAILED")
		return false
	relay_registration_timer = RELAY_REGISTRATION_INTERVAL
	return true

func _send_relay_registration() -> bool:
	if relay_bridge_socket == null or relay_session_id.is_empty() or relay_session_token.is_empty():
		return false
	relay_bridge_socket.set_dest_address(relay_bridge_address, relay_bridge_port)
	var registration := {"type":"MJ_RELAY_REGISTER","session":relay_session_id,"role":relay_bridge_role,"token":relay_session_token}
	return relay_bridge_socket.put_packet(JSON.stringify(registration).to_utf8_buffer()) == OK

func _stop_relay_bridge() -> void:
	if relay_bridge_socket != null:
		relay_bridge_socket.close()
		relay_bridge_socket = null
	relay_bridge_role = ""
	relay_bridge_address = ""
	relay_bridge_port = 0
	relay_game_peer_address = ""
	relay_game_peer_port = 0
	relay_session_id = ""
	relay_session_token = ""
	relay_registration_timer = 0.0
	relay_encryption_key.clear()
	relay_authentication_key.clear()
	relay_send_sequence = 0
	relay_receive_windows.clear()

func _process_relay_bridge(delta: float) -> void:
	if relay_bridge_socket == null:
		return
	relay_registration_timer -= delta
	if relay_registration_timer <= 0.0:
		relay_registration_timer = RELAY_REGISTRATION_INTERVAL
		if not _send_relay_registration():
			_set_status("PUBLIC RELAY REGISTRATION RETRY PENDING")
	while relay_bridge_socket.get_available_packet_count() > 0:
		var packet := relay_bridge_socket.get_packet()
		var sender_address := relay_bridge_socket.get_packet_ip()
		var sender_port := relay_bridge_socket.get_packet_port()
		if sender_address == relay_bridge_address and sender_port == relay_bridge_port:
			var packet_text := packet.get_string_from_utf8()
			if packet_text.begins_with("{"):
				var control: Variant = JSON.parse_string(packet_text)
				if typeof(control) == TYPE_DICTIONARY:
					var control_type := str(control.get("type", ""))
					if control_type == "MJ_RELAY_REJECTED":
						_set_status("PUBLIC RELAY REJECTED // " + str(control.get("reason", "unknown")))
						continue
					if control_type == "MJ_RELAY_REGISTERED" or control_type == "MJ_RELAY_READY":
						if control_type == "MJ_RELAY_READY":
							_set_status("PUBLIC RELAY READY // " + relay_bridge_role.to_upper())
						continue
			var decrypted_packet := _decrypt_relay_datagram(packet)
			if decrypted_packet.is_empty():
				continue
			if relay_bridge_role == "host":
				relay_bridge_socket.set_dest_address("127.0.0.1", relay_game_port)
				relay_bridge_socket.put_packet(decrypted_packet)
			elif relay_game_peer_port > 0:
				relay_bridge_socket.set_dest_address(relay_game_peer_address, relay_game_peer_port)
				relay_bridge_socket.put_packet(decrypted_packet)
			continue
		if sender_address != "127.0.0.1":
			continue
		if relay_bridge_role == "host" and sender_port == relay_game_port:
			var encrypted_packet := _encrypt_relay_datagram(packet)
			if not encrypted_packet.is_empty():
				relay_bridge_socket.set_dest_address(relay_bridge_address, relay_bridge_port)
				relay_bridge_socket.put_packet(encrypted_packet)
		elif relay_bridge_role == "client":
			relay_game_peer_address = sender_address
			relay_game_peer_port = sender_port
			var encrypted_packet := _encrypt_relay_datagram(packet)
			if not encrypted_packet.is_empty():
				relay_bridge_socket.set_dest_address(relay_bridge_address, relay_bridge_port)
				relay_bridge_socket.put_packet(encrypted_packet)

func _set_status(value: String) -> void:
	status_text = value
	session_status_changed.emit(status_text)

func _is_hex_string(value: String, expected_length: int) -> bool:
	if value.length() != expected_length:
		return false
	for index in range(value.length()):
		var code := value.to_lower().unicode_at(index)
		if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 102)):
			return false
	return true

func _is_uuid(value: String) -> bool:
	if value.length() != 36:
		return false
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if index in [8, 13, 18, 23]:
			if code != 45:
				return false
		else:
			var lower_code := value.to_lower().unicode_at(index)
			if not ((lower_code >= 48 and lower_code <= 57) or (lower_code >= 97 and lower_code <= 102)):
				return false
	return true

func _decode_hex_key(value: String) -> PackedByteArray:
	if not _is_hex_string(value, 64):
		return PackedByteArray()
	var output := PackedByteArray()
	for index in range(0, value.length(), 2):
		var high := value.to_lower().unicode_at(index)
		var low := value.to_lower().unicode_at(index + 1)
		var high_value := high - 48 if high <= 57 else high - 87
		var low_value := low - 48 if low <= 57 else low - 87
		output.append((high_value << 4) | low_value)
	return output

func _encrypt_relay_datagram(plain_packet: PackedByteArray) -> PackedByteArray:
	if relay_encryption_key.size() != 32 or relay_authentication_key.size() != 32 or plain_packet.is_empty():
		return PackedByteArray()
	var padding_size := 16 - (plain_packet.size() % 16)
	var padded := plain_packet.duplicate()
	for _index in range(padding_size):
		padded.append(padding_size)
	var iv := relay_crypto.generate_random_bytes(16)
	if iv.size() != 16:
		return PackedByteArray()
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_ENCRYPT, relay_encryption_key, iv) != OK:
		return PackedByteArray()
	var ciphertext := aes.update(padded)
	aes.finish()
	if ciphertext.is_empty():
		return PackedByteArray()
	var header := RELAY_PACKET_MAGIC.to_utf8_buffer()
	header.append(0 if relay_bridge_role == "host" else 1)
	var sequence_bytes := PackedByteArray()
	sequence_bytes.resize(8)
	sequence_bytes.encode_u64(0, relay_send_sequence)
	header.append_array(sequence_bytes)
	header.append_array(iv)
	var authenticated := relay_session_id.to_utf8_buffer()
	authenticated.append_array(header)
	authenticated.append_array(ciphertext)
	var mac := relay_crypto.hmac_digest(HashingContext.HASH_SHA256, relay_authentication_key, authenticated)
	var result := header
	result.append_array(ciphertext)
	result.append_array(mac)
	if result.size() > RELAY_PACKET_MAX_SIZE:
		return PackedByteArray()
	relay_send_sequence += 1
	return result

func _decrypt_relay_datagram(packet: PackedByteArray) -> PackedByteArray:
	if relay_encryption_key.size() != 32 or relay_authentication_key.size() != 32:
		return PackedByteArray()
	if packet.size() < RELAY_PACKET_HEADER_SIZE + 16 + RELAY_PACKET_MAC_SIZE or packet.size() > RELAY_PACKET_MAX_SIZE:
		return PackedByteArray()
	if packet.slice(0, 4) != RELAY_PACKET_MAGIC.to_utf8_buffer():
		return PackedByteArray()
	var sender_role_code := int(packet[4])
	var expected_role_code := 1 if relay_bridge_role == "host" else 0
	if sender_role_code != expected_role_code:
		return PackedByteArray()
	var sequence := int(packet.decode_u64(5))
	var ciphertext_end := packet.size() - RELAY_PACKET_MAC_SIZE
	var ciphertext := packet.slice(RELAY_PACKET_HEADER_SIZE, ciphertext_end)
	if ciphertext.is_empty() or ciphertext.size() % 16 != 0:
		return PackedByteArray()
	var received_mac := packet.slice(ciphertext_end, packet.size())
	var authenticated := relay_session_id.to_utf8_buffer()
	authenticated.append_array(packet.slice(0, ciphertext_end))
	var expected_mac := relay_crypto.hmac_digest(HashingContext.HASH_SHA256, relay_authentication_key, authenticated)
	if not relay_crypto.constant_time_compare(expected_mac, received_mac):
		return PackedByteArray()
	var iv := packet.slice(13, RELAY_PACKET_HEADER_SIZE)
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, relay_encryption_key, iv) != OK:
		return PackedByteArray()
	var plain_padded := aes.update(ciphertext)
	aes.finish()
	if plain_padded.is_empty():
		return PackedByteArray()
	var padding_size := int(plain_padded[plain_padded.size() - 1])
	if padding_size < 1 or padding_size > 16 or padding_size > plain_padded.size():
		return PackedByteArray()
	for index in range(plain_padded.size() - padding_size, plain_padded.size()):
		if int(plain_padded[index]) != padding_size:
			return PackedByteArray()
	if not _accept_relay_sequence(sender_role_code, sequence):
		return PackedByteArray()
	plain_padded.resize(plain_padded.size() - padding_size)
	return plain_padded

func _accept_relay_sequence(role_code: int, sequence: int) -> bool:
	var role_name := "host" if role_code == 0 else "client"
	var state: Dictionary = relay_receive_windows.get(role_name, {"highest":-1,"bitmap":0})
	var highest := int(state.get("highest", -1))
	var bitmap := int(state.get("bitmap", 0))
	if sequence > highest:
		var shift := sequence - highest
		bitmap = 1 if shift >= 32 else ((bitmap << shift) | 1)
		highest = sequence
	else:
		var offset := highest - sequence
		if offset >= 32:
			return false
		var mask := 1 << offset
		if (bitmap & mask) != 0:
			return false
		bitmap |= mask
	relay_receive_windows[role_name] = {"highest":highest,"bitmap":bitmap}
	return true

