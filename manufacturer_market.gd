extends Control
class_name ManufacturerMarket

var content: VBoxContainer

func _ready() -> void:
	_build_shell()
	_populate()

func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = Color("#091322")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 44)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	header.add_child(back)
	var title := Label.new()
	title.text = "MANUFACTURER NETWORK"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#eaf4ff"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	var credits := Label.new()
	credits.name = "CreditsLabel"
	credits.text = "CREDITS %d" % GameState.credits
	credits.add_theme_font_size_override("font_size", 20)
	credits.add_theme_color_override("font_color", Color("#ffc66d"))
	header.add_child(credits)
	var explainer := Label.new()
	explainer.text = "Manufacturers develop coordinated hardware around distinct engineering philosophies. Purchased parts are immediately equipped and remain in your Pilot Mech loadout."
	explainer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explainer.add_theme_color_override("font_color", Color("#9eb4cf"))
	root.add_child(explainer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

func _populate() -> void:
	for child in content.get_children():
		child.queue_free()
	var current_manufacturer := ""
	for product in GameState.manufacturer_products():
		var manufacturer := str(product["manufacturer"])
		if manufacturer != current_manufacturer:
			current_manufacturer = manufacturer
			var heading := Label.new()
			heading.text = manufacturer
			heading.add_theme_font_size_override("font_size", 20)
			heading.add_theme_color_override("font_color", Color("#55d9d0") if manufacturer == "KESTREL DYNAMICS" else (Color("#b58cff") if manufacturer == "VANTA SALVAGE COOPERATIVE" else Color("#ff9876")))
			content.add_child(heading)
			var philosophy := Label.new()
			philosophy.text = str(product["philosophy"])
			philosophy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			philosophy.add_theme_color_override("font_color", Color("#9eb4cf"))
			content.add_child(philosophy)
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(0, 86)
		content.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		row.add_child(line)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(details)
		var name := Label.new()
		name.text = "%s  //  %s" % [str(product["name"]), str(product["category"])]
		name.add_theme_font_size_override("font_size", 16)
		name.add_theme_color_override("font_color", Color("#eaf4ff"))
		details.add_child(name)
		var owned := GameState.has_manufacturer_product(str(product["id"]))
		var description := Label.new()
		description.text = str(product["description"])
		var authored_stats: Dictionary = product.get("stats", {})
		if not authored_stats.is_empty():
			var stat_entries: Array[String] = []
			for stat_key in authored_stats:
				stat_entries.append("%s %.2f" % [str(stat_key).to_upper(), float(authored_stats[stat_key])])
			description.text += "\nOWNER SPEC // " + " • ".join(PackedStringArray(stat_entries))
		if owned:
			description.text += "\nMASTERY RANK %d // %d XP // PERFORMANCE +%d%%" % [GameState.manufacturer_part_mastery_level(str(product["id"])), GameState.manufacturer_part_mastery_xp(str(product["id"])), GameState.manufacturer_product_mastery_bonus_percent(str(product["id"]))]
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_color_override("font_color", Color("#9eb4cf"))
		details.add_child(description)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(210, 60)
		buy.text = "OWNED // EQUIPPED" if owned and _is_equipped(product) else ("OWNED // EQUIP" if owned else "PURCHASE // %d CR" % int(product["price"]))
		buy.disabled = (owned and _is_equipped(product)) or (not owned and GameState.credits < int(product["price"]))
		buy.pressed.connect(_purchase.bind(str(product["id"])))
		line.add_child(buy)
	for concept in GameState.approved_generated_manufacturers():
		var concept_panel := PanelContainer.new()
		concept_panel.custom_minimum_size = Vector2(0, 154)
		content.add_child(concept_panel)
		var concept_box := VBoxContainer.new()
		concept_box.add_theme_constant_override("separation", 4)
		concept_panel.add_child(concept_box)
		var concept_heading := Label.new()
		concept_heading.text = "%s  //  OWNER-APPROVED DEVELOPMENT CONCEPT" % str(concept.get("manufacturer", "LOCAL MANUFACTURER")).to_upper()
		concept_heading.add_theme_font_size_override("font_size", 16)
		concept_heading.add_theme_color_override("font_color", Color("#f1d49a"))
		concept_box.add_child(concept_heading)
		var concept_family := Label.new()
		concept_family.text = str(concept.get("product_family", "UNSPECIFIED HARDWARE FAMILY"))
		concept_family.add_theme_color_override("font_color", Color("#eaf4ff"))
		concept_box.add_child(concept_family)
		var concept_details := Label.new()
		concept_details.text = str(concept.get("design_philosophy", "")) + " // " + str(concept.get("summary", ""))
		concept_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		concept_details.add_theme_color_override("font_color", Color("#9eb4cf"))
		concept_box.add_child(concept_details)
		var concept_status := Label.new()
		concept_status.text = "CONCEPT ONLY // NO PURCHASE OR EQUIPMENT EFFECT UNTIL A FULL PRODUCT SPECIFICATION IS COMMISSIONED"
		concept_status.add_theme_font_size_override("font_size", 10)
		concept_status.add_theme_color_override("font_color", Color("#ffc66d"))
		concept_box.add_child(concept_status)
		var concept_id := str(concept.get("id", ""))
		var commission_category_picker := OptionButton.new()
		commission_category_picker.name = "CommissionCategory_" + concept_id.replace("-", "_")
		commission_category_picker.custom_minimum_size = Vector2(250, 38)
		for category in ["HEAD", "FRAME", "ARMS", "LEGS", "CORE"]:
			commission_category_picker.add_item(category)
		concept_box.add_child(commission_category_picker)
		var spec_guide := Label.new()
		spec_guide.text = "OWNER STAT SPEC // enter every listed multiplier (0.70–1.80), separated by semicolons. Example: speed=1.10;weight=1.00"
		spec_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		spec_guide.add_theme_color_override("font_color", Color("#a8bad0"))
		concept_box.add_child(spec_guide)
		var spec_input := TextEdit.new()
		spec_input.name = "CommissionStats_" + concept_id.replace("-", "_")
		spec_input.custom_minimum_size.y = 54
		spec_input.placeholder_text = "HEAD: sensor_range=1.10 | FRAME: speed=1.10;weight=1.00;jump=1.05 | ARMS: weight=1.00;power=1.10;reach=1.05;width=1.00 | LEGS: speed=1.05;weight=1.00;jump=1.05;stride=1.05;stance=1.00 | CORE: weight=1.00;power=1.10"
		concept_box.add_child(spec_input)
		var commission_button := Button.new()
		commission_button.custom_minimum_size = Vector2(250, 42)
		commission_button.name = "CommissionButton_" + concept_id.replace("-", "_")
		_update_commission_button(0, concept_id, commission_category_picker, commission_button, spec_input)
		commission_category_picker.item_selected.connect(_update_commission_button.bind(concept_id, commission_category_picker, commission_button, spec_input))
		commission_button.pressed.connect(_commission_concept.bind(concept_id, commission_category_picker, spec_input))
		concept_box.add_child(commission_button)
	var credits_label := find_child("CreditsLabel", true, false) as Label
	if credits_label != null:
		credits_label.text = "CREDITS %d" % GameState.credits

func _is_equipped(product: Dictionary) -> bool:
	var equipment: Dictionary = product["equip"]
	for key in equipment:
		if GameState.mech.get(key) != equipment[key]:
			return false
	return true

func _purchase(product_id: String) -> void:
	if GameState.purchase_manufacturer_product(product_id) or GameState.equip_manufacturer_product(product_id):
		_populate()

func _update_commission_button(selected_index: int, concept_id: String, category_picker: OptionButton, commission_button: Button, spec_input: TextEdit = null) -> void:
	if selected_index < 0 or selected_index >= category_picker.item_count:
		return
	var category: String = str(category_picker.get_item_text(selected_index))
	var category_price: int = int({"HEAD":180,"FRAME":240,"ARMS":260,"LEGS":200,"CORE":230}.get(category, 200))
	var stat_guides := {
		"FRAME":"speed=1.10;weight=1.00;jump=1.05",
		"HEAD":"sensor_range=1.10",
		"ARMS":"weight=1.00;power=1.10;reach=1.05;width=1.00",
		"LEGS":"speed=1.05;weight=1.00;jump=1.05;stride=1.05;stance=1.00",
		"CORE":"weight=1.00;power=1.10"
	}
	if spec_input != null:
		spec_input.placeholder_text = str(stat_guides.get(category, "Enter every category stat exactly once."))
	var commissioned: bool = bool(GameState.has_commissioned_generated_product_for_category(concept_id, category))
	commission_button.text = "PRODUCT COMMISSIONED" if commissioned else "COMMISSION %s // %d CR" % [category, int(category_price)]
	commission_button.disabled = commissioned

func _commission_concept(concept_id: String, category_picker: OptionButton, spec_input: TextEdit) -> void:
	if category_picker == null or category_picker.selected < 0 or spec_input == null:
		return
	var category := category_picker.get_item_text(category_picker.selected)
	var authored_stats: Dictionary = {}
	for entry in spec_input.text.split(";", false):
		var pair := entry.strip_edges().split("=", false, 1)
		if pair.size() != 2:
			return
		var key := pair[0].strip_edges().to_lower()
		var value_text := pair[1].strip_edges()
		if key.is_empty() or not value_text.is_valid_float() or authored_stats.has(key):
			return
		authored_stats[key] = float(value_text)
	if GameState.commission_generated_manufacturer_product(concept_id, category, authored_stats):
		_populate()
	else:
		spec_input.placeholder_text = "SPEC REJECTED // include every category stat exactly once; each multiplier must be 0.70–1.80."
