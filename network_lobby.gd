extends Control

var address_input: LineEdit
var port_input: SpinBox
var status_label: Label
var local_address_label: Label
var host_list: OptionButton
var discover_button: Button
func _ready() -> void:
	_build_interface()
	NetworkSession.lan_hosts_updated.connect(_refresh_discovered_hosts)

func _exit_tree() -> void:
	NetworkSession.stop_lan_discovery()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#081321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 400)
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
	title.text = "LOCAL BOUNTY // DIRECT CONNECTION"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#6de4db"))
	content.add_child(title)
	var detail := Label.new()
	detail.text = "LOCAL NETWORK PLAY // The main Bounty match is available offline against an NPC. To play with another person nearby, put both devices on the same Wi-Fi; one hosts and the other scans or enters the host address below. Both use UDP port %d." % NetworkSession.DEFAULT_PORT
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


