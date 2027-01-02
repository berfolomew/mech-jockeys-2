extends Control
class_name PilotMechMoveLab

var pogo_buttons: Array[CheckButton] = []

func _ready() -> void:
	_build()

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#091322")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 44)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	header.add_child(back)
	var title := Label.new()
	title.text = "PILOT MECH // FULL MOVE LAB"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#eaf4ff"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	var instructions := Label.new()
	instructions.text = "Configure all 19 input slots. Changes save immediately. The four quick controls in the avatar lab remain the primary A, B, Up A and Down A presets."
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.add_theme_color_override("font_color", Color("#9eb4cf"))
	root.add_child(instructions)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var full_moves := GameState.get_full_mech_moves()
	var elements := GameState.get_mech_move_elements()
	var pogo := GameState.get_mech_pogo_moves()
	for slot in range(GameState.MOVE_SLOT_NAMES.size()):
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 42)
		list.add_child(row)
		var label := Label.new()
		label.text = "%02d  //  %s" % [slot + 1, GameState.MOVE_SLOT_NAMES[slot]]
		label.custom_minimum_size = Vector2(235, 38)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("#eaf4ff"))
		row.add_child(label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size = Vector2(0, 38)
		for move_name in GameState.move_catalog_names():
			picker.add_item(str(move_name))
			if str(move_name) == full_moves[slot]:
				picker.select(picker.item_count - 1)
		picker.item_selected.connect(_select_move.bind(slot))
		row.add_child(picker)
		var element_picker := OptionButton.new()
		element_picker.custom_minimum_size = Vector2(125, 38)
		for element in GameState.ELEMENTAL_VARIANTS:
			element_picker.add_item(element)
			if element == elements[slot]:
				element_picker.select(element_picker.item_count - 1)
		element_picker.item_selected.connect(_select_element.bind(slot))
		row.add_child(element_picker)
		var pogo_toggle := CheckButton.new()
		pogo_toggle.text = "POGO"
		pogo_toggle.custom_minimum_size = Vector2(90, 38)
		pogo_toggle.button_pressed = pogo[slot]
		pogo_toggle.disabled = slot >= 15 or not GameState.move_is_pogo_eligible(full_moves[slot])
		pogo_toggle.toggled.connect(_toggle_pogo.bind(slot))
		row.add_child(pogo_toggle)
		pogo_buttons.append(pogo_toggle)
	var footer := Label.new()
	footer.text = "40 ORIGINAL MOVES AVAILABLE // 19 DISTINCT INPUT SLOTS // R IS GRAB WITH DIRECTIONAL THROW INPUTS"
	footer.add_theme_color_override("font_color", Color("#ffc66d"))
	root.add_child(footer)

func _select_move(index: int, slot: int) -> void:
	var move_name := str(GameState.move_catalog_names()[index])
	GameState.set_mech_move(slot, move_name)
	if not GameState.move_is_pogo_eligible(move_name):
		GameState.set_mech_pogo_move(slot, false)
	pogo_buttons[slot].disabled = slot >= 15 or not GameState.move_is_pogo_eligible(move_name)
	pogo_buttons[slot].button_pressed = GameState.get_mech_pogo_moves()[slot]

func _select_element(index: int, slot: int) -> void:
	GameState.set_mech_move_element(slot, GameState.ELEMENTAL_VARIANTS[index])

func _toggle_pogo(enabled: bool, slot: int) -> void:
	GameState.set_mech_pogo_move(slot, enabled)
