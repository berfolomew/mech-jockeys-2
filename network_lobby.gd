extends Control

var address_input: LineEdit
var port_input: SpinBox
var status_label: Label
var local_address_label: Label
var host_list: OptionButton
var discover_button: Button
var matchmaking_endpoint_input: LineEdit
var matchmaking_token_input: LineEdit
var matchmaking_button: Button
var matchmaking_cancel_button: Button
var matchmaking_status: Label
var matchmaking_request: HTTPRequest
var matchmaking_base_url := ""
var matchmaking_ticket := ""
var matchmaking_active := false
var matchmaking_request_active := false
var matchmaking_request_kind := ""
var matchmaking_cancel_requested := false
var matchmaking_poll_timer := 0.0

func _ready() -> void:
	matchmaking_request = HTTPRequest.new()
	matchmaking_request.timeout = 20.0
	add_child(matchmaking_request)
	matchmaking_request.request_completed.connect(_on_matchmaking_request_completed)
	_build_interface()
	NetworkSession.lan_hosts_updated.connect(_refresh_discovered_hosts)

func _exit_tree() -> void:
	NetworkSession.stop_lan_discovery()
	if matchmaking_request != null and matchmaking_request_active:
		matchmaking_request.cancel_request()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#081321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 480)
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	var title := Label.new()
	title.text = "BOUNTY NETWORK // DIRECT CONNECTION"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#6de4db"))
	content.add_child(title)
	var detail := Label.new()
	detail.text = "LOCAL PLAY // Put both devices on the same home Wi-Fi. One device hosts; the other scans or enters the host device's LAN IPv4 address below. Both use UDP port %d. Public matchmaking is separate." % NetworkSession.DEFAULT_PORT
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color", Color("#a8bad0"))
	content.add_child(detail)
	var host_button := Button.new()
	host_button.text = "HOST BOUNTY MATCH"
	host_button.custom_minimum_size.y = 58
	host_button.pressed.connect(_host_match)
	content.add_child(host_button)
	var local_address_heading := Label.new()
	local_address_heading.text = "THIS DEVICE // LOCAL NETWORK ADDRESS"
	content.add_child(local_address_heading)
	local_address_label = Label.new()
	local_address_label.name = "LocalNetworkAddress"
	local_address_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	local_address_label.add_theme_color_override("font_color", Color("#74e6a5"))
	content.add_child(local_address_label)
	var copy_address_button := Button.new()
	copy_address_button.name = "CopyLocalNetworkAddress"
	copy_address_button.text = "COPY FIRST LAN ADDRESS"
	copy_address_button.custom_minimum_size.y = 40
	copy_address_button.pressed.connect(_copy_local_address)
	content.add_child(copy_address_button)
	_refresh_local_addresses()
	var address_label := Label.new()
	address_label.text = "JOIN HOST IP ADDRESS"
	content.add_child(address_label)
	address_input = LineEdit.new()
	address_input.name = "HostAddressInput"
	address_input.placeholder_text = "Example: 192.168.1.25"
	address_input.text = ""
	address_input.custom_minimum_size.y = 46
	content.add_child(address_input)
	var port_label := Label.new()
	port_label.text = "UDP PORT // DEFAULT %d" % NetworkSession.DEFAULT_PORT
	content.add_child(port_label)
	port_input = SpinBox.new()
	port_input.name = "NetworkPortInput"
	port_input.min_value = 1
	port_input.max_value = 65535
	port_input.step = 1
	port_input.rounded = true
	port_input.value = NetworkSession.DEFAULT_PORT
	port_input.custom_minimum_size.y = 42
	content.add_child(port_input)
	discover_button = Button.new()
	discover_button.name = "LanDiscoverButton"
	discover_button.text = "SCAN LOCAL NETWORK"
	discover_button.custom_minimum_size.y = 42
	discover_button.pressed.connect(_discover_lan_hosts)
	content.add_child(discover_button)
	host_list = OptionButton.new()
	host_list.name = "LanHostList"
	host_list.custom_minimum_size.y = 42
	host_list.add_item("NO LOCAL HOSTS FOUND")
	host_list.set_item_disabled(0, true)
	host_list.item_selected.connect(_on_discovered_host_selected)
	content.add_child(host_list)
	var join_button := Button.new()
	join_button.text = "JOIN BOUNTY MATCH"
	join_button.custom_minimum_size.y = 58
	join_button.pressed.connect(_join_match)
	content.add_child(join_button)
	var matchmaking_heading := Label.new()
	matchmaking_heading.text = "PUBLIC MATCHMAKING // SERVICE CONNECTION"
	matchmaking_heading.add_theme_font_size_override("font_size", 18)
	matchmaking_heading.add_theme_color_override("font_color", Color("#6de4db"))
	content.add_child(matchmaking_heading)
	var matchmaking_note := Label.new()
	matchmaking_note.text = "Connect to a self-hosted Bounty matchmaking service. When its UDP relay is configured, both players use an authenticated relay tunnel and neither player needs inbound port forwarding. Relayed packets use a per-match encryption key, AES-256-CBC, HMAC-SHA256 authentication and replay rejection. Use HTTPS for public matchmaking so session credentials and keys are not exposed in transit. Without relay configuration, matchmaking falls back to direct host connectivity. Service URL, token and session key are runtime-only."
	matchmaking_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	matchmaking_note.add_theme_color_override("font_color", Color("#a8bad0"))
	content.add_child(matchmaking_note)
	matchmaking_endpoint_input = LineEdit.new()
	matchmaking_endpoint_input.name = "MatchmakingServiceEndpoint"
	matchmaking_endpoint_input.placeholder_text = "https://service.example/api/matchmaking"
	matchmaking_endpoint_input.custom_minimum_size.y = 42
	content.add_child(matchmaking_endpoint_input)
	matchmaking_token_input = LineEdit.new()
	matchmaking_token_input.name = "MatchmakingServiceToken"
	matchmaking_token_input.placeholder_text = "OPTIONAL SERVICE BEARER TOKEN"
	matchmaking_token_input.secret = true
	matchmaking_token_input.custom_minimum_size.y = 42
	content.add_child(matchmaking_token_input)
	var matchmaking_actions := HBoxContainer.new()
	matchmaking_actions.add_theme_constant_override("separation", 8)
	content.add_child(matchmaking_actions)
	matchmaking_button = Button.new()
	matchmaking_button.name = "QuickMatchButton"
	matchmaking_button.text = "FIND PUBLIC MATCH"
	matchmaking_button.custom_minimum_size = Vector2(210, 48)
	matchmaking_button.pressed.connect(_request_matchmaking_queue)
	matchmaking_actions.add_child(matchmaking_button)
	matchmaking_cancel_button = Button.new()
	matchmaking_cancel_button.name = "CancelMatchmakingButton"
	matchmaking_cancel_button.text = "CANCEL SEARCH"
	matchmaking_cancel_button.custom_minimum_size = Vector2(160, 48)
	matchmaking_cancel_button.disabled = true
	matchmaking_cancel_button.pressed.connect(_cancel_matchmaking)
	matchmaking_actions.add_child(matchmaking_cancel_button)
	matchmaking_status = Label.new()
	matchmaking_status.name = "MatchmakingStatus"
	matchmaking_status.text = "PUBLIC MATCHMAKING // NOT CONNECTED"
	matchmaking_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	matchmaking_status.add_theme_color_override("font_color", Color("#a8bad0"))
	content.add_child(matchmaking_status)
	status_label = Label.new()
	status_label.text = NetworkSession.status_text
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("#ffc66d"))
	content.add_child(status_label)
	var back_button := Button.new()
	back_button.text = "BACK TO COMMAND DECK"
	back_button.pressed.connect(func():
		NetworkSession.close_session()
		get_tree().change_scene_to_file("res://hub.tscn"))
	content.add_child(back_button)


func _process(delta: float) -> void:
	if not matchmaking_active or matchmaking_request_active:
		return
	matchmaking_poll_timer -= delta
	if matchmaking_poll_timer <= 0.0:
		_poll_matchmaking_queue()

func _matchmaking_headers() -> PackedStringArray:
	var headers := PackedStringArray(["Content-Type: application/json"])
	var token := matchmaking_token_input.text.strip_edges()
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	return headers

func _request_matchmaking_queue() -> void:
	if matchmaking_request_active or matchmaking_active:
		matchmaking_status.text = "MATCHMAKING REQUEST ALREADY ACTIVE"
		return
	var endpoint := matchmaking_endpoint_input.text.strip_edges().trim_suffix("/")
	if not (endpoint.begins_with("https://") or endpoint.begins_with("http://")):
		matchmaking_status.text = "INVALID SERVICE URL // ENTER AN HTTP(S) MATCHMAKING BASE URL"
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	if not _is_secure_matchmaking_endpoint(endpoint):
		matchmaking_status.text = "HTTPS REQUIRED // CLEAR-TEXT HTTP IS ALLOWED ONLY FOR LOOPBACK DEVELOPMENT"
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	matchmaking_base_url = endpoint
	matchmaking_ticket = ""
	var payload := {"game":NetworkSession.DISCOVERY_GAME,"protocol":NetworkSession.DISCOVERY_PROTOCOL,"mode":"BOUNTY","platform":OS.get_name(),"client":"MECH_JOCKEYS","port":int(port_input.value)}
	var error := matchmaking_request.request(matchmaking_base_url + "/queue", _matchmaking_headers(), HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		matchmaking_status.text = "MATCHMAKING REQUEST FAILED TO START // ERROR %d" % error
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	matchmaking_request_active = true
	matchmaking_request_kind = "queue"
	matchmaking_button.disabled = true
	matchmaking_cancel_button.disabled = false
	matchmaking_status.text = "PUBLIC MATCHMAKING // REQUESTING QUEUE ENTRY"
	matchmaking_status.add_theme_color_override("font_color", Color("#ffc66d"))

func _poll_matchmaking_queue() -> void:
	if matchmaking_ticket.is_empty():
		matchmaking_active = false
		return
	var error := matchmaking_request.request(matchmaking_base_url + "/queue/" + matchmaking_ticket, _matchmaking_headers(), HTTPClient.METHOD_GET)
	if error != OK:
		matchmaking_status.text = "MATCHMAKING POLL FAILED TO START // ERROR %d" % error
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		matchmaking_active = false
		matchmaking_button.disabled = false
		matchmaking_cancel_button.disabled = true
		return
	matchmaking_request_active = true
	matchmaking_request_kind = "poll"

func _cancel_matchmaking() -> void:
	matchmaking_active = false
	matchmaking_poll_timer = 0.0
	matchmaking_cancel_requested = true
	matchmaking_cancel_button.disabled = true
	matchmaking_button.disabled = false
	if matchmaking_request_active:
		matchmaking_status.text = "MATCHMAKING // CANCELLING AFTER CURRENT SERVICE RESPONSE"
		return
	_send_matchmaking_cancel()

func _send_matchmaking_cancel() -> void:
	matchmaking_cancel_requested = false
	if matchmaking_ticket.is_empty() or matchmaking_base_url.is_empty():
		matchmaking_status.text = "MATCHMAKING SEARCH CANCELLED LOCALLY"
		return
	var error := matchmaking_request.request(matchmaking_base_url + "/cancel", _matchmaking_headers(), HTTPClient.METHOD_POST, JSON.stringify({"ticket":matchmaking_ticket}))
	if error == OK:
		matchmaking_request_active = true
		matchmaking_request_kind = "cancel"
		matchmaking_status.text = "MATCHMAKING // CANCELLING QUEUE TICKET"
	else:
		matchmaking_status.text = "LOCAL SEARCH CANCELLED // SERVICE CANCEL ERROR %d" % error

func _parse_matchmaking_payload(body: PackedByteArray) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(body.get_string_from_utf8()) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	var payload: Dictionary = parser.data
	var state_value: Variant = payload.get("status", "")
	var ticket_value: Variant = payload.get("ticket", "")
	if typeof(state_value) != TYPE_STRING or typeof(ticket_value) != TYPE_STRING:
		return {}
	var state := str(state_value).to_lower()
	var ticket := str(ticket_value)
	if ticket.is_empty() or ticket.length() > 128:
		return {}
	for index in range(ticket.length()):
		var code := ticket.unicode_at(index)
		var allowed := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 45 or code == 95
		if not allowed:
			return {}
	if state == "waiting":
		return {"status":"waiting","ticket":ticket}
	if state == "matched":
		var address_value: Variant = payload.get("address", "")
		var port_value: Variant = payload.get("port", 0)
		var role_value: Variant = payload.get("role", "")
		if typeof(address_value) != TYPE_STRING or typeof(port_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(port_value)) or not is_equal_approx(float(port_value), roundf(float(port_value))) or typeof(role_value) != TYPE_STRING:
			return {}
		var address := str(address_value).strip_edges()
		var port := int(port_value)
		if not bool(NetworkSession.call("_valid_host_address", address)) or not bool(NetworkSession.call("_valid_port", port)):
			return {}
		var role := str(role_value)
		if not ["host", "client"].has(role):
			return {}
		var result := {"status":"matched","ticket":ticket,"address":address,"port":port,"role":role}
		var relay_host_value: Variant = payload.get("relay_host", "")
		if typeof(relay_host_value) != TYPE_STRING:
			return {}
		var relay_host := str(relay_host_value).strip_edges()
		if not relay_host.is_empty():
			var relay_port_value: Variant = payload.get("relay_port", 0)
			var relay_session_value: Variant = payload.get("relay_session", "")
			var relay_token_value: Variant = payload.get("relay_token", "")
			var transport_key_value: Variant = payload.get("transport_key", "")
			if typeof(relay_port_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(relay_port_value)) or not is_equal_approx(float(relay_port_value), roundf(float(relay_port_value))) or typeof(relay_session_value) != TYPE_STRING or typeof(relay_token_value) != TYPE_STRING or typeof(transport_key_value) != TYPE_STRING:
				return {}
			var relay_port := int(relay_port_value)
			var relay_session := str(relay_session_value)
			var relay_token := str(relay_token_value)
			var transport_key := str(transport_key_value)
			if not bool(NetworkSession.call("_valid_host_address", relay_host)) or not bool(NetworkSession.call("_valid_port", relay_port)):
				return {}
			if not _is_uuid(relay_session) or not _is_hex_string(relay_token, 64) or not _is_hex_string(transport_key, 64):
				return {}
			result["relay_host"] = relay_host
			result["relay_port"] = relay_port
			result["relay_session"] = relay_session
			result["relay_token"] = relay_token
			result["transport_key"] = transport_key
		return result
	return {}

func _on_matchmaking_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	matchmaking_request_active = false
	if matchmaking_request_kind == "cancel":
		matchmaking_request_kind = ""
		matchmaking_cancel_requested = false
		matchmaking_status.text = "MATCHMAKING SEARCH CANCELLED"
		return
	if matchmaking_cancel_requested:
		var pending_cancel_payload := _parse_matchmaking_payload(body) if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300 else {}
		if matchmaking_ticket.is_empty() and not pending_cancel_payload.is_empty():
			matchmaking_ticket = str(pending_cancel_payload.get("ticket", ""))
		matchmaking_request_kind = ""
		matchmaking_active = false
		matchmaking_button.disabled = false
		matchmaking_cancel_button.disabled = true
		_send_matchmaking_cancel()
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		matchmaking_active = false
		matchmaking_button.disabled = false
		matchmaking_cancel_button.disabled = true
		matchmaking_status.text = "MATCHMAKING SERVICE FAILURE // TRANSPORT %d // HTTP %d" % [result, response_code]
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var payload := _parse_matchmaking_payload(body)
	if payload.is_empty():
		matchmaking_active = false
		matchmaking_button.disabled = false
		matchmaking_cancel_button.disabled = true
		matchmaking_status.text = "MATCHMAKING RESPONSE REJECTED // INVALID TICKET, STATUS OR ENDPOINT"
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	matchmaking_ticket = str(payload.get("ticket", ""))
	if str(payload.get("status", "")) == "waiting":
		matchmaking_active = true
		matchmaking_poll_timer = 2.5
		matchmaking_cancel_button.disabled = false
		matchmaking_status.text = "PUBLIC MATCHMAKING // QUEUED // SEARCHING FOR RIVAL"
		matchmaking_status.add_theme_color_override("font_color", Color("#ffc66d"))
		return
	matchmaking_active = false
	matchmaking_button.disabled = false
	matchmaking_cancel_button.disabled = true
	var address := str(payload.get("address", ""))
	var port := int(payload.get("port", NetworkSession.DEFAULT_PORT))
	var role := str(payload.get("role", "client"))
	matchmaking_status.text = "MATCH FOUND // %s // UDP %d" % [role.to_upper(), port]
	var connection_started := false
	if payload.has("relay_host"):
		var relay_host := str(payload.get("relay_host", ""))
		var relay_port := int(payload.get("relay_port", 0))
		var relay_session := str(payload.get("relay_session", ""))
		var relay_token := str(payload.get("relay_token", ""))
		var transport_key := str(payload.get("transport_key", ""))
		connection_started = NetworkSession.start_relayed_host(port, relay_host, relay_port, relay_session, relay_token, transport_key) if role == "host" else NetworkSession.start_relayed_client(relay_host, relay_port, relay_session, relay_token, transport_key)
	else:
		connection_started = NetworkSession.host(port) if role == "host" else NetworkSession.join(address, port)
	if connection_started:
		get_tree().change_scene_to_file("res://arena.tscn")
	else:
		matchmaking_status.text = "MATCH CONNECTION FAILED // " + NetworkSession.status_text
		matchmaking_status.add_theme_color_override("font_color", Color("#ff8069"))
	matchmaking_request_kind = ""

func _refresh_local_addresses() -> void:
	if not is_instance_valid(local_address_label):
		return
	var addresses := NetworkSession.get_local_ipv4_addresses()
	local_address_label.text = "\n".join(addresses) if not addresses.is_empty() else "NO LAN IPv4 ADDRESS DETECTED // CONNECT BOTH DEVICES TO THE SAME WI-FI"
	local_address_label.add_theme_color_override("font_color", Color("#74e6a5") if not addresses.is_empty() else Color("#ffc66d"))

func _copy_local_address() -> void:
	var addresses := NetworkSession.get_local_ipv4_addresses()
	if addresses.is_empty():
		status_label.text = "NO LAN ADDRESS AVAILABLE // CHECK WI-FI CONNECTION"
		return
	DisplayServer.clipboard_set(str(addresses[0]))
	status_label.text = "LAN ADDRESS COPIED // " + str(addresses[0])

func _discover_lan_hosts() -> void:
	if NetworkSession.start_lan_discovery():
		status_label.text = NetworkSession.status_text
	else:
		status_label.text = NetworkSession.status_text

func _refresh_discovered_hosts(hosts: Array) -> void:
	if not is_instance_valid(host_list):
		return
	host_list.clear()
	if hosts.is_empty():
		host_list.add_item("NO LOCAL HOSTS FOUND // ENTER IP MANUALLY")
		host_list.set_item_disabled(0, true)
		return
	for index in range(hosts.size()):
		var host: Dictionary = hosts[index]
		host_list.add_item("%s // %s:%d" % [str(host.get("host", "LOCAL HOST")), str(host.get("address", "")), int(host.get("port", NetworkSession.DEFAULT_PORT))])
		host_list.set_item_metadata(index, {"address":str(host.get("address", "")), "port":int(host.get("port", NetworkSession.DEFAULT_PORT))})
	host_list.select(0)
	_on_discovered_host_selected(0)

func _on_discovered_host_selected(index: int) -> void:
	if index < 0 or index >= host_list.item_count or host_list.is_item_disabled(index):
		return
	var metadata: Variant = host_list.get_item_metadata(index)
	if typeof(metadata) == TYPE_DICTIONARY:
		address_input.text = str(metadata.get("address", ""))
		port_input.value = clampi(int(metadata.get("port", NetworkSession.DEFAULT_PORT)), 1, 65535)
	else:
		address_input.text = str(metadata)

func _host_match() -> void:
	if NetworkSession.host(int(port_input.value)):
		get_tree().change_scene_to_file("res://arena.tscn")
	else:
		status_label.text = NetworkSession.status_text

func _join_match() -> void:
	if NetworkSession.join(address_input.text, int(port_input.value)):
		get_tree().change_scene_to_file("res://arena.tscn")
	else:
		status_label.text = NetworkSession.status_text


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

func _is_secure_matchmaking_endpoint(endpoint: String) -> bool:
	if endpoint.begins_with("https://"):
		return true
	if not endpoint.begins_with("http://"):
		return false
	var authority := endpoint.trim_prefix("http://").split("/", false, 1)[0].to_lower()
	return authority == "localhost" or authority.begins_with("localhost:") or authority == "127.0.0.1" or authority.begins_with("127.0.0.1:") or authority == "[::1]" or authority.begins_with("[::1]:")
