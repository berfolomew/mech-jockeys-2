extends Control

var address_input: LineEdit
var port_input: SpinBox
var status_label: Label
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
	detail.text = "Host a match or join a rival by IP address or hostname. Both players must use the same reachable UDP port (default %d). Local-network host discovery is available; internet matchmaking and relay services are not yet included." % NetworkSession.DEFAULT_PORT
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color", Color("#a8bad0"))
	content.add_child(detail)
	var host_button := Button.new()
	host_button.text = "HOST BOUNTY MATCH"
	host_button.custom_minimum_size.y = 58
	host_button.pressed.connect(_host_match)
	content.add_child(host_button)
	var address_label := Label.new()
	address_label.text = "HOST IP ADDRESS"
	content.add_child(address_label)
	address_input = LineEdit.new()
	address_input.name = "HostAddressInput"
	address_input.placeholder_text = "Example: 192.168.1.25"
	address_input.text = "127.0.0.1"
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
	matchmaking_note.text = "Connect to a compatible matchmaking service. The service returns a matched host address and UDP port; direct-IP and LAN play remain available independently. Service URL and token are runtime-only."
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
