extends Control

var framework := WorldContentFramework.new()
var location_select: OptionButton
var category_select: OptionButton
var ordinal_input: SpinBox
var output: TextEdit
var validation_label: Label
var returned_payload_input: TextEdit
var ingestion_label: Label
var current_brief := ""

func _ready() -> void:
	_build_interface()
	_generate_seed()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#071321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 42)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	root.add_child(back)
	var title := Label.new()
	title.text = "WORLD FOUNDRY // CONTENT AGENT WORKBENCH"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#e8f4ff"))
	root.add_child(title)
	var intro := Label.new()
	intro.text = "Create a deterministic seed, validate it against the world's rules, then copy the brief to an external content agent. This tool does not generate map geometry or claim creative ownership."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#a8bad0"))
	root.add_child(intro)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	root.add_child(controls)
	location_select = OptionButton.new()
	location_select.custom_minimum_size.x = 220
	for location_name in ["Kestrel Reach", "Vanta Reach", "Ashfall"]:
		location_select.add_item(location_name)
	location_select.select(0)
	controls.add_child(location_select)
	category_select = OptionButton.new()
	category_select.custom_minimum_size.x = 190
	for category in framework.content_categories():
		category_select.add_item(category)
	category_select.select(0)
	controls.add_child(category_select)
	var ordinal_label := Label.new()
	ordinal_label.text = "SEED"
	ordinal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(ordinal_label)
	ordinal_input = SpinBox.new()
	ordinal_input.min_value = 0
	ordinal_input.max_value = 999
	ordinal_input.step = 1
	ordinal_input.value = 0
	ordinal_input.custom_minimum_size.x = 90
	controls.add_child(ordinal_input)
	var generate_button := Button.new()
	generate_button.text = "GENERATE / VALIDATE"
	generate_button.custom_minimum_size = Vector2(190, 46)
	generate_button.pressed.connect(_generate_seed)
	controls.add_child(generate_button)
	var next_button := Button.new()
	next_button.text = "NEXT SEED"
	next_button.custom_minimum_size = Vector2(130, 46)
	next_button.pressed.connect(_next_seed)
	controls.add_child(next_button)
	var output_row := HBoxContainer.new()
	output_row.add_theme_constant_override("separation", 12)
	root.add_child(output_row)
	validation_label = Label.new()
	validation_label.add_theme_font_size_override("font_size", 16)
	validation_label.add_theme_color_override("font_color", Color("#74e6a5"))
	output_row.add_child(validation_label)
	var copy_button := Button.new()
	copy_button.text = "COPY AGENT BRIEF"
	copy_button.custom_minimum_size = Vector2(190, 42)
	copy_button.pressed.connect(_copy_brief)
	output_row.add_child(copy_button)
	output = TextEdit.new()
	output.editable = false
	output.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.custom_minimum_size.y = 260
	output.add_theme_font_size_override("font_size", 14)
	root.add_child(output)
	var ingestion_heading := Label.new()
	ingestion_heading.text = "EXTERNAL CONTENT // VALIDATE BEFORE OWNER REVIEW"
	ingestion_heading.add_theme_font_size_override("font_size", 17)
	ingestion_heading.add_theme_color_override("font_color", Color("#67dcd4"))
	root.add_child(ingestion_heading)
	returned_payload_input = TextEdit.new()
	returned_payload_input.placeholder_text = "Paste the external agent's generated JSON object here. The selected location/category seed will be used as its validation framework."
	returned_payload_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	returned_payload_input.custom_minimum_size.y = 105
	root.add_child(returned_payload_input)
	var ingestion_row := HBoxContainer.new()
	ingestion_row.add_theme_constant_override("separation", 12)
	root.add_child(ingestion_row)
	var ingest_button := Button.new()
	ingest_button.text = "VALIDATE & QUEUE FOR REVIEW"
	ingest_button.custom_minimum_size = Vector2(260, 44)
	ingest_button.pressed.connect(_validate_and_queue_payload)
	ingestion_row.add_child(ingest_button)
	ingestion_label = Label.new()
	ingestion_label.text = "PENDING OWNER REVIEW // %d" % GameState.pending_generated_content.size()
	ingestion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ingestion_row.add_child(ingestion_label)

func _generate_seed() -> void:
	var location_ids := framework.location_ids()
	var categories := framework.content_categories()
	var location_index := clampi(location_select.selected, 0, location_ids.size() - 1)
	var category_index := clampi(category_select.selected, 0, categories.size() - 1)
	var seed := framework.generate_seed(location_ids[location_index], categories[category_index], int(ordinal_input.value))
	var validation := framework.validate_seed(seed)
	current_brief = framework.generate_agent_brief(seed)
	output.text = current_brief
	if bool(validation["valid"]):
		validation_label.text = "VALIDATION PASS // %s // %s" % [str(seed.get("location_name", "")), str(seed.get("category", ""))]
		validation_label.add_theme_color_override("font_color", Color("#74e6a5"))
	else:
		validation_label.text = "VALIDATION FAILED // " + "; ".join(validation["violations"])
		validation_label.add_theme_color_override("font_color", Color("#ff8069"))

func _validate_and_queue_payload() -> void:
	var parsed: Variant = JSON.parse_string(returned_payload_input.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		ingestion_label.text = "REJECTED // INPUT MUST BE A VALID JSON OBJECT"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var location_ids := framework.location_ids()
	var categories := framework.content_categories()
	var location_index := clampi(location_select.selected, 0, location_ids.size() - 1)
	var category_index := clampi(category_select.selected, 0, categories.size() - 1)
	var seed := framework.generate_seed(location_ids[location_index], categories[category_index], int(ordinal_input.value))
	var validation := framework.validate_generated_payload(seed, parsed as Dictionary)
	if not bool(validation.get("accepted", false)):
		ingestion_label.text = "REJECTED // " + "; ".join(validation.get("violations", []))
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var candidate: Dictionary = validation["candidate"]
	if not GameState.queue_generated_content(candidate):
		ingestion_label.text = "NOT QUEUED // DUPLICATE OR INCOMPLETE CONTENT"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	ingestion_label.text = "VALIDATION PASS // QUEUED FOR OWNER REVIEW // %d PENDING" % GameState.pending_generated_content.size()
	ingestion_label.add_theme_color_override("font_color", Color("#74e6a5"))
	returned_payload_input.clear()

func _next_seed() -> void:
	ordinal_input.value = minf(999.0, ordinal_input.value + 1.0)
	_generate_seed()

func _copy_brief() -> void:
	if current_brief.is_empty():
		return
	DisplayServer.clipboard_set(current_brief)
	validation_label.text = "AGENT BRIEF COPIED TO CLIPBOARD"
	validation_label.add_theme_color_override("font_color", Color("#74e6a5"))
