extends Node2D
class_name GoliathBoardingDefense

const CombatHitbox = preload("res://combat_hitbox.gd")

const FLOOR_Y := 535.0
const UPPER_FLOOR_Y := 320.0
const SHIP_LEFT := 90.0
const SHIP_CORE_X := 118.0
const PLAYER_START_X := 300.0
var player_x := PLAYER_START_X
var player_deck := 0
var elevator_latched := false
var player_facing := 1.0
var move_axis := 0.0
var move_vertical := 0.0
var move_touch_index := -1
var move_touch_origin := Vector2.ZERO
var action_button := -1
var action_hold_time := 0.0
var action_context_triggered := false
var guard_active := false
var player_jammed := false
var player_grounded := true
const ACTION_CONTEXT_HOLD := 0.28
var player_attack_timer := 0.0
var player_hit_timer := 0.0
var player_pending_strike := false
var pending_strike_timer := 0.0
var pending_strike_duration := 0.1
var player_active_hitbox_timer := 0.0
var player_active_hitbox_width := 84.0
var player_active_hitbox_height := 68.0
var player_active_hitbox_offset := 38.0
var player_active_hitbox_vertical_offset := -8.0
var pending_move_name := "Driving Palm"
var pending_pogo := false
var player_integrity := 100
var enemies: Array[Dictionary] = []
var boarding_projectiles: Array[Dictionary] = []
var boarding_traps: Array[Dictionary] = []
var bulkheads: Array[Dictionary] = []
var compartment_door_breach_progress: Dictionary = {}
var player_counter_timer := 0.0
var player_counter_damage := 24.0
var wave := 1
var spawned := 0
var spawn_limit := 5
var spawn_timer := 0.8
var defense_timer := 0.0
var result := ""
var squad_breach_phase: Dictionary = {}
var notice := "BOARDING ALERT // INTERCEPT HOSTILE BOARDERS BEFORE THEY REACH THE CORE"

func _ready() -> void:
	player_integrity = GameState.pilot_integrity
	wave = GameState.breach_wave
	spawn_limit = 4 + wave
	_add_controls()
	if GameState.has_goliath_installation("Bulkhead Grid"):
		bulkheads = [
			{"x":760.0,"deck":0,"hp":120.0,"max_hp":120.0,"open":false},
			{"x":760.0,"deck":1,"hp":120.0,"max_hp":120.0,"open":false}
		]
	queue_redraw()

func _add_controls() -> void:
	var layer := CanvasLayer.new()
	var back := Button.new()
	back.text = "← GOLIATH DECK"
	back.position = Vector2(18, 16)
	back.size = Vector2(190, 48)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://goliath.tscn"))
	layer.add_child(back)
	var joystick_hint := Label.new()
	joystick_hint.text = "PILOT JOYSTICK"
	joystick_hint.position = Vector2(18, 585)
	joystick_hint.size = Vector2(210, 26)
	joystick_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_hint.add_theme_font_size_override("font_size", 12)
	joystick_hint.add_theme_color_override("font_color", Color("#9ec6d7"))
	layer.add_child(joystick_hint)
	var action_a := Button.new()
	action_a.text = "A"
	action_a.position = Vector2(1010, 610)
	action_a.size = Vector2(92, 76)
	action_a.add_theme_font_size_override("font_size", 24)
	action_a.button_down.connect(_begin_action.bind(0))
	action_a.button_up.connect(_release_action.bind(0))
	layer.add_child(action_a)
	var action_b := Button.new()
	action_b.text = "B"
	action_b.position = Vector2(1115, 610)
	action_b.size = Vector2(92, 76)
	action_b.add_theme_font_size_override("font_size", 24)
	action_b.button_down.connect(_begin_action.bind(1))
	action_b.button_up.connect(_release_action.bind(1))
	layer.add_child(action_b)
	var elevator := Button.new()
	elevator.text = "ELEVATOR"
	elevator.position = Vector2(460, 620)
	elevator.size = Vector2(170, 65)
	elevator.pressed.connect(_switch_player_deck)
	layer.add_child(elevator)
	var strike := Button.new()
	strike.text = "STRIKE"
	strike.position = Vector2(1020, 620)
	strike.size = Vector2(190, 65)
	strike.pressed.connect(_strike)
	layer.add_child(strike)
	add_child(layer)

func _input(event: InputEvent) -> void:
	if result != "":
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < 265.0 and event.position.y > 420.0:
			move_touch_index = event.index
			move_touch_origin = event.position
			move_axis = 0.0
			move_vertical = 0.0
		elif not event.pressed and event.index == move_touch_index:
			move_touch_index = -1
			move_axis = 0.0
			move_vertical = 0.0
	elif event is InputEventScreenDrag and event.index == move_touch_index:
		var offset: Vector2 = event.position - move_touch_origin
		move_axis = clampf(offset.x / 88.0, -1.0, 1.0)
		move_vertical = clampf(offset.y / 88.0, -1.0, 1.0)
		if absf(move_axis) > 0.2:
			player_facing = signf(move_axis)
		if move_vertical < -0.65 and absf(player_x - _elevator_x(player_x)) <= 90.0:
			_switch_player_deck()

func _begin_action(slot: int) -> void:
	action_button = slot
	action_hold_time = 0.0
	action_context_triggered = false
	guard_active = false

func _release_action(slot: int) -> void:
	if action_button >= 0 and not action_context_triggered:
		var move_slot := action_button * 4
		if move_vertical < -0.35:
			move_slot += 2
		elif move_vertical > 0.35:
			move_slot += 3
		elif absf(move_axis) > 0.35:
			move_slot += 1
		_strike(move_slot)
	action_button = -1
	action_hold_time = 0.0
	action_context_triggered = false
	guard_active = false

func _update_action_context(delta: float) -> void:
	if action_button < 0 or action_context_triggered:
		return
	action_hold_time += delta
	if action_hold_time < ACTION_CONTEXT_HOLD:
		return
	action_context_triggered = true
	if action_button == 0:
		var target_index := _nearest_boarder_index(76.0)
		if target_index >= 0:
			var target: Dictionary = enemies[target_index]
			var throw_slot := 15
			if move_vertical < -0.35: throw_slot = 16
			elif move_vertical > 0.35: throw_slot = 17
			elif absf(move_axis) > 0.35: throw_slot = 18
			var moves := GameState.get_full_mech_moves()
			if throw_slot < moves.size():
				var throw_name := str(moves[throw_slot])
				var profile := GameState.move_data(throw_name)
				target["hp"] = float(target.get("hp", 0.0)) - float(profile.get("damage", 10.0)) * float(GameState.mech.get("arm_power", 1.0))
				var distance := float(profile.get("knockback", 300.0)) * 0.32
				target["x"] = clampf(player_x + player_facing * distance, 155.0, 1125.0)
				if float(target["hp"]) <= 0.0:
					enemies.remove_at(target_index)
				else:
					enemies[target_index] = target
				notice = "GRAB / THROW // %s" % throw_name.to_upper()
		else:
			notice = "GRAB MISSED // NO BOARDER IN REACH"
	else:
		guard_active = true
		if absf(move_axis) > 0.25:
			player_x = clampf(player_x + move_axis * 115.0, 155.0, 1125.0)
			notice = "GUARD / EVASIVE DASH"

func _nearest_boarder_index(reach: float) -> int:
	var nearest_index := -1
	var nearest_distance := INF
	for i in range(enemies.size()):
		if int(enemies[i].get("deck", 0)) != player_deck:
			continue
		var distance := absf(float(enemies[i].get("x", 0.0)) - player_x)
		if distance < reach and distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	return nearest_index

func _process(delta: float) -> void:
	_update_action_context(delta)
	if result != "":
		queue_redraw()
		return
	player_attack_timer = maxf(0.0, player_attack_timer - delta)
	player_active_hitbox_timer = maxf(0.0, player_active_hitbox_timer - delta)
	if player_pending_strike:
		pending_strike_timer -= delta
		if pending_strike_timer <= 0.0:
			player_pending_strike = false
			_resolve_boarding_strike(pending_move_name, pending_pogo)
	player_hit_timer = maxf(0.0, player_hit_timer - delta)
	player_counter_timer = maxf(0.0, player_counter_timer - delta)
	_update_boarding_projectiles(delta)
	_update_boarding_traps(delta)
	var jammed_now := _jammer_is_nearby()
	if jammed_now != player_jammed:
		notice = "SIGNAL JAMMED // PILOT MOVEMENT DISRUPTED" if jammed_now else "SIGNAL LINK RESTORED // MOVEMENT NORMAL"
	player_jammed = jammed_now
	var movement_multiplier := 0.68 if player_jammed else 1.0
	player_x = clampf(player_x + move_axis * 310.0 * float(GameState.mech.get("speed", 1.0)) * movement_multiplier * delta, 155.0, 1125.0)
	if absf(move_axis) > 0.15:
		player_facing = signf(move_axis)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		player_x = maxf(155.0, player_x - 310.0 * float(GameState.mech.get("speed", 1.0)) * movement_multiplier * delta)
		player_facing = -1.0
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		player_x = minf(1125.0, player_x + 310.0 * float(GameState.mech.get("speed", 1.0)) * movement_multiplier * delta)
		player_facing = 1.0
	if Input.is_key_pressed(KEY_F) and player_attack_timer <= 0.0:
		_strike(0)
	if Input.is_key_pressed(KEY_W) and not elevator_latched:
		_switch_player_deck()
		elevator_latched = true
	elif not Input.is_key_pressed(KEY_W):
		elevator_latched = false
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

func _boarder_tint(role: String) -> Color:
	match role:
		"RAIDER": return Color("#ff8069")
		"BREACHER": return Color("#e84e62")
		"HEAVY": return Color("#b58cff")
		"SABOTEUR": return Color("#f2c15f")
		"DEMOLITIONIST": return Color("#ff9a45")
		"COORDINATOR": return Color("#ffc66d")
		"MEDIC": return Color("#75e6b5")
		"JAMMER": return Color("#65b9f2")
		"MARKSMAN": return Color("#f28fda")
		"SHIELD_BEARER": return Color("#66d6b4")
	return Color("#ff8069")

func _boarder_profile(type_roll: int, is_coordinator: bool = false) -> Dictionary:
	var profile: Dictionary
	match type_roll:
		0:
			profile = {"hp":34.0,"speed":78.0,"damage":7,"name":"RAIDER","role":"RAIDER"}
		1:
			profile = {"hp":58.0,"speed":57.0,"damage":11,"name":"BREACHER","role":"BREACHER"}
		2:
			profile = {"hp":92.0,"speed":39.0,"damage":17,"name":"HEAVY","role":"HEAVY"}
		3:
			profile = {"hp":46.0,"speed":68.0,"damage":8,"name":"SABOTEUR","role":"SABOTEUR"}
		4:
			profile = {"hp":72.0,"speed":48.0,"damage":12,"name":"DEMOLITIONIST","role":"DEMOLITIONIST"}
		5:
			profile = {"hp":42.0,"speed":52.0,"damage":5,"name":"FIELD MEDIC","role":"MEDIC"}
		6:
			profile = {"hp":54.0,"speed":61.0,"damage":6,"name":"SIGNAL JAMMER","role":"JAMMER"}
		7:
			profile = {"hp":38.0,"speed":43.0,"damage":9,"name":"DECK MARKSMAN","role":"MARKSMAN"}
		_:
			profile = {"hp":78.0,"speed":46.0,"damage":5,"name":"SHIELD BEARER","role":"SHIELD_BEARER"}
	if is_coordinator:
		profile = {"hp":86.0,"speed":46.0,"damage":10,"name":"BREACH COORDINATOR","role":"COORDINATOR"}
	return profile

func _boarder_squad_id(spawn_index: int, wave_index: int) -> int:
	return wave_index * 10 + int(floor(float(spawn_index) / 4.0))

func _boarder_is_coordinator(spawn_index: int) -> bool:
	return posmod(spawn_index, 4) == 0

func _spawn_boarder() -> void:
	var type_roll := randi_range(0, 8)
	var is_coordinator := _boarder_is_coordinator(spawned)
	var squad_id := _boarder_squad_id(spawned, wave)
	var profile := _boarder_profile(type_roll, is_coordinator)
	var hp := float(profile["hp"])
	var speed := float(profile["speed"])
	var damage := int(profile["damage"])
	var title := str(profile["name"])
	var role := str(profile["role"])
	if GameState.has_goliath_installation("Bulkhead Grid"):
		speed *= 0.75
	var target_name := _preferred_installation_target(role, squad_id)
	var target_x := SHIP_CORE_X
	var target_deck := 0
	if target_name != "":
		var hull_length := maxf(1.0, GameState.goliath_ship_length())
		var target_position := GameState.goliath_placement_2d(target_name, Vector2(1900.0, 390.0))
		target_x = clampf(180.0 + target_position.x / hull_length * 850.0, 250.0, 1030.0)
		target_deck = 1 if target_position.y <= 250.0 else 0
	if not is_coordinator and role != "MEDIC":
		var coordinator_target := _squad_coordinator_target(squad_id)
		if not coordinator_target.is_empty():
			target_name = str(coordinator_target.get("target_installation", ""))
			target_x = float(coordinator_target.get("target_x", target_x))
			target_deck = int(coordinator_target.get("target_deck", target_deck))
	var squad_slot := posmod(spawned, 4)
	target_x = clampf(target_x + _squad_formation_offset(squad_id, squad_slot), 250.0, 1030.0)
	var spawn_deck := randi_range(0, 1)
	enemies.append({"x":1190.0,"deck":spawn_deck,"hp":hp,"max_hp":hp,"speed":speed,"damage":damage,"name":title,"role":role,"attack":0.0,"target_installation":target_name,"target_x":target_x,"target_deck":target_deck,"coordinator":is_coordinator,"squad_id":squad_id,"squad_slot":squad_slot,"medic_cooldown":0.0})
	spawned += 1
	notice = "HOSTILE %s DETECTED // INTERCEPT" % title

func _preferred_installation_target(role: String, squad_id: int = 0) -> String:
	var preferences: Array = []
	match role:
		"COORDINATOR":
			preferences = ["Command Uplink", "Shield Projector", "Bulkhead Grid"]
		"SABOTEUR":
			preferences = ["Recon Array", "Command Uplink", "Signal Scrambler"]
		"DEMOLITIONIST":
			preferences = ["Bulkhead Grid", "Shield Projector", "Resource Reclaimer"]
		"RAIDER":
			preferences = ["Recon Array", "Automated Sentry", "Signal Scrambler"]
		"BREACHER":
			preferences = ["Bulkhead Grid", "Shield Projector", "Command Uplink"]
		"MEDIC":
			preferences = []
		"JAMMER":
			preferences = ["Command Uplink", "Recon Array", "Signal Scrambler"]
		"MARKSMAN":
			preferences = ["Recon Array", "Automated Sentry", "Command Uplink"]
		"SHIELD_BEARER":
			preferences = ["Shield Projector", "Bulkhead Grid", "Command Uplink"]
		_:
			preferences = ["Resource Reclaimer", "Salvage Processor", "Fabrication Bay"]
	if preferences.is_empty():
		return ""
	var claimed_targets: Dictionary = {}
	if role == "COORDINATOR":
		var current_wave := floori(float(squad_id) / 10.0)
		for squadmate in enemies:
			var other_squad_id := int(squadmate.get("squad_id", -1))
			if other_squad_id == squad_id or floori(float(other_squad_id) / 10.0) != current_wave:
				continue
			var claimed := str(squadmate.get("target_installation", ""))
			if claimed != "" and GameState.is_goliath_installation_built(claimed) and GameState.goliath_installation_integrity(claimed) > 0:
				claimed_targets[claimed] = true
	var start_index := posmod(squad_id, preferences.size())
	# First pass deconflicts viable objectives across squads in the same wave.
	# A second pass preserves progress when the available installation count is
	# smaller than the number of active squads.
	for pass_index in range(2):
		for offset in range(preferences.size()):
			var candidate: String = str(preferences[(start_index + offset) % preferences.size()])
			if not GameState.is_goliath_installation_built(candidate) or GameState.goliath_installation_integrity(candidate) <= 0:
				continue
			if pass_index == 0 and claimed_targets.has(candidate):
				continue
			return candidate
	return ""


func _squad_coordinator_target(squad_id: int) -> Dictionary:
	for squadmate in enemies:
		if bool(squadmate.get("coordinator", false)) and int(squadmate.get("squad_id", -1)) == squad_id:
			return squadmate
	return {}


func _squad_formation_offset(squad_id: int, squad_slot: int) -> float:
	var flank_direction := 1.0 if posmod(squad_id, 2) == 0 else -1.0
	match posmod(squad_slot, 4):
		1: return -flank_direction * 64.0
		2: return flank_direction * 64.0
		3: return -flank_direction * 118.0
	return 0.0

func _retarget_boarding_squad(squad_id: int) -> void:
	if squad_id < 0:
		return
	var target_name := _preferred_installation_target("COORDINATOR", squad_id)
	var target_x := SHIP_CORE_X
	var target_deck := 0
	if target_name != "":
		var hull_length := maxf(1.0, GameState.goliath_ship_length())
		var target_position := GameState.goliath_placement_2d(target_name, Vector2(1900.0, 390.0))
		target_x = clampf(180.0 + target_position.x / hull_length * 850.0, 250.0, 1030.0)
		target_deck = 1 if target_position.y <= 250.0 else 0
	for index in range(enemies.size()):
		var squadmate: Dictionary = enemies[index]
		if int(squadmate.get("squad_id", -1)) != squad_id:
			continue
		squadmate["target_installation"] = target_name
		squadmate["target_x"] = clampf(target_x + _squad_formation_offset(squad_id, int(squadmate.get("squad_slot", 0))), 250.0, 1030.0)
		squadmate["target_deck"] = target_deck
		squadmate["attack"] = 0.0
		enemies[index] = squadmate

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

func _jammer_is_nearby() -> bool:
	for enemy in enemies:
		if str(enemy.get("role", "")) != "JAMMER" or int(enemy.get("deck", -1)) != player_deck:
			continue
		if absf(float(enemy.get("x", 0.0)) - player_x) <= 240.0:
			return true
	return false

func _medic_support_step(medic_index: int, delta: float) -> bool:
	if medic_index < 0 or medic_index >= enemies.size():
		return false
	var medic: Dictionary = enemies[medic_index]
	if str(medic.get("role", "")) != "MEDIC":
		return false
	var cooldown := maxf(0.0, float(medic.get("medic_cooldown", 0.0)) - delta)
	if cooldown > 0.0:
		medic["medic_cooldown"] = cooldown
		enemies[medic_index] = medic
		return false
	var healed_count := 0
	for squad_index in range(enemies.size()):
		if squad_index == medic_index or healed_count >= 2:
			continue
		var squadmate: Dictionary = enemies[squad_index]
		if int(squadmate.get("squad_id", -1)) != int(medic.get("squad_id", -2)) or int(squadmate.get("deck", -1)) != int(medic.get("deck", -2)):
			continue
		if absf(float(squadmate.get("x", 0.0)) - float(medic.get("x", 0.0))) > 210.0:
			continue
		var current_hp := float(squadmate.get("hp", 0.0))
		var max_hp := float(squadmate.get("max_hp", current_hp))
		if current_hp >= max_hp:
			continue
		squadmate["hp"] = minf(max_hp, current_hp + 9.0)
		enemies[squad_index] = squadmate
		healed_count += 1
	medic["medic_cooldown"] = 1.0 if healed_count > 0 else 0.35
	enemies[medic_index] = medic
	if healed_count > 0:
		notice = "FIELD MEDIC // RESTORING %d SQUADMATE(S)" % healed_count
	return healed_count > 0

func _shield_bearer_is_covering(enemy: Dictionary) -> bool:
	if str(enemy.get("role", "")) == "SHIELD_BEARER":
		return false
	for squadmate in enemies:
		if str(squadmate.get("role", "")) == "SHIELD_BEARER" and int(squadmate.get("squad_id", -1)) == int(enemy.get("squad_id", -2)) and int(squadmate.get("deck", -1)) == int(enemy.get("deck", -2)) and absf(float(squadmate.get("x", 0.0)) - float(enemy.get("x", 0.0))) <= 190.0:
			return true
	return false

func _fire_marksman_shot(enemy: Dictionary) -> bool:
	var enemy_x := float(enemy.get("x", 0.0))
	var deck := int(enemy.get("deck", 0))
	if deck != player_deck or absf(enemy_x - player_x) < 120.0 or absf(enemy_x - player_x) > 360.0:
		return false
	var shot_direction := signf(player_x - enemy_x)
	boarding_projectiles.append({"x":enemy_x + shot_direction * 22.0,"y":_floor_y(deck) - 46.0,"vx":shot_direction * 430.0,"vy":0.0,"radius":8.0,"damage":float(enemy.get("damage", 9)),"life":2.0,"deck":deck,"hostile":true})
	notice = "DECK MARKSMAN // RANGED SHOT INBOUND"
	return true

func _advance_squad_breach_phases(delta: float) -> Dictionary:
	var grouped: Dictionary = {}
	for enemy in enemies:
		var squad_id := int(enemy.get("squad_id", -1))
		var target_name := str(enemy.get("target_installation", ""))
		if squad_id < 0 or target_name.is_empty():
			continue
		var group_key := "%d|%s" % [squad_id, target_name]
		if not grouped.has(group_key):
			grouped[group_key] = []
		(grouped[group_key] as Array).append(enemy)
	var output: Dictionary = {}
	for group_key in grouped:
		var members: Array = grouped[group_key]
		var squad_id := int(members[0].get("squad_id", -1))
		var coordinated := members.size() > 1
		var assembled := coordinated
		for member in members:
			if int(member.get("deck", -1)) != int(member.get("target_deck", -2)) or absf(float(member.get("x", 0.0)) - float(member.get("target_x", 0.0))) >= 32.0:
				assembled = false
				break
		if not coordinated:
			squad_breach_phase.erase(group_key)
			output[group_key] = {"coordinated":false,"ready":false}
			continue
		if not assembled:
			squad_breach_phase[group_key] = {"phase":"ASSEMBLING","timer":0.0}
			output[group_key] = {"coordinated":true,"ready":false}
			continue
		var phase_state: Dictionary = squad_breach_phase.get(group_key, {"phase":"ASSEMBLING","timer":0.0})
		var phase_name := str(phase_state.get("phase", "ASSEMBLING"))
		var phase_timer := float(phase_state.get("timer", 0.0))
		var ready := false
		if phase_name == "ASSEMBLING":
			phase_name = "SIGNAL"
			phase_timer = 0.65
		elif phase_name == "SIGNAL":
			phase_timer -= delta
			if phase_timer <= 0.0:
				ready = true
				phase_name = "COOLDOWN"
				phase_timer = 1.15
		elif phase_name == "COOLDOWN":
			phase_timer -= delta
			if phase_timer <= 0.0:
				phase_name = "SIGNAL"
				phase_timer = 0.65
		squad_breach_phase[group_key] = {"phase":phase_name,"timer":phase_timer}
		output[group_key] = {"coordinated":true,"ready":ready}
	for group_key in squad_breach_phase.keys():
		if not grouped.has(group_key):
			squad_breach_phase.erase(group_key)
	return output

func _update_boarders(delta: float) -> void:
	var synchronized_breach_state := _advance_squad_breach_phases(delta)
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		if str(enemy.get("role", "")) == "MEDIC":
			_medic_support_step(i, delta)
			enemy = enemies[i]
		var x := float(enemy["x"])
		var current_deck := int(enemy.get("deck", 0))
		var target_name := str(enemy.get("target_installation", ""))
		if target_name != "" and (not GameState.is_goliath_installation_built(target_name) or GameState.goliath_installation_integrity(target_name) <= 0):
			_retarget_boarding_squad(int(enemy.get("squad_id", -1)))
			enemy = enemies[i]
			target_name = str(enemy.get("target_installation", ""))
			if target_name == "":
				enemy["target_deck"] = 0
				enemy["target_x"] = SHIP_CORE_X
		var target_deck := int(enemy.get("target_deck", 0))
		var squad_speed_multiplier := 1.0
		var squad_damage_multiplier := 1.0
		if not bool(enemy.get("coordinator", false)):
			for squadmate in enemies:
				if bool(squadmate.get("coordinator", false)) and int(squadmate.get("squad_id", -1)) == int(enemy.get("squad_id", -2)) and int(squadmate.get("deck", 0)) == current_deck and absf(float(squadmate.get("x", 0.0)) - x) <= 230.0:
					squad_speed_multiplier = 1.18
					squad_damage_multiplier = 1.12
					break
		if _shield_bearer_is_covering(enemy):
			squad_damage_multiplier *= 0.7
		squad_damage_multiplier *= 1.0 - GameState.goliath_compartment_role_bonus("SECURITY")
		if current_deck == player_deck and str(enemy.get("role", "")) == "MARKSMAN" and absf(x - player_x) >= 120.0 and absf(x - player_x) <= 360.0:
			var ranged_timer := maxf(0.0, float(enemy.get("attack", 0.0)) - delta)
			if ranged_timer <= 0.0 and player_hit_timer <= 0.0:
				if _fire_marksman_shot(enemy):
					ranged_timer = 1.55
			enemy["attack"] = ranged_timer
			enemies[i] = enemy
			continue
		if current_deck == player_deck and absf(x - player_x) < 56.0:
			var timer := maxf(0.0, float(enemy["attack"]) - delta)
			if timer <= 0.0 and player_hit_timer <= 0.0:
				if player_counter_timer > 0.0:
					enemy["hp"] = float(enemy.get("hp", 0.0)) - player_counter_damage
					enemy["x"] = clampf(x + player_facing * 82.0, 155.0, 1125.0)
					player_counter_timer = 0.0
					notice = "COUNTER CONNECTED // BOARDER INTERCEPTED"
					if float(enemy["hp"]) <= 0.0:
						enemies.remove_at(i)
						continue
				else:
					var guard_multiplier := 0.35 if guard_active else 1.0
					var adjusted_damage := maxi(1, roundi(float(enemy["damage"]) * squad_damage_multiplier * GameState.jockey_damage_multiplier() * guard_multiplier))
					player_integrity = maxi(0, player_integrity - adjusted_damage)
					GameState.set_pilot_integrity(player_integrity)
					player_hit_timer = 0.85
					notice = "PILOT MECH HIT // DECK %d // INTEGRITY %d/100" % [player_deck + 1, player_integrity]
				timer = 1.0
			enemy["attack"] = timer
		else:
			var waypoint := _boarder_waypoint(enemy)
			var closed_door := _blocking_compartment_door(current_deck, x, waypoint.x)
			var barrier_index := _blocking_bulkhead(current_deck, x, waypoint.x)
			var bulkhead_is_nearer := barrier_index >= 0 and (closed_door.is_empty() or absf(x - float(bulkheads[barrier_index].get("x", waypoint.x))) <= absf(x - float(closed_door.get("x", waypoint.x))))
			if not closed_door.is_empty() and not bulkhead_is_nearer:
				waypoint.x = float(closed_door["x"])
				if absf(x - waypoint.x) < 32.0:
					var door_timer := maxf(0.0, float(enemy.get("attack", 0.0)) - delta)
					if door_timer <= 0.0:
						var door_key := str(closed_door["key"])
						var breach_progress := int(compartment_door_breach_progress.get(door_key, 0))
						var breach_power := 2 if str(enemy.get("role", "")) in ["BREACHER", "DEMOLITIONIST"] else 1
						breach_progress += breach_power
						if breach_progress >= 3:
							GameState.set_goliath_compartment_door(str(closed_door["left_module"]), current_deck, int(closed_door["left_bay"]), str(closed_door["right_module"]), int(closed_door["right_bay"]), true)
							compartment_door_breach_progress.erase(door_key)
							notice = "COMPARTMENT DOOR BREACHED // DECK %d" % (current_deck + 1)
						else:
							compartment_door_breach_progress[door_key] = breach_progress
							notice = "SEALED COMPARTMENT DOOR // BREACH %d/3" % breach_progress
						door_timer = 1.0
					enemy["attack"] = door_timer
					enemies[i] = enemy
					continue
			if barrier_index >= 0:
				var barrier: Dictionary = bulkheads[barrier_index]
				waypoint.x = float(barrier.get("x", waypoint.x))
				if absf(x - waypoint.x) < 32.0:
					var barrier_timer := maxf(0.0, float(enemy.get("attack", 0.0)) - delta)
					if barrier_timer <= 0.0:
						var demolition_multiplier := 1.5 if str(enemy.get("role", "")) == "DEMOLITIONIST" else 1.0
						barrier["hp"] = maxf(0.0, float(barrier.get("hp", 0.0)) - float(enemy.get("damage", 7)) * squad_damage_multiplier * 2.0 * demolition_multiplier)
						bulkheads[barrier_index] = barrier
						barrier_timer = 1.0
						if float(barrier["hp"]) <= 0.0:
							barrier["open"] = true
							bulkheads[barrier_index] = barrier
							notice = "REINFORCED BULKHEAD BREACHED // DECK %d" % (current_deck + 1)
						else:
							notice = "BULKHEAD UNDER ATTACK // %d%% INTEGRITY" % roundi(float(barrier["hp"]) / float(barrier["max_hp"]) * 100.0)
					enemy["attack"] = barrier_timer
					enemies[i] = enemy
					continue
			if absf(x - waypoint.x) < 32.0:
				if current_deck != target_deck:
					enemy["deck"] = target_deck
					enemy["attack"] = 0.0
					notice = "%s USED DECK ELEVATOR // DECK %d" % [str(enemy["name"]), target_deck + 1]
				elif target_name != "":
					var squad_signal_key := "%d|%s" % [int(enemy.get("squad_id", -1)), target_name]
					var squad_signal: Dictionary = synchronized_breach_state.get(squad_signal_key, {})
					var coordinated_breach := bool(squad_signal.get("coordinated", false))
					var strike_now := bool(squad_signal.get("ready", false))
					var timer := maxf(0.0, float(enemy["attack"]) - delta)
					if (not coordinated_breach and timer <= 0.0) or (coordinated_breach and strike_now):
						var sabotage_multiplier := 1.35 if str(enemy.get("role", "")) == "SABOTEUR" else (1.25 if str(enemy.get("role", "")) == "JAMMER" else 1.0)
						var remaining := GameState.damage_goliath_installation(target_name, int(roundi(float(enemy["damage"]) * squad_damage_multiplier * 2.0 * sabotage_multiplier)))
						notice = "SQUAD BREACH // %s // SYSTEM INTEGRITY %d%%" % [target_name.to_upper(), remaining] if coordinated_breach else "%s UNDER ATTACK // SYSTEM INTEGRITY %d%%" % [target_name.to_upper(), remaining]
						timer = 1.0
						if remaining <= 0:
							notice = "%s DISABLED // BOARDER ADVANCING TO CORE" % target_name.to_upper()
							enemy["target_installation"] = ""
							enemy["target_deck"] = 0
						enemy["target_x"] = SHIP_CORE_X
					elif coordinated_breach:
						timer = 0.0
					enemy["attack"] = timer
				else:
					GameState.damage_goliath_core(maxi(1, roundi(float(int(roundi(float(enemy["damage"]) * squad_damage_multiplier * 2.0))) * _core_damage_multiplier())))
					notice = "CORE IMPACT // GOLIATH HULL %d%%" % GameState.goliath_integrity
					enemies.remove_at(i)
					if GameState.goliath_integrity <= 0:
						_fail_defense("GOLIATH CORE COMPROMISED")
					continue
			else:
				enemy["x"] = move_toward(x, waypoint.x, float(enemy["speed"]) * squad_speed_multiplier * delta)
		enemies[i] = enemy
	if player_integrity <= 0:
		_fail_defense("PILOT MECH DISABLED // BOARDERS STILL ACTIVE")

func _closed_compartment_doors(deck: int) -> Array[Dictionary]:
	var closed_doors: Array[Dictionary] = []
	var deck_layout: Array[Dictionary] = []
	for compartment in GameState.goliath_compartment_layout():
		if int(compartment["deck"]) == deck:
			deck_layout.append(compartment)
	var hull_length := maxf(1.0, GameState.goliath_ship_length())
	for index in range(deck_layout.size() - 1):
		var left: Dictionary = deck_layout[index]
		var right: Dictionary = deck_layout[index + 1]
		var left_module := str(left["module"])
		var right_module := str(right["module"])
		var left_bay := int(left["bay"])
		var right_bay := int(right["bay"])
		if GameState.goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay):
			continue
		var world_x := float(left["x"]) + float(left["width"])
		var screen_x := clampf(180.0 + world_x / hull_length * 850.0, 220.0, 1050.0)
		closed_doors.append({"x":screen_x,"key":GameState.goliath_compartment_door_key(left_module, deck, left_bay, right_module, right_bay),"left_module":left_module,"left_bay":left_bay,"right_module":right_module,"right_bay":right_bay})
	return closed_doors

func _blocking_compartment_door(deck: int, from_x: float, target_x: float) -> Dictionary:
	var nearest_door: Dictionary = {}
	var nearest_distance := INF
	for door in _closed_compartment_doors(deck):
		var door_x := float(door["x"])
		var crossed := (from_x < door_x and target_x > door_x) or (from_x > door_x and target_x < door_x)
		var distance := absf(from_x - door_x)
		if crossed and distance < nearest_distance:
			nearest_distance = distance
			nearest_door = door
	return nearest_door

func _blocking_bulkhead(deck: int, from_x: float, target_x: float) -> int:
	for index in range(bulkheads.size()):
		var barrier: Dictionary = bulkheads[index]
		if int(barrier.get("deck", -1)) != deck or bool(barrier.get("open", false)) or float(barrier.get("hp", 0.0)) <= 0.0:
			continue
		var barrier_x := float(barrier.get("x", 0.0))
		if from_x > barrier_x and target_x < barrier_x:
			return index
	return -1

func _floor_y(deck: int) -> float:
	return UPPER_FLOOR_Y if deck == 1 else FLOOR_Y

func _deck_connector_screen_positions() -> Array[float]:
	var positions: Array[float] = []
	var hull_length := maxf(1.0, GameState.goliath_ship_length())
	for connector_position in GameState.goliath_deck_connector_positions():
		positions.append(clampf(180.0 + connector_position.x / hull_length * 850.0, 220.0, 1050.0))
	return positions

func _elevator_x(from_x: float = PLAYER_START_X) -> float:
	var connectors := _deck_connector_screen_positions()
	if connectors.is_empty():
		return 255.0
	var nearest := connectors[0]
	for connector_x in connectors:
		if absf(connector_x - from_x) < absf(nearest - from_x):
			nearest = connector_x
	return nearest


func _elevator_x_for_squad(from_x: float, target_x: float, squad_id: int, supplied_connectors: Array = []) -> float:
	var connectors: Array = supplied_connectors.duplicate()
	if connectors.is_empty():
		connectors = _deck_connector_screen_positions()
	if connectors.is_empty():
		return 255.0
	var nearest_index := 0
	var nearest_score := INF
	for index in range(connectors.size()):
		var connector_x := float(connectors[index])
		var score := absf(connector_x - from_x) + absf(connector_x - target_x)
		if score < nearest_score:
			nearest_score = score
			nearest_index = index
	if connectors.size() == 1 or squad_id < 0:
		return float(connectors[nearest_index])
	var flank_direction := 1.0 if posmod(squad_id, 2) == 0 else -1.0
	var preferred_index := posmod(squad_id, connectors.size())
	var preferred_x := float(connectors[preferred_index])
	var preferred_route_score := absf(preferred_x - from_x) + absf(preferred_x - target_x)
	var preferred_flank_penalty := maxf(0.0, -(preferred_x - target_x) * flank_direction) * 0.35
	# Squad-specific connector preferences distribute cross-deck traffic while
	# retaining a parity-based flank preference when the detour is reasonable.
	if preferred_route_score + preferred_flank_penalty <= nearest_score + 140.0:
		return preferred_x
	var flank_index := -1
	var flank_route_score := INF
	for index in range(connectors.size()):
		var connector_x := float(connectors[index])
		if (connector_x - target_x) * flank_direction < 0.0:
			continue
		var route_score := absf(connector_x - from_x) + absf(connector_x - target_x)
		if route_score < flank_route_score:
			flank_route_score = route_score
			flank_index = index
	if flank_index >= 0 and flank_route_score <= nearest_score + 140.0:
		return float(connectors[flank_index])
	return float(connectors[nearest_index])
func _boarder_waypoint(enemy: Dictionary) -> Vector2:
	var current_deck := int(enemy.get("deck", 0))
	var target_deck := int(enemy.get("target_deck", 0))
	if current_deck != target_deck:
		return Vector2(_elevator_x_for_squad(float(enemy.get("x", PLAYER_START_X)), float(enemy.get("target_x", SHIP_CORE_X)), int(enemy.get("squad_id", -1))), _floor_y(current_deck))
	return Vector2(float(enemy.get("target_x", SHIP_CORE_X)), _floor_y(target_deck))

func _switch_player_deck() -> void:
	if absf(player_x - _elevator_x(player_x)) > 90.0:
		notice = "ELEVATOR OUT OF REACH // MOVE TO THE DECK LIFT"
		return
	player_deck = 1 - player_deck
	notice = "PILOT MECH TRANSFERRED TO %s" % ("UPPER SERVICE DECK" if player_deck == 1 else "LOWER OPERATIONS DECK")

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

func _strike(move_slot: int = 0) -> void:
	if result != "" or player_attack_timer > 0.0 or player_pending_strike:
		return
	var moves := GameState.get_full_mech_moves()
	var pogo_slots := GameState.get_mech_pogo_moves()
	var selected_slot := clampi(move_slot, 0, moves.size() - 1)
	pending_move_name = str(moves[selected_slot])
	pending_pogo = selected_slot < pogo_slots.size() and bool(pogo_slots[selected_slot]) and GameState.move_is_pogo_eligible(pending_move_name)
	var move := GameState.move_data(pending_move_name)
	player_attack_timer = float(move["cooldown"])
	pending_strike_duration = (float(move.get("startup_frames", 1)) + (10.0 if pending_pogo else 0.0)) / 60.0
	pending_strike_timer = pending_strike_duration
	player_pending_strike = true
	notice = "%s // %s" % [pending_move_name.to_upper(), "POGO ANTICIPATION" if pending_pogo else "STARTUP"]

func _projectile_segment_hits_target(start_position: Vector2, end_position: Vector2, target_position: Vector2, horizontal_radius: float, vertical_radius: float) -> bool:
	var safe_vertical_radius := maxf(0.001, vertical_radius)
	var scale_y := horizontal_radius / safe_vertical_radius
	var scaled_start := Vector2(start_position.x, start_position.y * scale_y)
	var scaled_end := Vector2(end_position.x, end_position.y * scale_y)
	var scaled_target := Vector2(target_position.x, target_position.y * scale_y)
	var segment := scaled_end - scaled_start
	var length_squared := segment.length_squared()
	var projection := 0.0 if length_squared <= 0.0001 else clampf((scaled_target - scaled_start).dot(segment) / length_squared, 0.0, 1.0)
	return (scaled_start + segment * projection).distance_squared_to(scaled_target) <= horizontal_radius * horizontal_radius

func _update_boarding_projectiles(delta: float) -> void:
	for i in range(boarding_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = boarding_projectiles[i]
		var start_position := Vector2(float(shot.get("x", 0.0)), float(shot.get("y", _floor_y(int(shot.get("deck", 0))) - 42.0)))
		var end_position := start_position + Vector2(float(shot.get("vx", 0.0)), float(shot.get("vy", 0.0))) * delta
		shot["x"] = end_position.x
		shot["y"] = end_position.y
		shot["life"] = float(shot.get("life", 0.0)) - delta
		var shot_deck := int(shot.get("deck", 0))
		var shot_radius := float(shot.get("radius", 8.0))
		if bool(shot.get("hostile", false)):
			var player_center := Vector2(player_x, _floor_y(player_deck) - 42.0)
			if shot_deck == player_deck and player_hit_timer <= 0.0 and _projectile_segment_hits_target(start_position, end_position, player_center, shot_radius + 20.0, 34.0):
				var ranged_damage := maxi(1, roundi(float(shot.get("damage", 8.0)) * GameState.jockey_damage_multiplier() * (0.35 if guard_active else 1.0)))
				player_integrity = maxi(0, player_integrity - ranged_damage)
				GameState.set_pilot_integrity(player_integrity)
				player_hit_timer = 0.65
				notice = "MARKSMAN SHOT CONNECTED // PILOT INTEGRITY %d/100" % player_integrity
				boarding_projectiles.remove_at(i)
				if player_integrity <= 0:
					_fail_defense("PILOT MECH DISABLED // BOARDERS STILL ACTIVE")
			elif float(shot["life"]) <= 0.0 or end_position.x < 120.0 or end_position.x > 1240.0:
				boarding_projectiles.remove_at(i)
			else:
				boarding_projectiles[i] = shot
			continue
		var hit_index := -1
		var target_center_y := _floor_y(shot_deck) - 42.0
		for enemy_index in range(enemies.size()):
			if int(enemies[enemy_index].get("deck", 0)) != shot_deck:
				continue
			var enemy_center := Vector2(float(enemies[enemy_index].get("x", 0.0)), target_center_y)
			if _projectile_segment_hits_target(start_position, end_position, enemy_center, shot_radius + 18.0, 38.0):
				hit_index = enemy_index
				break
		if hit_index >= 0:
			var target: Dictionary = enemies[hit_index]
			target["hp"] = float(target.get("hp", 0.0)) - float(shot.get("damage", 0.0))
			if float(target["hp"]) <= 0.0:
				enemies.remove_at(hit_index)
			else:
				enemies[hit_index] = target
			boarding_projectiles.remove_at(i)
		elif float(shot["life"]) <= 0.0 or end_position.x < 120.0 or end_position.x > 1240.0:
			boarding_projectiles.remove_at(i)
		else:
			boarding_projectiles[i] = shot

func _update_boarding_traps(delta: float) -> void:
	for i in range(boarding_traps.size() - 1, -1, -1):
		var trap: Dictionary = boarding_traps[i]
		trap["life"] = float(trap.get("life", 0.0)) - delta
		var triggered := false
		for enemy_index in range(enemies.size() - 1, -1, -1):
			var target: Dictionary = enemies[enemy_index]
			if int(target.get("deck", 0)) != int(trap.get("deck", 0)):
				continue
			if absf(float(target.get("x", 0.0)) - float(trap.get("x", 0.0))) <= float(trap.get("radius", 40.0)):
				target["hp"] = float(target.get("hp", 0.0)) - float(trap.get("damage", 0.0))
				if float(target["hp"]) <= 0.0:
					enemies.remove_at(enemy_index)
				else:
					enemies[enemy_index] = target
				triggered = true
				break
		if triggered or float(trap["life"]) <= 0.0:
			boarding_traps.remove_at(i)
		else:
			boarding_traps[i] = trap

func _resolve_boarding_strike(move_name: String, pogo: bool) -> void:
	var move := GameState.move_data(move_name)
	var damage := float(move["damage"]) * float(GameState.mech.get("arm_power", 1.0)) * _defense_strike_damage() * (1.5 if pogo else 1.0)
	var kind := str(move.get("kind", "MELEE"))
	var hitbox_profile := _boarding_move_hitbox(move)
	var move_offset: Vector2 = hitbox_profile.get("offset", Vector2(float(move.get("reach", 80.0)) * 0.55, -8.0))
	player_active_hitbox_width = float(hitbox_profile.get("width", float(move.get("reach", 80.0)) * 1.2))
	player_active_hitbox_height = float(hitbox_profile.get("height", 68.0))
	player_active_hitbox_offset = move_offset.x
	player_active_hitbox_vertical_offset = move_offset.y
	player_active_hitbox_timer = maxf(1.0 / 60.0, float(move.get("active_frames", 4)) / 60.0) if kind in ["MELEE", "DASH"] else 0.0
	if kind == "PROJECTILE" or kind == "BARRAGE":
		var spreads: Array = [-1.0, 0.0, 1.0] if kind == "BARRAGE" else [0.0]
		for spread in spreads:
			boarding_projectiles.append({"x":player_x + player_facing * 38.0,"y":_floor_y(player_deck) - 42.0 + spread * 12.0,"vx":player_facing * float(move.get("projectile_speed", 480.0)),"vy":spread * 110.0,"radius":float(move.get("projectile_radius", 10.0)),"damage":damage,"life":3.0,"deck":player_deck})
		notice = "%s // PROJECTILE RELEASED" % move_name.to_upper()
		return
	if kind == "TRAP":
		boarding_traps.append({"x":player_x + player_facing * float(hitbox_profile.get("reach", move.get("reach", 80.0))) * 0.7,"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8)),"damage":damage,"deck":player_deck})
		notice = "%s // DECK FIELD DEPLOYED" % move_name.to_upper()
		return
	if kind == "COUNTER":
		player_counter_timer = 0.42
		player_counter_damage = damage
		notice = "%s // COUNTER WINDOW ACTIVE" % move_name.to_upper()
		return
	if kind == "DASH":
		var movement: Vector2 = move.get("movement", Vector2(90.0, 0.0))
		player_x = clampf(player_x + player_facing * movement.x * float(hitbox_profile.get("reach_scale", 1.0)), 155.0, 1125.0)
	if kind == "PULL":
		var pulled := false
		for enemy_index in range(enemies.size() - 1, -1, -1):
			var target: Dictionary = enemies[enemy_index]
			if int(target.get("deck", 0)) != player_deck:
				continue
			var distance := absf(float(target.get("x", 0.0)) - player_x)
			if distance <= float(hitbox_profile.get("reach", move.get("reach", 100.0))) + 35.0:
				target["hp"] = float(target.get("hp", 0.0)) - damage
				target["x"] = move_toward(float(target.get("x", 0.0)), player_x + player_facing * 42.0, 120.0)
				if float(target["hp"]) <= 0.0:
					enemies.remove_at(enemy_index)
				else:
					enemies[enemy_index] = target
				pulled = true
		if pulled:
			notice = "%s // HOSTILE FORMATION PULLED" % move_name.to_upper()
			return
	var target_index := -1
	var nearest := INF
	for i in range(enemies.size()):
		if not _boarding_attack_hits_enemy(enemies[i]):
			continue
		var distance := absf(float(enemies[i].get("x", 0.0)) - player_x)
		if distance < nearest:
			nearest = distance
			target_index = i
	if target_index < 0:
		for barrier_index in range(bulkheads.size()):
			var barrier: Dictionary = bulkheads[barrier_index]
			if not _boarding_attack_hits_bulkhead(barrier):
				continue
			barrier["hp"] = maxf(0.0, float(barrier.get("hp", 0.0)) - damage)
			if float(barrier["hp"]) <= 0.0:
				barrier["open"] = true
				notice = "REINFORCED BULKHEAD DESTROYED // ROUTE OPEN"
			else:
				notice = "BULKHEAD DAMAGED // %.0f%% INTEGRITY" % (float(barrier["hp"]) / float(barrier["max_hp"]) * 100.0)
			bulkheads[barrier_index] = barrier
			return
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


func _boarding_move_hitbox(move: Dictionary) -> Dictionary:
	return CombatHitbox.profile(move, GameState.mech)

func _boarding_attack_rect() -> Rect2:
	var center := Vector2(player_x + player_facing * player_active_hitbox_offset, _floor_y(player_deck) - 40.0 + player_active_hitbox_vertical_offset)
	return Rect2(center - Vector2(player_active_hitbox_width * 0.5, player_active_hitbox_height * 0.5), Vector2(player_active_hitbox_width, player_active_hitbox_height))

func _boarding_enemy_rect(enemy: Dictionary) -> Rect2:
	var floor_position := _floor_y(int(enemy.get("deck", 0)))
	return Rect2(Vector2(float(enemy.get("x", 0.0)) - 18.0, floor_position - 62.0), Vector2(36.0, 62.0))

func _boarding_attack_hits_enemy(enemy: Dictionary) -> bool:
	if int(enemy.get("deck", 0)) != player_deck:
		return false
	var relative_direction := (float(enemy.get("x", 0.0)) - player_x) * player_facing
	return relative_direction >= -12.0 and _boarding_attack_rect().intersects(_boarding_enemy_rect(enemy))

func _boarding_attack_hits_bulkhead(barrier: Dictionary) -> bool:
	if int(barrier.get("deck", -1)) != player_deck or bool(barrier.get("open", false)):
		return false
	var barrier_x := float(barrier.get("x", 0.0))
	var relative_direction := (barrier_x - player_x) * player_facing
	if relative_direction < -12.0:
		return false
	var floor_position := _floor_y(player_deck)
	var barrier_rect := Rect2(Vector2(barrier_x - 13.0, floor_position - 108.0), Vector2(26.0, 108.0))
	return _boarding_attack_rect().intersects(barrier_rect)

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
	draw_rect(Rect2(0, UPPER_FLOOR_Y, 1280, 14), Color("#36566d"))
	draw_rect(Rect2(0, FLOOR_Y, 1280, 14), Color("#36566d"))
	draw_line(Vector2(0, UPPER_FLOOR_Y), Vector2(1280, UPPER_FLOOR_Y), Color("#73d6d0"), 3.0)
	draw_line(Vector2(0, FLOOR_Y), Vector2(1280, FLOOR_Y), Color("#55d9d0"), 4.0)
	for x in range(60, 1280, 180):
		draw_rect(Rect2(x, FLOOR_Y - 40, 76, 40), Color("#254d60"))
		draw_rect(Rect2(x + 10, FLOOR_Y - 30, 56, 8), Color("#4d9a9c"))
	for deck in range(2):
		var door_floor := _floor_y(deck)
		for closed_door in _closed_compartment_doors(deck):
			var door_x := float(closed_door["x"])
			draw_rect(Rect2(door_x - 7.0, door_floor - 88.0, 14.0, 88.0), Color("#4b6074"))
			draw_rect(Rect2(door_x - 3.0, door_floor - 84.0, 6.0, 80.0), Color("#d59a5c"))
			draw_string(ThemeDB.fallback_font, Vector2(door_x - 40.0, door_floor - 98.0), "SEALED DOOR", HORIZONTAL_ALIGNMENT_LEFT, 84.0, 9, Color("#ffc66d"))
	for barrier in bulkheads:
		if bool(barrier.get("open", false)):
			continue
		var barrier_floor := _floor_y(int(barrier.get("deck", 0)))
		var barrier_x := float(barrier.get("x", 760.0))
		var barrier_ratio := clampf(float(barrier.get("hp", 0.0)) / maxf(1.0, float(barrier.get("max_hp", 120.0))), 0.0, 1.0)
		draw_rect(Rect2(barrier_x - 13.0, barrier_floor - 108.0, 26.0, 108.0), Color("#344f66"))
		draw_rect(Rect2(barrier_x - 8.0, barrier_floor - 103.0, 16.0, 98.0), Color("#6a8495").lerp(Color("#ff8069"), 1.0 - barrier_ratio))
		draw_rect(Rect2(barrier_x - 22.0, barrier_floor - 120.0, 44.0 * barrier_ratio, 5.0), Color("#71e1d8"))
		draw_string(ThemeDB.fallback_font, Vector2(barrier_x - 38.0, barrier_floor - 128.0), "BULKHEAD", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 9, Color("#c5e8f2"))
	for lift_x in _deck_connector_screen_positions():
		draw_rect(Rect2(lift_x - 32, UPPER_FLOOR_Y + 12, 64, FLOOR_Y - UPPER_FLOOR_Y - 12), Color("#18364a"))
		draw_rect(Rect2(lift_x - 24, UPPER_FLOOR_Y + 20, 48, FLOOR_Y - UPPER_FLOOR_Y - 30), Color("#2c6674"))
		draw_string(ThemeDB.fallback_font, Vector2(lift_x - 48, UPPER_FLOOR_Y - 18), "DECK LINK", HORIZONTAL_ALIGNMENT_LEFT, 110, 11, Color("#9deee4"))
	draw_rect(Rect2(45, FLOOR_Y - 250, 145, 250), Color("#31536a"))
	draw_rect(Rect2(58, FLOOR_Y - 236, 119, 222), Color("#1c3a50"))
	draw_string(ThemeDB.fallback_font, Vector2(52, FLOOR_Y - 260), "GOLIATH CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f2c66d"))
	draw_rect(Rect2(48, FLOOR_Y - 230, 138.0 * float(GameState.goliath_integrity) / 100.0, 9), Color("#57e0cf"))
	var player_floor := _floor_y(player_deck)
	draw_rect(Rect2(player_x - 20, player_floor - 75, 40, 75), Color(str(GameState.mech.get("primary", "#23d8cf"))))
	draw_rect(Rect2(player_x - 15, player_floor - 65, 30, 18), Color("#e8f4ff"))
	draw_circle(Vector2(player_x, player_floor - 85), 18, Color("#dcecff"))
	if player_jammed:
		draw_arc(Vector2(player_x, player_floor - 42.0), 38.0, 0.0, TAU, 32, Color("#65b9f2", 0.9), 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(player_x - 54.0, player_floor - 94.0), "SIGNAL JAMMED", HORIZONTAL_ALIGNMENT_LEFT, 110.0, 9, Color("#8ed3ff"))
	if player_pending_strike:
		var startup_progress := 1.0 - clampf(pending_strike_timer / maxf(0.01, pending_strike_duration), 0.0, 1.0)
		draw_arc(Vector2(player_x + player_facing * 70.0, player_floor - 40), 24.0 + startup_progress * 14.0, -1.5, 1.5, 24, Color(GameState.move_element_color(GameState.get_mech_move_elements()[0]), 0.35 + startup_progress * 0.5), 4.0)
	elif player_active_hitbox_timer > 0.0:
		var active_rect := _boarding_attack_rect()
		draw_rect(active_rect, Color("#6de4db", 0.12), true)
		draw_rect(active_rect, Color("#6de4db"), false, 2.0)
	for shot in boarding_projectiles:
		var shot_color := Color("#f28fda") if bool(shot.get("hostile", false)) else Color("#70e7f0")
		draw_circle(Vector2(float(shot.get("x", 0.0)), float(shot.get("y", _floor_y(int(shot.get("deck", 0))) - 42.0))), float(shot.get("radius", 10.0)), shot_color)
	for trap in boarding_traps:
		draw_arc(Vector2(float(trap.get("x", 0.0)), _floor_y(int(trap.get("deck", 0))) - 4.0), float(trap.get("radius", 40.0)), 0.0, TAU, 24, Color("#b98cff"), 3.0)
	for enemy in enemies:
		var ex := float(enemy["x"])
		var enemy_floor := _floor_y(int(enemy.get("deck", 0)))
		var hp_ratio := clampf(float(enemy["hp"]) / float(enemy["max_hp"]), 0.0, 1.0)
		var tint := _boarder_tint(str(enemy.get("role", "RAIDER")))
		if bool(enemy.get("coordinator", false)):
			draw_arc(Vector2(ex, enemy_floor - 34.0), 42.0, 0.0, TAU, 32, Color("#ffc66d", 0.8), 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(ex - 44.0, enemy_floor - 96.0), "SQUAD LINK", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 9, Color("#ffc66d"))
		elif str(enemy.get("role", "")) == "MEDIC":
			draw_line(Vector2(ex - 7.0, enemy_floor - 46.0), Vector2(ex + 7.0, enemy_floor - 46.0), Color("#e8fff3"), 4.0)
			draw_line(Vector2(ex, enemy_floor - 53.0), Vector2(ex, enemy_floor - 39.0), Color("#e8fff3"), 4.0)
		elif str(enemy.get("role", "")) == "JAMMER":
			draw_arc(Vector2(ex, enemy_floor - 74.0), 22.0, -0.8, 0.8, 16, Color("#65b9f2"), 2.0)
			draw_arc(Vector2(ex, enemy_floor - 74.0), 30.0, -0.8, 0.8, 16, Color("#65b9f2", 0.6), 2.0)
		elif str(enemy.get("role", "")) == "MARKSMAN":
			draw_line(Vector2(ex - 18.0, enemy_floor - 52.0), Vector2(ex + 24.0, enemy_floor - 62.0), Color("#ffe3f5"), 4.0)
			draw_circle(Vector2(ex + 24.0, enemy_floor - 62.0), 5.0, Color("#f28fda"))
		elif str(enemy.get("role", "")) == "SHIELD_BEARER":
			draw_arc(Vector2(ex, enemy_floor - 40.0), 34.0, -1.2, 1.2, 24, Color("#66d6b4", 0.85), 4.0)
			draw_arc(Vector2(ex, enemy_floor - 40.0), 43.0, -1.0, 1.0, 24, Color("#66d6b4", 0.35), 3.0)
		draw_rect(Rect2(ex - 18, enemy_floor - 62, 36, 62), tint.darkened(0.35))
		draw_rect(Rect2(ex - 13, enemy_floor - 55, 26, 50), tint)
		draw_rect(Rect2(ex - 20, enemy_floor - 72, 40.0 * hp_ratio, 5), Color("#f4f6ff"))
		draw_string(ThemeDB.fallback_font, Vector2(ex - 25, enemy_floor - 82), str(enemy["name"]), HORIZONTAL_ALIGNMENT_LEFT, 100, 10, Color.WHITE)
	draw_rect(Rect2(20, 20, 1240, 84), Color(0.02, 0.07, 0.12, 0.94))
	draw_string(ThemeDB.fallback_font, Vector2(225, 55), "GOLIATH INTERNAL DEFENSE  /  BOARDING WAVE %d OF 3" % wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#eaf5ff"))
	draw_string(ThemeDB.fallback_font, Vector2(225, 82), "PILOT %d%%   //   HULL %d%%   //   BOARDERS %d   //   DECK %d" % [player_integrity, GameState.goliath_integrity, enemies.size(), player_deck + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffc66d"))
	draw_string(ThemeDB.fallback_font, Vector2(235, 585), notice, HORIZONTAL_ALIGNMENT_LEFT, 760, 15, Color("#eaf5ff"))
	if result != "":
		draw_rect(Rect2(270, 250, 740, 170), Color(0.02, 0.05, 0.1, 0.96))
		draw_string(ThemeDB.fallback_font, Vector2(330, 325), result, HORIZONTAL_ALIGNMENT_LEFT, 650, 27, Color("#f4d58a"))
		draw_string(ThemeDB.fallback_font, Vector2(400, 370), "PRESS ENTER OR RETURN TO THE GOLIATH DECK", HORIZONTAL_ALIGNMENT_LEFT, 550, 15, Color("#d5e5f3"))
