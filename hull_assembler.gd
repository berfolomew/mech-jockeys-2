extends Control
class_name GoliathHullAssembler

const MAX_CONTOUR_VERTICES := 64
const MODULE_NAMES: Array[String] = ["Auxiliary Deck", "Industrial Wing", "Command Annex", "Hangar Extension", "Sensor Spine", "Cargo Cradle", "Armored Bastion", "Relay Gallery"]
const COLORS := {"Kestrel Dynamics":Color("#6edbd2"),"Vanta Salvage Cooperative":Color("#b58cff"),"Ashfall Forgeworks":Color("#ff9876")}

var body: VBoxContainer
var status: Label
var contour_vertex_count := 7

func _ready() -> void:
	_build_shell()
	_refresh()

func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = Color("#071321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 44)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	body.add_child(back)
	var heading := Label.new()
	heading.text = "GOLIATH // MODULAR HULL ASSEMBLY BAY"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color("#e8f4ff"))
	body.add_child(heading)
	var intro := Label.new()
	intro.text = "Inspect the physical hull sequence, compare manufacturer geometry and compatibility, then install, reorder or remove expansion sections. The three foundational hull sections remain fixed."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#a8bad0"))
	body.add_child(intro)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", Color("#67dcd4"))
	body.add_child(status)

func _refresh() -> void:
	contour_vertex_count = 7
	for child in body.get_children():
		if child != body.get_child(0) and child != body.get_child(1) and child != body.get_child(2) and child != status:
			child.queue_free()
	var capacity := GameState.goliath_installation_capacity()
	var modules: Array = GameState.goliath.get("modules", [])
	status.text = "HARDPOINT CAPACITY // %d / 10     •     ATTACHED SECTIONS // %d     •     AVAILABLE CREDITS // %d" % [capacity, modules.size(), GameState.credits]
	var preview_heading := _heading("ASSEMBLED HULL // PHYSICAL SECTION SEQUENCE")
	body.add_child(preview_heading)
	var preview_scroll := ScrollContainer.new()
	preview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	preview_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preview_scroll.custom_minimum_size = Vector2(0, 170)
	body.add_child(preview_scroll)
	var preview := HBoxContainer.new()
	preview.add_theme_constant_override("separation", 4)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_scroll.add_child(preview)
	for index in range(modules.size()):
		var module_name := str(modules[index])
		var spec := GameState.goliath_module_spec(module_name)
		var manufacturer := str(spec.get("manufacturer", "GOLIATH WORKS"))
		var length := 1000.0 if index < 3 else float(spec.get("length", 420))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(clampf(length * 0.22, 150.0, 250.0), 132.0)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#18334a")
		style.border_color = COLORS.get(manufacturer, Color("#7e9bb5"))
		style.set_border_width_all(3)
		style.set_corner_radius_all(5)
		card.add_theme_stylebox_override("panel", style)
		preview.add_child(card)
		var details := VBoxContainer.new()
		details.add_theme_constant_override("separation", 5)
		card.add_child(details)
		var name := Label.new()
		name.text = "%02d // %s" % [index + 1, module_name.to_upper()]
		name.add_theme_color_override("font_color", Color("#f0f5fb"))
		name.add_theme_font_size_override("font_size", 13)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(name)
		var maker := Label.new()
		maker.text = manufacturer
		maker.add_theme_color_override("font_color", COLORS.get(manufacturer, Color("#a8bad0")))
		maker.add_theme_font_size_override("font_size", 11)
		maker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(maker)
		var profile := Label.new()
		profile.text = "%s // %.0f m // %d hardpoints" % [str(spec.get("structural_class", "FOUNDATION")), length, int(spec.get("slots", 0))]
		profile.add_theme_font_size_override("font_size", 10)
		profile.add_theme_color_override("font_color", Color("#b7c9d8"))
		profile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(profile)
		var connector_profile := Label.new()
		connector_profile.text = "PORTS // F:%s %.1f / %.0f°  R:%s %.1f / %.0f°  WIDTH %.1f" % [str(spec.get("front_connector", "UNIVERSAL")), float(spec.get("front_port_offset", 0.0)), float(spec.get("front_port_angle", 0.0)), str(spec.get("rear_connector", "UNIVERSAL")), float(spec.get("rear_port_offset", 0.0)), float(spec.get("rear_port_angle", 0.0)), float(spec.get("front_port_width", 2.4))]
		connector_profile.add_theme_font_size_override("font_size", 9)
		connector_profile.add_theme_color_override("font_color", Color("#80dcd4"))
		connector_profile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(connector_profile)
		var contour_values: Array = spec.get("geometry_contour", [])
		if contour_values.size() >= 3 and contour_values.size() <= MAX_CONTOUR_VERTICES:
			var contour_profile := Label.new()
			var contour_offsets: Array[String] = []
			for contour_index in range(contour_values.size()):
				contour_offsets.append("%d:%+.0f" % [contour_index + 1, float(contour_values[contour_index])])
			contour_profile.text = "HULL CONTOUR // %d EVENLY-SPACED TOP VERTICES // " % contour_values.size() + "  ".join(contour_offsets)
			contour_profile.add_theme_font_size_override("font_size", 9)
			contour_profile.add_theme_color_override("font_color", Color("#d6b98a"))
			contour_profile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			details.add_child(contour_profile)
		var layer_count := clampi(int(spec.get("geometry_layers", 0)), 0, 8)
		if layer_count > 0:
			var layer_profile := Label.new()
			layer_profile.text = "INTERNAL STRUCTURAL RAILS // %d LAYERS" % layer_count
			layer_profile.add_theme_font_size_override("font_size", 9)
			layer_profile.add_theme_color_override("font_color", Color("#80dcd4"))
			details.add_child(layer_profile)
		var geometry_parts: Array = spec.get("geometry_parts", [])
		if not geometry_parts.is_empty():
			var composition := Label.new()
			composition.text = "COMPOSED: " + " + ".join(geometry_parts)
			composition.add_theme_font_size_override("font_size", 10)
			composition.add_theme_color_override("font_color", Color("#d4e5f4"))
			composition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			details.add_child(composition)
	var section_heading := _heading("ATTACHED SECTIONS // REORDER OR REMOVE")
	body.add_child(section_heading)
	for index in range(3, modules.size()):
		var module_name := str(modules[index])
		var spec := GameState.goliath_module_spec(module_name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		body.add_child(row)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var composition_text := "  //  COMPOSED: " + " + ".join(spec.get("geometry_parts", [])) if not spec.get("geometry_parts", []).is_empty() else ""
		info.text = "%02d  %s  //  %s  //  %s  //  TAGS: %s%s" % [index - 2, module_name.to_upper(), str(spec.get("manufacturer", "UNKNOWN")), str(spec.get("material", "UNSPECIFIED")), ", ".join(spec.get("install_tags", [])), composition_text]
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_color_override("font_color", Color("#d7e5f2"))
		row.add_child(info)
		var up := Button.new()
		up.text = "←"
		up.custom_minimum_size = Vector2(48, 42)
		up.disabled = index <= 3
		up.pressed.connect(_reorder.bind(module_name, -1))
		row.add_child(up)
		var down := Button.new()
		down.text = "→"
		down.custom_minimum_size = Vector2(48, 42)
		down.disabled = index >= modules.size() - 1
		down.pressed.connect(_reorder.bind(module_name, 1))
		row.add_child(down)
		var remove := Button.new()
		remove.text = "REMOVE // %d CR" % int(floor(float(spec.get("cost", 0)) * 0.5))
		remove.custom_minimum_size = Vector2(150, 42)
		remove.pressed.connect(_remove.bind(module_name))
		row.add_child(remove)
	body.add_child(_heading("CUSTOM SECTION FABRICATION // OWNER-DESIGNED GEOMETRY"))
	var custom_note := Label.new()
	custom_note.text = "Design a new hull segment with a selected manufacturer, material, structural profile, physical dimensions, hardpoint rating and zero to eight internal reinforcement layers. Custom sections join the same persistent assembly sequence and must fit remaining capacity."
	custom_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_note.add_theme_color_override("font_color", Color("#a8bad0"))
	body.add_child(custom_note)
	var custom_grid := GridContainer.new()
	custom_grid.columns = 2
	custom_grid.add_theme_constant_override("h_separation", 12)
	custom_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(custom_grid)
	var name_input := LineEdit.new()
	name_input.name = "CustomHullName"
	name_input.placeholder_text = "SECTION NAME"
	name_input.text = "My Custom Section"
	custom_grid.add_child(_field("SECTION NAME", name_input))
	var maker := OptionButton.new()
	maker.name = "CustomHullManufacturer"
	for value in ["Kestrel Dynamics", "Vanta Salvage Cooperative", "Ashfall Forgeworks"]:
		maker.add_item(value)
	custom_grid.add_child(_field("MANUFACTURER", maker))
	var material := OptionButton.new()
	material.name = "CustomHullMaterial"
	for value in ["Lattice Alloy", "Sensor Composite", "Recovered Rail Alloy", "Reinforced Foundry Steel", "Layered Foundry Plate"]:
		material.add_item(value)
	custom_grid.add_child(_field("MATERIAL", material))
	var profile := OptionButton.new()
	profile.name = "CustomHullProfile"
	for value in ["LATTICE", "INDUSTRIAL", "COMMAND", "SENSOR", "HANGAR", "CARGO", "BASTION", "RELAY"]:
		profile.add_item(value)
	custom_grid.add_child(_field("STRUCTURAL PROFILE", profile))
	var length_input := _spin(240, 900, 420, 20)
	length_input.name = "CustomHullLength"
	custom_grid.add_child(_field("SECTION LENGTH", length_input))
	var height_input := _spin(220, 480, 320, 20)
	height_input.name = "CustomHullHeight"
	custom_grid.add_child(_field("SECTION HEIGHT", height_input))
	var clearance_input := _spin(2.0, 4.0, 2.8, 0.1)
	clearance_input.name = "CustomHullClearance"
	custom_grid.add_child(_field("DECK CLEARANCE", clearance_input))
	var hardpoints_input := _spin(1, 3, 2, 1)
	hardpoints_input.name = "CustomHullHardpoints"
	custom_grid.add_child(_field("HARDPOINTS", hardpoints_input))
	var front_connector := _connector_picker("CustomHullFrontConnector")
	custom_grid.add_child(_field("FRONT ATTACHMENT PORT", front_connector))
	var rear_connector := _connector_picker("CustomHullRearConnector")
	custom_grid.add_child(_field("REAR ATTACHMENT PORT", rear_connector))
	var front_offset := _spin(-1.0, 1.0, 0.0, 0.1)
	front_offset.name = "CustomHullFrontPortOffset"
	custom_grid.add_child(_field("FRONT PORT DECK OFFSET", front_offset))
	var rear_offset := _spin(-1.0, 1.0, 0.0, 0.1)
	rear_offset.name = "CustomHullRearPortOffset"
	custom_grid.add_child(_field("REAR PORT DECK OFFSET", rear_offset))
	var front_angle := _spin(-30.0, 30.0, 0.0, 5.0)
	front_angle.name = "CustomHullFrontPortAngle"
	custom_grid.add_child(_field("FRONT JOINT ANGLE", front_angle))
	var rear_angle := _spin(-30.0, 30.0, 0.0, 5.0)
	rear_angle.name = "CustomHullRearPortAngle"
	custom_grid.add_child(_field("REAR JOINT ANGLE", rear_angle))
	var passage_width := _spin(1.6, 3.2, 2.4, 0.1)
	passage_width.name = "CustomHullPassageWidth"
	custom_grid.add_child(_field("CONNECTOR PASSAGE WIDTH", passage_width))
	var geometry_layers_input := _spin(0, 8, 2, 1)
	geometry_layers_input.name = "CustomHullInternalLayers"
	custom_grid.add_child(_field("INTERNAL STRUCTURAL LAYERS", geometry_layers_input))
	var contour_controls: Array[SpinBox] = []
	var contour_names := ["CustomHullContourFront", "CustomHullContourFrontSixth", "CustomHullContourFrontQuarter", "CustomHullContourCenter", "CustomHullContourRearQuarter", "CustomHullContourRearSixth", "CustomHullContourRear"]
	for contour_index in range(MAX_CONTOUR_VERTICES):
		var contour_control := _spin(-120, 80, 0, 5)
		contour_control.name = contour_names[contour_index] if contour_index < contour_names.size() else "CustomHullContourExtra%02d" % (contour_index + 1)
		var contour_field := _field("TOP CONTOUR VERTEX %02d" % (contour_index + 1), contour_control)
		contour_field.visible = contour_index < contour_vertex_count
		custom_grid.add_child(contour_field)
		contour_controls.append(contour_control)
	var lower_contour_controls: Array[SpinBox] = []
	for contour_index in range(MAX_CONTOUR_VERTICES):
		var lower_control := _spin(0, 120, 0, 5)
		lower_control.name = "CustomHullLowerContour%02d" % (contour_index + 1)
		var lower_field := _field("LOWER HULL CONTOUR VERTEX %02d" % (contour_index + 1), lower_control)
		lower_field.visible = contour_index < contour_vertex_count
		custom_grid.add_child(lower_field)
		lower_contour_controls.append(lower_control)
	var lower_contour_x_controls: Array[SpinBox] = []
	for contour_index in range(MAX_CONTOUR_VERTICES):
		var lower_x_control := _spin(0, 100, 100.0 * float(contour_index) / 6.0 if contour_index < 7 else 100.0, 1)
		lower_x_control.name = "CustomHullLowerContourX%02d" % (contour_index + 1)
		var lower_x_field := _field("LOWER VERTEX %02d HORIZONTAL POSITION (%%)" % (contour_index + 1), lower_x_control)
		lower_x_field.visible = contour_index < contour_vertex_count
		custom_grid.add_child(lower_x_field)
		lower_contour_x_controls.append(lower_x_control)
	var contour_x_controls: Array[SpinBox] = []
	for contour_index in range(MAX_CONTOUR_VERTICES):
		var contour_x_control := _spin(0, 100, 100.0 * float(contour_index) / 6.0 if contour_index < 7 else 100.0, 1)
		contour_x_control.name = "CustomHullContourX%02d" % (contour_index + 1)
		var contour_x_field := _field("VERTEX %02d HORIZONTAL POSITION (%%)" % (contour_index + 1), contour_x_control)
		contour_x_field.visible = contour_index < contour_vertex_count
		custom_grid.add_child(contour_x_field)
		contour_x_controls.append(contour_x_control)
	var contour_count_label := Label.new()
	contour_count_label.name = "CustomHullContourVertexCount"
	contour_count_label.text = "7 / 64 PAIRED TOP / LOWER VERTICES"
	var contour_controls_row := HBoxContainer.new()
	var add_contour_vertex := Button.new()
	add_contour_vertex.name = "CustomHullAddContourVertex"
	add_contour_vertex.text = "ADD HULL VERTEX"
	add_contour_vertex.custom_minimum_size = Vector2(0, 42)
	add_contour_vertex.pressed.connect(_change_contour_vertices.bind(1, contour_controls, contour_x_controls, lower_contour_controls, lower_contour_x_controls, contour_count_label))
	var remove_contour_vertex := Button.new()
	remove_contour_vertex.name = "CustomHullRemoveContourVertex"
	remove_contour_vertex.text = "REMOVE LAST VERTEX"
	remove_contour_vertex.custom_minimum_size = Vector2(0, 42)
	remove_contour_vertex.pressed.connect(_change_contour_vertices.bind(-1, contour_controls, contour_x_controls, lower_contour_controls, lower_contour_x_controls, contour_count_label))
	contour_controls_row.add_child(add_contour_vertex)
	contour_controls_row.add_child(contour_count_label)
	contour_controls_row.add_child(remove_contour_vertex)
	body.add_child(contour_controls_row)
	var geometry_part_pickers: Array[OptionButton] = []
	for component_index in range(6):
		var component_letter: String = ["A", "B", "C", "D", "E", "F"][component_index]
		var geometry_picker := _geometry_part_picker("CustomHullGeometryPart" + component_letter)
		if component_index == 0:
			geometry_picker.select(2)
		custom_grid.add_child(_field("GEOMETRY COMPONENT %d" % (component_index + 1), geometry_picker))
		geometry_part_pickers.append(geometry_picker)
	var quote := Label.new()
	quote.name = "CustomHullFabricationQuote"
	quote.add_theme_color_override("font_color", Color("#ffc66d"))
	quote.add_theme_font_size_override("font_size", 13)
	body.add_child(quote)
	length_input.value_changed.connect(_update_custom_quote.bind(quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input))
	height_input.value_changed.connect(_update_custom_quote.bind(quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input))
	hardpoints_input.value_changed.connect(_update_custom_quote.bind(quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input))
	geometry_layers_input.value_changed.connect(_update_custom_quote.bind(quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input))
	for geometry_picker in geometry_part_pickers:
		geometry_picker.item_selected.connect(_update_custom_quote.bind(quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input))
	_update_custom_quote(0.0, quote, length_input, height_input, hardpoints_input, geometry_part_pickers, geometry_layers_input)
	var fabricate := Button.new()
	fabricate.name = "CommissionCustomHullButton"
	fabricate.text = "FABRICATE AND ATTACH CUSTOM SECTION"
	fabricate.custom_minimum_size = Vector2(0, 54)
	fabricate.pressed.connect(_commission_custom.bind(name_input, maker, material, profile, length_input, height_input, clearance_input, hardpoints_input, front_connector, rear_connector, geometry_part_pickers, front_offset, rear_offset, front_angle, rear_angle, passage_width, contour_controls, contour_x_controls, lower_contour_controls, lower_contour_x_controls, geometry_layers_input))
	body.add_child(fabricate)
	body.add_child(_heading("AVAILABLE EXPANSION SECTIONS"))
	var catalog := GridContainer.new()
	catalog.columns = 2
	catalog.add_theme_constant_override("h_separation", 10)
	catalog.add_theme_constant_override("v_separation", 8)
	body.add_child(catalog)
	for module_name in MODULE_NAMES:
		var spec := GameState.goliath_module_spec(module_name)
		var cost := int(spec.get("cost", 0))
		var owned := modules.has(module_name)
		var slots := int(spec.get("slots", 1))
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 88)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = "%s  //  %d CR%s\n%s  •  %s  •  +%d HARDPOINTS\n%s" % [module_name.to_upper(), cost, " // ATTACHED" if owned else "", str(spec.get("manufacturer", "UNKNOWN")), str(spec.get("structural_class", "GENERAL")), slots, str(spec.get("geometry", spec.get("function", "")))]
		button.disabled = owned or GameState.credits < cost or capacity + slots > 10
		button.pressed.connect(_install.bind(module_name, cost))
		catalog.add_child(button)

func _field(caption: String, control: Control) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#a8bad0"))
	group.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.custom_minimum_size = Vector2(0, 40)
	group.add_child(control)
	return group

func _spin(minimum: float, maximum: float, initial: float, step: float) -> SpinBox:
	var control := SpinBox.new()
	control.min_value = minimum
	control.max_value = maximum
	control.value = initial
	control.step = step
	control.rounded = step >= 1.0
	return control

func _update_custom_quote(_value: float, quote: Label, length_input: SpinBox, height_input: SpinBox, hardpoints_input: SpinBox, geometry_part_pickers: Array[OptionButton], geometry_layers_input: SpinBox) -> void:
	var component_count := 0
	for picker in geometry_part_pickers:
		if picker.get_item_text(picker.selected) != "NONE":
			component_count += 1
	var reinforcement_layers := int(geometry_layers_input.value)
	var base_cost := int(180 + length_input.value * 0.28 + height_input.value * 0.12 + hardpoints_input.value * 65 + component_count * 45 + reinforcement_layers * 25)
	var cost := GameState.goliath_fabrication_cost(base_cost)
	var fabrication_discount := roundi(GameState.goliath_compartment_role_bonus("FABRICATION") * 100.0)
	var slots := 2 if int(hardpoints_input.value) >= 3 else 1
	quote.text = "FABRICATION QUOTE // %d CR  •  %d%% BAY DISCOUNT  •  %d HARDPOINTS  •  %d GEOMETRY COMPONENTS  •  %d REINFORCEMENT LAYERS  •  %d CAPACITY SLOT(S)" % [cost, fabrication_discount, int(hardpoints_input.value), component_count, reinforcement_layers, slots]

func _geometry_part_picker(control_name: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = control_name
	for part in ["NONE", "SIDE POD", "REINFORCED SPINE", "SENSOR MAST", "CARGO RAIL", "DOCKING GANTRY", "DEFENSE BULKHEAD"]:
		picker.add_item(part)
	return picker

func _connector_picker(control_name: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = control_name
	for connector in ["UNIVERSAL", "COMMAND", "INDUSTRIAL", "SENSOR", "SALVAGE", "DEFENSE"]:
		picker.add_item(connector)
	return picker

func _commission_custom(section_name: LineEdit, maker: OptionButton, material: OptionButton, profile: OptionButton, length_input: SpinBox, height_input: SpinBox, clearance_input: SpinBox, hardpoints_input: SpinBox, front_connector: OptionButton, rear_connector: OptionButton, geometry_part_pickers: Array[OptionButton], front_offset: SpinBox, rear_offset: SpinBox, front_angle: SpinBox, rear_angle: SpinBox, passage_width: SpinBox, contour_controls: Array[SpinBox], contour_x_controls: Array[SpinBox], lower_contour_controls: Array[SpinBox], lower_contour_x_controls: Array[SpinBox], geometry_layers_input: SpinBox) -> void:
	var geometry_parts: Array[String] = []
	for picker in geometry_part_pickers:
		var part_name: String = picker.get_item_text(picker.selected)
		if part_name != "NONE":
			geometry_parts.append(part_name)
	var geometry_contour: Array[float] = []
	var geometry_contour_x: Array[float] = []
	for contour_index in range(mini(contour_vertex_count, contour_controls.size())):
		geometry_contour.append(contour_controls[contour_index].value)
		geometry_contour_x.append(contour_x_controls[contour_index].value)
	var geometry_lower_contour: Array[float] = []
	for contour_index in range(mini(contour_vertex_count, lower_contour_controls.size())):
		geometry_lower_contour.append(lower_contour_controls[contour_index].value)
	var geometry_lower_contour_x: Array[float] = []
	for contour_index in range(mini(contour_vertex_count, lower_contour_x_controls.size())):
		geometry_lower_contour_x.append(lower_contour_x_controls[contour_index].value)
	var success := GameState.commission_custom_goliath_section(section_name.text, maker.get_item_text(maker.selected), material.get_item_text(material.selected), length_input.value, height_input.value, clearance_input.value, int(hardpoints_input.value), profile.get_item_text(profile.selected), front_connector.get_item_text(front_connector.selected), rear_connector.get_item_text(rear_connector.selected), geometry_parts, {"front_offset":front_offset.value,"rear_offset":rear_offset.value,"front_angle":front_angle.value,"rear_angle":rear_angle.value,"passage_width":passage_width.value}, geometry_contour, geometry_contour_x, geometry_lower_contour, int(geometry_layers_input.value), geometry_lower_contour_x)
	if success:
		status.text = "CUSTOM SECTION COMMISSIONED // " + section_name.text.strip_edges().to_upper()
		_refresh()
	else:
		status.text = "FABRICATION BLOCKED // CHECK NAME, DIMENSIONS, CREDITS AND HARDPOINT CAPACITY"

func _change_contour_vertices(delta: int, controls: Array[SpinBox], x_controls: Array[SpinBox], lower_controls: Array[SpinBox], lower_x_controls: Array[SpinBox], count_label: Label) -> void:
	var previous_count := contour_vertex_count
	var next_count := clampi(contour_vertex_count + delta, 3, MAX_CONTOUR_VERTICES)
	if next_count > previous_count:
		var previous_endpoint_x := x_controls[previous_count - 1].value
		var prior_x := x_controls[previous_count - 2].value
		x_controls[previous_count - 1].value = (prior_x + previous_endpoint_x) * 0.5
		x_controls[previous_count].value = previous_endpoint_x
		controls[previous_count].value = controls[previous_count - 1].value
		lower_controls[previous_count].value = lower_controls[previous_count - 1].value
		var previous_lower_endpoint_x := lower_x_controls[previous_count - 1].value
		var prior_lower_x := lower_x_controls[previous_count - 2].value
		lower_x_controls[previous_count - 1].value = (prior_lower_x + previous_lower_endpoint_x) * 0.5
		lower_x_controls[previous_count].value = previous_lower_endpoint_x
	elif next_count < previous_count:
		x_controls[next_count - 1].value = 100.0
		lower_x_controls[next_count - 1].value = 100.0
	contour_vertex_count = next_count
	for index in range(controls.size()):
		var contour_field := controls[index].get_parent() as Control
		if contour_field != null:
			contour_field.visible = index < contour_vertex_count
		var contour_x_field := x_controls[index].get_parent() as Control
		if contour_x_field != null:
			contour_x_field.visible = index < contour_vertex_count
		var lower_contour_field := lower_controls[index].get_parent() as Control
		if lower_contour_field != null:
			lower_contour_field.visible = index < contour_vertex_count
		var lower_x_field := lower_x_controls[index].get_parent() as Control
		if lower_x_field != null:
			lower_x_field.visible = index < contour_vertex_count
	count_label.text = "%d / %d PAIRED TOP / LOWER VERTICES" % [contour_vertex_count, MAX_CONTOUR_VERTICES]

func _heading(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#67dcd4"))
	return label

func _reorder(module_name: String, direction: int) -> void:
	if GameState.reorder_goliath_module(module_name, direction):
		_refresh()

func _remove(module_name: String) -> void:
	if GameState.remove_goliath_module(module_name):
		_refresh()
	else:
		status.text = "REMOVAL BLOCKED // MODULE CONTAINS AN INSTALLATION OR REMOVAL WOULD BREAK CAPACITY / COMPATIBILITY"

func _install(module_name: String, cost: int) -> void:
	if GameState.install_goliath_module(module_name, cost):
		_refresh()
	else:
		status.text = "INSTALLATION BLOCKED // CHECK CREDITS, HARDPOINT CAPACITY AND MODULE AVAILABILITY"
