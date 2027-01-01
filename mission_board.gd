extends Control
class_name JockeyMissionBoard

const CONTRACTS := [
	{"id":"kestrel_signal_intercept","location":"Kestrel Reach","name":"SIGNAL INTERCEPT","contact":"Kestrel Relay Authority","org_id":"kestrel_relay_authority","reward":95,"brief":"Recalibrate three relay nodes while hostile patrols contest the network.","color":"#54d9d1"},
	{"id":"vanta_wreck_recovery","location":"Vanta Reach","name":"WRECK RECOVERY","contact":"Vanta Salvage Cooperative","org_id":"vanta_salvage_cooperative","reward":125,"brief":"Recover three navigation-core fragments from a drifting wreck field.","color":"#b58cff"},
	{"id":"ashfall_foundry_sabotage","location":"Ashfall","name":"FOUNDRY SABOTAGE","contact":"Ashfall Freehold","org_id":"ashfall_freehold","reward":145,"brief":"Disable three production relays before the foundry reinforces its perimeter.","color":"#ff8069"}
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
	var bottom := Label.new()
	bottom.text = "COMPLETED CONTRACTS: %d   //   DEPLOYMENT RECORD: %d   //   DAILY SLOT: %s" % [GameState.completed_missions.size(), GameState.mission_count, ("USED" if GameState.mission_used_today else "AVAILABLE")]
	bottom.add_theme_color_override("font_color", Color("#ffc66d"))
	root.add_child(bottom)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(filler)

func _accept(mission_id: String, location: String, variant: String) -> void:
	if GameState.accept_mission(mission_id, location, variant):
		get_tree().change_scene_to_file("res://campaign.tscn")
