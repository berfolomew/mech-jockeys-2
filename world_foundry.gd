extends Control

var framework := WorldContentFramework.new()
var location_select: OptionButton
var category_select: OptionButton
var ordinal_input: SpinBox
var output: TextEdit
var validation_label: Label
var returned_payload_input: TextEdit
var ingestion_label: Label
var review_select: OptionButton
var review_details: Label
var review_status: Label
var approve_button: Button
var reject_button: Button
var current_brief := ""
var agent_endpoint_input: LineEdit
var agent_model_input: LineEdit
var agent_key_input: LineEdit
var agent_request_button: Button
var agent_request_status: Label
var agent_request: HTTPRequest
var agent_request_seed: Dictionary = {}

func _ready() -> void:
	agent_request = HTTPRequest.new()
	agent_request.timeout = 60.0
	agent_request.max_redirects = 0
	agent_request.body_size_limit = 262144
	add_child(agent_request)
	agent_request.request_completed.connect(_on_agent_request_completed)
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
	var agent_heading := Label.new()
	agent_heading.text = "AGENT EXECUTION // OPENAI-COMPATIBLE ENDPOINT"
	agent_heading.add_theme_font_size_override("font_size", 17)
	agent_heading.add_theme_color_override("font_color", Color("#67dcd4"))
	root.add_child(agent_heading)
	var agent_note := Label.new()
	agent_note.text = "Optional direct execution through an OpenAI-compatible chat-completions endpoint. Configure the endpoint, model and token supplied by your agent service. Remote endpoints require HTTPS; clear-text HTTP is limited to loopback development. Redirects are disabled, responses are size-limited, and the token is held only in this scene's memory and never saved to the profile."
	agent_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	agent_note.add_theme_color_override("font_color", Color("#a8bad0"))
	root.add_child(agent_note)
	var agent_grid := GridContainer.new()
	agent_grid.columns = 2
	agent_grid.add_theme_constant_override("h_separation", 10)
	agent_grid.add_theme_constant_override("v_separation", 8)
	root.add_child(agent_grid)
	agent_endpoint_input = LineEdit.new()
	agent_endpoint_input.name = "WorldFoundryAgentEndpoint"
	agent_endpoint_input.placeholder_text = "https://your-agent.example/v1/chat/completions"
	agent_grid.add_child(_agent_field("CHAT COMPLETIONS URL", agent_endpoint_input))
	agent_model_input = LineEdit.new()
	agent_model_input.name = "WorldFoundryAgentModel"
	agent_model_input.placeholder_text = "MODEL ID"
	agent_grid.add_child(_agent_field("MODEL", agent_model_input))
	agent_key_input = LineEdit.new()
	agent_key_input.name = "WorldFoundryAgentToken"
	agent_key_input.placeholder_text = "OPTIONAL BEARER TOKEN"
	agent_key_input.secret = true
	agent_grid.add_child(_agent_field("API TOKEN // SESSION ONLY", agent_key_input))
	agent_request_button = Button.new()
	agent_request_button.name = "WorldFoundryRunAgent"
	agent_request_button.text = "RUN EXTERNAL AGENT"
	agent_request_button.custom_minimum_size = Vector2(220, 44)
	agent_request_button.pressed.connect(_request_agent_generation)
	root.add_child(agent_request_button)
	agent_request_status = Label.new()
	agent_request_status.name = "WorldFoundryAgentStatus"
	agent_request_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	agent_request_status.add_theme_color_override("font_color", Color("#a8bad0"))
	root.add_child(agent_request_status)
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
	var review_heading := Label.new()
	review_heading.text = "OWNER REVIEW // APPROVE OR REJECT VALIDATED CONTENT"
	review_heading.add_theme_font_size_override("font_size", 17)
	review_heading.add_theme_color_override("font_color", Color("#ffc66d"))
	root.add_child(review_heading)
	var review_row := HBoxContainer.new()
	review_row.add_theme_constant_override("separation", 10)
	root.add_child(review_row)
	review_select = OptionButton.new()
	review_select.custom_minimum_size.x = 330
	review_select.item_selected.connect(_on_review_selected)
	review_row.add_child(review_select)
	approve_button = Button.new()
	approve_button.text = "APPROVE FOR ARCHIVE"
	approve_button.custom_minimum_size = Vector2(190, 42)
	approve_button.pressed.connect(_approve_selected_content)
	review_row.add_child(approve_button)
	reject_button = Button.new()
	reject_button.text = "REJECT"
	reject_button.custom_minimum_size = Vector2(120, 42)
	reject_button.pressed.connect(_reject_selected_content)
	review_row.add_child(reject_button)
	review_details = Label.new()
	review_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	review_details.custom_minimum_size.y = 64
	review_details.add_theme_color_override("font_color", Color("#c5d7e6"))
	root.add_child(review_details)
	review_status = Label.new()
	review_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	review_status.add_theme_color_override("font_color", Color("#74e6a5"))
	root.add_child(review_status)
	_refresh_review_queue()

func _selected_seed() -> Dictionary:
	var location_ids := framework.location_ids()
	var categories := framework.content_categories()
	if location_ids.is_empty() or categories.is_empty():
		return {}
	var location_index := clampi(location_select.selected, 0, location_ids.size() - 1)
	var category_index := clampi(category_select.selected, 0, categories.size() - 1)
	return framework.generate_seed(location_ids[location_index], categories[category_index], int(ordinal_input.value))

func _generate_seed() -> void:
	var seed := _selected_seed()
	var validation := framework.validate_seed(seed)
	current_brief = framework.generate_agent_brief(seed)
	output.text = current_brief
	if bool(validation["valid"]):
		validation_label.text = "VALIDATION PASS // %s // %s" % [str(seed.get("location_name", "")), str(seed.get("category", ""))]
		validation_label.add_theme_color_override("font_color", Color("#74e6a5"))
	else:
		validation_label.text = "VALIDATION FAILED // " + "; ".join(validation["violations"])
		validation_label.add_theme_color_override("font_color", Color("#ff8069"))

func _agent_field(caption: String, control: Control) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#a8bad0"))
	group.add_child(label)
	control.custom_minimum_size = Vector2(0, 40)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_child(control)
	return group

func _request_agent_generation() -> void:
	if agent_request == null or agent_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		agent_request_status.text = "AGENT REQUEST ALREADY ACTIVE"
		return
	var endpoint := agent_endpoint_input.text.strip_edges()
	var model := agent_model_input.text.strip_edges()
	if not (endpoint.begins_with("https://") or endpoint.begins_with("http://")) or model.is_empty() or current_brief.is_empty():
		agent_request_status.text = "CONFIGURATION REQUIRED // ENTER A VALID HTTP(S) ENDPOINT AND MODEL, THEN GENERATE A VALID SEED"
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	if not _is_secure_agent_endpoint(endpoint):
		agent_request_status.text = "HTTPS REQUIRED // CLEAR-TEXT HTTP IS ALLOWED ONLY FOR LOOPBACK DEVELOPMENT"
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	agent_request_seed = _selected_seed().duplicate(true)
	if agent_request_seed.is_empty() or not bool(framework.validate_seed(agent_request_seed).get("valid", false)):
		agent_request_status.text = "REQUEST BLOCKED // CURRENT SEED FAILED FRAMEWORK VALIDATION"
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var request_brief := framework.generate_agent_brief(agent_request_seed)
	var system_prompt := "You are the Mech Jockeys World Foundry content agent. Follow the supplied framework exactly. Return one JSON object only, with no markdown fences or surrounding commentary. Include only fields permitted for the supplied category. Preserve all seeded identity, location, organization, manufacturer, resource, reward, gameplay and map constraints. Do not add stats, movement verbs, procedural maps, rooms or spawned furnishing objects."
	var user_prompt := request_brief + "\n\nReturn a JSON object containing the completed payload fields only. Required fields include title and summary, plus the required fields for this category. Do not repeat immutable seed fields unless the framework explicitly requires them."
	var request_body := {"model":model,"temperature":0.35,"messages":[{"role":"system","content":system_prompt},{"role":"user","content":user_prompt}]}
	var headers := PackedStringArray(["Content-Type: application/json"])
	var token := agent_key_input.text.strip_edges()
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var request_error := agent_request.request(endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(request_body))
	if request_error != OK:
		agent_request_seed.clear()
		agent_request_status.text = "REQUEST NOT STARTED // ERROR %d" % request_error
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	agent_request_button.disabled = true
	agent_request_status.text = "AGENT RUNNING // WAITING FOR VALIDATED JSON RESPONSE"
	agent_request_status.add_theme_color_override("font_color", Color("#ffc66d"))

func _on_agent_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	agent_request_button.disabled = false
	if result != HTTPRequest.RESULT_SUCCESS:
		agent_request_seed.clear()
		agent_request_status.text = "AGENT TRANSPORT FAILED // RESULT %d" % result
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	if response_code < 200 or response_code >= 300:
		agent_request_seed.clear()
		agent_request_status.text = "AGENT HTTP FAILURE // STATUS %d" % response_code
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var payload := _extract_agent_payload(body)
	if payload.is_empty():
		agent_request_seed.clear()
		agent_request_status.text = "AGENT RESPONSE REJECTED // EXPECTED A JSON PAYLOAD OR OPENAI-COMPATIBLE MESSAGE CONTENT"
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	agent_request_status.text = "AGENT RESPONSE RECEIVED // RUNNING FRAMEWORK VALIDATION"
	agent_request_status.add_theme_color_override("font_color", Color("#ffc66d"))
	var request_seed := agent_request_seed.duplicate(true)
	agent_request_seed.clear()
	_ingest_payload(payload, request_seed)

func _parse_agent_json_dictionary(json_text: String) -> Dictionary:
	if json_text.strip_edges().is_empty():
		return {}
	var parser := JSON.new()
	if parser.parse(json_text) != OK:
		return {}
	return parser.data as Dictionary if typeof(parser.data) == TYPE_DICTIONARY else {}

func _extract_agent_payload(response_body: PackedByteArray) -> Dictionary:
	var response := _parse_agent_json_dictionary(response_body.get_string_from_utf8())
	if response.is_empty():
		return {}
	if response.has("choices"):
		var choices: Variant = response.get("choices", [])
		if typeof(choices) != TYPE_ARRAY or choices.is_empty() or typeof(choices[0]) != TYPE_DICTIONARY:
			return {}
		var message: Variant = choices[0].get("message", {})
		if typeof(message) != TYPE_DICTIONARY:
			return {}
		var content := str(message.get("content", "")).strip_edges()
		var fence := "`" + "`" + "`"
		if content.begins_with(fence):
			var first_newline := content.find("\n")
			if first_newline >= 0:
				content = content.substr(first_newline + 1)
			if content.ends_with(fence):
				content = content.substr(0, content.length() - fence.length()).strip_edges()
		return _parse_agent_json_dictionary(content)
	if response.has("output_text"):
		return _parse_agent_json_dictionary(str(response.get("output_text", "")))
	return response

func _validate_and_queue_payload() -> void:
	var parsed: Variant = JSON.parse_string(returned_payload_input.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		ingestion_label.text = "REJECTED // INPUT MUST BE A VALID JSON OBJECT"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	_ingest_payload(parsed as Dictionary)

func _ingest_payload(payload: Dictionary, seed_override: Dictionary = {}) -> void:
	var seed := seed_override.duplicate(true) if not seed_override.is_empty() else _selected_seed()
	if seed.is_empty() or not bool(framework.validate_seed(seed).get("valid", false)):
		ingestion_label.text = "REJECTED // NO VALID SEED SNAPSHOT IS AVAILABLE"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var validation := framework.validate_generated_payload(seed, payload)
	if not bool(validation.get("accepted", false)):
		var violations: Array = validation.get("violations", [])
		ingestion_label.text = "REJECTED // " + "; ".join(violations)
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		agent_request_status.text = "AGENT OUTPUT FAILED FRAMEWORK VALIDATION"
		agent_request_status.add_theme_color_override("font_color", Color("#ff8069"))
		return
	var candidate: Dictionary = validation["candidate"]
	if not GameState.queue_generated_content(candidate):
		ingestion_label.text = "NOT QUEUED // DUPLICATE OR INCOMPLETE CONTENT"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
		return
	ingestion_label.text = "VALIDATION PASS // QUEUED FOR OWNER REVIEW // %d PENDING" % GameState.pending_generated_content.size()
	ingestion_label.add_theme_color_override("font_color", Color("#74e6a5"))
	agent_request_status.text = "AGENT OUTPUT VALIDATED // OWNER REVIEW REQUIRED"
	agent_request_status.add_theme_color_override("font_color", Color("#74e6a5"))
	returned_payload_input.clear()
	_refresh_review_queue()

func _refresh_review_queue() -> void:
	if not is_instance_valid(review_select):
		return
	review_select.clear()
	for index in range(GameState.pending_generated_content.size()):
		var content: Dictionary = GameState.pending_generated_content[index]
		review_select.add_item("%s // %s" % [str(content.get("category", "UNKNOWN")), str(content.get("title", "UNTITLED"))])
	if GameState.pending_generated_content.is_empty():
		review_details.text = "No pending content. Approved archive entries: %d." % GameState.approved_generated_content.size()
	else:
		review_select.select(0)
		_on_review_selected(0)
	var has_pending := not GameState.pending_generated_content.is_empty()
	approve_button.disabled = not has_pending
	reject_button.disabled = not has_pending
	review_status.text = "PENDING REVIEW // %d     APPROVED ARCHIVE // %d" % [GameState.pending_generated_content.size(), GameState.approved_generated_content.size()]

func _on_review_selected(index: int) -> void:
	if index < 0 or index >= GameState.pending_generated_content.size():
		review_details.text = "No content selected."
		return
	var content: Dictionary = GameState.pending_generated_content[index]
	review_details.text = "%s // %s\n%s\nLOCATION: %s   ORGANIZATION: %s" % [str(content.get("category", "UNKNOWN")), str(content.get("title", "UNTITLED")), str(content.get("summary", "")), str(content.get("location_name", "UNASSIGNED")), str(content.get("organization", "UNASSIGNED"))]

func _approve_selected_content() -> void:
	var index := review_select.selected
	if index < 0 or index >= GameState.pending_generated_content.size():
		return
	var content_id := str(GameState.pending_generated_content[index].get("id", ""))
	if GameState.approve_generated_content(content_id):
		ingestion_label.text = "OWNER APPROVED // SAVED TO CONTENT ARCHIVE"
		ingestion_label.add_theme_color_override("font_color", Color("#74e6a5"))
	else:
		ingestion_label.text = "APPROVAL REJECTED // CONTENT FAILED FINAL VALIDATION"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
	_refresh_review_queue()

func _reject_selected_content() -> void:
	var index := review_select.selected
	if index < 0 or index >= GameState.pending_generated_content.size():
		return
	var content_id := str(GameState.pending_generated_content[index].get("id", ""))
	if GameState.reject_generated_content(content_id):
		ingestion_label.text = "OWNER REJECTED // CONTENT REMOVED FROM REVIEW QUEUE"
		ingestion_label.add_theme_color_override("font_color", Color("#ff8069"))
	_refresh_review_queue()

func _next_seed() -> void:
	ordinal_input.value = minf(999.0, ordinal_input.value + 1.0)
	_generate_seed()

func _copy_brief() -> void:
	if current_brief.is_empty():
		return
	DisplayServer.clipboard_set(current_brief)
	validation_label.text = "AGENT BRIEF COPIED TO CLIPBOARD"
	validation_label.add_theme_color_override("font_color", Color("#74e6a5"))


func _is_secure_agent_endpoint(endpoint: String) -> bool:
	if endpoint.begins_with("https://"):
		return true
	if not endpoint.begins_with("http://"):
		return false
	var authority := endpoint.trim_prefix("http://").split("/", false, 1)[0].to_lower()
	return authority == "localhost" or authority.begins_with("localhost:") or authority == "127.0.0.1" or authority.begins_with("127.0.0.1:") or authority == "[::1]" or authority.begins_with("[::1]:")
