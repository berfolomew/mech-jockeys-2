extends Control

var address_input: LineEdit
var status_label: Label

func _ready() -> void:
	_build_interface()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#081321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 420)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var title := Label.new()
	title.text = "BOUNTY NETWORK // DIRECT CONNECTION"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#6de4db"))
	content.add_child(title)
	var detail := Label.new()
	detail.text = "Host a match or join a rival by IP address. Both players need a reachable UDP port %d. This prototype uses direct connections; matchmaking and relay services are not yet included." % NetworkSession.DEFAULT_PORT
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color", Color("#a8bad0"))
	content.add_child(detail)
	var host_button := Button.new()
	host_button.text = "HOST BOUNTY MATCH // PORT %d" % NetworkSession.DEFAULT_PORT
	host_button.custom_minimum_size.y = 58
	host_button.pressed.connect(_host_match)
	content.add_child(host_button)
	var address_label := Label.new()
	address_label.text = "HOST IP ADDRESS"
	content.add_child(address_label)
	address_input = LineEdit.new()
	address_input.placeholder_text = "Example: 192.168.1.25"
	address_input.text = "127.0.0.1"
	address_input.custom_minimum_size.y = 46
	content.add_child(address_input)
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

func _host_match() -> void:
	if NetworkSession.host():
		get_tree().change_scene_to_file("res://arena.tscn")
	else:
		status_label.text = NetworkSession.status_text

func _join_match() -> void:
	if NetworkSession.join(address_input.text):
		get_tree().change_scene_to_file("res://arena.tscn")
	else:
		status_label.text = NetworkSession.status_text
