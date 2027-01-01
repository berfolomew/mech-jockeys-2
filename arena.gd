extends Node2D

class_name MechArena

const GRAVITY: float = 1500.0
const RUN_SPEED: float = 430.0
const JUMP_SPEED: float = -690.0
const BLAST_X: float = 980.0
const BLAST_Y: float = -420.0

var fighters: Array[Dictionary] = []
var arena_projectiles: Array[Dictionary] = []
var arena_traps: Array[Dictionary] = []
var round_over: bool = false
var winner: int = -1
var message_timer: float = 0.0
var bounty_round := 1
var player_round_wins := 0
var rival_round_wins := 0
var set_over := false
var round_transition_timer := 1.5
var set_result_text := ""
var result_recorded := false
var round_scored := false
var touch_axis := 0.0
var touch_jump := false
var touch_attack := false
var touch_shield := false
var touch_attack_button := -1
var touch_attack_direction := 0
var touch_crouch := false
var touch_grab := false
var touch_throw_direction := 0

func _ready() -> void:
	fighters = [
		_make_fighter(0, Vector2(530, 390), Color(str(GameState.mech.get("primary", "#24d5d0"))), "P1"),
		_make_fighter(1, Vector2(750, 390), Color("#ff705f"), "P2")
	]
	set_process(true)
	_add_game_switch_button()
	queue_redraw()

func _add_game_switch_button() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	var home_button: Button = Button.new()
	home_button.text = "COMMAND DECK"
	home_button.position = Vector2(24, 20)
	home_button.size = Vector2(170, 44)
	home_button.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	layer.add_child(home_button)
	var left_button := Button.new()
	left_button.text = "◀"
	left_button.position = Vector2(20, 620)
	left_button.size = Vector2(82, 65)
	left_button.button_down.connect(func(): touch_axis = -1.0)
	left_button.button_up.connect(func(): touch_axis = 0.0)
	layer.add_child(left_button)
	var right_button := Button.new()
	right_button.text = "▶"
	right_button.position = Vector2(110, 620)
	right_button.size = Vector2(82, 65)
	right_button.button_down.connect(func(): touch_axis = 1.0)
	right_button.button_up.connect(func(): touch_axis = 0.0)
	layer.add_child(right_button)
	var jump_button := Button.new()
	jump_button.text = "JUMP"
	jump_button.position = Vector2(200, 620)
	jump_button.size = Vector2(95, 65)
	jump_button.button_down.connect(func(): touch_jump = true)
	jump_button.button_up.connect(func(): touch_jump = false)
	layer.add_child(jump_button)
	for slot in range(5):
		var move_button := Button.new()
		move_button.text = ["A", "B", "UP", "DOWN", "CROUCH"][slot]
		move_button.position = Vector2(850 + slot * 78, 620)
		move_button.size = Vector2(73, 65)
		if slot == 0 or slot == 1:
			move_button.button_down.connect(_set_touch_attack_button.bind(slot))
			move_button.button_up.connect(_clear_touch_attack_button)
		elif slot == 2:
			move_button.button_down.connect(_set_touch_attack_direction.bind(1))
			move_button.button_up.connect(_clear_touch_attack_direction)
		elif slot == 3:
			move_button.button_down.connect(_set_touch_attack_direction.bind(-1))
			move_button.button_up.connect(_clear_touch_attack_direction)
		else:
			move_button.button_down.connect(_set_touch_crouch.bind(true))
			move_button.button_up.connect(_set_touch_crouch.bind(false))
		layer.add_child(move_button)
	var guard_button := Button.new()
	guard_button.text = "GUARD"
	guard_button.position = Vector2(300, 620)
	guard_button.size = Vector2(105, 65)
	guard_button.button_down.connect(func(): touch_shield = true)
	guard_button.button_up.connect(func(): touch_shield = false)
	layer.add_child(guard_button)
	var grab_button := Button.new()
	grab_button.text = "GRAB"
	grab_button.position = Vector2(420, 620)
	grab_button.size = Vector2(100, 65)
	grab_button.button_down.connect(func(): touch_grab = true)
	grab_button.button_up.connect(func(): touch_grab = false)
	layer.add_child(grab_button)
	var throw_up := Button.new()
	throw_up.text = "THROW ↑"
	throw_up.position = Vector2(530, 620)
	throw_up.size = Vector2(110, 65)
	throw_up.button_down.connect(_set_touch_throw_direction.bind(1))
	throw_up.button_up.connect(_clear_touch_throw_direction)
	layer.add_child(throw_up)
	var throw_down := Button.new()
	throw_down.text = "THROW ↓"
	throw_down.position = Vector2(650, 620)
	throw_down.size = Vector2(110, 65)
	throw_down.button_down.connect(_set_touch_throw_direction.bind(-1))
	throw_down.button_up.connect(_clear_touch_throw_direction)
	layer.add_child(throw_down)
	var throw_forward := Button.new()
	throw_forward.text = "THROW →"
	throw_forward.position = Vector2(770, 620)
	throw_forward.size = Vector2(75, 65)
	throw_forward.button_down.connect(_set_touch_throw_direction.bind(2))
	throw_forward.button_up.connect(_clear_touch_throw_direction)
	layer.add_child(throw_forward)
	layer.name = "GameSwitchUI"
	add_child(layer)
	var button: Button = Button.new()
	button.text = "PLAY SCRAP CIRCUIT"
	button.position = Vector2(930, 20)
	button.size = Vector2(170, 46)
	button.pressed.connect(_open_lane_battler)
	layer.add_child(button)
	var builder_button: Button = Button.new()
	builder_button.text = "PLAY COURSE FORGE"
	builder_button.position = Vector2(1105, 20)
	builder_button.size = Vector2(165, 46)
	builder_button.pressed.connect(_open_course_builder)
	layer.add_child(builder_button)
	var customizer_button: Button = Button.new()
	customizer_button.text = "MECH AVATAR LAB"
	customizer_button.position = Vector2(1020, 76)
	customizer_button.size = Vector2(245, 42)
	customizer_button.pressed.connect(_open_robot_customizer)
	layer.add_child(customizer_button)

func _set_touch_throw_direction(direction: int) -> void:
	touch_throw_direction = direction
	touch_grab = true

func _clear_touch_throw_direction() -> void:
	touch_throw_direction = 0
	touch_grab = false

func _set_touch_attack_button(slot: int) -> void:
	touch_attack_button = slot

func _clear_touch_attack_button() -> void:
	touch_attack_button = -1

func _set_touch_attack_direction(direction: int) -> void:
	touch_attack_direction = direction

func _clear_touch_attack_direction() -> void:
	touch_attack_direction = 0

func _set_touch_crouch(enabled: bool) -> void:
	touch_crouch = enabled

func _open_lane_battler() -> void:
	get_tree().change_scene_to_file("res://lane_battler.tscn")

func _open_course_builder() -> void:
	get_tree().change_scene_to_file("res://course_builder.tscn")

func _open_robot_customizer() -> void:
	get_tree().change_scene_to_file("res://robot_customizer.tscn")

func _make_fighter(id: int, spawn: Vector2, tint: Color, label: String) -> Dictionary:
	return {"id": id, "pos": spawn, "vel": Vector2.ZERO, "spawn": spawn, "color": tint, "label": label, "health": 100.0, "stocks": 3, "facing": 1 if id == 0 else -1, "grounded": false, "attack": 0.0, "attack_cooldown": 0.0, "attack_fired": false, "counter_timer": 0.0, "counter_damage": 18.0, "counter_knockback": 470.0, "move_slot": 0, "attack_pogo": false, "grab_timer": 0.0, "grab_cooldown": 0.0, "grab_direction": 0, "grab_move_slot": 15, "crouching": false, "guarding": false, "dodge_timer": 0.0, "dodge_cooldown": 0.0, "hitstun": 0.0, "invuln": 1.0, "air_jumps": 1, "cpu_cooldown": 0.6}

func _physics_process(delta: float) -> void:
	if set_over:
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			get_tree().change_scene_to_file("res://hub.tscn")
		queue_redraw()
		return
	if round_over:
		if not round_scored:
			if winner == 0:
				player_round_wins += 1
			else:
				rival_round_wins += 1
			round_scored = true
		if player_round_wins >= 2 or rival_round_wins >= 2:
			set_over = true
			set_result_text = "BOUNTY SET WON // +75 CREDITS" if player_round_wins >= 2 else "BOUNTY SET LOST"
			if not result_recorded:
				GameState.record_bounty_set(player_round_wins >= 2)
				result_recorded = true
		else:
			round_transition_timer -= delta
			if round_transition_timer <= 0.0:
				_start_next_bounty_round()
		queue_redraw()
		return
	for i in range(fighters.size()):
		_update_fighter(i, delta)
	_resolve_attacks()
	_update_arena_projectiles(delta)
	_update_arena_traps(delta)
	_check_ringouts()
	queue_redraw()

func _start_next_bounty_round() -> void:
	arena_projectiles.clear()
	arena_traps.clear()
	bounty_round += 1
	round_over = false
	round_scored = false
	winner = -1
	round_transition_timer = 1.5
	fighters = [
		_make_fighter(0, Vector2(530, 390), Color(str(GameState.mech.get("primary", "#24d5d0"))), "P1"),
		_make_fighter(1, Vector2(750, 390), [Color("#ff705f"), Color("#b58cff"), Color("#f3c956")][bounty_round - 1], "RIVAL %d" % bounty_round)
	]
	notice_bounty_round()

func notice_bounty_round() -> void:
	message_timer = 0.0

func _update_fighter(i: int, delta: float) -> void:
	var f: Dictionary = fighters[i]
	var p: Vector2 = f["pos"]
	var v: Vector2 = f["vel"]
	var left: bool = (Input.is_key_pressed(KEY_A) or touch_axis < 0.0) if i == 0 else Input.is_key_pressed(KEY_LEFT)
	var right: bool = (Input.is_key_pressed(KEY_D) or touch_axis > 0.0) if i == 0 else Input.is_key_pressed(KEY_RIGHT)
	var jump: bool = (Input.is_key_pressed(KEY_W) or touch_jump) if i == 0 else Input.is_key_pressed(KEY_UP)
	var attack: bool = (Input.is_key_pressed(KEY_F) or Input.is_key_pressed(KEY_H) or Input.is_key_pressed(KEY_T) or Input.is_key_pressed(KEY_V) or touch_attack_button >= 0 or touch_attack) if i == 0 else Input.is_key_pressed(KEY_SLASH)
	var move_slot := 0
	if i == 0:
		if touch_attack_button >= 0:
			var base_slot := 0 if touch_attack_button == 0 else 4
			if touch_crouch and f["grounded"]:
				move_slot = 8 if touch_attack_button == 0 else 9
			elif not f["grounded"] and touch_attack_button == 0:
				move_slot = 10
				if touch_axis > 0.0: move_slot = 11
				elif touch_axis < 0.0: move_slot = 12
				elif touch_attack_direction > 0: move_slot = 13
				elif touch_attack_direction < 0: move_slot = 14
			elif not f["grounded"]:
				move_slot = 4
			else:
				move_slot = base_slot
				if touch_axis != 0.0: move_slot = 1 if touch_attack_button == 0 else 5
				elif touch_attack_direction > 0: move_slot = 2 if touch_attack_button == 0 else 6
				elif touch_attack_direction < 0: move_slot = 3 if touch_attack_button == 0 else 7
		elif f["grounded"] and Input.is_key_pressed(KEY_S):
			move_slot = 8 if Input.is_key_pressed(KEY_F) else (9 if Input.is_key_pressed(KEY_H) else 0)
		elif not f["grounded"] and Input.is_key_pressed(KEY_F):
			move_slot = 10
			if Input.is_key_pressed(KEY_D): move_slot = 11
			elif Input.is_key_pressed(KEY_A): move_slot = 12
			elif Input.is_key_pressed(KEY_W): move_slot = 13
			elif Input.is_key_pressed(KEY_S): move_slot = 14
		elif Input.is_key_pressed(KEY_F):
			move_slot = 0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_A): move_slot = 1
			elif Input.is_key_pressed(KEY_W): move_slot = 2
			elif Input.is_key_pressed(KEY_K): move_slot = 3
		elif Input.is_key_pressed(KEY_H):
			move_slot = 4
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_A): move_slot = 5
			elif Input.is_key_pressed(KEY_W): move_slot = 6
			elif Input.is_key_pressed(KEY_K): move_slot = 7
		elif Input.is_key_pressed(KEY_T): move_slot = 2
		elif Input.is_key_pressed(KEY_V): move_slot = 3
	var axis: float = float(right) - float(left)
	var shield: bool = (Input.is_key_pressed(KEY_G) or touch_shield) if i == 0 else Input.is_key_pressed(KEY_PERIOD)
	var grab: bool = (Input.is_key_pressed(KEY_R) or touch_grab) if i == 0 else Input.is_key_pressed(KEY_ENTER)
	var throw_direction := touch_throw_direction if i == 0 else (1 if Input.is_key_pressed(KEY_UP) and grab else (-1 if Input.is_key_pressed(KEY_DOWN) and grab else (2 if (Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)) and grab else 0)))
	if grab and i == 0:
		if Input.is_key_pressed(KEY_W): throw_direction = 1
		elif Input.is_key_pressed(KEY_S): throw_direction = -1
		elif axis != 0.0: throw_direction = 2
		jump = false
	elif grab and i == 1:
		jump = false
	var crouch_input: bool = (Input.is_key_pressed(KEY_S) or touch_crouch) if i == 0 else Input.is_key_pressed(KEY_DOWN)
	f["crouching"] = crouch_input and bool(f["grounded"]) and not grab
	f["attack"] = maxf(0.0, float(f["attack"]) - delta)
	f["attack_cooldown"] = maxf(0.0, float(f["attack_cooldown"]) - delta)
	f["counter_timer"] = maxf(0.0, float(f.get("counter_timer", 0.0)) - delta)
	f["grab_timer"] = maxf(0.0, float(f["grab_timer"]) - delta)
	f["grab_cooldown"] = maxf(0.0, float(f["grab_cooldown"]) - delta)
	f["dodge_timer"] = maxf(0.0, float(f["dodge_timer"]) - delta)
	f["dodge_cooldown"] = maxf(0.0, float(f["dodge_cooldown"]) - delta)
	f["hitstun"] = maxf(0.0, float(f["hitstun"]) - delta)
	f["invuln"] = maxf(0.0, float(f["invuln"]) - delta)
	f["cpu_cooldown"] = maxf(0.0, float(f["cpu_cooldown"]) - delta)
	var p2_manual := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SLASH) or Input.is_key_pressed(KEY_PERIOD) or Input.is_key_pressed(KEY_ENTER)
	if i == 1 and not p2_manual:
		var target: Vector2 = fighters[0]["pos"]
		axis = signf(target.x - p.x)
		if absf(target.x - p.x) < 100.0:
			axis = 0.0
		if f["grounded"] and target.y < p.y - 40.0 and f["cpu_cooldown"] <= 0.0:
			jump = true
		if absf(target.x - p.x) < 145.0 and f["cpu_cooldown"] <= 0.0:
			attack = true
			f["cpu_cooldown"] = maxf(0.5, 0.9 - float(bounty_round - 1) * 0.12)
	if f["hitstun"] <= 0.0:
		if axis != 0.0:
			var mech_speed := float(GameState.mech.get("speed", 1.0)) if i == 0 else 1.0
			var crouch_speed := 0.3 if bool(f.get("crouching", false)) else 1.0
			v.x = move_toward(v.x, axis * RUN_SPEED * mech_speed * crouch_speed * (1.0 + float(bounty_round - 1) * 0.08 if i == 1 else 1.0), 2200.0 * delta)
			f["facing"] = int(signf(axis))
		else:
			v.x = move_toward(v.x, 0.0, (1800.0 if f["grounded"] else 350.0) * delta)
		if jump and f["grounded"]:
			v.y = JUMP_SPEED * (float(GameState.mech.get("jump", 1.0)) if i == 0 else 1.0 + float(bounty_round - 1) * 0.07)
			f["grounded"] = false
			f["air_jumps"] = 1
		elif jump and i == 0 and Input.is_key_pressed(KEY_W) and int(f["air_jumps"]) > 0 and v.y > -100.0:
			v.y = JUMP_SPEED * 0.86 * float(GameState.mech.get("jump", 1.0))
			f["air_jumps"] = 0
		if attack and float(f["attack_cooldown"]) <= 0.0:
			f["attack"] = 0.23
			f["move_slot"] = move_slot
			var selected_name := GameState.get_full_mech_moves()[move_slot] if i == 0 else "Driving Palm"
			var pogo_enabled := GameState.get_mech_pogo_moves()[move_slot] if i == 0 else false
			f["attack_pogo"] = pogo_enabled
			f["attack"] = 0.23 + (10.0 / 60.0 if pogo_enabled else 0.0)
			f["attack_fired"] = false
			f["attack_cooldown"] = float(GameState.move_data(selected_name)["cooldown"]) + (10.0 / 60.0 if pogo_enabled else 0.0)
		if grab and float(f["grab_cooldown"]) <= 0.0:
			f["grab_timer"] = 0.16
			f["grab_cooldown"] = 0.72
			f["grab_direction"] = throw_direction
			f["grab_move_slot"] = 15 if throw_direction == 0 else (18 if throw_direction == 2 else (16 if throw_direction > 0 else 17))
		if shield and axis != 0.0 and float(f["dodge_cooldown"]) <= 0.0:
			v.x = axis * 760.0
			f["dodge_timer"] = 0.2
			f["dodge_cooldown"] = 0.72
			f["invuln"] = maxf(float(f["invuln"]), 0.2)
			f["guarding"] = false
		elif shield and f["grounded"]:
			f["guarding"] = true
			v.x = move_toward(v.x, 0.0, 3000.0 * delta)
		else:
			f["guarding"] = false
	f["grounded"] = false
	v.y += GRAVITY * delta
	var old_y: float = p.y
	p += v * delta
	var platforms: Array[Rect2] = [Rect2(330, 510, 620, 35), Rect2(420, 385, 155, 18), Rect2(705, 385, 155, 18)]
	for platform in platforms:
		if p.x + 18.0 > platform.position.x and p.x - 18.0 < platform.end.x and old_y + 32.0 <= platform.position.y and p.y + 32.0 >= platform.position.y and v.y >= 0.0:
			p.y = platform.position.y - 32.0
			v.y = 0.0
			f["grounded"] = true
			f["air_jumps"] = 1
	f["pos"] = p
	f["vel"] = v
	fighters[i] = f

func _apply_arena_hit(target_index: int, damage: float, knockback: float, source_facing: float, source_index: int, guardable: bool = true) -> void:
	var target: Dictionary = fighters[target_index]
	var guard_factor := 0.22 if guardable and bool(target.get("guarding", false)) else 1.0
	var knockback_factor := 0.28 if guardable and bool(target.get("guarding", false)) else 1.0
	var weight_factor := float(GameState.mech.get("weight", 1.0)) if target_index == 0 else 1.0
	target["health"] = maxf(0.0, float(target["health"]) - damage * guard_factor)
	target["vel"] = Vector2(source_facing * knockback * knockback_factor / maxf(0.6, weight_factor), -300.0 * knockback_factor / maxf(0.6, weight_factor))
	target["hitstun"] = 0.12 if guard_factor < 1.0 else 0.38
	if float(target["health"]) <= 0.0:
		target["stocks"] = int(target["stocks"]) - 1
		if int(target["stocks"]) <= 0:
			round_over = true
			winner = source_index
		else:
			target["pos"] = target["spawn"]
			target["vel"] = Vector2.ZERO
			target["health"] = 100.0
			target["invuln"] = 1.3
			target["air_jumps"] = 1
	target["grounded"] = false
	fighters[target_index] = target

func _spawn_move_projectile(owner: int, source: Dictionary, move: Dictionary, move_name: String, spread: float = 0.0) -> void:
	var slot := int(source.get("move_slot", 0))
	var element := GameState.get_mech_move_elements()[slot] if owner == 0 else "Neutral"
	var arm_power := float(GameState.mech.get("arm_power", 1.0)) if owner == 0 else 1.0 + float(bounty_round - 1) * 0.12
	var pogo_bonus := 1.5 if bool(source.get("attack_pogo", false)) else 1.0
	var speed := float(move.get("projectile_speed", 480.0))
	var direction := float(source["facing"])
	var color := GameState.move_element_color(element) if owner == 0 else Color("#ff8b72")
	arena_projectiles.append({"owner":owner,"x":float(source["pos"].x) + direction * 38.0,"y":float(source["pos"].y) - 18.0 + spread * 14.0,"vx":direction * speed,"vy":spread * 120.0,"radius":float(move.get("projectile_radius", 10.0)),"damage":float(move["damage"]) * arm_power * pogo_bonus,"knockback":float(move["knockback"]),"color":color,"life":3.0,"move_name":move_name})

func _spawn_move_trap(owner: int, source: Dictionary, move: Dictionary, move_name: String) -> void:
	var direction := float(source["facing"])
	var slot := int(source.get("move_slot", 0))
	var element := GameState.get_mech_move_elements()[slot] if owner == 0 else "Neutral"
	var arm_power := float(GameState.mech.get("arm_power", 1.0)) if owner == 0 else 1.0 + float(bounty_round - 1) * 0.12
	var pogo_bonus := 1.5 if bool(source.get("attack_pogo", false)) else 1.0
	arena_traps.append({"owner":owner,"x":float(source["pos"].x) + direction * float(move["reach"]) * 0.7,"y":float(source["pos"].y),"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8)),"damage":float(move["damage"]) * arm_power * pogo_bonus,"knockback":float(move["knockback"]),"color":GameState.move_element_color(element) if owner == 0 else Color("#ff8b72"),"move_name":move_name})

func _resolve_attacks() -> void:
	for i in range(fighters.size()):
		var a: Dictionary = fighters[i]
		var j: int = 1 - i
		var b: Dictionary = fighters[j]
		if float(b.get("counter_timer", 0.0)) > 0.0 and float(a["attack"]) > 0.10 and float(a["attack"]) < 0.22 and not bool(a.get("attack_fired", false)):
			_apply_arena_hit(i, float(b.get("counter_damage", 18.0)), float(b.get("counter_knockback", 470.0)), signf(float(a["pos"].x) - float(b["pos"].x)), j, false)
			b["counter_timer"] = 0.0
			var attacker_state: Dictionary = fighters[i]
			attacker_state["attack_fired"] = true
			fighters[i] = attacker_state
			fighters[j] = b
			continue
		if float(a["grab_timer"]) > 0.08 and float(a["grab_timer"]) < 0.16 and float(b["invuln"]) <= 0.0 and float(b["hitstun"]) <= 0.0:
			var grab_delta: Vector2 = b["pos"] - a["pos"]
			if grab_delta.length() < 68.0:
				var throw_direction := int(a.get("grab_direction", 0))
				var throw_slot := int(a.get("grab_move_slot", 15))
				var throw_move := GameState.move_data(GameState.get_full_mech_moves()[throw_slot]) if i == 0 else GameState.move_data("Driving Palm")
				var throw_damage := float(throw_move["damage"]) * (float(GameState.mech.get("arm_power", 1.0)) if i == 0 else 1.0)
				var throw_force := float(throw_move["knockback"])
				b["health"] = maxf(0.0, float(b["health"]) - throw_damage)
				if throw_direction > 0:
					b["vel"] = Vector2(float(a["facing"]) * throw_force * 0.25, -throw_force)
				elif throw_direction < 0:
					b["vel"] = Vector2(float(a["facing"]) * throw_force * 0.55, throw_force * 0.48)
				elif throw_direction == 2:
					b["vel"] = Vector2(float(a["facing"]) * throw_force, -throw_force * 0.38)
				else:
					b["vel"] = Vector2(float(a["facing"]) * 90.0, -110.0)
				b["hitstun"] = 0.42
				if float(b["health"]) <= 0.0:
					b["stocks"] = int(b["stocks"]) - 1
					if int(b["stocks"]) <= 0:
						round_over = true
						winner = i
					else:
						b["pos"] = b["spawn"]
						b["vel"] = Vector2.ZERO
						b["health"] = 100.0
						b["invuln"] = 1.3
				b["grounded"] = false
				fighters[j] = b
		if float(a["attack"]) > 0.10 and float(a["attack"]) < 0.22 and not bool(a.get("attack_fired", false)) and float(b["invuln"]) <= 0.0 and float(b["hitstun"]) <= 0.0:
			var move_name := GameState.get_full_mech_moves()[int(a.get("move_slot", 0))] if i == 0 else "Driving Palm"
			var move := GameState.move_data(move_name)
			var kind := str(move.get("kind", "MELEE"))
			if kind == "PROJECTILE" or kind == "BARRAGE":
				if kind == "BARRAGE":
					for spread in [-1.0, 0.0, 1.0]:
						_spawn_move_projectile(i, a, move, move_name, spread)
				else:
					_spawn_move_projectile(i, a, move, move_name)
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "TRAP":
				_spawn_move_trap(i, a, move, move_name)
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "COUNTER":
				a["counter_timer"] = 0.42
				a["counter_damage"] = float(move["damage"]) * (float(GameState.mech.get("arm_power", 1.0)) if i == 0 else 1.0) * (1.5 if bool(a.get("attack_pogo", false)) else 1.0)
				a["counter_knockback"] = float(move["knockback"])
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "PULL":
				var pull_delta: Vector2 = b["pos"] - a["pos"]
				if pull_delta.length() < float(move["reach"]) + 35.0 and absf(pull_delta.y) < 110.0:
					var pull_pogo_bonus := 1.5 if bool(a.get("attack_pogo", false)) else 1.0
					_apply_arena_hit(j, float(move["damage"]) * (float(GameState.mech.get("arm_power", 1.0)) if i == 0 else 1.0) * pull_pogo_bonus, float(move["knockback"]), float(a["facing"]), i)
					b = fighters[j]
					b["vel"] = Vector2(-signf(pull_delta.x) * 430.0, -170.0)
					fighters[j] = b
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "DASH":
				a["pos"] = Vector2(float(a["pos"].x) + float(a["facing"]) * 90.0, float(a["pos"].y))
				a["vel"] = Vector2(float(a["facing"]) * 620.0, float(a["vel"].y))
				a["attack_fired"] = true
				fighters[i] = a
			var delta_pos: Vector2 = b["pos"] - a["pos"]
			var reach := float(move["reach"])
			if absf(delta_pos.x - float(a["facing"]) * reach * 0.58) < reach * 0.68 and absf(delta_pos.y) < (48.0 if bool(b.get("crouching", false)) else 78.0):
				var arm_power := float(GameState.mech.get("arm_power", 1.0)) if i == 0 else 1.0 + float(bounty_round - 1) * 0.12
				var pogo_bonus := 1.5 if bool(a.get("attack_pogo", false)) else 1.0
				_apply_arena_hit(j, float(move["damage"]) * arm_power * pogo_bonus, float(move["knockback"]), float(a["facing"]), i)
				a["attack_fired"] = true
				fighters[i] = a

func _update_arena_projectiles(delta: float) -> void:
	for index in range(arena_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = arena_projectiles[index]
		shot["x"] = float(shot["x"]) + float(shot["vx"]) * delta
		shot["y"] = float(shot["y"]) + float(shot["vy"]) * delta
		shot["life"] = float(shot["life"]) - delta
		var target_index := 1 - int(shot["owner"])
		var target: Dictionary = fighters[target_index]
		if float(shot["life"]) <= 0.0 or float(shot["x"]) < 80.0 or float(shot["x"]) > 1200.0 or float(shot["y"]) < 80.0 or float(shot["y"]) > 650.0:
			arena_projectiles.remove_at(index)
			continue
		if Vector2(float(shot["x"]), float(shot["y"])).distance_to(target["pos"]) < float(shot["radius"]) + 22.0 and float(target["invuln"]) <= 0.0:
			_apply_arena_hit(target_index, float(shot["damage"]), float(shot["knockback"]), signf(float(shot["vx"])), int(shot["owner"]))
			arena_projectiles.remove_at(index)
			continue
		arena_projectiles[index] = shot

func _update_arena_traps(delta: float) -> void:
	for index in range(arena_traps.size() - 1, -1, -1):
		var trap: Dictionary = arena_traps[index]
		trap["life"] = float(trap["life"]) - delta
		var target_index := 1 - int(trap["owner"])
		var target: Dictionary = fighters[target_index]
		if Vector2(float(trap["x"]), float(trap["y"])).distance_to(target["pos"]) < float(trap["radius"]) and float(target["invuln"]) <= 0.0:
			_apply_arena_hit(target_index, float(trap["damage"]), float(trap["knockback"]), -signf(float(trap["x"]) - float(target["pos"].x)), int(trap["owner"]))
			arena_traps.remove_at(index)
			continue
		if float(trap["life"]) <= 0.0:
			arena_traps.remove_at(index)
			continue
		arena_traps[index] = trap

func _check_ringouts() -> void:
	for i in range(fighters.size()):
		var f: Dictionary = fighters[i]
		var p: Vector2 = f["pos"]
		if p.x < 110.0 or p.x > 1170.0 or p.y > 760.0 or p.y < -260.0:
			f["stocks"] = int(f["stocks"]) - 1
			if int(f["stocks"]) <= 0:
				round_over = true
				winner = 1 - i
			else:
				f["pos"] = f["spawn"]
				f["vel"] = Vector2.ZERO
				f["health"] = 100.0
				f["hitstun"] = 0.0
				f["invuln"] = 1.3
			f["air_jumps"] = 1
			fighters[i] = f

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#101b32"))
	for x in range(0, 1280, 64):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.18, 0.28, 0.44, 0.22), 1.0)
	for y in range(0, 720, 64):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.18, 0.28, 0.44, 0.22), 1.0)
	draw_rect(Rect2(110, 80, 1060, 500), Color(0.9, 0.3, 0.26, 0.12), false, 2.0)
	_draw_platform(Rect2(330, 510, 620, 35), Color("#e8b65d"))
	_draw_platform(Rect2(420, 385, 155, 18), Color("#5d91c9"))
	_draw_platform(Rect2(705, 385, 155, 18), Color("#5d91c9"))
	for trap in arena_traps:
		var trap_pos := Vector2(float(trap["x"]), float(trap["y"]))
		draw_arc(trap_pos, float(trap["radius"]), 0.0, TAU, 28, trap["color"], 3.0)
		draw_circle(trap_pos, 7.0, trap["color"])
	for shot in arena_projectiles:
		var shot_pos := Vector2(float(shot["x"]), float(shot["y"]))
		draw_circle(shot_pos, float(shot["radius"]), shot["color"])
		draw_arc(shot_pos, float(shot["radius"]) + 4.0, 0.0, TAU, 16, Color(shot["color"]), 2.0)
	for f in fighters:
		_draw_fighter(f)
	draw_string(ThemeDB.fallback_font, Vector2(34, 38), "MECH JOCKEYS  /  BOUNTY SET  /  ROUND %d OF 3" % bounty_round, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#e5f1ff"))
	draw_string(ThemeDB.fallback_font, Vector2(890, 90), "SET SCORE  %d - %d" % [player_round_wins, rival_round_wins], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#ffc66d"))
	draw_string(ThemeDB.fallback_font, Vector2(34, 65), "P1  WASD move  F/H attacks  K down attacks  G block/dodge  R grab/throw     P2  arrows + / attack + Enter grab", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#a9c4e5"))
	var move_names := GameState.get_mech_moves()
	draw_string(ThemeDB.fallback_font, Vector2(34, 88), "A: %s   B: %s   UP: %s   DOWN: %s" % [move_names[0], move_names[1], move_names[2], move_names[3]], HORIZONTAL_ALIGNMENT_LEFT, 900, 13, Color("#f3c66f"))
	if round_over or set_over:
		draw_rect(Rect2(320, 250, 640, 170), Color(0.02, 0.04, 0.09, 0.94))
		if set_over:
			draw_string(ThemeDB.fallback_font, Vector2(390, 320), set_result_text, HORIZONTAL_ALIGNMENT_LEFT, 500, 29, Color("#fff0b8"))
			draw_string(ThemeDB.fallback_font, Vector2(420, 370), "SET RECORD  %d W - %d L  //  PRESS ENTER FOR COMMAND DECK" % [GameState.bounty_wins, GameState.bounty_losses], HORIZONTAL_ALIGNMENT_LEFT, 520, 16, Color("#d0e2ff"))
		else:
			draw_string(ThemeDB.fallback_font, Vector2(410, 320), "P%d TAKES ROUND %d" % [winner + 1, bounty_round], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#fff0b8"))
			draw_string(ThemeDB.fallback_font, Vector2(410, 365), "NEXT ROUND INBOUND // FIRST TO TWO WINS THE SET", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#d0e2ff"))

func _draw_platform(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color.darkened(0.35))
	draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 6), color)

func _draw_fighter(f: Dictionary) -> void:
	var p: Vector2 = f["pos"]
	var tint: Color = f["color"]
	var facing: int = f["facing"]
	var invuln: bool = float(f["invuln"]) > 0.0 and int(Time.get_ticks_msec() / 90.0) % 2 == 0
	if invuln:
		tint = Color.WHITE
	var torso_height := 24.0 if bool(f.get("crouching", false)) else 38.0
	draw_rect(Rect2(p.x - 17.0, p.y - torso_height, 34.0, torso_height), tint.darkened(0.18))
	draw_circle(p + Vector2(0, -8), 24, tint.darkened(0.24))
	draw_circle(p + Vector2(0, -8), 19, tint)
	draw_circle(p + Vector2(facing * 7, -14), 3.5, Color("#101b32"))
	draw_line(p + Vector2(-11, 15), p + Vector2(-18, 30), tint, 8.0)
	draw_line(p + Vector2(11, 15), p + Vector2(18, 30), tint, 8.0)
	if bool(f.get("guarding", false)):
		draw_arc(p + Vector2(0, -6), 42.0, -1.7, 1.7, 24, Color("#8bd8ff"), 4.0)
	if float(f.get("grab_timer", 0.0)) > 0.0:
		var grab_slot := int(f.get("grab_move_slot", 15))
		var grab_color := GameState.move_element_color(GameState.get_mech_move_elements()[grab_slot]) if int(f["id"]) == 0 else Color("#fff1a6")
		draw_arc(p + Vector2(facing * 40.0, -8), 36.0, -1.4, 1.4, 20, grab_color, 4.0)
	if float(f["attack"]) > 0.0:
		var move_name := GameState.get_full_mech_moves()[int(f.get("move_slot", 0))] if int(f["id"]) == 0 else "Driving Palm"
		var reach := float(GameState.move_data(move_name)["reach"]) * 0.55
		var element_color := GameState.move_element_color(GameState.get_mech_move_elements()[int(f.get("move_slot", 0))]) if int(f["id"]) == 0 else Color("#fff1a6")
		if bool(f.get("attack_pogo", false)) and float(f["attack"]) > 0.23:
			draw_arc(p + Vector2(facing * reach, -6), 34, -1.5, 1.5, 24, element_color, 5.0)
		else:
			draw_circle(p + Vector2(facing * reach, -6), 22, Color(element_color.r, element_color.g, element_color.b, 0.42))
			draw_arc(p + Vector2(facing * reach, -6), 23, -1.2, 1.2, 20, element_color, 4.0)
	draw_string(ThemeDB.fallback_font, p + Vector2(-28, -44), "%s  %.0f HP" % [f["label"], f["health"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	var bar_x: float = p.x - 28.0
	draw_rect(Rect2(bar_x, p.y - 39, 56, 5), Color(0.12, 0.15, 0.2))
	draw_rect(Rect2(bar_x, p.y - 39, clampf(float(f["health"]) / 100.0, 0.0, 1.0) * 56, 5), Color("#ff8e59"))
	draw_string(ThemeDB.fallback_font, p + Vector2(-18, 58), "◆ %d" % int(f["stocks"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#fff0b8"))
