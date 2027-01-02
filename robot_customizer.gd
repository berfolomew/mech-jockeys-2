extends Node2D

class_name RobotCustomizer

const PALETTES: Array[Color] = [Color("#23d8cf"), Color("#ff7968"), Color("#b58cff"), Color("#f3c956"), Color("#e7edf7"), Color("#75e68d")]
const HELMET_NAMES: Array[String] = ["VISOR", "CREST", "ANTENNA", "DUAL FIN", "LATTICE", "SURVEYOR", "PRISM", "MOSAIC", "ECHO"]
const BODY_NAMES: Array[String] = ["SCOUT", "TANK", "NOVA", "RANGER", "STRIDER", "SIEGE", "SKYWEAVE", "PATCHWORK", "BREACHBREAKER", "AEROLANCE", "BULWARK"]
const LEG_NAMES: Array[String] = ["STANDARD", "VECTOR", "ANCHOR", "HOVER", "CRAWLER", "AERO", "MAG-LOCK", "RAMPART", "VECTOR-STEP", "MAG-ANCHOR"]
const CORE_NAMES: Array[String] = ["MK-1", "MK-2", "MK-3", "MK-4", "MK-5", "MK-6", "MK-7", "ION-STACK", "FORGEHEART"]

var primary_color: Color = PALETTES[0]
var accent_color: Color = Color("#f3c956")
var helmet_style: int = 0
var body_style: int = 0
var arm_level: int = 0
var leg_style: int = 0
var core_style: int = 0
var available_head_names: Array[String] = []
var available_body_names: Array[String] = []
var available_leg_names: Array[String] = []
var available_core_names: Array[String] = []
var available_arm_levels: Array[int] = []
var saved_text: String = ""
var preview_time := 0.0
var selected_moves: Array[String] = ["Driving Palm", "Reverse Heel", "Ground Pulse", "Charged Nova"]
var selected_elements: Array[String] = ["Neutral", "Neutral", "Neutral", "Neutral"]
var selected_pogo: Array[bool] = [false, false, false, false]
var pogo_buttons: Array[CheckButton] = []
var selected_part_category := "HEAD"
var part_brief_label: Label

func _process(delta: float) -> void:
	preview_time += delta
	queue_redraw()

func _ready() -> void:
	primary_color = Color(str(GameState.mech.get("primary", "#23d8cf")))
	accent_color = Color(str(GameState.mech.get("accent", "#f3c956")))
	for part in HELMET_NAMES:
		if GameState.is_mech_part_unlocked("head", part) or part == str(GameState.mech.get("head", "VISOR")):
			available_head_names.append(part)
	for part in BODY_NAMES:
		if GameState.is_mech_part_unlocked("frame", part) or part == str(GameState.mech.get("frame", "NOVA")):
			available_body_names.append(part)
	body_style = BODY_NAMES.find(str(GameState.mech.get("frame", "NOVA")))
	helmet_style = HELMET_NAMES.find(str(GameState.mech.get("head", "VISOR")))
	if body_style < 0: body_style = 0
	if helmet_style < 0: helmet_style = 0
	for part in LEG_NAMES:
		if GameState.is_mech_part_unlocked("legs", part) or part == str(GameState.mech.get("legs", "STANDARD")):
			available_leg_names.append(part)
	for part in CORE_NAMES:
		if GameState.is_mech_part_unlocked("core", part) or part == str(GameState.mech.get("core", "MK-1")):
			available_core_names.append(part)
	for level in range(7):
		var arm_name := "MK-%d" % (level + 1)
		if GameState.is_mech_part_unlocked("arms", arm_name) or arm_name == str(GameState.mech.get("arms", "MK-1")):
			available_arm_levels.append(level)
	arm_level = clampi(int(str(GameState.mech.get("arms", "MK-1")).trim_prefix("MK-")) - 1, 0, 6)
	leg_style = maxi(0, LEG_NAMES.find(str(GameState.mech.get("legs", "STANDARD"))))
	core_style = maxi(0, CORE_NAMES.find(str(GameState.mech.get("core", "MK-1"))))
	selected_moves = GameState.get_mech_moves()
	selected_elements = GameState.get_mech_move_elements()
	selected_pogo = GameState.get_mech_pogo_moves()
	_add_ui()
	queue_redraw()

func _add_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var back: Button = Button.new()
	back.text = "← RINGOUT LAB"
	back.position = Vector2(25, 22)
	back.size = Vector2(190, 46)
	back.pressed.connect(_go_back)
	layer.add_child(back)
	var color_picker: ColorPickerButton = ColorPickerButton.new()
	color_picker.text = "ARMOR COLOR"
	color_picker.color = primary_color
	color_picker.position = Vector2(790, 125)
	color_picker.size = Vector2(220, 48)
	color_picker.color_changed.connect(_set_primary_color)
	layer.add_child(color_picker)
	var accent_picker: ColorPickerButton = ColorPickerButton.new()
	accent_picker.text = "TRIM COLOR"
	accent_picker.color = accent_color
	accent_picker.position = Vector2(1025, 125)
	accent_picker.size = Vector2(220, 48)
	accent_picker.color_changed.connect(_set_accent_color)
	layer.add_child(accent_picker)
	var helmet_label: Label = Label.new()
	helmet_label.text = "HEAD MODULE"
	helmet_label.position = Vector2(790, 205)
	layer.add_child(helmet_label)
	var helmet_picker: OptionButton = OptionButton.new()
	helmet_picker.position = Vector2(790, 230)
	helmet_picker.size = Vector2(455, 44)
	helmet_picker.name = "HeadModulePicker"
	for item in available_head_names:
		helmet_picker.add_item(item)
	helmet_picker.select(available_head_names.find(HELMET_NAMES[helmet_style]))
	helmet_picker.item_selected.connect(_set_helmet)
	layer.add_child(helmet_picker)
	var body_label: Label = Label.new()
	body_label.text = "FRAME CLASS"
	body_label.position = Vector2(790, 295)
	layer.add_child(body_label)
	var body_picker: OptionButton = OptionButton.new()
	body_picker.position = Vector2(790, 320)
	body_picker.size = Vector2(455, 44)
	body_picker.name = "FrameClassPicker"
	for item in available_body_names:
		body_picker.add_item(item)
	body_picker.select(available_body_names.find(BODY_NAMES[body_style]))
	body_picker.item_selected.connect(_set_body)
	layer.add_child(body_picker)
	var leg_label := Label.new()
	leg_label.text = "LEG ASSEMBLY"
	leg_label.position = Vector2(790, 375)
	layer.add_child(leg_label)
	var leg_picker := OptionButton.new()
	leg_picker.position = Vector2(790, 400)
	leg_picker.size = Vector2(455, 44)
	for item in available_leg_names:
		leg_picker.add_item(item)
	leg_picker.select(available_leg_names.find(LEG_NAMES[leg_style]))
	leg_picker.item_selected.connect(_set_legs)
	layer.add_child(leg_picker)
	var core_label := Label.new()
	core_label.text = "REACTOR CORE"
	core_label.position = Vector2(790, 455)
	layer.add_child(core_label)
	var core_picker := OptionButton.new()
	core_picker.position = Vector2(790, 480)
	core_picker.size = Vector2(455, 44)
	for item in available_core_names:
		core_picker.add_item(item)
	core_picker.select(available_core_names.find(CORE_NAMES[core_style]))
	core_picker.item_selected.connect(_set_core)
	layer.add_child(core_picker)
	var arm_button: Button = Button.new()
	arm_button.text = "CYCLE ARM MODULE"
	arm_button.name = "CycleArmButton"
	arm_button.position = Vector2(790, 555)
	arm_button.size = Vector2(220, 48)
	arm_button.pressed.connect(_cycle_arms)
	layer.add_child(arm_button)
	var save_button: Button = Button.new()
	save_button.text = "SAVE LOADOUT"
	save_button.name = "SaveLoadoutButton"
	save_button.position = Vector2(1025, 555)
	save_button.size = Vector2(220, 48)
	save_button.pressed.connect(_save_loadout)
	layer.add_child(save_button)
	var move_lab_button := Button.new()
	move_lab_button.text = "OPEN FULL 19-INPUT MOVE LAB"
	move_lab_button.position = Vector2(790, 620)
	move_lab_button.size = Vector2(455, 46)
	move_lab_button.pressed.connect(_open_move_lab)
	layer.add_child(move_lab_button)
	part_brief_label = Label.new()
	part_brief_label.name = "SelectedManufacturerAssemblyBrief"
	part_brief_label.position = Vector2(790, 674)
	part_brief_label.size = Vector2(455, 42)
	part_brief_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	part_brief_label.add_theme_font_size_override("font_size", 11)
	part_brief_label.add_theme_color_override("font_color", Color("#a9dce7"))
	layer.add_child(part_brief_label)
	_refresh_part_brief()

func _open_move_lab() -> void:
	_save_loadout()
	get_tree().change_scene_to_file("res://move_lab.tscn")

func _set_primary_color(color: Color) -> void:
	primary_color = color
	queue_redraw()

func _set_accent_color(color: Color) -> void:
	accent_color = color
	queue_redraw()

func _set_helmet(index: int) -> void:
	helmet_style = HELMET_NAMES.find(available_head_names[index])
	selected_part_category = "HEAD"
	_refresh_part_brief()
	queue_redraw()

func _set_body(index: int) -> void:
	body_style = BODY_NAMES.find(available_body_names[index])
	selected_part_category = "FRAME"
	_refresh_part_brief()
	queue_redraw()

func _set_legs(index: int) -> void:
	leg_style = LEG_NAMES.find(available_leg_names[index])
	selected_part_category = "LEGS"
	_refresh_part_brief()
	queue_redraw()

func _set_core(index: int) -> void:
	core_style = CORE_NAMES.find(available_core_names[index])
	selected_part_category = "CORE"
	_refresh_part_brief()
	queue_redraw()

func _cycle_arms() -> void:
	if available_arm_levels.is_empty():
		return
	var current_index := available_arm_levels.find(arm_level)
	arm_level = available_arm_levels[(current_index + 1) % available_arm_levels.size()]
	selected_part_category = "ARMS"
	_refresh_part_brief()
	queue_redraw()

func _product_for_part(category: String, part_name: String) -> Dictionary:
	return GameState.call("manufacturer_product_for_part", category, part_name) as Dictionary

func _equip_key_for_category(category: String) -> String:
	match category:
		"FRAME": return "frame"
		"HEAD": return "head"
		"ARMS": return "arms"
		"LEGS": return "legs"
		"CORE": return "core"
	return ""

func _refresh_part_brief() -> void:
	if not is_instance_valid(part_brief_label):
		return
	var part_name := ""
	match selected_part_category:
		"FRAME": part_name = BODY_NAMES[body_style]
		"HEAD": part_name = HELMET_NAMES[helmet_style]
		"ARMS": part_name = "MK-%d" % (arm_level + 1)
		"LEGS": part_name = LEG_NAMES[leg_style]
		"CORE": part_name = CORE_NAMES[core_style]
	var product := _product_for_part(selected_part_category, part_name)
	if product.is_empty():
		part_brief_label.text = "%s // %s // BASELINE ASSEMBLY" % [selected_part_category, part_name]
	else:
		part_brief_label.text = "%s // %s\n%s\nMASTERY RANK %d // %d XP" % [str(product.get("manufacturer", "UNKNOWN MANUFACTURER")), str(product.get("name", part_name)), str(product.get("description", "")), GameState.manufacturer_part_mastery_level(str(product.get("id", ""))), GameState.manufacturer_part_mastery_xp(str(product.get("id", "")))]

func _save_loadout() -> void:
	var loadout := GameState.mech.duplicate(true)
	loadout["frame"] = BODY_NAMES[body_style]
	loadout["head"] = HELMET_NAMES[helmet_style]
	loadout["arms"] = "MK-%d" % (arm_level + 1)
	loadout["legs"] = LEG_NAMES[leg_style]
	loadout["core"] = CORE_NAMES[core_style]
	loadout["primary"] = primary_color.to_html(false)
	loadout["accent"] = accent_color.to_html(false)
	var full_moves := GameState.get_full_mech_moves()
	full_moves[0] = selected_moves[0]
	full_moves[4] = selected_moves[1]
	full_moves[2] = selected_moves[2]
	full_moves[3] = selected_moves[3]
	loadout["moves"] = full_moves
	var full_elements := GameState.get_mech_move_elements()
	full_elements[0] = selected_elements[0]
	full_elements[4] = selected_elements[1]
	full_elements[2] = selected_elements[2]
	full_elements[3] = selected_elements[3]
	loadout["move_elements"] = full_elements
	var full_pogo := GameState.get_mech_pogo_moves()
	full_pogo[0] = selected_pogo[0]
	full_pogo[4] = selected_pogo[1]
	full_pogo[2] = selected_pogo[2]
	full_pogo[3] = selected_pogo[3]
	loadout["pogo_moves"] = full_pogo
	GameState.set_mech_loadout(loadout)
	saved_text = "LOADOUT SAVED — %s / %s" % [BODY_NAMES[body_style], HELMET_NAMES[helmet_style]]
	queue_redraw()

func _go_back() -> void:
	get_tree().change_scene_to_file("res://hub.tscn")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#111a2d"))
	for x in range(0, 780, 64):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.25, 0.42, 0.6, 0.2), 1.0)
	for y in range(0, 720, 64):
		draw_line(Vector2(0, y), Vector2(780, y), Color(0.25, 0.42, 0.6, 0.2), 1.0)
	draw_rect(Rect2(38, 94, 715, 560), Color("#192843"))
	draw_rect(Rect2(38, 94, 715, 560), Color("#52748e"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(450, 57), "FORGE YOUR MECH AVATAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#f1f4fa"))
	_draw_robot(Vector2(395, 405))
	draw_string(ThemeDB.fallback_font, Vector2(800, 700), "FRAME %s  /  HEAD %s  /  ARMS MK-%d  /  LEGS %s  /  CORE %s" % [BODY_NAMES[body_style], HELMET_NAMES[helmet_style], arm_level + 1, LEG_NAMES[leg_style], CORE_NAMES[core_style]], HORIZONTAL_ALIGNMENT_LEFT, 450, 14, Color("#e3edfb"))
	if saved_text != "":
		draw_string(ThemeDB.fallback_font, Vector2(790, 680), saved_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#a6f2af"))

func _draw_mech_joint(position: Vector2, radius: float) -> void:
	draw_circle(position, radius + 4.0, primary_color.darkened(0.48))
	draw_circle(position, radius, accent_color.darkened(0.2))
	draw_circle(position, radius * 0.42, Color("#d9eff5"))
	draw_line(position + Vector2(-radius * 0.65, 0), position + Vector2(radius * 0.65, 0), Color("#263b51"), 2.0)

func _draw_mech_limb(shoulder: Vector2, elbow: Vector2, wrist: Vector2, width: float, tier: int) -> void:
	var upper := PackedVector2Array([
		shoulder + Vector2(-width * 0.5, -8.0),
		shoulder + Vector2(width * 0.5, -8.0),
		elbow + Vector2(width * 0.42, 5.0),
		elbow + Vector2(-width * 0.42, 5.0)
	])
	var lower := PackedVector2Array([
		elbow + Vector2(-width * 0.36, 4.0),
		elbow + Vector2(width * 0.36, 4.0),
		wrist + Vector2(width * 0.48, 4.0),
		wrist + Vector2(-width * 0.48, 4.0)
	])
	draw_colored_polygon(upper, primary_color.darkened(0.2))
	draw_polyline(upper, primary_color.lightened(0.16), 3.0, true)
	draw_colored_polygon(lower, primary_color.darkened(0.32))
	draw_polyline(lower, primary_color.lightened(0.08), 3.0, true)
	var piston_offset := width * 0.22
	draw_line(shoulder + Vector2(-piston_offset, 9.0), elbow + Vector2(-piston_offset * 0.5, -2.0), Color("#263b51"), 7.0)
	draw_line(shoulder + Vector2(-piston_offset, 9.0), elbow + Vector2(-piston_offset * 0.5, -2.0), accent_color, 2.0)
	draw_line(elbow + Vector2(piston_offset * 0.5, 7.0), wrist + Vector2(piston_offset * 0.5, -2.0), Color("#263b51"), 6.0)
	if tier >= 4:
		draw_line(shoulder + Vector2(-width * 0.42, 14.0), elbow + Vector2(-width * 0.32, 18.0), Color("#e8f5ff"), 3.0)
		draw_line(shoulder + Vector2(width * 0.42, 14.0), elbow + Vector2(width * 0.32, 18.0), Color("#e8f5ff"), 3.0)

func _draw_mech_leg(hip: Vector2, knee: Vector2, ankle: Vector2, width: float, style: int) -> void:
	var shin_width := width * (0.82 if style in [2, 4, 6, 7] else 0.7)
	var thigh := PackedVector2Array([
		hip + Vector2(-width * 0.5, 0),
		hip + Vector2(width * 0.5, 0),
		knee + Vector2(shin_width * 0.5, 8.0),
		knee + Vector2(-shin_width * 0.5, 8.0)
	])
	var shin := PackedVector2Array([
		knee + Vector2(-shin_width * 0.5, 3.0),
		knee + Vector2(shin_width * 0.5, 3.0),
		ankle + Vector2(shin_width * 0.42, 0),
		ankle + Vector2(-shin_width * 0.42, 0)
	])
	draw_colored_polygon(thigh, primary_color.darkened(0.25))
	draw_polyline(thigh, primary_color.lightened(0.12), 3.0, true)
	draw_colored_polygon(shin, primary_color.darkened(0.38))
	draw_polyline(shin, primary_color.lightened(0.06), 3.0, true)
	draw_line(hip + Vector2(-width * 0.25, 14.0), knee + Vector2(-shin_width * 0.22, -4.0), accent_color.darkened(0.2), 5.0)
	draw_line(knee + Vector2(shin_width * 0.22, 8.0), ankle + Vector2(shin_width * 0.18, -2.0), Color("#d6e8f2"), 3.0)
	match style:
		2, 6:
			draw_rect(Rect2(ankle + Vector2(-width * 0.72, -3.0), Vector2(width * 1.44, 18.0)), accent_color.darkened(0.18))
			draw_line(ankle + Vector2(-width * 0.62, 15.0), ankle + Vector2(width * 0.62, 15.0), Color("#dff6ff"), 3.0)
		3, 5:
			draw_colored_polygon(PackedVector2Array([ankle + Vector2(-width * 0.45, -2.0), ankle + Vector2(-width * 0.8, 20.0), ankle + Vector2(width * 0.8, 20.0), ankle + Vector2(width * 0.45, -2.0)]), accent_color.darkened(0.1))
		_:
			draw_colored_polygon(PackedVector2Array([ankle + Vector2(-width * 0.52, -2.0), ankle + Vector2(-width * 0.78, 17.0), ankle + Vector2(width * 0.78, 17.0), ankle + Vector2(width * 0.52, -2.0)]), primary_color.darkened(0.15))

func _preview_geometry_scales() -> Dictionary:
	return {
		"arm_reach":clampf(float(GameState.mech.get("arm_reach", 1.0)), 0.9, 1.16),
		"arm_width":clampf(float(GameState.mech.get("arm_width", 1.0)), 0.9, 1.18),
		"leg_stride":clampf(float(GameState.mech.get("leg_stride", 1.0)), 0.85, 1.2),
		"leg_stance":clampf(float(GameState.mech.get("leg_stance", 1.0)), 0.85, 1.3)
	}

func _draw_robot(center: Vector2) -> void:
	var body_size: Vector2 = Vector2(148, 176) if body_style == 0 else Vector2(198, 206) if body_style == 1 or body_style == 5 or body_style == 8 else (Vector2(154, 192) if body_style == 4 or body_style == 6 else (Vector2(168, 185) if body_style == 3 or body_style == 7 else Vector2(162, 185)))
	var body_rect: Rect2 = Rect2(center + Vector2(-body_size.x * 0.5, -20), body_size)
	draw_rect(body_rect, primary_color.darkened(0.32))
	draw_rect(body_rect.grow(-9.0), primary_color)
	var head: Rect2 = Rect2(center + Vector2(-74, -158), Vector2(148, 112))
	draw_rect(head, primary_color.darkened(0.28))
	draw_rect(head.grow(-8.0), primary_color)
	draw_rect(Rect2(center + Vector2(-54, -128), Vector2(108, 31)), Color("#101a2b"))
	draw_rect(Rect2(center + Vector2(-45, -120), Vector2(90, 13)), accent_color)
	draw_rect(Rect2(center + Vector2(-58, -6), Vector2(116, 45)), accent_color.darkened(0.1))
	draw_circle(center + Vector2(0, 16), 12, Color("#f5fbff"))
	var servo_phase := sin(preview_time * 1.7) * 2.5
	var geometry := _preview_geometry_scales()
	var arm_reach_scale := float(geometry["arm_reach"])
	var arm_width: float = (34.0 + arm_level * 10.0) * float(geometry["arm_width"])
	var left_shoulder := center + Vector2(-body_size.x * 0.5 - 12.0, 18.0)
	var right_shoulder := center + Vector2(body_size.x * 0.5 + 12.0, 18.0)
	var left_elbow := left_shoulder + Vector2(-3.0 - 16.0 * (arm_reach_scale - 1.0), 58.0 + servo_phase)
	var right_elbow := right_shoulder + Vector2(3.0 + 16.0 * (arm_reach_scale - 1.0), 58.0 - servo_phase)
	var left_wrist := left_elbow + Vector2(-2.0 - 12.0 * (arm_reach_scale - 1.0), 39.0)
	var right_wrist := right_elbow + Vector2(2.0 + 12.0 * (arm_reach_scale - 1.0), 39.0)
	_draw_mech_limb(left_shoulder, left_elbow, left_wrist, arm_width, arm_level)
	_draw_mech_limb(right_shoulder, right_elbow, right_wrist, arm_width, arm_level)
	_draw_mech_joint(left_shoulder, 17.0 + arm_level * 1.5)
	_draw_mech_joint(left_elbow, 12.0 + arm_level)
	_draw_mech_joint(right_shoulder, 17.0 + arm_level * 1.5)
	_draw_mech_joint(right_elbow, 12.0 + arm_level)
	if arm_level >= 3:
		draw_line(left_wrist + Vector2(-arm_width * 0.45, 0), left_wrist + Vector2(arm_width * 0.45, 0), Color("#e8f5ff"), 4.0)
		draw_line(right_wrist + Vector2(-arm_width * 0.45, 0), right_wrist + Vector2(arm_width * 0.45, 0), Color("#e8f5ff"), 4.0)
	var leg_width_base := 34.0
	match leg_style:
		2: leg_width_base = 50.0
		3: leg_width_base = 38.0
		4: leg_width_base = 56.0
		5: leg_width_base = 30.0
		6: leg_width_base = 62.0
		7: leg_width_base = 74.0
	var leg_width_by_style: Array[float] = [34.0, 34.0, 50.0, 38.0, 56.0, 30.0, 62.0, 74.0]
	var leg_height_by_style: Array[float] = [100.0, 100.0, 100.0, 82.0, 112.0, 116.0, 118.0, 118.0]
	var safe_leg_style := clampi(leg_style, 0, leg_width_by_style.size() - 1)
	var leg_width := leg_width_by_style[safe_leg_style] * float(geometry["leg_stance"])
	var leg_height := leg_height_by_style[safe_leg_style]
	var stance_offset := 14.0 * float(geometry["leg_stance"])
	var stride_swing := sin(preview_time * 3.2) * 6.0 * float(geometry["leg_stride"])
	var left_hip := center + Vector2(-leg_width * 0.5 - stance_offset, 148.0)
	var right_hip := center + Vector2(leg_width * 0.5 + stance_offset, 148.0)
	var knee_drop := 48.0 if leg_style == 3 else 62.0
	var left_knee := left_hip + Vector2(-2.0 - stride_swing, knee_drop)
	var right_knee := right_hip + Vector2(2.0 + stride_swing, knee_drop)
	var left_ankle := left_hip + Vector2(-stride_swing * 0.55, leg_height)
	var right_ankle := right_hip + Vector2(stride_swing * 0.55, leg_height)
	_draw_mech_leg(left_hip, left_knee, left_ankle, leg_width, leg_style)
	_draw_mech_leg(right_hip, right_knee, right_ankle, leg_width, leg_style)
	_draw_mech_joint(left_hip, 13.0)
	_draw_mech_joint(left_knee, 15.0 if leg_style in [2, 4, 6, 7] else 11.0)
	_draw_mech_joint(right_hip, 13.0)
	_draw_mech_joint(right_knee, 15.0 if leg_style in [2, 4, 6] else 11.0)
	if leg_style == 3:
		draw_circle(center + Vector2(-leg_width * 0.5 - 14.0, 240), 12.0, accent_color)
		draw_circle(center + Vector2(leg_width * 0.5 + 14.0, 240), 12.0, accent_color)
	elif leg_style == 5:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-leg_width - 14.0, 190), center + Vector2(-leg_width - 48.0, 246), center + Vector2(-leg_width - 8.0, 238)]), accent_color.darkened(0.12))
		draw_colored_polygon(PackedVector2Array([center + Vector2(leg_width + 14.0, 190), center + Vector2(leg_width + 48.0, 246), center + Vector2(leg_width + 8.0, 238)]), accent_color.darkened(0.12))
	elif leg_style == 4:
		draw_line(center + Vector2(-leg_width * 0.5 - 14.0, 165), center + Vector2(-leg_width * 0.5 - 14.0, 252), accent_color, 5.0)
		draw_line(center + Vector2(leg_width * 0.5 + 14.0, 165), center + Vector2(leg_width * 0.5 + 14.0, 252), accent_color, 5.0)
	elif leg_style == 7:
		draw_rect(Rect2(center + Vector2(-leg_width - 12.0, 224.0), Vector2(leg_width + 24.0, 26.0)), accent_color.darkened(0.28))
		draw_line(center + Vector2(-leg_width - 8.0, 226.0), center + Vector2(-leg_width + 8.0, 244.0), Color("#e8f5ff"), 4.0)
		draw_line(center + Vector2(leg_width - 8.0, 244.0), center + Vector2(leg_width + 8.0, 226.0), Color("#e8f5ff"), 4.0)
	elif leg_style == 6:
		draw_rect(Rect2(center + Vector2(-leg_width - 8.0, 226.0), Vector2(leg_width + 16.0, 20.0)), accent_color.darkened(0.2))
		draw_rect(Rect2(center + Vector2(leg_width * 0.5 - 8.0, 226.0), Vector2(leg_width + 16.0, 20.0)), accent_color.darkened(0.2))
		draw_arc(center + Vector2(-leg_width * 0.5, 240.0), 16.0, 0.0, TAU, 24, Color("#8edcff"), 4.0)
		draw_arc(center + Vector2(leg_width * 0.5, 240.0), 16.0, 0.0, TAU, 24, Color("#8edcff"), 4.0)
	draw_rect(Rect2(center + Vector2(-38, 18), Vector2(76, 40)), Color("#203247"))
	var core_base_color: Color = [Color("#9fb9ca"), Color("#8bc9e8"), Color("#ff9876"), Color("#73e7d1"), Color("#c2a5ff"), Color("#f4d16a"), Color("#8ce6f5")][core_style]
	var core_pulse := 0.78 + 0.22 * (0.5 + 0.5 * sin(preview_time * 2.8))
	var core_glow := core_base_color.lerp(Color("#ffffff"), core_pulse * 0.32)
	draw_rect(Rect2(center + Vector2(-26, 25), Vector2(52, 26)), core_glow)
	draw_arc(center + Vector2(0, 38), 34.0 + core_pulse * 4.0, 0.0, TAU, 36, Color(core_base_color.r, core_base_color.g, core_base_color.b, 0.32 + core_pulse * 0.3), 2.0)
	draw_line(left_shoulder + Vector2(0, 75), left_shoulder + Vector2(0, 88 + servo_phase), accent_color, 3.0)
	draw_line(right_shoulder + Vector2(0, 75), right_shoulder + Vector2(0, 88 - servo_phase), accent_color, 3.0)
	if leg_style == 3 or leg_style == 5:
		var thruster_alpha := 0.35 + 0.45 * (0.5 + 0.5 * sin(preview_time * 5.0))
		draw_circle(center + Vector2(-leg_width * 0.5 - 14.0, 244), 8.0 + thruster_alpha * 5.0, Color(0.35, 0.88, 1.0, thruster_alpha))
		draw_circle(center + Vector2(leg_width * 0.5 + 14.0, 244), 8.0 + thruster_alpha * 5.0, Color(0.35, 0.88, 1.0, thruster_alpha))
	draw_rect(Rect2(center + Vector2(-75, 240), Vector2(82, 26)), accent_color)
	draw_rect(Rect2(center + Vector2(-7, 240), Vector2(82, 26)), accent_color)
	if helmet_style == 1:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-52, -154), center + Vector2(0, -207), center + Vector2(52, -154)]), accent_color)
	elif helmet_style == 2:
		draw_line(center + Vector2(0, -158), center + Vector2(0, -220), accent_color, 8.0)
		draw_circle(center + Vector2(0, -222), 12, accent_color)
	elif helmet_style == 3:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-70, -118), center + Vector2(-125, -166), center + Vector2(-60, -150)]), accent_color)
		draw_colored_polygon(PackedVector2Array([center + Vector2(70, -118), center + Vector2(125, -166), center + Vector2(60, -150)]), accent_color)
	elif helmet_style == 4:
		for offset in [-34.0, 0.0, 34.0]:
			draw_line(center + Vector2(offset, -158), center + Vector2(offset, -210), accent_color, 5.0)
			draw_line(center + Vector2(offset - 12, -180), center + Vector2(offset + 12, -180), accent_color, 3.0)
	elif helmet_style == 5:
		draw_line(center + Vector2(-52, -154), center + Vector2(-75, -205), accent_color, 6.0)
		draw_line(center + Vector2(0, -154), center + Vector2(0, -220), accent_color, 6.0)
		draw_line(center + Vector2(52, -154), center + Vector2(75, -205), accent_color, 6.0)
		for offset in [-75.0, 0.0, 75.0]:
			draw_circle(center + Vector2(offset, -205.0 if offset != 0.0 else -220.0), 9.0, accent_color)
	elif helmet_style == 6:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-70, -120), center + Vector2(-38, -172), center + Vector2(0, -188), center + Vector2(38, -172), center + Vector2(70, -120), center + Vector2(0, -132)]), accent_color)
		draw_line(center + Vector2(0, -182), center + Vector2(0, -132), Color("#e8fbff"), 3.0)
	elif helmet_style == 8:
		draw_arc(center + Vector2(0, -116), 42.0, PI, TAU, 28, accent_color, 4.0)
		draw_line(center + Vector2(-38, -110), center + Vector2(38, -110), Color("#e6f7ff"), 3.0)
		draw_circle(center + Vector2(0, -118), 10.0, Color("#a5e8ff"))
		draw_circle(center + Vector2(0, -118), 4.0, Color("#ffffff"))
	draw_line(Vector2(center.x - 210, center.y + 274), Vector2(center.x + 210, center.y + 274), Color("#6783a2"), 3.0)
	var preview_stats: Dictionary = GameState.calculate_mech_stats(BODY_NAMES[body_style], LEG_NAMES[leg_style], CORE_NAMES[core_style], "MK-%d" % (arm_level + 1), HELMET_NAMES[helmet_style])
	var stat_text := "SPEED %.2f  //  WEIGHT %.2f  //  JUMP %.2f  //  SENSOR %.2fx" % [float(preview_stats["speed"]), float(preview_stats["weight"]), float(preview_stats["jump"]), float(preview_stats["sensor_range"])]
	draw_string(ThemeDB.fallback_font, center + Vector2(-220, 286), stat_text, HORIZONTAL_ALIGNMENT_LEFT, 440, 14, Color("#b5e9ed"))
