extends Control
class_name MechJockeysHub

const CYAN := Color("#42e5dc")
const AMBER := Color("#ffc66d")
const MUTED := Color("#9eb4cf")

func _ready() -> void:
	_build_interface()

func _build_interface() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#091322")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "MECH JOCKEYS"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#eaf4ff"))
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var credits := Label.new()
	credits.name = "CreditsLabel"
	credits.text = "CREDITS  %d" % GameState.credits
	credits.add_theme_font_size_override("font_size", 20)
	credits.add_theme_color_override("font_color", AMBER)
	header.add_child(credits)
	var subtitle := Label.new()
	subtitle.text = "GOLIATH COMMAND DECK  /  %s  /  BOUNTY RECORD %d-%d  /  BEST STREAK %d  /  REGIONAL SUPPORT %d" % [GameState.current_location.to_upper(), GameState.bounty_wins, GameState.bounty_losses, GameState.bounty_best_streak, GameState.location_support.size()]
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", MUTED)
	root.add_child(subtitle)
	var jockey_status := Label.new()
	jockey_status.text = "JOCKEY  //  BODY %d (%d XP)  •  MIND %d (%d XP)  •  PERCEPTION %d (%d XP)" % [GameState.jockey_level("body"), GameState.jockey_experience("body"), GameState.jockey_level("mind"), GameState.jockey_experience("mind"), GameState.jockey_level("perception"), GameState.jockey_experience("perception")]
	jockey_status.add_theme_font_size_override("font_size", 14)
	jockey_status.add_theme_color_override("font_color", Color("#69d7c6"))
	root.add_child(jockey_status)
	var morrow_panel := PanelContainer.new()
	morrow_panel.name = "MorrowShipwideRelay"
	var morrow_box := VBoxContainer.new()
	morrow_box.add_theme_constant_override("separation", 4)
	morrow_panel.add_child(morrow_box)
	var morrow_header := Label.new()
	morrow_header.text = "MORROW // SHIPWIDE OPERATIONS RELAY"
	morrow_header.add_theme_font_size_override("font_size", 15)
	morrow_header.add_theme_color_override("font_color", CYAN)
	morrow_box.add_child(morrow_header)
	var morrow_report := Label.new()
	morrow_report.name = "MorrowOperationalReport"
	morrow_report.text = "%s // RAPPORT %d/100\n%s\nRECENT LOG // %s" % [GameState.morrow_development_stage_name().to_upper(), GameState.morrow_rapport, GameState.morrow_development_statement(), GameState.morrow_recent_event()]
	morrow_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	morrow_report.add_theme_color_override("font_color", MUTED)
	morrow_box.add_child(morrow_report)
	var morrow_open := _make_button("OPEN MORROW // GOLIATH HOLOGRAM", "Continue the conversation in the physical ship interior")
	morrow_open.pressed.connect(_open_goliath)
	morrow_box.add_child(morrow_open)
	root.add_child(morrow_panel)
	var line := ColorRect.new()
	line.custom_minimum_size.y = 2
	line.color = Color("#27435f")
	root.add_child(line)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	root.add_child(columns)
	var left := PanelContainer.new()
	left.custom_minimum_size.x = 350
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 12)
	left.add_child(left_box)
	var g_title := Label.new()
	g_title.text = "GOLIATH // OPERATIONS"
	g_title.add_theme_font_size_override("font_size", 20)
	g_title.add_theme_color_override("font_color", CYAN)
	left_box.add_child(g_title)
	var g_desc := Label.new()
	g_desc.text = "A mobile fortress, fabrication platform and your home between deployments. Walk its decks, configure installations and prepare for the next operation."
	g_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_desc.add_theme_color_override("font_color", MUTED)
	left_box.add_child(g_desc)
	var goliath_button := _make_button("ENTER GOLIATH  →", "Explore the physical 2D interior")
	goliath_button.pressed.connect(_open_goliath)
	left_box.add_child(goliath_button)
	var forge_button := _make_button("GOLIATH CONFIGURATION", "Modules, installations and facilities")
	forge_button.pressed.connect(_open_goliath)
	left_box.add_child(forge_button)
	var mech_panel := PanelContainer.new()
	mech_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mech_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(mech_panel)
	var mech_box := VBoxContainer.new()
	mech_box.add_theme_constant_override("separation", 12)
	mech_panel.add_child(mech_box)
	var m_title := Label.new()
	m_title.text = "PILOT MECH // LOADOUT"
	m_title.add_theme_font_size_override("font_size", 20)
	m_title.add_theme_color_override("font_color", AMBER)
	mech_box.add_child(m_title)
	var m_desc := Label.new()
	m_desc.text = "The battlefield avatar is a separate platform fighter. Configure its frame and parts, then take the same saved loadout into competitive combat and missions."
	m_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_desc.add_theme_color_override("font_color", MUTED)
	mech_box.add_child(m_desc)
	var loadout := Label.new()
	loadout.text = "%s  /  %s FRAME  /  %s HEAD" % [str(GameState.mech.get("name", "Warden")), str(GameState.mech.get("frame", "SCOUT")), str(GameState.mech.get("head", "VISOR"))]
	loadout.add_theme_font_size_override("font_size", 16)
	loadout.add_theme_color_override("font_color", Color.WHITE)
	mech_box.add_child(loadout)
	var market_button := _make_button("MANUFACTURER NETWORK  →", "Browse coordinated frame, optic and actuator ecosystems")
	market_button.pressed.connect(func(): get_tree().change_scene_to_file("res://manufacturer_market.tscn"))
	mech_box.add_child(market_button)
	var moves_button := _make_button("FULL MOVE LAB  →", "Configure all 19 ground, air and throw inputs")
	moves_button.pressed.connect(func(): get_tree().change_scene_to_file("res://move_lab.tscn"))
	mech_box.add_child(moves_button)
	var custom_button := _make_button("OPEN MECH AVATAR LAB  →", "Parts, appearance and quick combat loadout")
	custom_button.pressed.connect(func(): get_tree().change_scene_to_file("res://robot_customizer.tscn"))
	mech_box.add_child(custom_button)
	var bounty_button := _make_button("BOUNTY // VS NPC  →", "Offline Pilot Mech combat against an escalating local rival")
	bounty_button.pressed.connect(func(): get_tree().change_scene_to_file("res://arena.tscn"))
	mech_box.add_child(bounty_button)
	var online_button := _make_button("LOCAL NETWORK BOUNTY", "Host or join a nearby player's direct connection")
	online_button.pressed.connect(func(): get_tree().change_scene_to_file("res://network_lobby.tscn"))
	mech_box.add_child(online_button)
	var development_button := _make_button("JOCKEY DEVELOPMENT // SKILL TREE", "Review field-earned Body, Mind and Perception nodes")
	development_button.pressed.connect(func(): get_tree().change_scene_to_file("res://skill_tree.tscn"))
	mech_box.add_child(development_button)
	var foundry_button := _make_button("WORLD FOUNDRY // CONTENT AGENT BRIEFS", "Generate and validate location-grounded content seeds")
	foundry_button.pressed.connect(func(): get_tree().change_scene_to_file("res://world_foundry.tscn"))
	mech_box.add_child(foundry_button)
	var course_button := _make_button("COURSE FORGE", "Build and test a platforming route")
	course_button.pressed.connect(func(): get_tree().change_scene_to_file("res://course_builder.tscn"))
	mech_box.add_child(course_button)
	var bottom := PanelContainer.new()
	root.add_child(bottom)
	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 8)
	bottom.add_child(bottom_box)
	var campaign_title := Label.new()
	campaign_title.text = "TRAVEL & CAMPAIGN"
	campaign_title.add_theme_font_size_override("font_size", 19)
	campaign_title.add_theme_color_override("font_color", CYAN)
	bottom_box.add_child(campaign_title)
	var campaign_text := Label.new()
	campaign_text.text = "Choose a destination, follow its nonlinear location campaign, and accept specialist missions from local contacts. Current campaign progress: %d / 3 operations." % GameState.completed_stages.size()
	campaign_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	campaign_text.add_theme_color_override("font_color", MUTED)
	bottom_box.add_child(campaign_text)
	var travel_row := HBoxContainer.new()
	travel_row.add_theme_constant_override("separation", 10)
	bottom_box.add_child(travel_row)
	var travel := _make_button("COCKPIT // KESTREL REACH", "Industrial relay campaign")
	travel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel.pressed.connect(func(): _travel_to("Kestrel Reach"))
	travel_row.add_child(travel)
	var mission := _make_button("MISSION BOARD", "Accept a field contract")
	mission.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission.pressed.connect(_open_campaign)
	travel_row.add_child(mission)
	var vanta := _make_button("VANTA REACH", "Travel to orbital salvage frontier")
	vanta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vanta.pressed.connect(func(): _travel_to("Vanta Reach"))
	travel_row.add_child(vanta)
	var ashfall := _make_button("ASHFALL", "Travel to contested foundry district")
	ashfall.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ashfall.pressed.connect(func(): _travel_to("Ashfall"))
	travel_row.add_child(ashfall)
	var defense := _make_button("SHIPBOARD DEFENSE", "Respond to an active boarding alert")
	defense.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defense.disabled = not GameState.breach_active
	defense.pressed.connect(func(): get_tree().change_scene_to_file("res://goliath.tscn"))
	travel_row.add_child(defense)
	var battle := _make_button("GOLIATH WAR ROOM", "Strategic deployment prototype")
	battle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle.pressed.connect(func(): get_tree().change_scene_to_file("res://lane_battler.tscn"))
	travel_row.add_child(battle)
	var hull_assembly := _make_button("GOLIATH HULL ASSEMBLY BAY", "Visualize the physical hull sequence, manufacturer modules, hardpoints and compatibility")
	hull_assembly.pressed.connect(func(): get_tree().change_scene_to_file("res://hull_assembler.tscn"))
	bottom_box.add_child(hull_assembly)
	var final_campaign := _make_button("FINAL THEATRE // NULL MERIDIAN", "Linear endgame campaign — unlock by completing all three regular locations")
	final_campaign.disabled = not GameState.regular_campaign_complete() or GameState.final_campaign_stage >= 3
	final_campaign.pressed.connect(_enter_final_campaign)
	bottom_box.add_child(final_campaign)

func _make_button(label: String, hint: String) -> Button:
	var b := Button.new()
	b.text = label + "\n" + hint
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)
	return b

func _open_goliath() -> void:
	get_tree().change_scene_to_file("res://goliath.tscn")

func _open_campaign() -> void:
	get_tree().change_scene_to_file("res://mission_board.tscn")

func _enter_final_campaign() -> void:
	if not GameState.regular_campaign_complete() or GameState.final_campaign_stage >= 3:
		return
	GameState.current_location = "Null Meridian"
	GameState.save_profile()
	_open_campaign()

func _travel_to(destination: String) -> void:
	GameState.current_location = destination
	GameState.save_profile()
	_open_campaign()
