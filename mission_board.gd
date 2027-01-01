extends Control
class_name JockeyMissionBoard

var contact_panel: PanelContainer
var contact_heading: Label
var contact_dialogue: Label

const CONTRACTS := [
	{"id":"kestrel_signal_intercept","location":"Kestrel Reach","name":"SIGNAL INTERCEPT","contact":"Kestrel Relay Authority","contact_name":"Mara Venn","contact_role":"RELAY MARSHAL","org_id":"kestrel_relay_authority","reward":95,"brief":"Recalibrate three relay nodes while hostile patrols contest the network.","color":"#54d9d1"},
	{"id":"vanta_wreck_recovery","location":"Vanta Reach","name":"WRECK RECOVERY","contact":"Vanta Salvage Cooperative","contact_name":"Juno Rake","contact_role":"RECOVERY CHIEF","org_id":"vanta_salvage_cooperative","reward":125,"brief":"Recover three navigation-core fragments from a drifting wreck field.","color":"#b58cff"},
	{"id":"ashfall_foundry_sabotage","location":"Ashfall","name":"FOUNDRY SABOTAGE","contact":"Ashfall Freehold","contact_name":"Dax Orin","contact_role":"FOUNDRY LIAISON","org_id":"ashfall_freehold","reward":145,"brief":"Disable three production relays before the foundry reinforces its perimeter.","color":"#ff8069"}
]

func _ready() -> void:
	_build()

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#091322")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 46)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	root.add_child(back)
	var title := Label.new()
	title.text = "MISSION BOARD // FIELD CONTRACTS"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#eaf4ff"))
	root.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Choose a controlled approach to build stronger organizational standing, or a high-risk approach for extra credits and a manufacturer part. One contract selection per day."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color("#9eb4cf"))
	root.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	for contract in CONTRACTS:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 125)
		root.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		panel.add_child(row)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(details)
		var name := Label.new()
		name.text = str(contract["name"]) + "  //  " + str(contract["location"]).to_upper()
		name.add_theme_font_size_override("font_size", 19)
		name.add_theme_color_override("font_color", Color(str(contract["color"])))
		details.add_child(name)
		var contact := Label.new()
		contact.text = "CONTACT: %s  //  STANDING %d" % [str(contract["contact"]), GameState.organization_reputation(str(contract["org_id"]))]
		contact.add_theme_font_size_override("font_size", 13)
		contact.add_theme_color_override("font_color", Color("#9eb4cf"))
		details.add_child(contact)
		var brief := Label.new()
		brief.text = str(contract["brief"])
		brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief.add_theme_color_override("font_color", Color("#eaf4ff"))
		details.add_child(brief)
		var choices := HBoxContainer.new()
		choices.add_theme_constant_override("separation", 8)
		row.add_child(choices)
		var contact_button := Button.new()
		contact_button.text = "CONTACT"
		contact_button.custom_minimum_size = Vector2(105, 70)
		contact_button.pressed.connect(_show_contact.bind(str(contract["id"])))
		choices.add_child(contact_button)
		var completed := GameState.completed_missions.has(str(contract["id"]))
		for variant in ["CONTROLLED", "HIGH-RISK"]:
			var accept := Button.new()
			accept.custom_minimum_size = Vector2(150, 70)
			var active: bool = GameState.active_mission == str(contract["id"]) and GameState.active_mission_variant == str(variant)
			var slot_used: bool = (GameState.mission_used_today or GameState.active_mission != "") and not active
			var reward := int(contract["reward"]) + (50 if variant == "HIGH-RISK" else 0) + mini(100, GameState.organization_reputation(str(contract["org_id"])) * 5)
			accept.text = "RESUME" if active else ("REPEAT" if completed and not slot_used else ("SLOT USED" if slot_used else "%s // %d CR" % [variant, reward]))
			accept.disabled = slot_used
			accept.pressed.connect(_accept.bind(str(contract["id"]), str(contract["location"]), variant))
			choices.add_child(accept)
	contact_panel = PanelContainer.new()
	contact_panel.custom_minimum_size = Vector2(0, 105)
	root.add_child(contact_panel)
	var contact_box := VBoxContainer.new()
	contact_box.add_theme_constant_override("separation", 5)
	contact_panel.add_child(contact_box)
	contact_heading = Label.new()
	contact_heading.text = "LOCAL CONTACT // SELECT A CONTACT TO OPEN A BRIEFING"
	contact_heading.add_theme_font_size_override("font_size", 16)
	contact_heading.add_theme_color_override("font_color", Color("#69d7c6"))
	contact_box.add_child(contact_heading)
	contact_dialogue = Label.new()
	contact_dialogue.text = "Organization representatives provide local context, operational intelligence and manufacturer connections."
	contact_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contact_dialogue.add_theme_color_override("font_color", Color("#eaf4ff"))
	contact_box.add_child(contact_dialogue)
	var bottom := Label.new()
	bottom.text = "COMPLETED CONTRACTS: %d   //   DEPLOYMENT RECORD: %d   //   DAILY SLOT: %s" % [GameState.completed_missions.size(), GameState.mission_count, ("USED" if GameState.mission_used_today else "AVAILABLE")]
	bottom.add_theme_color_override("font_color", Color("#ffc66d"))
	root.add_child(bottom)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(filler)

func _contact_briefing(mission_id: String) -> Dictionary:
	var standing := 0
	var briefing := {}
	match mission_id:
		"kestrel_signal_intercept":
			standing = GameState.organization_reputation("kestrel_relay_authority")
			briefing = {"name":"Mara Venn","role":"RELAY MARSHAL // KESTREL RELAY AUTHORITY","text":"Three relay nodes are falling out of sequence. Patrols are probing the gaps between our signal windows. Recalibrate all three and keep moving. Kestrel Dynamics built the lattice optics that can read these interference patterns."}
			if standing >= 5:
				briefing["text"] = str(briefing["text"]) + " You've earned our confidence. The Authority will keep a reconnaissance channel open for your next operation here."
		"vanta_wreck_recovery":
			standing = GameState.organization_reputation("vanta_salvage_cooperative")
			briefing = {"name":"Juno Rake","role":"RECOVERY CHIEF // VANTA SALVAGE COOPERATIVE","text":"The wreck is drifting through a debris stream. Its navigation core split into three recoverable fragments. Bring back the fragments intact; Vanta crews can rebuild the surrounding hardware into something useful."}
			if standing >= 5:
				briefing["text"] = str(briefing["text"]) + " Your crew has proved reliable. Our salvage teams will share their local recovery telemetry with you."
		"ashfall_foundry_sabotage":
			standing = GameState.organization_reputation("ashfall_freehold")
			briefing = {"name":"Dax Orin","role":"FOUNDRY LIAISON // ASHFALL FREEHOLD","text":"The production relays synchronize the foundry line and its perimeter patrols. Disable all three before the next shift locks the district down. Ashfall Forgeworks can keep a heavy frame running when the work gets close."}
			if standing >= 5:
				briefing["text"] = str(briefing["text"]) + " The Freehold recognizes what you've done. Our people will coordinate local support while you're operating in Ashfall."
	return briefing

func _show_contact(mission_id: String) -> void:
	var briefing := _contact_briefing(mission_id)
	if briefing.is_empty():
		return
	contact_heading.text = "%s  //  %s  //  STANDING %d" % [str(briefing["name"]).to_upper(), str(briefing["role"]), GameState.organization_reputation(str({"kestrel_signal_intercept":"kestrel_relay_authority","vanta_wreck_recovery":"vanta_salvage_cooperative","ashfall_foundry_sabotage":"ashfall_freehold"}.get(mission_id, "")))]
	contact_dialogue.text = str(briefing["text"])

func _accept(mission_id: String, location: String, variant: String) -> void:
	if GameState.accept_mission(mission_id, location, variant):
		get_tree().change_scene_to_file("res://campaign.tscn")
