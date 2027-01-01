extends Node2D
class_name GoliathBoardingDefense

const FLOOR_Y := 535.0
const SHIP_LEFT := 90.0
const SHIP_CORE_X := 118.0
const PLAYER_START_X := 300.0
var player_x := PLAYER_START_X
var player_facing := 1.0
var move_axis := 0.0
var player_attack_timer := 0.0
var player_hit_timer := 0.0
var player_pending_strike := false
var pending_strike_timer := 0.0
var pending_move_name := "Driving Palm"
var pending_pogo := false
var player_integrity := 100
var enemies: Array[Dictionary] = []
var wave := 1
var spawned := 0
var spawn_limit := 5
var spawn_timer := 0.8
var defense_timer := 0.0
var result := ""
var notice := "BOARDING ALERT // INTERCEPT HOSTILE BOARDERS BEFORE THEY REACH THE CORE"

func _ready() -> void:
	player_integrity = GameState.pilot_integrity
	wave = GameState.breach_wave
	spawn_limit = 4 + wave
	_add_controls()
	queue_redraw()

func _add_controls() -> void:
	var layer := CanvasLayer.new()
	var back := Button.new()
	back.text = "← GOLIATH DECK"
	back.position = Vector2(18, 16)
	back.size = Vector2(190, 48)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://goliath.tscn"))
	layer.add_child(back)
	var left := Button.new()
	left.text = "◀"
	left.position = Vector2(22, 620)
	left.size = Vector2(90, 65)
	left.button_down.connect(func(): move_axis = -1.0; player_facing = -1.0)
	left.button_up.connect(func(): move_axis = 0.0)
	layer.add_child(left)
	var right := Button.new()
	right.text = "▶"
	right.position = Vector2(120, 620)
	right.size = Vector2(90, 65)
	right.button_down.connect(func(): move_axis = 1.0; player_facing = 1.0)
	right.button_up.connect(func(): move_axis = 0.0)
	layer.add_child(right)
	var strike := Button.new()
	strike.text = "STRIKE"
	strike.position = Vector2(1020, 620)
	strike.size = Vector2(190, 65)
	strike.pressed.connect(_strike)
	layer.add_child(strike)
	add_child(layer)

func _process(delta: float) -> void:
	if result != "":
		queue_redraw()
		return
	player_attack_timer = maxf(0.0, player_attack_timer - delta)
	if player_pending_strike:
		pending_strike_timer -= delta
		if pending_strike_timer <= 0.0:
			player_pending_strike = false
			_resolve_boarding_strike(pending_move_name, pending_pogo)
	player_hit_timer = maxf(0.0, player_hit_timer - delta)
	player_x = clampf(player_x + move_axis * 310.0 * float(GameState.mech.get("speed", 1.0)) * delta, 155.0, 1125.0)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		player_x = maxf(155.0, player_x - 310.0 * float(GameState.mech.get("speed", 1.0)) * delta)
		player_facing = -1.0
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		player_x = minf(1125.0, player_x + 310.0 * float(GameState.mech.get("speed", 1.0)) * delta)
		player_facing = 1.0
	if Input.is_key_pressed(KEY_F) and player_attack_timer <= 0.0:
		_strike()
	spawn_timer -= delta
	if spawned < spawn_limit and spawn_timer <= 0.0:
		_spawn_boarder()
		spawn_timer = _reinforcement_interval()
	defense_timer += delta
	if defense_timer >= 1.0:
		defense_timer = 0.0
		_ship_defenses()
	_update_boarders(delta)
	if spawned >= spawn_limit and enemies.is_empty():
		if wave >= 3:
			_win_defense()
		else:
			wave += 1
			GameState.breach_wave = wave
			GameState.save_profile()
			spawned = 0
			spawn_limit = 4 + wave
			spawn_timer = 1.8
			notice = "DECK CLEARED // HOSTILE RESERVES DETECTED // WAVE %d INBOUND" % wave
	queue_redraw()

func _spawn_boarder() -> void:
	var type_roll := randi_range(0, 2)
	var hp := 34.0 if type_roll == 0 else (58.0 if type_roll == 1 else 92.0)
	var speed := 78.0 if type_roll == 0 else (57.0 if type_roll == 1 else 39.0)
	if GameState.has_goliath_installation("Bulkhead Grid"):
		speed *= 0.75
	var damage := 7 if type_roll == 0 else (11 if type_roll == 1 else 17)
	var title := "RAIDER" if type_roll == 0 else ("BREACHER" if type_roll == 1 else "HEAVY")
	var target_name := _preferred_installation_target(type_roll)
	var target_x := 0.0
	if target_name != "":
		var hull_length := maxf(1.0, GameState.goliath_ship_length())
		var fallback_x := 1900.0
		target_x = clampf(180.0 + GameState.goliath_placement(target_name, fallback_x) / hull_length * 850.0, 250.0, 1030.0)
	enemies.append({"x":1190.0,"hp":hp,"max_hp":hp,"speed":speed,"damage":damage,"name":title,"attack":0.0,"target_installation":target_name,"target_x":target_x})
	spawned += 1
	notice = "HOSTILE %s DETECTED // INTERCEPT" % title

func _preferred_installation_target(type_roll: int) -> String:
	var preferences: Array = []
	match type_roll:
		0:
			preferences = ["Recon Array", "Automated Sentry", "Signal Scrambler"]
		1:
			preferences = ["Bulkhead Grid", "Shield Projector", "Command Uplink"]
		_:
			preferences = ["Resource Reclaimer", "Salvage Processor", "Fabrication Bay"]
	for candidate in preferences:
		if GameState.is_goliath_installation_built(str(candidate)) and GameState.goliath_installation_integrity(str(candidate)) > 0:
			return str(candidate)
	return ""

func _reinforcement_interval() -> float:
	var interval := maxf(0.55, 1.35 - float(wave) * 0.12)
	if GameState.has_goliath_installation("Signal Scrambler"):
		interval *= 1.35
	return interval

func _defense_strike_damage() -> float:
	var fabrication_bonus := 1.0 + float(GameState.goliath_level("fabrication") - 1) * 0.12
	var command_bonus := 1.0 + (0.2 if GameState.has_goliath_installation("Command Uplink") else 0.0)
	return fabrication_bonus * command_bonus

func _core_damage_multiplier() -> float:
	var multiplier := 0.7 if GameState.has_goliath_installation("Bulkhead Grid") else 1.0
	if GameState.has_goliath_installation("Shield Projector"):
		multiplier *= 0.75
	return multiplier

func _update_boarders(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		var x := float(enemy["x"])
		if absf(x - player_x) < 56.0:
			var timer := maxf(0.0, float(enemy["attack"]) - delta)
			if timer <= 0.0 and player_hit_timer <= 0.0:
				var adjusted_damage := maxi(1, roundi(float(enemy["damage"]) * GameState.jockey_damage_multiplier()))
				player_integrity = maxi(0, player_integrity - adjusted_damage)
				GameState.set_pilot_integrity(player_integrity)
				player_hit_timer = 0.85
				timer = 1.0
				notice = "PILOT MECH HIT // INTEGRITY %d/100" % player_integrity
			enemy["attack"] = timer
		elif str(enemy.get("target_installation", "")) != "" and GameState.is_goliath_installation_built(str(enemy["target_installation"])) and GameState.goliath_installation_integrity(str(enemy["target_installation"])) > 0:
			var target_name := str(enemy["target_installation"])
			var target_x := float(enemy.get("target_x", 600.0))
			if absf(x - target_x) < 32.0:
				var timer := maxf(0.0, float(enemy["attack"]) - delta)
				if timer <= 0.0:
					var remaining := GameState.damage_goliath_installation(target_name, int(enemy["damage"]) * 2)
					notice = "%s UNDER ATTACK // SYSTEM INTEGRITY %d%%" % [target_name.to_upper(), remaining]
					timer = 1.0
					if remaining <= 0:
						notice = "%s DISABLED // REPAIR AT CONSTRUCTION BAY" % target_name.to_upper()
						enemy["target_installation"] = ""
				enemy["attack"] = timer
			else:
				enemy["x"] = move_toward(x, target_x, float(enemy["speed"]) * delta)
		elif x > SHIP_CORE_X + 34.0:
			enemy["x"] = x - float(enemy["speed"]) * delta
		else:
			GameState.damage_goliath_core(maxi(1, roundi(float(int(enemy["damage"]) * 2) * _core_damage_multiplier())))
			notice = "CORE IMPACT // GOLIATH HULL %d%%" % GameState.goliath_integrity
			enemies.remove_at(i)
			if GameState.goliath_integrity <= 0:
				_fail_defense("GOLIATH CORE COMPROMISED")
			continue
		enemies[i] = enemy
	if player_integrity <= 0:
		_fail_defense("PILOT MECH DISABLED // BOARDERS STILL ACTIVE")

func _ship_defenses() -> void:
	if not GameState.has_goliath_installation("Recon Array") or enemies.is_empty():
		return
	var target_index := 0
	var target_x := INF
	for i in range(enemies.size()):
		var x := float(enemies[i]["x"])
		if x < target_x:
			target_x = x
			target_index = i
	var target: Dictionary = enemies[target_index]
	var turret_damage := (9.0 + float(GameState.goliath_level("vision")) * 2.0) * _defense_strike_damage()
	if GameState.has_goliath_installation("Automated Sentry"):
		turret_damage += 16.0
	target["hp"] = float(target["hp"]) - turret_damage
	if float(target["hp"]) <= 0.0:
		enemies.remove_at(target_index)
		notice = "RECON ARRAY // DECK DEFENSE TURRET NEUTRALIZED A BOARDER"
	else:
		enemies[target_index] = target

func _strike() -> void:
	if result != "" or player_attack_timer > 0.0 or player_pending_strike:
		return
	pending_move_name = GameState.get_mech_moves()[0]
	pending_pogo = GameState.get_mech_pogo_moves()[0] and GameState.move_is_pogo_eligible(pending_move_name)
	var move := GameState.move_data(pending_move_name)
	player_attack_timer = float(move["cooldown"]) + (10.0 / 60.0 if pending_pogo else 0.0)
	if pending_pogo:
		player_pending_strike = true
		pending_strike_timer = 10.0 / 60.0
		notice = "%s // POGO ANTICIPATION" % pending_move_name.to_upper()
	else:
		_resolve_boarding_strike(pending_move_name, false)

func _resolve_boarding_strike(move_name: String, pogo: bool) -> void:
	var move := GameState.move_data(move_name)
	var damage := float(move["damage"]) * float(GameState.mech.get("arm_power", 1.0)) * _defense_strike_damage() * (1.5 if pogo else 1.0)
	var target_index := -1
	var nearest := INF
	for i in range(enemies.size()):
		var distance := float(enemies[i]["x"]) - player_x
		if distance * player_facing >= -12.0 and absf(distance) < float(move["reach"]) + 35.0 and absf(distance) < nearest:
			nearest = absf(distance)
			target_index = i
	if target_index < 0:
		notice = "STRIKE MISSED // %s" % move_name.to_upper()
		return
	var enemy: Dictionary = enemies[target_index]
	enemy["hp"] = float(enemy["hp"]) - damage
	if float(enemy["hp"]) <= 0.0:
		notice = "%s NEUTRALIZED // %s" % [str(enemy["name"]), move_name.to_upper()]
		enemies.remove_at(target_index)
	else:
		enemies[target_index] = enemy
		notice = "%s // %.0f DAMAGE" % [move_name.to_upper(), damage]

func _win_defense() -> void:
	result = "BOARDING REPELLED // GOLIATH SECURE"
	GameState.resolve_goliath_breach()
	GameState.award_credits(100 if GameState.has_goliath_installation("Salvage Processor") else 80)
	notice = "ALL THREE WAVES CLEARED // SECURITY RESTORED"

func _fail_defense(message: String) -> void:
	result = message
	GameState.breach_active = true
	GameState.save_profile()
	notice = "RETURN TO THE DECK AND REPAIR BEFORE THE NEXT DEFENSE ATTEMPT"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ENTER and result != "":
		get_tree().change_scene_to_file("res://goliath.tscn")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#081421"))
	for x in range(0, 1280, 56):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.12, 0.3, 0.42, 0.2), 1.0)
	draw_rect(Rect2(0, 120, 1280, 425), Color("#152b3d"))
	draw_rect(Rect2(0, 510, 1280, 210), Color("#1b3446"))
	draw_line(Vector2(0, 510), Vector2(1280, 510), Color("#55d9d0"), 4.0)
	for x in range(60, 1280, 180):
		draw_rect(Rect2(x, 470, 76, 40), Color("#254d60"))
		draw_rect(Rect2(x + 10, 480, 56, 8), Color("#4d9a9c"))
	draw_rect(Rect2(45, 260, 145, 250), Color("#31536a"))
	draw_rect(Rect2(58, 274, 119, 222), Color("#1c3a50"))
	draw_string(ThemeDB.fallback_font, Vector2(52, 245), "GOLIATH CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f2c66d"))
	draw_rect(Rect2(48, 280, 138.0 * float(GameState.goliath_integrity) / 100.0, 9), Color("#57e0cf"))
	draw_rect(Rect2(player_x - 20, FLOOR_Y - 75, 40, 75), Color(str(GameState.mech.get("primary", "#23d8cf"))))
	draw_rect(Rect2(player_x - 15, FLOOR_Y - 65, 30, 18), Color("#e8f4ff"))
	draw_circle(Vector2(player_x, FLOOR_Y - 85), 18, Color("#dcecff"))
	if player_pending_strike:
		draw_arc(Vector2(player_x + player_facing * 70.0, FLOOR_Y - 40), 38.0, -1.5, 1.5, 24, GameState.move_element_color(GameState.get_mech_move_elements()[0]), 5.0)
	elif player_attack_timer > 0.0:
		var move_name := GameState.get_mech_moves()[0]
		var reach := float(GameState.move_data(move_name)["reach"]) * 0.55
		draw_arc(Vector2(player_x + player_facing * reach, FLOOR_Y - 40), 26.0, -1.3, 1.3, 24, GameState.move_element_color(GameState.get_mech_move_elements()[0]), 4.0)
	for enemy in enemies:
		var ex := float(enemy["x"])
		var hp_ratio := clampf(float(enemy["hp"]) / float(enemy["max_hp"]), 0.0, 1.0)
		var tint := Color("#ff8069") if str(enemy["name"]) != "HEAVY" else Color("#d6a0ff")
		draw_rect(Rect2(ex - 18, FLOOR_Y - 62, 36, 62), tint.darkened(0.35))
		draw_rect(Rect2(ex - 13, FLOOR_Y - 55, 26, 50), tint)
		draw_rect(Rect2(ex - 20, FLOOR_Y - 72, 40.0 * hp_ratio, 5), Color("#f4f6ff"))
		draw_string(ThemeDB.fallback_font, Vector2(ex - 25, FLOOR_Y - 82), str(enemy["name"]), HORIZONTAL_ALIGNMENT_LEFT, 100, 10, Color.WHITE)
	draw_rect(Rect2(20, 20, 1240, 84), Color(0.02, 0.07, 0.12, 0.94))
	draw_string(ThemeDB.fallback_font, Vector2(225, 55), "GOLIATH INTERNAL DEFENSE  /  BOARDING WAVE %d OF 3" % wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#eaf5ff"))
	draw_string(ThemeDB.fallback_font, Vector2(225, 82), "PILOT %d%%   //   HULL %d%%   //   BOARDERS %d" % [player_integrity, GameState.goliath_integrity, enemies.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffc66d"))
	draw_string(ThemeDB.fallback_font, Vector2(235, 585), notice, HORIZONTAL_ALIGNMENT_LEFT, 800, 15, Color("#eaf5ff"))
	if result != "":
		draw_rect(Rect2(270, 250, 740, 170), Color(0.02, 0.05, 0.1, 0.96))
		draw_string(ThemeDB.fallback_font, Vector2(330, 325), result, HORIZONTAL_ALIGNMENT_LEFT, 650, 27, Color("#f4d58a"))
		draw_string(ThemeDB.fallback_font, Vector2(400, 370), "PRESS ENTER OR RETURN TO THE GOLIATH DECK", HORIZONTAL_ALIGNMENT_LEFT, 550, 15, Color("#d5e5f3"))
