extends Node2D

class_name LaneBattler

const LANE_Y: Array[float] = [340.0, 450.0]
const CARD_COSTS: Array[int] = [2, 3, 4]
const CARD_NAMES: Array[String] = ["SPARK SCOUT", "BULWARK", "ARC CASTER"]
var energy: float = 5.0
var match_time: float = 90.0
var units: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var result_text: String = ""
var selected_card: int = 0
var notice: String = "Choose a card then a lane"

func _ready() -> void:
	towers = [{"x":150.0,"y":395.0,"hp":220.0,"team":0,"name":"CORE"},{"x":1130.0,"y":395.0,"hp":220.0,"team":1,"name":"CORE"},{"x":330.0,"y":340.0,"hp":115.0,"team":0,"name":"SENTRY"},{"x":950.0,"y":340.0,"hp":115.0,"team":1,"name":"SENTRY"},{"x":330.0,"y":450.0,"hp":115.0,"team":0,"name":"SENTRY"},{"x":950.0,"y":450.0,"hp":115.0,"team":1,"name":"SENTRY"}]
	_add_ui()

func _add_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var back: Button = Button.new()
	back.text = "← MECH JOCKEYS"
	back.position = Vector2(28, 20)
	back.size = Vector2(210, 48)
	back.pressed.connect(_return_to_arena)
	layer.add_child(back)
	for i in range(CARD_NAMES.size()):
		var card_button: Button = Button.new()
		card_button.position = Vector2(155 + i * 205, 625)
		card_button.size = Vector2(205, 68)
		card_button.text = "%s\n%d ENERGY" % [CARD_NAMES[i], CARD_COSTS[i]]
		card_button.pressed.connect(_select_card.bind(i))
		layer.add_child(card_button)
	for lane in range(2):
		var lane_button: Button = Button.new()
		lane_button.position = Vector2(800 + lane * 225, 625)
		lane_button.size = Vector2(210, 68)
		lane_button.text = "DEPLOY UPPER" if lane == 0 else "DEPLOY LOWER"
		lane_button.pressed.connect(_deploy.bind(lane))
		layer.add_child(lane_button)

func _select_card(index: int) -> void:
	selected_card = index
	notice = "%s selected — choose a lane" % CARD_NAMES[index]
	queue_redraw()

func _deploy(lane: int) -> void:
	var cost: int = CARD_COSTS[selected_card]
	if energy < cost:
		notice = "Not enough energy yet"
		queue_redraw()
		return
	energy -= cost
	_spawn(0, lane, selected_card)
	notice = "%s deployed" % CARD_NAMES[selected_card]
	queue_redraw()

func _spawn(team: int, lane: int, card: int) -> void:
	var x: float = 225.0 if team == 0 else 1055.0
	units.append({"team":team,"lane":lane,"x":x,"hp":85.0 + card * 28.0,"speed":68.0 if card == 1 else 82.0,"range":155.0 if card == 2 else 36.0,"damage":17.0 if card == 1 else 13.0,"cooldown":0.0,"card":card})

func _process(delta: float) -> void:
	if result_text != "":
		queue_redraw()
		return
	energy = minf(10.0, energy + delta * 0.72)
	match_time = maxf(0.0, match_time - delta)
	if match_time <= 0.0:
		result_text = "TIME — BLUE WINS" if towers[0]["hp"] > towers[1]["hp"] else "TIME — AMBER WINS"
	_ai_update(delta)
	_combat_update(delta)
	if towers[0]["hp"] <= 0.0:
		result_text = "AMBER TEAM WINS"
	elif towers[1]["hp"] <= 0.0:
		result_text = "BLUE TEAM WINS"
	queue_redraw()

func _ai_update(delta: float) -> void:
	var timer: float = float(get_meta("ai_timer", 0.8)) - delta
	if timer <= 0.0:
		var lane: int = randi_range(0, 1)
		_spawn(1, lane, randi_range(0, 2))
		timer = 2.0
	set_meta("ai_timer", timer)

func _combat_update(delta: float) -> void:
	for i in range(units.size()):
		var unit: Dictionary = units[i]
		var team: int = int(unit["team"])
		var lane: int = int(unit["lane"])
		var direction: float = 1.0 if team == 0 else -1.0
		var target_distance: float = INF
		var target_unit: int = -1
		for j in range(units.size()):
			if int(units[j]["team"]) != team and int(units[j]["lane"]) == lane:
				var d: float = absf(float(units[j]["x"]) - float(unit["x"]))
				if d < target_distance:
					target_distance = d
					target_unit = j
		var lane_tower: int = 3 if team == 0 and lane == 0 else 5 if team == 0 else 2 if lane == 0 else 4
		var enemy_tower: int = lane_tower if float(towers[lane_tower]["hp"]) > 0.0 else (1 if team == 0 else 0)
		var tower: Dictionary = towers[enemy_tower]
		var tower_distance: float = absf(float(tower["x"]) - float(unit["x"]))
		var cooldown: float = maxf(0.0, float(unit["cooldown"]) - delta)
		if target_unit >= 0 and target_distance < float(unit["range"]) + 25.0:
			if cooldown <= 0.0:
				var enemy: Dictionary = units[target_unit]
				enemy["hp"] = float(enemy["hp"]) - float(unit["damage"])
				units[target_unit] = enemy
				cooldown = 0.8
		elif tower_distance < float(unit["range"]) + 30.0:
			if cooldown <= 0.0:
				tower["hp"] = float(tower["hp"]) - float(unit["damage"])
				towers[enemy_tower] = tower
				cooldown = 0.9
		else:
			unit["x"] = clampf(float(unit["x"]) + direction * float(unit["speed"]) * delta, 195.0, 1085.0)
		unit["cooldown"] = cooldown
		units[i] = unit
	for j in range(units.size() - 1, -1, -1):
		if float(units[j]["hp"]) <= 0.0:
			units.remove_at(j)

func _return_to_arena() -> void:
	get_tree().change_scene_to_file("res://arena.tscn")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#11182b"))
	draw_rect(Rect2(70, 90, 1140, 500), Color("#305c52"))
	draw_rect(Rect2(70, 90, 1140, 500), Color(0.08, 0.16, 0.2, 0.24), false, 3.0)
	draw_rect(Rect2(80, 318, 1120, 44), Color("#3e7566"))
	draw_rect(Rect2(80, 428, 1120, 44), Color("#3e7566"))
	draw_rect(Rect2(632, 90, 16, 500), Color("#2650a0"))
	for tower in towers:
		var tower_pos: Vector2 = Vector2(tower["x"], tower["y"])
		var tint: Color = Color("#36d6d1") if tower["team"] == 0 else Color("#ff9868")
		var size: Vector2 = Vector2(74, 90) if tower["name"] == "CORE" else Vector2(52, 64)
		draw_rect(Rect2(tower_pos - size * 0.5, size), tint.darkened(0.45))
		draw_rect(Rect2(tower_pos - size * 0.5 + Vector2(6, 6), size - Vector2(12, 12)), tint)
		draw_string(ThemeDB.fallback_font, tower_pos + Vector2(-35, -size.y * 0.5 - 10), "%s %d" % [tower["name"], int(tower["hp"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for unit in units:
		var p: Vector2 = Vector2(unit["x"], LANE_Y[unit["lane"]])
		var tint: Color = Color("#36d6d1") if unit["team"] == 0 else Color("#ff8069")
		draw_circle(p, 19, tint.darkened(0.3))
		draw_circle(p, 14, tint)
		draw_rect(Rect2(p.x - 18, p.y - 27, 36.0 * clampf(float(unit["hp"]) / 140.0, 0.0, 1.0), 4), Color("#b0ffd5"))
	draw_string(ThemeDB.fallback_font, Vector2(330, 48), "SCRAP CIRCUIT  /  LANE BRAWL", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#f1e8d4"))
	draw_string(ThemeDB.fallback_font, Vector2(980, 48), "TIME %02d:%02d" % [int(match_time / 60.0), int(match_time) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(500, 600), "ENERGY %.1f / 10     •     %s" % [energy, CARD_NAMES[selected_card]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffdf8a"))
	draw_string(ThemeDB.fallback_font, Vector2(430, 83), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#e8f4ff"))
	if result_text != "":
		draw_rect(Rect2(260, 250, 760, 160), Color(0.02, 0.04, 0.09, 0.94))
		draw_string(ThemeDB.fallback_font, Vector2(410, 330), result_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#fff0b8"))
