extends Control
class_name JockeyMissionBoard

var contact_panel: PanelContainer
var contact_heading: Label
var contact_dialogue: Label
var contact_choices: HBoxContainer
var selected_contact_mission_id := ""

const INVESTIGATION_PATHS := {
	"Kestrel Reach":[
		{"id":"trace_timing","label":"TRACE THE TIMING","note":"Relay telemetry shows the dropout begins before the external jammer burst; the interference is being staged from inside the network."},
		{"id":"challenge_source","label":"CHALLENGE THE SOURCE","note":"The signal fingerprint matches maintenance relay four, not an outside transmission point."},
		{"id":"request_archive","label":"REQUEST ARCHIVE ACCESS","note":"The archive confirms the signal key was rotated before the sabotage window, narrowing the suspect access list."}
	],
	"Vanta Reach":[
		{"id":"reconcile_manifest","label":"RECONCILE THE MANIFEST","note":"The cargo manifest lists three navigation fragments, while the tug telemetry records a fourth transfer."},
		{"id":"question_towline","label":"QUESTION THE TOWLINE","note":"The towline release used a cooperative transponder but carried a private contractor authorization signature."},
		{"id":"negotiate_access","label":"NEGOTIATE RECOVERY ACCESS","note":"The recovery broker confirms the salvage claim is in escrow until the original flight record is recovered."}
	],
	"Ashfall":[
		{"id":"crosscheck_shift","label":"CROSS-CHECK THE SHIFT LOG","note":"The shift register marks the line offline while its production relay continued reporting active throughput."},
		{"id":"challenge_audit","label":"CHALLENGE THE AUDIT","note":"A stock-transfer ledger is missing the receiving batch signature for a high-grade alloy shipment."},
		{"id":"request_testimony","label":"REQUEST WORKER TESTIMONY","note":"A shift coordinator confirms workers were rerouted before the perimeter lock was publicly declared."}
	]
}

const CONTRACTS := [
	{"id":"kestrel_signal_intercept","location":"Kestrel Reach","name":"SIGNAL INTERCEPT","contact":"Kestrel Relay Authority","contact_name":"Mara Venn","contact_role":"RELAY MARSHAL","org_id":"kestrel_relay_authority","reward":95,"brief":"Recalibrate three relay nodes while hostile patrols contest the network.","color":"#54d9d1","contact_text":"Three relay nodes are falling out of sequence. Patrols are probing the gaps between our signal windows. Recalibrate all three and keep moving. Kestrel Dynamics built the lattice optics that can read these interference patterns.","standing_text":"You've earned our confidence. The Authority will keep a reconnaissance channel open for your next operation here."},
	{"id":"kestrel_deadband_mapping","location":"Kestrel Reach","name":"DEADBAND CARTOGRAPHY","contact":"Kestrel Relay Authority","contact_name":"Tamsin Orr","contact_role":"SIGNAL CARTOGRAPHER","org_id":"kestrel_relay_authority","reward":110,"brief":"Map three unstable signal pockets before the relay network shifts its operating window.","color":"#6fcfc8","contact_text":"The deadband is moving. I need three field measurements before the next relay cycle makes this map obsolete. The readings will tell us whether the interference is natural or being shaped by someone.","standing_text":"Your measurements have improved our regional map. The cartography office will share early warnings about new signal gaps."},
	{"id":"kestrel_civic_relay_escort","location":"Kestrel Reach","name":"CIVIC RELAY RESTORATION","contact":"Kestrel Relay Authority","contact_name":"Niko Arlen","contact_role":"CIVIC INFRASTRUCTURE LIAISON","org_id":"kestrel_relay_authority","reward":120,"brief":"Restore three civic relay checkpoints so local infrastructure can reconnect to the Authority.","color":"#6fcfc8","contact_text":"The civic network is isolated from the main relay. Restore the three checkpoint nodes and leave the route stable enough for local technicians to follow. This is infrastructure work, not a military sweep.","standing_text":"Civic crews now trust your work. Local infrastructure teams will prioritize your requests for field access."},
	{"id":"vanta_wreck_recovery","location":"Vanta Reach","name":"WRECK RECOVERY","contact":"Vanta Salvage Cooperative","contact_name":"Juno Rake","contact_role":"RECOVERY CHIEF","org_id":"vanta_salvage_cooperative","reward":125,"brief":"Recover three navigation-core fragments from a drifting wreck field.","color":"#b58cff","contact_text":"The wreck is drifting through a debris stream. Its navigation core split into three recoverable fragments. Bring back the fragments intact; Vanta crews can rebuild the surrounding hardware into something useful.","standing_text":"Your crew has proved reliable. Our salvage teams will share their local recovery telemetry with you."},
	{"id":"vanta_drone_recovery","location":"Vanta Reach","name":"RECOVERY DRONE BLACKBOXES","contact":"Vanta Salvage Cooperative","contact_name":"Pell Rusk","contact_role":"RECOVERY SYSTEMS BROKER","org_id":"vanta_salvage_cooperative","reward":135,"brief":"Recover three drone blackboxes from a wreck corridor before their stored flight data degrades.","color":"#a98de2","contact_text":"Three recovery drones went dark while towing a survey payload. Their blackboxes hold the last known route and the cause of the failure. Find the recorders; don't strip the frames until we know what happened.","standing_text":"Your recovery work is now trusted. Our brokers will offer first look at newly recovered technical stock."},
	{"id":"vanta_towline_breaker","location":"Vanta Reach","name":"TOWLINE BREAKER","contact":"Vanta Salvage Cooperative","contact_name":"Sera Kelm","contact_role":"TOWING COORDINATOR","org_id":"vanta_salvage_cooperative","reward":145,"brief":"Disable three seized towline anchors and reopen a salvage corridor for cooperative crews.","color":"#a98de2","contact_text":"A private towing outfit locked down a corridor with seized anchors. The cooperative has the salvage rights, but our crews can't move until those clamps are released. Disable the anchors and leave the lane clear.","standing_text":"The corridor is open again. Cooperative dispatch will give your ship priority on contested salvage claims."},
	{"id":"ashfall_foundry_sabotage","location":"Ashfall","name":"FOUNDRY SABOTAGE","contact":"Ashfall Freehold","contact_name":"Dax Orin","contact_role":"FOUNDRY LIAISON","org_id":"ashfall_freehold","reward":145,"brief":"Disable three production relays before the foundry reinforces its perimeter.","color":"#ff8069","contact_text":"The production relays synchronize the foundry line and its perimeter patrols. Disable all three before the next shift locks the district down. Ashfall Forgeworks can keep a heavy frame running when the work gets close.","standing_text":"The Freehold recognizes what you've done. Our people will coordinate local support while you're operating in Ashfall."},
	{"id":"ashfall_shift_evacuation","location":"Ashfall","name":"SHIFT EVACUATION","contact":"Ashfall Freehold","contact_name":"Rhea Kade","contact_role":"SHIFT COORDINATOR","org_id":"ashfall_freehold","reward":155,"brief":"Recover three worker transponder records to coordinate a safe evacuation through the foundry district.","color":"#e99b72","contact_text":"A production shift was split when the perimeter locked down. Three worker transponders are still broadcasting from separate parts of the district. Recover their records so we can route the evacuation teams safely.","standing_text":"The shift crews remember who brought their people home. Their coordinators will provide local access and early warning on future deployments."},
	{"id":"ashfall_forge_audit","location":"Ashfall","name":"FORGE MATERIAL AUDIT","contact":"Ashfall Freehold","contact_name":"Tovin Bale","contact_role":"MATERIALS AUDITOR","org_id":"ashfall_freehold","reward":165,"brief":"Secure three production records to trace missing alloy stock and expose the source of the foundry shortage.","color":"#e99b72","contact_text":"High-grade alloy is disappearing between intake and assembly. Secure three production records and I can trace the missing stock through the line. Someone is diverting material, but I need evidence before the Freehold confronts them.","standing_text":"Your audit exposed the diversion route. The Freehold will now share better material forecasts and trusted supplier introductions."},
	{"id":"kestrel_warden_hunt","location":"Kestrel Reach","name":"WARDEN HUNT","contact":"Kestrel Relay Authority","contact_name":"Mara Venn","contact_role":"RELAY MARSHAL","org_id":"kestrel_relay_authority","reward":185,"brief":"Recalibrate three relay anchors and destroy the upgraded Relay Warden guarding the deadband.","color":"#54d9d1","contact_text":"The Warden has adapted to our earlier countermeasures. Recalibrate the three anchors, then take the machine apart before it can reassert control of the deadband.","standing_text":"Your command of the deadband has earned the Authority's full confidence. The relay team will share advanced signal telemetry."},
	{"id":"vanta_harvester_hunt","location":"Vanta Reach","name":"HARVESTER HUNT","contact":"Vanta Salvage Cooperative","contact_name":"Juno Rake","contact_role":"RECOVERY CHIEF","org_id":"vanta_salvage_cooperative","reward":210,"brief":"Secure three salvage tethers and defeat the upgraded autonomous Harvester in the wreck corridor.","color":"#b58cff","contact_text":"The Harvester has rebuilt itself around a heavier recovery rig. Secure the three tethers and stop it before the wreck field is stripped clean.","standing_text":"The Cooperative recognizes the risk you took. Our recovery crews will give your ship priority on high-value salvage routes."},
	{"id":"ashfall_colossus_hunt","location":"Ashfall","name":"COLOSSUS HUNT","contact":"Ashfall Freehold","contact_name":"Dax Orin","contact_role":"FOUNDRY LIAISON","org_id":"ashfall_freehold","reward":240,"brief":"Stabilize three furnace regulators and destroy the overdriven Foundry Colossus guarding the production core.","color":"#ff8069","contact_text":"The Colossus has been pushed past its safety limits. Stabilize the regulators, then bring the machine down before the furnace core ruptures.","standing_text":"The Freehold will remember that you stood between the foundry crews and a catastrophic production failure."}
]

func _ready() -> void:
	_build()

func _all_contracts() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for contract in CONTRACTS:
		output.append((contract as Dictionary).duplicate(true))
	for content in GameState.approved_generated_deployments():
		var content_id := str(content.get("id", ""))
		if content_id.is_empty():
			continue
		var location_name := str(content.get("location_name", ""))
		var organization := str(content.get("organization", "LOCAL ORGANIZATION"))
		var location_color := "#6fcfc8"
		if location_name == "Vanta Reach":
			location_color = "#b58cff"
		elif location_name == "Ashfall":
			location_color = "#ff8069"
		var reward_profile: Dictionary = GameState.mission_reward_profile(content_id)
		output.append({
			"id":content_id,
			"location":location_name,
			"name":str(content.get("title", "APPROVED FIELD OPERATION")),
			"contact":organization,
			"contact_name":"WORLD FOUNDRY // APPROVED",
			"contact_role":"OWNER-APPROVED BOSS ENCOUNTER" if str(content.get("category", "")) == "BOSS" else ("OWNER-APPROVED STAGE BLUEPRINT" if str(content.get("category", "")) == "STAGE" else "OWNER-APPROVED FIELD CONTACT"),
			"org_id":str(reward_profile.get("organization_id", "")),
			"reward":100,
			"brief":str(content.get("summary", "")),
			"color":location_color,
			"contact_text":str(content.get("summary", "")) + " The Jockey approved this deployment through World Foundry.",
			"standing_text":"Your approved field operation has strengthened the local relationship."
		})
	return output

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#091322")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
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
	subtitle.text = "Choose a controlled approach to build stronger organizational standing, or a high-risk approach for extra credits and a manufacturer part. One contract may be active at a time; completed contracts can be repeated."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color("#9eb4cf"))
	root.add_child(subtitle)
	var contract_scroll := ScrollContainer.new()
	contract_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contract_scroll.custom_minimum_size = Vector2(0, 360)
	root.add_child(contract_scroll)
	var contract_list := VBoxContainer.new()
	contract_list.add_theme_constant_override("separation", 8)
	contract_scroll.add_child(contract_list)
	for contract in _all_contracts():
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 132)
		contract_list.add_child(panel)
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
		contact.text = "CONTACT: %s // %s // STANDING %d" % [str(contract["contact_name"]), str(contract["contact_role"]), GameState.organization_reputation(str(contract["org_id"]))]
		contact.add_theme_font_size_override("font_size", 13)
		contact.add_theme_color_override("font_color", Color("#9eb4cf"))
		details.add_child(contact)
		var brief := Label.new()
		brief.text = str(contract["brief"])
		brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief.add_theme_color_override("font_color", Color("#eaf4ff"))
		details.add_child(brief)
		var reward_profile: Dictionary = GameState.mission_reward_profile(str(contract["id"]))
		var high_risk_product: Dictionary = GameState.manufacturer_product_spec(str(reward_profile.get("high_risk_product", "")))
		var standing_product: Dictionary = GameState.manufacturer_product_spec(str(reward_profile.get("standing_product", "")))
		var reward_details := Label.new()
		reward_details.text = "CONTROLLED // +2 STANDING   •   HIGH-RISK // +50 CR + %s   •   STANDING 5 // %s" % [str(high_risk_product.get("name", "PART PENDING")), str(standing_product.get("name", "PART PENDING"))]
		reward_details.add_theme_font_size_override("font_size", 11)
		reward_details.add_theme_color_override("font_color", Color("#f1d49a"))
		reward_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(reward_details)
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
			var slot_used: bool = GameState.active_mission != "" and not active
			var reward := int(contract["reward"]) + (50 if variant == "HIGH-RISK" else 0) + mini(100, GameState.organization_reputation(str(contract["org_id"])) * 5)
			accept.text = "RESUME" if active else ("ANOTHER CONTRACT ACTIVE" if slot_used else ("REPEAT // %d CR" % reward if completed else "%s // %d CR" % [variant, reward]))
			accept.disabled = slot_used
			accept.pressed.connect(_accept.bind(str(contract["id"]), str(contract["location"]), variant))
			choices.add_child(accept)
	for npc in GameState.approved_generated_npcs():
		var npc_panel := PanelContainer.new()
		npc_panel.custom_minimum_size = Vector2(0, 92)
		contract_list.add_child(npc_panel)
		var npc_row := HBoxContainer.new()
		npc_row.add_theme_constant_override("separation", 14)
		npc_panel.add_child(npc_row)
		var npc_details := VBoxContainer.new()
		npc_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		npc_row.add_child(npc_details)
		var npc_title := Label.new()
		npc_title.text = "%s  //  %s // %s" % [str(npc.get("name", "LOCAL CONTACT")).to_upper(), str(npc.get("role", "CONTACT")).to_upper(), str(npc.get("location_name", "")).to_upper()]
		npc_title.add_theme_font_size_override("font_size", 16)
		npc_title.add_theme_color_override("font_color", Color("#9ce7f2"))
		npc_details.add_child(npc_title)
		var npc_summary := Label.new()
		npc_summary.text = str(npc.get("summary", npc.get("motivation", "")))
		npc_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		npc_summary.add_theme_color_override("font_color", Color("#eaf4ff"))
		npc_details.add_child(npc_summary)
		var npc_button := Button.new()
		npc_button.text = "CONTACT"
		npc_button.custom_minimum_size = Vector2(115, 58)
		npc_button.pressed.connect(_show_generated_npc.bind(npc))
		npc_row.add_child(npc_button)
	contact_panel = PanelContainer.new()
	contact_panel.custom_minimum_size = Vector2(0, 160)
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
	contact_choices = HBoxContainer.new()
	contact_choices.add_theme_constant_override("separation", 8)
	contact_box.add_child(contact_choices)
	var bottom := Label.new()
	bottom.text = "COMPLETED CONTRACTS: %d   //   DEPLOYMENT RECORD: %d   //   ACTIVE CONTRACT: %s" % [GameState.completed_missions.size(), GameState.mission_count, (GameState.active_mission.replace("_", " ").to_upper() if GameState.active_mission != "" else "NONE")]
	bottom.add_theme_color_override("font_color", Color("#ffc66d"))
	root.add_child(bottom)

func contract_catalog() -> Array:
	return CONTRACTS.duplicate(true)

func _contract_by_id(mission_id: String) -> Dictionary:
	for contract in _all_contracts():
		if str(contract["id"]) == mission_id:
			return contract
	return {}

func _contact_briefing(mission_id: String) -> Dictionary:
	var contract := _contract_by_id(mission_id)
	if contract.is_empty():
		return {}
	var standing := GameState.organization_reputation(str(contract["org_id"]))
	var briefing_text := str(contract["contact_text"])
	if standing >= 5:
		briefing_text += " " + str(contract["standing_text"])
	return {"name":str(contract["contact_name"]),"role":str(contract["contact_role"]) + " // " + str(contract["contact"]),"text":briefing_text}

func _show_generated_npc(npc: Dictionary) -> void:
	contact_heading.text = "%s  //  %s  //  %s" % [str(npc.get("name", "LOCAL CONTACT")).to_upper(), str(npc.get("role", "CONTACT")).to_upper(), str(npc.get("location_name", "")).to_upper()]
	contact_dialogue.text = str(npc.get("motivation", "The contact has local information to share.")) + "\n\nOPPORTUNITY // " + str(npc.get("opportunity", "Discuss local opportunities."))
	for child in contact_choices.get_children():
		contact_choices.remove_child(child)
		child.queue_free()
	var npc_id := str(npc.get("id", ""))
	var resolved: Dictionary = GameState.generated_npc_opportunity_outcome(npc_id)
	if not resolved.is_empty():
		contact_dialogue.text += "\n\nRESOLVED OPPORTUNITY // " + str(resolved.get("summary", "Outcome recorded."))
		return
	var support_choice := Button.new()
	support_choice.text = "BACK THE ORGANIZATION // +2 STANDING, 25 CR"
	support_choice.custom_minimum_size = Vector2(300, 58)
	support_choice.pressed.connect(_resolve_generated_npc_opportunity.bind(npc, "SUPPORT"))
	contact_choices.add_child(support_choice)
	var salvage_choice := Button.new()
	salvage_choice.text = "TAKE RECOVERED SALVAGE // 70 CR"
	salvage_choice.custom_minimum_size = Vector2(270, 58)
	salvage_choice.pressed.connect(_resolve_generated_npc_opportunity.bind(npc, "SALVAGE"))
	contact_choices.add_child(salvage_choice)
	var training_choice := Button.new()
	training_choice.text = "REQUEST FIELD TRAINING // 35 + 20 XP, 15 CR"
	training_choice.custom_minimum_size = Vector2(330, 58)
	training_choice.pressed.connect(_resolve_generated_npc_opportunity.bind(npc, "TRAIN"))
	contact_choices.add_child(training_choice)
	var recon_choice := Button.new()
	recon_choice.text = "FUND REGIONAL RECON // INTEL, +1 STANDING, 20 CR"
	recon_choice.custom_minimum_size = Vector2(360, 58)
	var recon_available := GameState.generated_npc_recon_available(str(npc.get("location_id", "")))
	recon_choice.disabled = not recon_available
	if not recon_available:
		recon_choice.text = "REGIONAL RECON COMPLETE // INTEL ACTIVE"
	recon_choice.pressed.connect(_resolve_generated_npc_opportunity.bind(npc, "RECON"))
	contact_choices.add_child(recon_choice)

func _resolve_generated_npc_opportunity(npc: Dictionary, choice: String) -> void:
	var npc_id := str(npc.get("id", ""))
	if GameState.resolve_generated_npc_opportunity(npc_id, choice):
		_show_generated_npc(npc)

func _show_contact(mission_id: String) -> void:
	var briefing := _contact_briefing(mission_id)
	var contract := _contract_by_id(mission_id)
	if briefing.is_empty() or contract.is_empty():
		return
	selected_contact_mission_id = mission_id
	contact_heading.text = "%s  //  %s  //  STANDING %d" % [str(briefing["name"]).to_upper(), str(briefing["role"]), GameState.organization_reputation(str(contract["org_id"]))]
	contact_dialogue.text = str(briefing["text"])
	for saved_note in GameState.investigation_notes_for_mission(mission_id):
		contact_dialogue.text += "\n\nCASE NOTE // " + str(saved_note.get("note", ""))
	_refresh_investigation_choices(contract)

func _refresh_investigation_choices(contract: Dictionary) -> void:
	for child in contact_choices.get_children():
		contact_choices.remove_child(child)
		child.queue_free()
	var paths: Array = INVESTIGATION_PATHS.get(str(contract.get("location", "")), [])
	for path in paths:
		var choice: Dictionary = path
		var choice_id := str(choice.get("id", ""))
		var recorded := GameState.has_investigation_note(str(contract.get("id", "")), choice_id)
		var button := Button.new()
		button.text = "RECORDED" if recorded else str(choice.get("label", "INVESTIGATE"))
		button.disabled = recorded
		button.custom_minimum_size = Vector2(160, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose_investigation.bind(str(contract.get("id", "")), choice_id))
		contact_choices.add_child(button)
	var case_button := Button.new()
	var case_resolved := GameState.investigation_case_resolved(str(contract.get("id", "")))
	var case_ready := GameState.investigation_case_ready(str(contract.get("id", "")))
	case_button.text = "CASE RESOLVED" if case_resolved else ("SYNTHESIZE CASE // +25 CR" if case_ready else "SYNTHESIS LOCKED")
	case_button.disabled = case_resolved or not case_ready
	case_button.custom_minimum_size = Vector2(190, 48)
	case_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	case_button.pressed.connect(_resolve_investigation_case.bind(str(contract.get("id", ""))))
	contact_choices.add_child(case_button)

func _resolve_investigation_case(mission_id: String) -> void:
	if not GameState.resolve_investigation_case(mission_id):
		return
	var contract := _contract_by_id(mission_id)
	if contract.is_empty():
		return
	contact_dialogue.text += "\n\nCASE SYNTHESIS // Three independent evidence paths agree. The organization has accepted the verified conclusion. +25 CR // STANDING +1 // MORROW LOG UPDATED."
	contact_heading.text = str(contact_heading.text) + "  //  CASE RESOLVED"
	_refresh_investigation_choices(contract)

func _choose_investigation(mission_id: String, choice_id: String) -> void:
	var contract := _contract_by_id(mission_id)
	if contract.is_empty():
		return
	for path in INVESTIGATION_PATHS.get(str(contract.get("location", "")), []):
		var choice: Dictionary = path
		if str(choice.get("id", "")) != choice_id:
			continue
		var note_text := str(choice.get("note", ""))
		var recorded := GameState.record_investigation_note(mission_id, choice_id, str(contract.get("org_id", "")), note_text)
		if recorded:
			contact_dialogue.text = str(contact_dialogue.text) + "\n\nEVIDENCE VERIFIED // " + note_text + "\nORGANIZATION STANDING +1 // CASE NOTE SAVED"
			_refresh_investigation_choices(contract)
		return

func _accept(mission_id: String, location: String, variant: String) -> void:
	if GameState.accept_mission(mission_id, location, variant):
		get_tree().change_scene_to_file("res://campaign.tscn")
