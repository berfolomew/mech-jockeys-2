extends Control

func _ready() -> void:
	_build()

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#071321")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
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
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.custom_minimum_size = Vector2(190, 44)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	root.add_child(back)
	var heading := Label.new()
	heading.text = "JOCKEY DEVELOPMENT // FIELD-EARNED SKILL NODES"
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color("#e8f4ff"))
	root.add_child(heading)
	var intro := Label.new()
	intro.text = "Body, Mind and Perception develop through field experience and consequential operations. Regional milestones unlock signature skills; reaching levels three, four and five unlocks progressively advanced specializations within each attribute."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#9eb4cf"))
	root.add_child(intro)
	var branches := HBoxContainer.new()
	branches.size_flags_vertical = Control.SIZE_EXPAND_FILL
	branches.add_theme_constant_override("separation", 14)
	root.add_child(branches)
	for stat in ["body", "mind", "perception"]:
		var branch := PanelContainer.new()
		branch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branches.add_child(branch)
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		branch.add_child(scroll)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 10)
		scroll.add_child(column)
		var title := Label.new()
		title.text = stat.to_upper() + " // LEVEL %d" % GameState.jockey_level(stat)
		title.add_theme_font_size_override("font_size", 19)
		title.add_theme_color_override("font_color", Color("#67dcd4"))
		column.add_child(title)
		var xp := Label.new()
		xp.text = "FIELD EXPERIENCE %d XP" % GameState.jockey_experience(stat)
		xp.add_theme_color_override("font_color", Color("#a8bad0"))
		column.add_child(xp)
		for node in GameState.jockey_skill_node_data():
			if str(node["branch"]).to_lower() != stat:
				continue
			var card := PanelContainer.new()
			column.add_child(card)
			var details := VBoxContainer.new()
			details.add_theme_constant_override("separation", 6)
			card.add_child(details)
			var node_title := Label.new()
			node_title.text = str(node["name"]).to_upper()
			node_title.add_theme_font_size_override("font_size", 17)
			node_title.add_theme_color_override("font_color", Color("#8ee8d9"))
			details.add_child(node_title)
			var origin := Label.new()
			origin.text = "PROGRESSION SOURCE // " + str(node["location"]).to_upper()
			origin.add_theme_color_override("font_color", Color("#9eb4cf"))
			details.add_child(origin)
			var description := Label.new()
			description.text = str(node["description"])
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			details.add_child(description)
			var effect := Label.new()
			effect.text = "EFFECT // " + str(node["effect"])
			effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			effect.add_theme_color_override("font_color", Color("#ffc66d"))
			details.add_child(effect)
			if bool(node.get("capstone", false)):
				var capstone_label := Label.new()
				capstone_label.text = "ATTRIBUTE CAPSTONE // MASTER TIER"
				capstone_label.add_theme_font_size_override("font_size", 10)
				capstone_label.add_theme_color_override("font_color", Color("#ffc66d"))
				details.add_child(capstone_label)
			var status := Label.new()
			var unlock_basis := str(node.get("unlock_basis", "Complete the associated regional operation."))
			status.text = "UNLOCKED // VERIFIED" if GameState.jockey_skill_node_unlocked(str(node["id"])) else "LOCKED // " + unlock_basis.to_upper()
			status.add_theme_color_override("font_color", Color("#74e6a5") if GameState.jockey_skill_node_unlocked(str(node["id"])) else Color("#a8bad0"))
			details.add_child(status)
		var filler := Control.new()
		filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(filler)
