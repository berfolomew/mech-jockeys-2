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
var touch_action_hold_time := 0.0
var touch_action_context_triggered := false
const TOUCH_CONTEXT_HOLD_SECONDS := 0.28
var touch_attack_direction := 0
var touch_crouch := false
var touch_grab := false
var touch_throw_direction := 0
var touch_vertical := 0.0
var touch_move_index := -1
var touch_origin := Vector2.ZERO
var remote_input: Dictionary = {}
var remote_loadout: Dictionary = {}
var network_snapshot_timer := 0.0
var network_client_mode := false
var network_status_label: Label
var reconnect_button: Button
var network_previous_fighters: Array = []
var network_current_fighters: Array = []
var network_previous_projectiles: Array = []
var network_current_projectiles: Array = []
var network_previous_traps: Array = []
var network_current_traps: Array = []
var network_snapshot_received_ms := 0
var network_snapshot_interval_ms := 33.0
var network_snapshot_sequence := 0
var last_received_snapshot_sequence := -1
var last_remote_input_sequence := 0
var last_remote_input_received_ms := -1000
var last_acknowledged_input_sequence := 0
var network_prediction_input_sequence := 0
var network_prediction_inputs: Array[Dictionary] = []
var network_predicted_fighter: Dictionary = {}
var network_was_connected := false
var authoritative_target_history: Array[Dictionary] = []
const NETWORK_PREDICTION_BUFFER_LIMIT := 180
const NETWORK_LAG_COMPENSATION_WINDOW_MS := 250
const NETWORK_TARGET_HISTORY_LIMIT := 36

func _ready() -> void:
	fighters = [
		_make_fighter(0, Vector2(530, 390), Color(str(GameState.mech.get("primary", "#24d5d0"))), "P1"),
		_make_fighter(1, Vector2(750, 390), Color("#ff705f"), "P2")
	]
	network_client_mode = NetworkSession.is_online and not NetworkSession.is_host
	if network_client_mode:
		remote_loadout = _build_network_input().get("loadout", {}).duplicate(true)
		_apply_remote_loadout_to_fighter()
	if not multiplayer.peer_connected.is_connected(_on_arena_peer_connected):
		multiplayer.peer_connected.connect(_on_arena_peer_connected)
	set_process(true)
	_add_game_switch_button()
	queue_redraw()

func _add_game_switch_button() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	var home_button: Button = Button.new()
	home_button.text = "COMMAND DECK"
	home_button.position = Vector2(24, 20)
	home_button.size = Vector2(170, 44)
	home_button.pressed.connect(func():
		NetworkSession.close_session()
		get_tree().change_scene_to_file("res://hub.tscn"))
	layer.add_child(home_button)
	network_status_label = Label.new()
	network_status_label.position = Vector2(24, 72)
	network_status_label.size = Vector2(620, 34)
	network_status_label.text = NetworkSession.connection_quality_text()
	network_status_label.add_theme_font_size_override("font_size", 13)
	network_status_label.add_theme_color_override("font_color", Color("#8fe4df"))
	layer.add_child(network_status_label)
	reconnect_button = Button.new()
	reconnect_button.text = "RETRY NETWORK LINK"
	reconnect_button.position = Vector2(24, 108)
	reconnect_button.size = Vector2(190, 42)
	reconnect_button.visible = false
	reconnect_button.pressed.connect(func(): NetworkSession.retry_connection())
	layer.add_child(reconnect_button)
	var move_a := Button.new()
	move_a.text = "A"
	move_a.position = Vector2(1010, 605)
	move_a.size = Vector2(100, 82)
	move_a.add_theme_font_size_override("font_size", 25)
	move_a.button_down.connect(_set_touch_attack_button.bind(0))
	move_a.button_up.connect(_clear_touch_attack_button)
	layer.add_child(move_a)
	var move_b := Button.new()
	move_b.text = "B"
	move_b.position = Vector2(1130, 605)
	move_b.size = Vector2(100, 82)
	move_b.add_theme_font_size_override("font_size", 25)
	move_b.button_down.connect(_set_touch_attack_button.bind(1))
	move_b.button_up.connect(_clear_touch_attack_button)
	layer.add_child(move_b)
	var action_hint := Label.new()
	action_hint.text = "HOLD A: GRAB / THROW     HOLD B: GUARD / DODGE"
	action_hint.position = Vector2(965, 565)
	action_hint.size = Vector2(270, 28)
	action_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_hint.add_theme_font_size_override("font_size", 11)
	action_hint.add_theme_color_override("font_color", Color("#b9d9df"))
	layer.add_child(action_hint)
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

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and touch.position.x < 500.0 and touch.position.y > 440.0:
			touch_move_index = touch.index
			touch_origin = touch.position
			touch_axis = 0.0
			touch_vertical = 0.0
		elif not touch.pressed and touch.index == touch_move_index:
			touch_move_index = -1
			touch_axis = 0.0
			touch_vertical = 0.0
			touch_jump = false
			touch_crouch = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == touch_move_index:
			var offset := drag.position - touch_origin
			touch_axis = clampf(offset.x / 82.0, -1.0, 1.0)
			touch_vertical = clampf(offset.y / 82.0, -1.0, 1.0)
			touch_jump = touch_vertical < -0.48
			touch_crouch = touch_vertical > 0.48

func _set_touch_attack_button(slot: int) -> void:
	touch_attack_button = slot
	touch_action_hold_time = 0.0
	touch_action_context_triggered = false
	touch_grab = false
	touch_shield = false

func _clear_touch_attack_button() -> void:
	touch_attack_button = -1
	touch_action_hold_time = 0.0
	touch_action_context_triggered = false
	touch_grab = false
	touch_shield = false

func _update_touch_action_context(delta: float) -> void:
	if touch_attack_button < 0 or touch_action_context_triggered:
		return
	touch_action_hold_time += delta
	if touch_action_hold_time < TOUCH_CONTEXT_HOLD_SECONDS:
		return
	touch_action_context_triggered = true
	if touch_attack_button == 0:
		touch_grab = true
	else:
		touch_shield = true
	touch_attack_button = -1

func _set_touch_attack_direction(direction: int) -> void:
	touch_attack_direction = direction

func _clear_touch_attack_direction() -> void:
	touch_attack_direction = 0

func _set_touch_crouch(enabled: bool) -> void:
	touch_crouch = enabled

func _set_touch_shield(enabled: bool) -> void:
	touch_shield = enabled

func _set_touch_grab(enabled: bool) -> void:
	touch_grab = enabled

func _open_lane_battler() -> void:
	get_tree().change_scene_to_file("res://lane_battler.tscn")

func _open_course_builder() -> void:
	get_tree().change_scene_to_file("res://course_builder.tscn")

func _open_robot_customizer() -> void:
	get_tree().change_scene_to_file("res://robot_customizer.tscn")

func _build_network_input() -> Dictionary:
	var axis := touch_axis
	if absf(axis) < 0.1:
		axis = float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
	var vertical := touch_vertical
	if absf(vertical) < 0.1:
		vertical = -1.0 if Input.is_key_pressed(KEY_UP) else (1.0 if Input.is_key_pressed(KEY_DOWN) else 0.0)
	var move_slot := 0
	var attack_button := touch_attack_button
	if attack_button < 0 and Input.is_key_pressed(KEY_H):
		attack_button = 1
	elif attack_button < 0 and Input.is_key_pressed(KEY_SLASH):
		attack_button = 0
	if attack_button >= 0:
		var base_slot := 0 if attack_button == 0 else 4
		var local_grounded := fighters.size() > 1 and bool(fighters[1].get("grounded", false))
		if touch_crouch and local_grounded:
			move_slot = 8 if attack_button == 0 else 9
		elif not local_grounded and attack_button == 0:
			move_slot = 10
			if axis > 0.35: move_slot = 11
			elif axis < -0.35: move_slot = 12
			elif vertical < -0.35: move_slot = 13
			elif vertical > 0.35: move_slot = 14
		elif vertical < -0.35: move_slot = 2 if attack_button == 0 else 6
		elif vertical > 0.35: move_slot = 3 if attack_button == 0 else 7
		elif absf(axis) > 0.35: move_slot = 1 if attack_button == 0 else 5
		else: move_slot = base_slot
	elif Input.is_key_pressed(KEY_SLASH):
		move_slot = 0 if absf(axis) <= 0.35 else 1
	var network_throw_direction := touch_throw_direction
	if touch_grab or Input.is_key_pressed(KEY_ENTER):
		if vertical < -0.35: network_throw_direction = 1
		elif vertical > 0.35: network_throw_direction = -1
		elif absf(axis) > 0.1: network_throw_direction = 2
	return {
		"axis":axis,
		"vertical":vertical,
		"left":axis < -0.1,
		"right":axis > 0.1,
		"jump":touch_jump or Input.is_key_pressed(KEY_UP),
		"attack":attack_button >= 0 or touch_attack,
		"move_slot":move_slot,
		"shield":touch_shield or Input.is_key_pressed(KEY_PERIOD),
		"grab":touch_grab or Input.is_key_pressed(KEY_ENTER),
		"crouch":touch_crouch or Input.is_key_pressed(KEY_DOWN),
		"throw_direction":network_throw_direction,
		"server_time_ms":Time.get_ticks_msec() + NetworkSession.server_clock_offset_ms if NetworkSession.latency_ms >= 0 else -1,
		"server_ping_ms":NetworkSession.last_server_ping_ms if NetworkSession.latency_ms >= 0 else -1,
		"loadout":{"moves":GameState.get_full_mech_moves(),"pogo":GameState.get_mech_pogo_moves(),"elements":GameState.get_mech_move_elements(),"stats":GameState.mech.duplicate(true),"primary":str(GameState.mech.get("primary", "#ff705f"))}
	}

func _validate_remote_input_packet(packet: Dictionary) -> Dictionary:
	var sequence_value: Variant = packet.get("sequence", 0)
	if typeof(sequence_value) != TYPE_INT:
		return {}
	var sequence := int(sequence_value)
	if sequence <= 0:
		return {}
	var axis_value: Variant = packet.get("axis", 0.0)
	var vertical_value: Variant = packet.get("vertical", 0.0)
	if typeof(axis_value) not in [TYPE_INT, TYPE_FLOAT] or typeof(vertical_value) not in [TYPE_INT, TYPE_FLOAT]:
		return {}
	var axis := float(axis_value)
	var vertical := float(vertical_value)
	if not is_finite(axis) or not is_finite(vertical):
		return {}
	var slot_value: Variant = packet.get("move_slot", 0)
	if typeof(slot_value) != TYPE_INT:
		return {}
	var slot := int(slot_value)
	if slot < 0 or slot > 18:
		return {}
	var throw_direction_value: Variant = packet.get("throw_direction", 0)
	if typeof(throw_direction_value) != TYPE_INT:
		return {}
	var throw_direction := int(throw_direction_value)
	if throw_direction < -1 or throw_direction > 2:
		return {}
	var server_time_value: Variant = packet.get("server_time_ms", -1)
	if typeof(server_time_value) != TYPE_INT:
		return {}
	var server_time_ms := int(server_time_value)
	var server_ping_value: Variant = packet.get("server_ping_ms", -1)
	if typeof(server_ping_value) != TYPE_INT:
		return {}
	var server_ping_ms := int(server_ping_value)
	var server_now_ms := Time.get_ticks_msec()
	if server_time_ms < -1 or server_ping_ms < -1 or (server_time_ms >= 0 and (server_ping_ms <= 0 or server_time_ms > server_now_ms + 100 or server_now_ms - server_time_ms > 350)):
		return {}
	for boolean_field in ["jump", "attack", "shield", "grab", "crouch"]:
		if packet.has(boolean_field) and typeof(packet[boolean_field]) != TYPE_BOOL:
			return {}
	var clean_loadout: Dictionary = {}
	var incoming_loadout: Variant = packet.get("loadout", {})
	if incoming_loadout is Dictionary:
		var incoming_stats: Variant = incoming_loadout.get("stats", {})
		if incoming_stats is Dictionary:
			var stats: Dictionary = {}
			var stat_bounds := {
				"arm_power":Vector2(0.25, 3.0),
				"arm_reach":Vector2(0.9, 1.16),
				"arm_width":Vector2(0.9, 1.18),
				"leg_stride":Vector2(0.85, 1.2),
				"leg_stance":Vector2(0.85, 1.3),
				"speed":Vector2(0.25, 3.0),
				"jump":Vector2(0.25, 3.0),
				"weight":Vector2(0.25, 3.0)
			}
			for key in stat_bounds:
				var raw_value: Variant = incoming_stats.get(key, 1.0)
				var bounds: Vector2 = stat_bounds[key]
				if typeof(raw_value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(raw_value)):
					stats[key] = clampf(float(raw_value), bounds.x, bounds.y)
				else:
					stats[key] = 1.0
			clean_loadout["stats"] = stats
		var allowed_moves: Array = GameState.move_catalog_names()
		var clean_moves: Array = GameState.get_full_mech_moves()
		var incoming_moves: Variant = incoming_loadout.get("moves", [])
		if incoming_moves is Array:
			for move_index in range(mini(incoming_moves.size(), GameState.MOVE_SLOT_NAMES.size())):
				var move_value: Variant = incoming_moves[move_index]
				if typeof(move_value) == TYPE_STRING and allowed_moves.has(str(move_value)):
					clean_moves[move_index] = str(move_value)
		clean_loadout["moves"] = clean_moves
		var clean_pogo: Array = GameState.get_mech_pogo_moves()
		var incoming_pogo: Variant = incoming_loadout.get("pogo", [])
		if incoming_pogo is Array:
			for pogo_index in range(mini(incoming_pogo.size(), GameState.MOVE_SLOT_NAMES.size())):
				if typeof(incoming_pogo[pogo_index]) == TYPE_BOOL:
					clean_pogo[pogo_index] = bool(incoming_pogo[pogo_index]) and GameState.move_is_pogo_eligible(str(clean_moves[pogo_index]))
		clean_loadout["pogo"] = clean_pogo
		var clean_elements: Array = GameState.get_mech_move_elements()
		var incoming_elements: Variant = incoming_loadout.get("elements", [])
		if incoming_elements is Array:
			for element_index in range(mini(incoming_elements.size(), GameState.MOVE_SLOT_NAMES.size())):
				var element_value: Variant = incoming_elements[element_index]
				if typeof(element_value) == TYPE_STRING and GameState.ELEMENTAL_VARIANTS.has(str(element_value)):
					clean_elements[element_index] = str(element_value)
		clean_loadout["elements"] = clean_elements
		var primary := str(incoming_loadout.get("primary", "#ff705f"))
		if primary.is_valid_html_color():
			clean_loadout["primary"] = primary
	return {
		"sequence": sequence,
		"axis": clampf(axis, -1.0, 1.0),
		"vertical": clampf(vertical, -1.0, 1.0),
		"jump": bool(packet.get("jump", false)),
		"attack": bool(packet.get("attack", false)),
		"move_slot": slot,
		"shield": bool(packet.get("shield", false)),
		"grab": bool(packet.get("grab", false)),
		"crouch": bool(packet.get("crouch", false)),
		"throw_direction": throw_direction,
		"server_time_ms": server_time_ms,
		"server_ping_ms": server_ping_ms,
		"loadout": clean_loadout
	}

@rpc("any_peer", "call_remote", "unreliable")
func _submit_remote_input(packet: Dictionary) -> void:
	if not NetworkSession.is_host or multiplayer.get_remote_sender_id() != 2:
		return
	var now_ms := Time.get_ticks_msec()
	if not _remote_input_rate_allowed(now_ms):
		return
	var validated_packet := _validate_remote_input_packet(packet)
	if validated_packet.is_empty():
		return
	var validated_server_time := int(validated_packet.get("server_time_ms", -1))
	if validated_server_time >= 0 and not NetworkSession.remote_timestamp_is_valid(2, int(validated_packet.get("server_ping_ms", -1)), validated_server_time):
		return
	var incoming_sequence := int(validated_packet["sequence"])
	if incoming_sequence <= last_remote_input_sequence:
		return
	last_remote_input_sequence = incoming_sequence
	remote_input = validated_packet
	if remote_loadout.is_empty():
		_accept_remote_loadout(validated_packet)
	_apply_remote_loadout_to_fighter()



func _bounded_remote_profile_stat(loadout: Dictionary, profile_stats: Dictionary, stat: String, fallback: float, minimum: float, maximum: float) -> float:
	var value: Variant = loadout.get(stat, profile_stats.get(stat, fallback))
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return fallback
	return clampf(float(value), minimum, maximum)

func _accept_remote_loadout(packet: Dictionary) -> bool:
	if not remote_loadout.is_empty():
		return false
	var incoming_loadout: Variant = packet.get("loadout", {})
	if typeof(incoming_loadout) != TYPE_DICTIONARY or incoming_loadout.is_empty():
		return false
	remote_loadout = incoming_loadout.duplicate(true)
	var profile_stats: Dictionary = remote_loadout.get("stats", {})
	remote_loadout["arm_power"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "arm_power", 1.0, 0.75, 2.5)
	remote_loadout["arm_reach"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "arm_reach", 1.0, 0.9, 1.16)
	remote_loadout["arm_width"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "arm_width", 1.0, 0.9, 1.18)
	remote_loadout["leg_stride"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "leg_stride", 1.0, 0.85, 1.2)
	remote_loadout["leg_stance"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "leg_stance", 1.0, 0.85, 1.3)
	remote_loadout["speed"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "speed", 1.0, 0.7, 1.4)
	remote_loadout["jump"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "jump", 1.0, 0.7, 1.4)
	remote_loadout["weight"] = _bounded_remote_profile_stat(remote_loadout, profile_stats, "weight", 1.0, 0.7, 1.6)
	_apply_remote_loadout_to_fighter()
	return true

func _apply_remote_loadout_to_fighter() -> void:
	if fighters.size() <= 1 or remote_loadout.is_empty():
		return
	var remote_fighter: Dictionary = fighters[1]
	for stat in ["arm_power", "arm_reach", "arm_width", "leg_stride", "leg_stance"]:
		remote_fighter[stat] = float(remote_loadout.get(stat, 1.0))
	remote_fighter["speed_mult"] = float(remote_loadout.get("speed", 1.0))
	remote_fighter["jump_mult"] = float(remote_loadout.get("jump", 1.0))
	remote_fighter["weight_mult"] = float(remote_loadout.get("weight", 1.0))
	remote_fighter["color"] = Color(str(remote_loadout.get("primary", "#ff705f")))
	fighters[1] = remote_fighter

func _remote_input_rate_allowed(now_ms: int) -> bool:
	if now_ms < 0 or now_ms - last_remote_input_received_ms < 8:
		return false
	last_remote_input_received_ms = now_ms
	return true

func _on_arena_peer_connected(peer_id: int) -> void:
	if not NetworkSession.is_host:
		return
	remote_input.clear()
	remote_loadout.clear()
	last_remote_input_received_ms = -1000
	last_remote_input_sequence = 0
	rpc_id(peer_id, "_receive_network_recovery_snapshot", _build_network_snapshot())

@rpc("authority", "call_remote", "reliable")
func _receive_network_recovery_snapshot(snapshot: Dictionary) -> void:
	if NetworkSession.is_host:
		return
	var sequence := int(snapshot.get("sequence", 0))
	if sequence < last_received_snapshot_sequence:
		return
	last_received_snapshot_sequence = sequence
	last_acknowledged_input_sequence = int(snapshot.get("ack_input_sequence", 0))
	network_previous_fighters = snapshot.get("fighters", []).duplicate(true)
	network_current_fighters = snapshot.get("fighters", []).duplicate(true)
	network_previous_projectiles = snapshot.get("projectiles", []).duplicate(true)
	network_current_projectiles = snapshot.get("projectiles", []).duplicate(true)
	network_previous_traps = snapshot.get("traps", []).duplicate(true)
	network_current_traps = snapshot.get("traps", []).duplicate(true)
	network_snapshot_received_ms = Time.get_ticks_msec()
	network_snapshot_interval_ms = 33.0
	_reconcile_network_prediction(network_current_fighters, last_acknowledged_input_sequence)
	_apply_network_round_state(snapshot)

func _smooth_network_snapshot_interval(previous_interval_ms: float, measured_interval_ms: float) -> float:
	var bounded_measurement := clampf(measured_interval_ms, 16.0, 80.0)
	return clampf(lerpf(previous_interval_ms, bounded_measurement, 0.22), 16.0, 100.0)

@rpc("authority", "call_remote", "unreliable")
func _receive_network_snapshot(snapshot: Dictionary) -> void:
	if NetworkSession.is_host:
		return
	var incoming_sequence := int(snapshot.get("sequence", 0))
	if incoming_sequence <= last_received_snapshot_sequence:
		return
	last_received_snapshot_sequence = incoming_sequence
	last_acknowledged_input_sequence = int(snapshot.get("ack_input_sequence", 0))
	var now_ms := Time.get_ticks_msec()
	if network_snapshot_received_ms > 0:
		network_snapshot_interval_ms = _smooth_network_snapshot_interval(network_snapshot_interval_ms, float(now_ms - network_snapshot_received_ms))
	if not network_current_fighters.is_empty():
		network_previous_fighters = network_current_fighters.duplicate(true)
		network_previous_projectiles = network_current_projectiles.duplicate(true)
		network_previous_traps = network_current_traps.duplicate(true)
	else:
		network_previous_fighters = snapshot.get("fighters", []).duplicate(true)
		network_previous_projectiles = snapshot.get("projectiles", []).duplicate(true)
		network_previous_traps = snapshot.get("traps", []).duplicate(true)
	network_current_fighters = snapshot.get("fighters", []).duplicate(true)
	network_current_projectiles = snapshot.get("projectiles", []).duplicate(true)
	network_current_traps = snapshot.get("traps", []).duplicate(true)
	network_snapshot_received_ms = now_ms
	_reconcile_network_prediction(network_current_fighters, last_acknowledged_input_sequence)
	_apply_network_round_state(snapshot)

func _apply_network_round_state(snapshot: Dictionary) -> void:
	round_over = bool(snapshot.get("round_over", false))
	winner = int(snapshot.get("winner", -1))
	player_round_wins = int(snapshot.get("player_round_wins", 0))
	rival_round_wins = int(snapshot.get("rival_round_wins", 0))
	set_over = bool(snapshot.get("set_over", false))
	bounty_round = int(snapshot.get("bounty_round", 1))
	round_transition_timer = float(snapshot.get("round_transition_timer", 0.0))
	if set_over:
		set_result_text = "BOUNTY SET WON" if rival_round_wins >= 2 else "BOUNTY SET LOST"
		if not result_recorded:
			GameState.record_bounty_set(rival_round_wins >= 2)
			result_recorded = true

func _interpolate_network_entities(previous: Array, current: Array, alpha: float) -> Array:
	var output: Array = []
	for index in range(current.size()):
		var entity: Dictionary = current[index].duplicate(true)
		if index < previous.size() and previous[index] is Dictionary:
			var prior: Dictionary = previous[index]
			var position_key := "pos" if entity.has("pos") else ("position" if entity.has("position") else "")
			if not position_key.is_empty():
				var prior_position: Vector2 = prior.get(position_key, entity.get(position_key, Vector2.ZERO))
				var current_position: Vector2 = entity.get(position_key, prior_position)
				entity[position_key] = prior_position.lerp(current_position, alpha)
		output.append(entity)
	return output

func _interpolate_network_snapshot() -> void:
	if network_current_fighters.is_empty():
		return
	var elapsed_ms := float(Time.get_ticks_msec() - network_snapshot_received_ms)
	var alpha := clampf(elapsed_ms / maxf(16.0, network_snapshot_interval_ms), 0.0, 1.0)
	fighters = _interpolate_network_entities(network_previous_fighters, network_current_fighters, alpha)
	if not network_predicted_fighter.is_empty() and fighters.size() > 1:
		fighters[1] = network_predicted_fighter.duplicate(true)
	arena_projectiles = _interpolate_network_entities(network_previous_projectiles, network_current_projectiles, alpha)
	arena_traps = _interpolate_network_entities(network_previous_traps, network_current_traps, alpha)

func _prediction_buffer_pending_after_ack(buffer: Array, acknowledged_sequence: int) -> Array[Dictionary]:
	var pending: Array[Dictionary] = []
	for entry in buffer:
		if not entry is Dictionary:
			continue
		if int(entry.get("sequence", 0)) > acknowledged_sequence:
			pending.append(entry.duplicate(true))
	return pending

func _reconcile_network_prediction(authoritative_fighters: Array, acknowledged_sequence: int) -> void:
	if not network_client_mode or authoritative_fighters.size() <= 1:
		return
	fighters = authoritative_fighters.duplicate(true)
	network_prediction_inputs = _prediction_buffer_pending_after_ack(network_prediction_inputs, acknowledged_sequence)
	for entry in network_prediction_inputs:
		var packet: Dictionary = entry.get("packet", {})
		var step_delta := clampf(float(entry.get("delta", 1.0 / 60.0)), 1.0 / 120.0, 1.0 / 20.0)
		remote_input = packet
		_update_fighter(1, step_delta)
	network_predicted_fighter = fighters[1].duplicate(true)

func _predict_network_client_step(packet: Dictionary, delta: float) -> void:
	if not network_client_mode or fighters.size() <= 1:
		return
	network_prediction_input_sequence += 1
	packet["sequence"] = network_prediction_input_sequence
	remote_input = packet.duplicate(true)
	network_prediction_inputs.append({"sequence":network_prediction_input_sequence,"packet":packet.duplicate(true),"delta":delta})
	if network_prediction_inputs.size() > NETWORK_PREDICTION_BUFFER_LIMIT:
		network_prediction_inputs.remove_at(0)
	_update_fighter(1, delta)
	network_predicted_fighter = fighters[1].duplicate(true)
	if NetworkSession.client_connected():
		rpc_id(1, "_submit_remote_input", packet)

func _build_network_snapshot() -> Dictionary:
	network_snapshot_sequence += 1
	return {"sequence":network_snapshot_sequence,"ack_input_sequence":last_remote_input_sequence,"fighters":fighters,"projectiles":arena_projectiles,"traps":arena_traps,"round_over":round_over,"winner":winner,"player_round_wins":player_round_wins,"rival_round_wins":rival_round_wins,"set_over":set_over,"bounty_round":bounty_round,"round_transition_timer":round_transition_timer}

func _broadcast_network_snapshot() -> void:
	if not NetworkSession.has_remote_peer():
		return
	network_snapshot_timer -= get_physics_process_delta_time()
	if network_snapshot_timer > 0.0:
		return
	network_snapshot_timer = 1.0 / 30.0
	rpc("_receive_network_snapshot", _build_network_snapshot())

func _make_fighter(id: int, spawn: Vector2, tint: Color, label: String) -> Dictionary:
	return {"id": id, "pos": spawn, "vel": Vector2.ZERO, "spawn": spawn, "color": tint, "label": label, "health": 100.0, "stocks": 3, "facing": 1 if id == 0 else -1, "grounded": false, "attack": 0.0, "attack_elapsed": 0.0, "attack_startup": 0.08, "attack_active": 0.06, "attack_cooldown": 0.0, "attack_fired": false, "strike_part":"ARM", "counter_timer": 0.0, "counter_damage": 18.0, "counter_knockback": 470.0, "move_slot": 0, "attack_pogo": false, "grab_timer": 0.0, "grab_cooldown": 0.0, "grab_direction": 0, "grab_move_slot": 15, "crouching": false, "guarding": false, "dodge_timer": 0.0, "dodge_cooldown": 0.0, "hitstun": 0.0, "invuln": 1.0, "air_jumps": 1, "jump_latched": false, "cpu_cooldown": 0.6, "arm_power":_fighter_equipment_stat(id, "arm_power", 1.0 + float(bounty_round - 1) * 0.12), "arm_reach":_fighter_equipment_stat(id, "arm_reach", minf(1.06, 1.0 + float(bounty_round - 1) * 0.015)), "arm_width":_fighter_equipment_stat(id, "arm_width", minf(1.08, 1.0 + float(bounty_round - 1) * 0.02)), "leg_stride":_fighter_equipment_stat(id, "leg_stride", minf(1.08, 1.0 + float(bounty_round - 1) * 0.02)), "leg_stance":_fighter_equipment_stat(id, "leg_stance", 1.0), "speed_mult":_fighter_equipment_stat(id, "speed", 1.0), "jump_mult":_fighter_equipment_stat(id, "jump", 1.0), "weight_mult":_fighter_equipment_stat(id, "weight", 1.0)}

func _fighter_equipment_stat(fighter_id: int, stat: String, default_value: float) -> float:
	if fighter_id == 0:
		return float(GameState.mech.get(stat, default_value))
	if not remote_loadout.is_empty():
		return float(remote_loadout.get(stat, default_value))
	return default_value

func _physics_process(delta: float) -> void:
	_update_touch_action_context(delta)
	if network_status_label != null:
		network_status_label.text = NetworkSession.connection_quality_text()
	if reconnect_button != null:
		reconnect_button.visible = network_client_mode and not NetworkSession.client_connected() and not NetworkSession.last_address.is_empty()
	if network_client_mode:
		var link_active := NetworkSession.client_connected()
		if link_active and not network_was_connected:
			network_prediction_input_sequence = 0
			network_prediction_inputs.clear()
			network_predicted_fighter.clear()
			network_previous_fighters.clear()
			network_current_fighters.clear()
			network_previous_projectiles.clear()
			network_current_projectiles.clear()
			network_previous_traps.clear()
			network_current_traps.clear()
			network_snapshot_received_ms = 0
			last_received_snapshot_sequence = -1
			last_acknowledged_input_sequence = 0
		network_was_connected = link_active
		if link_active:
			var input_packet := _build_network_input()
			_predict_network_client_step(input_packet, delta)
		_interpolate_network_snapshot()
		if set_over and (Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R)):
			NetworkSession.close_session()
			get_tree().change_scene_to_file("res://hub.tscn")
		queue_redraw()
		return
	if set_over:
		_broadcast_network_snapshot()
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			NetworkSession.close_session()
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
		_broadcast_network_snapshot()
		queue_redraw()
		return
	for i in range(fighters.size()):
		_update_fighter(i, delta)
	if NetworkSession.has_remote_peer():
		_record_authoritative_target_state()
	_resolve_attacks()
	_update_arena_projectiles(delta)
	_update_arena_traps(delta)
	_check_ringouts()
	_broadcast_network_snapshot()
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
	var remote_controlled := i == 1 and (NetworkSession.has_remote_peer() or network_client_mode)
	var remote_axis := float(remote_input.get("axis", 0.0)) if remote_controlled else 0.0
	var remote_vertical := float(remote_input.get("vertical", 0.0)) if remote_controlled else 0.0
	var left: bool = (Input.is_key_pressed(KEY_A) or touch_axis < 0.0) if i == 0 else (remote_axis < -0.1 if remote_controlled else Input.is_key_pressed(KEY_LEFT))
	var right: bool = (Input.is_key_pressed(KEY_D) or touch_axis > 0.0) if i == 0 else (remote_axis > 0.1 if remote_controlled else Input.is_key_pressed(KEY_RIGHT))
	var jump: bool = (Input.is_key_pressed(KEY_W) or touch_jump) if i == 0 else (bool(remote_input.get("jump", false)) if remote_controlled else Input.is_key_pressed(KEY_UP))
	var jump_pressed := jump and not bool(f.get("jump_latched", false))
	f["jump_latched"] = jump
	var attack: bool = (Input.is_key_pressed(KEY_F) or Input.is_key_pressed(KEY_H) or Input.is_key_pressed(KEY_T) or Input.is_key_pressed(KEY_V) or touch_attack_button >= 0 or touch_attack) if i == 0 else (bool(remote_input.get("attack", false)) if remote_controlled else Input.is_key_pressed(KEY_SLASH))
	var move_slot := int(remote_input.get("move_slot", 0)) if remote_controlled else 0
	if i == 0:
		if touch_attack_button >= 0:
			var base_slot := 0 if touch_attack_button == 0 else 4
			if touch_crouch and f["grounded"]:
				move_slot = 8 if touch_attack_button == 0 else 9
			elif not f["grounded"] and touch_attack_button == 0:
				move_slot = 10
				if touch_axis > 0.35: move_slot = 11
				elif touch_axis < -0.35: move_slot = 12
				elif touch_vertical < -0.35: move_slot = 13
				elif touch_vertical > 0.35: move_slot = 14
			elif f["grounded"] and touch_vertical < -0.35:
				move_slot = 2 if touch_attack_button == 0 else 6
			elif f["grounded"] and touch_vertical > 0.35:
				move_slot = 3 if touch_attack_button == 0 else 7
			elif absf(touch_axis) > 0.35:
				move_slot = 1 if touch_attack_button == 0 else 5
			else:
				move_slot = base_slot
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
	var axis: float = remote_axis if remote_controlled else float(right) - float(left)
	var shield: bool = (Input.is_key_pressed(KEY_G) or touch_shield) if i == 0 else (bool(remote_input.get("shield", false)) if remote_controlled else Input.is_key_pressed(KEY_PERIOD))
	var grab: bool = (Input.is_key_pressed(KEY_R) or touch_grab) if i == 0 else (bool(remote_input.get("grab", false)) if remote_controlled else Input.is_key_pressed(KEY_ENTER))
	var throw_direction := touch_throw_direction if i == 0 else (int(remote_input.get("throw_direction", 0)) if remote_controlled else (1 if Input.is_key_pressed(KEY_UP) and grab else (-1 if Input.is_key_pressed(KEY_DOWN) and grab else (2 if (Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)) and grab else 0))))
	if grab and i == 0:
		if Input.is_key_pressed(KEY_W) or touch_vertical < -0.35: throw_direction = 1
		elif Input.is_key_pressed(KEY_S) or touch_vertical > 0.35: throw_direction = -1
		elif axis != 0.0: throw_direction = 2
		jump = false
	elif grab and i == 1:
		jump = false
	var crouch_input: bool = (Input.is_key_pressed(KEY_S) or touch_crouch) if i == 0 else (bool(remote_input.get("crouch", false)) if remote_controlled else Input.is_key_pressed(KEY_DOWN))
	f["crouching"] = crouch_input and bool(f["grounded"]) and not grab
	if float(f["attack"]) > 0.0:
		f["attack"] = maxf(0.0, float(f["attack"]) - delta)
		f["attack_elapsed"] = float(f.get("attack_elapsed", 0.0)) + delta
	f["attack_cooldown"] = maxf(0.0, float(f["attack_cooldown"]) - delta)
	f["counter_timer"] = maxf(0.0, float(f.get("counter_timer", 0.0)) - delta)
	f["grab_timer"] = maxf(0.0, float(f["grab_timer"]) - delta)
	f["grab_cooldown"] = maxf(0.0, float(f["grab_cooldown"]) - delta)
	f["dodge_timer"] = maxf(0.0, float(f["dodge_timer"]) - delta)
	f["dodge_cooldown"] = maxf(0.0, float(f["dodge_cooldown"]) - delta)
	f["hitstun"] = maxf(0.0, float(f["hitstun"]) - delta)
	f["invuln"] = maxf(0.0, float(f["invuln"]) - delta)
	f["cpu_cooldown"] = maxf(0.0, float(f["cpu_cooldown"]) - delta)
	var p2_manual := remote_controlled or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SLASH) or Input.is_key_pressed(KEY_PERIOD) or Input.is_key_pressed(KEY_ENTER)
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
			var mech_speed := float(f.get("speed_mult", 1.0)) if i == 0 or remote_controlled else 1.0
			var crouch_speed := 0.3 if bool(f.get("crouching", false)) else 1.0
			v.x = move_toward(v.x, axis * RUN_SPEED * mech_speed * crouch_speed * (1.0 + float(bounty_round - 1) * 0.08 if i == 1 else 1.0), 2200.0 * delta)
			f["facing"] = int(signf(axis))
		else:
			v.x = move_toward(v.x, 0.0, (1800.0 if f["grounded"] else 350.0) * delta)
		if jump_pressed and f["grounded"]:
			v.y = JUMP_SPEED * (float(f.get("jump_mult", 1.0)) if i == 0 or remote_controlled else 1.0 + float(bounty_round - 1) * 0.07)
			f["grounded"] = false
			f["air_jumps"] = 1
		elif jump_pressed and (i == 0 or remote_controlled) and int(f["air_jumps"]) > 0 and v.y > -100.0:
			v.y = JUMP_SPEED * 0.86 * float(f.get("jump_mult", 1.0))
			f["air_jumps"] = 0
		if attack and float(f["attack_cooldown"]) <= 0.0:
			f["move_slot"] = move_slot
			var selected_name := "Driving Palm"
			var pogo_enabled := false
			if i == 0:
				selected_name = GameState.get_full_mech_moves()[move_slot]
				pogo_enabled = GameState.get_mech_pogo_moves()[move_slot]
			elif remote_controlled:
				var remote_moves: Array = remote_loadout.get("moves", [])
				var remote_pogo: Array = remote_loadout.get("pogo", [])
				if move_slot < remote_moves.size():
					selected_name = str(remote_moves[move_slot])
				if move_slot < remote_pogo.size():
					pogo_enabled = bool(remote_pogo[move_slot])
			var move_profile := GameState.move_data(selected_name)
			var pogo_delay := 10.0 / 60.0 if pogo_enabled else 0.0
			f["attack_pogo"] = pogo_enabled
			f["attack_elapsed"] = 0.0
			f["attack_startup"] = float(move_profile["startup_frames"]) / 60.0 + pogo_delay
			f["attack_active"] = float(move_profile["active_frames"]) / 60.0
			f["attack"] = float(move_profile["cooldown_frames"]) / 60.0 + pogo_delay
			f["attack_fired"] = false
			f["attack_server_time_ms"] = int(remote_input.get("server_time_ms", -1)) if i == 1 and remote_controlled else Time.get_ticks_msec()
			f["strike_part"] = str(move_profile.get("strike_part", "ARM"))
			f["attack_cooldown"] = float(move_profile["cooldown"]) + pogo_delay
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

func _apply_arena_hit(target_index: int, damage: float, knockback: float, source_facing: float, source_index: int, guardable: bool = true, historical_guarding: bool = false, use_historical_guarding: bool = false) -> void:
	var target: Dictionary = fighters[target_index]
	var target_guarding := historical_guarding if use_historical_guarding else bool(target.get("guarding", false))
	var guard_factor := 0.22 if guardable and target_guarding else 1.0
	var knockback_factor := 0.28 if guardable and target_guarding else 1.0
	var weight_factor := float(target.get("weight_mult", 1.0))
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
	var element := "Neutral"
	if owner == 0:
		element = GameState.get_mech_move_elements()[slot]
	elif NetworkSession.has_remote_peer():
		var remote_elements: Array = remote_loadout.get("elements", [])
		if slot < remote_elements.size():
			element = str(remote_elements[slot])
	var arm_power := _fighter_arm_power(owner, source)
	var pogo_bonus := 1.5 if bool(source.get("attack_pogo", false)) else 1.0
	var speed := float(move.get("projectile_speed", 480.0))
	var direction := float(source["facing"])
	var color := GameState.move_element_color(element) if owner == 0 else Color("#ff8b72")
	arena_projectiles.append({"owner":owner,"x":float(source["pos"].x) + direction * 38.0,"y":float(source["pos"].y) - 18.0 + spread * 14.0,"vx":direction * speed,"vy":spread * 120.0,"radius":float(move.get("projectile_radius", 10.0)),"damage":float(move["damage"]) * arm_power * pogo_bonus,"knockback":float(move["knockback"]),"color":color,"life":3.0,"move_name":move_name})

func _spawn_move_trap(owner: int, source: Dictionary, move: Dictionary, move_name: String) -> void:
	var direction := float(source["facing"])
	var slot := int(source.get("move_slot", 0))
	var element := "Neutral"
	if owner == 0:
		element = GameState.get_mech_move_elements()[slot]
	elif NetworkSession.has_remote_peer():
		var remote_elements: Array = remote_loadout.get("elements", [])
		if slot < remote_elements.size():
			element = str(remote_elements[slot])
	var arm_power := _fighter_arm_power(owner, source)
	var pogo_bonus := 1.5 if bool(source.get("attack_pogo", false)) else 1.0
	arena_traps.append({"owner":owner,"x":float(source["pos"].x) + direction * float(move["reach"]) * 0.7,"y":float(source["pos"].y),"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8)),"damage":float(move["damage"]) * arm_power * pogo_bonus,"knockback":float(move["knockback"]),"color":GameState.move_element_color(element) if owner == 0 else Color("#ff8b72"),"move_name":move_name})

func _fighter_arm_power(fighter_index: int, fighter: Dictionary) -> float:
	if fighter_index == 1 and remote_loadout.is_empty():
		return 1.0 + float(bounty_round - 1) * 0.12
	return float(fighter.get("arm_power", 1.0))

func _arena_attack_is_active(fighter: Dictionary) -> bool:
	if float(fighter.get("attack", 0.0)) <= 0.0:
		return false
	var elapsed := float(fighter.get("attack_elapsed", 0.0))
	var active_start := float(fighter.get("attack_startup", 0.08))
	var active_end := active_start + float(fighter.get("attack_active", 0.06))
	return elapsed >= active_start and elapsed < active_end

func _record_authoritative_target_state() -> void:
	if fighters.is_empty():
		return
	var target: Dictionary = fighters[0]
	var target_move := _fighter_current_move_data(target)
	# Store the exact articulated collision pose at sample time. Rebuilding it
	# later from the current clock makes lag-compensated contacts disagree with
	# the pose the defender actually occupied when the attack became active.
	authoritative_target_history.append({
		"time_ms":Time.get_ticks_msec(),
		"pos":target.get("pos", Vector2.ZERO),
		"vel":target.get("vel", Vector2.ZERO),
		"facing":float(target.get("facing", 1.0)),
		"grounded":bool(target.get("grounded", false)),
		"crouching":bool(target.get("crouching", false)),
		"guarding":bool(target.get("guarding", false)),
		"strike_part":str(target.get("strike_part", "ARM")),
		"attack":float(target.get("attack", 0.0)),
		"attack_elapsed":float(target.get("attack_elapsed", 0.0)),
		"attack_startup":float(target.get("attack_startup", 0.08)),
		"attack_active":float(target.get("attack_active", 0.06)),
		"arm_reach":float(target.get("arm_reach", 1.0)),
		"arm_width":float(target.get("arm_width", 1.0)),
		"leg_stride":float(target.get("leg_stride", 1.0)),
		"leg_stance":float(target.get("leg_stance", 1.0)),
		"body_regions":_fighter_body_joint_regions(target),
		"collision_segments":_fighter_target_collision_segments(target, target_move)
	})
	while authoritative_target_history.size() > NETWORK_TARGET_HISTORY_LIMIT:
		authoritative_target_history.remove_at(0)
	var cutoff := Time.get_ticks_msec() - NETWORK_LAG_COMPENSATION_WINDOW_MS - 50
	while authoritative_target_history.size() > 1 and int(authoritative_target_history[0].get("time_ms", 0)) < cutoff:
		authoritative_target_history.remove_at(0)

func _historical_target_state(requested_time_ms: int) -> Dictionary:
	if authoritative_target_history.is_empty():
		return {}
	var now_ms := Time.get_ticks_msec()
	var bounded_time := clampi(requested_time_ms, now_ms - NETWORK_LAG_COMPENSATION_WINDOW_MS, now_ms)
	var best: Dictionary = {}
	var best_distance := 2147483647
	for sample in authoritative_target_history:
		var distance := absi(int(sample.get("time_ms", 0)) - bounded_time)
		if distance < best_distance:
			best_distance = distance
			best = sample
	return best.duplicate(true) if best_distance <= 75 else {}

func _resolve_attacks() -> void:
	for i in range(fighters.size()):
		var a: Dictionary = fighters[i]
		var j: int = 1 - i
		var b: Dictionary = fighters[j]
		var hit_target: Dictionary = b
		if i == 1 and NetworkSession.has_remote_peer():
			var attack_server_time := int(a.get("attack_server_time_ms", -1))
			if attack_server_time >= 0:
				var historical := _historical_target_state(attack_server_time + int(float(a.get("attack_startup", 0.0)) * 1000.0))
				if not historical.is_empty():
					hit_target = historical
		if float(b.get("counter_timer", 0.0)) > 0.0 and _arena_attack_is_active(a) and not bool(a.get("attack_fired", false)):
			_apply_arena_hit(i, float(b.get("counter_damage", 18.0)), float(b.get("counter_knockback", 470.0)), signf(float(a["pos"].x) - float(b["pos"].x)), j, false)
			b["counter_timer"] = 0.0
			var attacker_state: Dictionary = fighters[i]
			attacker_state["attack_fired"] = true
			fighters[i] = attacker_state
			fighters[j] = b
			continue
		if float(a["grab_timer"]) > 0.08 and float(a["grab_timer"]) < 0.16 and float(b["invuln"]) <= 0.0 and float(b["hitstun"]) <= 0.0:
			var grab_delta: Vector2 = hit_target["pos"] - a["pos"]
			if grab_delta.length() < 68.0 * clampf(float(a.get("arm_reach", 1.0)), 0.9, 1.16):
				var throw_direction := int(a.get("grab_direction", 0))
				var throw_slot := int(a.get("grab_move_slot", 15))
				var throw_move_name := GameState.get_full_mech_moves()[throw_slot] if i == 0 else "Driving Palm"
				if i == 1 and NetworkSession.has_remote_peer():
					var throw_moves: Array = remote_loadout.get("moves", [])
					if throw_slot < throw_moves.size():
						throw_move_name = str(throw_moves[throw_slot])
				var throw_move := GameState.move_data(throw_move_name)
				var throw_damage := float(throw_move["damage"]) * _fighter_arm_power(i, a)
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
		if _arena_attack_is_active(a) and not bool(a.get("attack_fired", false)) and float(b["invuln"]) <= 0.0 and float(b["hitstun"]) <= 0.0:
			var move_name := "Driving Palm"
			if i == 0:
				move_name = GameState.get_full_mech_moves()[int(a.get("move_slot", 0))]
			elif NetworkSession.has_remote_peer():
				var remote_moves: Array = remote_loadout.get("moves", [])
				if int(a.get("move_slot", 0)) < remote_moves.size():
					move_name = str(remote_moves[int(a.get("move_slot", 0))])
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
				a["counter_damage"] = float(move["damage"]) * (float(a.get("arm_power", 1.0))) * (1.5 if bool(a.get("attack_pogo", false)) else 1.0)
				a["counter_knockback"] = float(move["knockback"])
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "PULL":
				var pull_delta: Vector2 = hit_target["pos"] - a["pos"]
				if pull_delta.length() < float(move["reach"]) * clampf(float(a.get("arm_reach", 1.0)), 0.9, 1.16) + 35.0 and absf(pull_delta.y) < 110.0:
					var pull_pogo_bonus := 1.5 if bool(a.get("attack_pogo", false)) else 1.0
					_apply_arena_hit(j, float(move["damage"]) * _fighter_arm_power(i, a) * pull_pogo_bonus, float(move["knockback"]), float(a["facing"]), i, true, bool(hit_target.get("guarding", false)), i == 1 and NetworkSession.has_remote_peer())
					b = fighters[j]
					b["vel"] = Vector2(-signf(pull_delta.x) * 430.0, -170.0)
					fighters[j] = b
				a["attack_fired"] = true
				fighters[i] = a
				continue
			if kind == "DASH":
				var movement: Vector2 = move.get("movement", Vector2(90.0, 0.0))
				a["pos"] = Vector2(float(a["pos"].x) + float(a["facing"]) * movement.x, float(a["pos"].y))
				a["vel"] = Vector2(float(a["facing"]) * 620.0, float(a["vel"].y))
				a["attack_fired"] = true
				fighters[i] = a
			if _fighter_attack_hits_target(a, move, hit_target):
				var arm_power := float(a.get("arm_power", 1.0 + float(bounty_round - 1) * 0.12))
				var pogo_bonus := 1.5 if bool(a.get("attack_pogo", false)) else 1.0
				_apply_arena_hit(j, float(move["damage"]) * arm_power * pogo_bonus, float(move["knockback"]), float(a["facing"]), i, true, bool(hit_target.get("guarding", false)), i == 1 and NetworkSession.has_remote_peer())
				a["attack_fired"] = true
				fighters[i] = a

func _segment_hits_circle(segment_start: Vector2, segment_end: Vector2, circle_center: Vector2, circle_radius: float) -> bool:
	var segment := segment_end - segment_start
	var segment_length_squared := segment.length_squared()
	if segment_length_squared <= 0.0001:
		return segment_start.distance_squared_to(circle_center) <= circle_radius * circle_radius
	var projection := clampf((circle_center - segment_start).dot(segment) / segment_length_squared, 0.0, 1.0)
	var closest_point := segment_start + segment * projection
	return closest_point.distance_squared_to(circle_center) <= circle_radius * circle_radius

func _update_arena_projectiles(delta: float) -> void:
	for index in range(arena_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = arena_projectiles[index]
		var previous_position := Vector2(float(shot["x"]), float(shot["y"]))
		var next_position := previous_position + Vector2(float(shot["vx"]), float(shot["vy"])) * delta
		shot["x"] = next_position.x
		shot["y"] = next_position.y
		shot["life"] = float(shot["life"]) - delta
		var target_index := 1 - int(shot["owner"])
		var target: Dictionary = fighters[target_index]
		if _fighter_projectile_hits_target(previous_position, next_position, float(shot["radius"]), target) and float(target["invuln"]) <= 0.0:
			_apply_arena_hit(target_index, float(shot["damage"]), float(shot["knockback"]), signf(float(shot["vx"])), int(shot["owner"]))
			arena_projectiles.remove_at(index)
			continue
		if float(shot["life"]) <= 0.0 or next_position.x < 80.0 or next_position.x > 1200.0 or next_position.y < 80.0 or next_position.y > 650.0:
			arena_projectiles.remove_at(index)
			continue
		arena_projectiles[index] = shot

func _update_arena_traps(delta: float) -> void:
	for index in range(arena_traps.size() - 1, -1, -1):
		var trap: Dictionary = arena_traps[index]
		trap["life"] = float(trap["life"]) - delta
		var target_index := 1 - int(trap["owner"])
		var target: Dictionary = fighters[target_index]
		if _fighter_area_hits_target(Vector2(float(trap["x"]), float(trap["y"])), float(trap["radius"]), target) and float(target["invuln"]) <= 0.0:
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
	if NetworkSession.is_online:
		draw_string(ThemeDB.fallback_font, Vector2(820, 38), "NETWORK // %s" % NetworkSession.status_text, HORIZONTAL_ALIGNMENT_LEFT, 390, 13, Color("#7de4d8"))
	if network_client_mode and not NetworkSession.client_connected():
		draw_rect(Rect2(280, 250, 720, 180), Color(0.02, 0.06, 0.11, 0.92))
		draw_string(ThemeDB.fallback_font, Vector2(330, 330), NetworkSession.status_text, HORIZONTAL_ALIGNMENT_LEFT, 620, 24, Color("#ffc66d"))
		draw_string(ThemeDB.fallback_font, Vector2(330, 370), "PRESS R TO RETURN TO COMMAND DECK", HORIZONTAL_ALIGNMENT_LEFT, 620, 16, Color("#a8bad0"))
		return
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
	draw_string(ThemeDB.fallback_font, Vector2(34, 65), "TOUCH: LEFT JOYSTICK MOVE / UP JUMP / DOWN CROUCH  •  A / B USE CONFIGURED MOVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#a9c4e5"))
	var stick_center := touch_origin if touch_move_index >= 0 else Vector2(180, 610)
	draw_circle(stick_center, 68.0, Color(0.15, 0.27, 0.39, 0.48))
	draw_arc(stick_center, 68.0, 0.0, TAU, 40, Color("#80b8d0"), 3.0)
	draw_circle(stick_center + Vector2(touch_axis, touch_vertical) * 48.0, 25.0, Color(0.35, 0.78, 0.83, 0.72))
	var move_names := GameState.get_mech_moves()
	draw_string(ThemeDB.fallback_font, Vector2(34, 88), "A: %s   B: %s   UP A: %s   DOWN A: %s" % [move_names[0], move_names[1], move_names[2], move_names[3]], HORIZONTAL_ALIGNMENT_LEFT, 900, 13, Color("#f3c66f"))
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


func _fighter_front_arm_pose(f: Dictionary) -> Dictionary:
	var p: Vector2 = f.get("pos", Vector2.ZERO)
	var facing := -1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0
	var crouching := bool(f.get("crouching", false))
	var guarding := bool(f.get("guarding", false))
	var torso_height := 29.0 if crouching else 38.0
	var arm_reach_scale := clampf(float(f.get("arm_reach", 1.0)), 0.9, 1.16)
	var strike := 0.0
	if str(f.get("strike_part", "ARM")) == "ARM" and float(f.get("attack", 0.0)) > 0.0:
		var attack_duration := maxf(0.05, float(f.get("attack_startup", 0.08)) + float(f.get("attack_active", 0.06)))
		var attack_progress := clampf(float(f.get("attack_elapsed", 0.0)) / attack_duration, 0.0, 1.0)
		strike = sin(attack_progress * PI)
	var dodge_lean := 13.0 if float(f.get("dodge_timer", 0.0)) > 0.0 else 0.0
	var dodge_shift := Vector2(-facing * dodge_lean * 0.35, 0.0)
	var shoulder := p + dodge_shift + Vector2(facing * 11.0, -torso_height + 7.0)
	var elbow := shoulder + Vector2(facing * (13.0 + strike * 17.0) * arm_reach_scale, 9.0 - strike * 5.0)
	var wrist := elbow + Vector2(facing * (11.0 + strike * 18.0) * arm_reach_scale, 4.0 - strike * 6.0)
	if guarding:
		elbow = shoulder + Vector2(facing * 17.0, -8.0)
		wrist = elbow + Vector2(facing * 8.0, -12.0)
	return {"shoulder":shoulder,"elbow":elbow,"wrist":wrist}


func _fighter_current_move_data(f: Dictionary) -> Dictionary:
	var move_name := "Driving Palm"
	var slot := int(f.get("move_slot", 0))
	if int(f.get("id", 0)) == 0:
		var local_moves: Array = GameState.get_full_mech_moves()
		if not local_moves.is_empty():
			move_name = str(local_moves[clampi(slot, 0, local_moves.size() - 1)])
	elif NetworkSession.has_remote_peer() or network_client_mode:
		var remote_moves: Variant = remote_loadout.get("moves", [])
		if remote_moves is Array and not remote_moves.is_empty():
			move_name = str(remote_moves[clampi(slot, 0, remote_moves.size() - 1)])
	return GameState.move_data(move_name)

func _fighter_back_arm_pose(f: Dictionary) -> Dictionary:
	var p: Vector2 = f.get("pos", Vector2.ZERO)
	var facing := -1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0
	var crouching := bool(f.get("crouching", false))
	var torso_height := 29.0 if crouching else 38.0
	var arm_reach_scale := clampf(float(f.get("arm_reach", 1.0)), 0.9, 1.16)
	var arm_strike := 0.0
	if str(f.get("strike_part", "ARM")) == "ARM" and float(f.get("attack", 0.0)) > 0.0:
		var duration := maxf(0.05, float(f.get("attack_startup", 0.08)) + float(f.get("attack_active", 0.06)))
		var progress := clampf(float(f.get("attack_elapsed", 0.0)) / duration, 0.0, 1.0)
		arm_strike = sin(progress * PI)
	var dodge_lean := 13.0 if float(f.get("dodge_timer", 0.0)) > 0.0 else 0.0
	var dodge_shift := Vector2(-facing * dodge_lean * 0.35, 0.0)
	var shoulder := p + dodge_shift + Vector2(-facing * 11.0, -torso_height + 8.0)
	var elbow := shoulder + Vector2(-facing * 11.0 * arm_reach_scale, 12.0 + arm_strike * 3.0)
	var wrist := elbow + Vector2(-facing * 8.0 * arm_reach_scale, 5.0)
	return {"shoulder":shoulder,"elbow":elbow,"wrist":wrist}

func _fighter_body_joint_regions(f: Dictionary) -> Array[Dictionary]:
	var p: Vector2 = f.get("pos", Vector2.ZERO)
	var facing := -1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0
	var torso_height := 29.0 if bool(f.get("crouching", false)) else 38.0
	var dodge_lean := 13.0 if float(f.get("dodge_timer", 0.0)) > 0.0 else 0.0
	var dodge_shift := Vector2(-facing * dodge_lean * 0.35, 0.0)
	var torso_top := p + dodge_shift + Vector2(0.0, -torso_height)
	var torso_bottom := p + dodge_shift + Vector2(0.0, -7.0)
	var head_center := p + dodge_shift + Vector2(0.0, -torso_height - 15.0)
	var chest_center := (torso_top + torso_bottom) * 0.5
	var pelvis_center := torso_bottom + Vector2(0.0, 4.0)
	return [
		{"point":head_center,"radius":12.0},
		{"point":chest_center,"radius":15.0},
		{"point":pelvis_center,"radius":13.0}
	]

func _fighter_target_body_regions(target: Dictionary) -> Array:
	var regions: Variant = target.get("body_regions", [])
	if regions is Array and not regions.is_empty():
		return regions
	return _fighter_body_joint_regions(target)

func _fighter_target_segments(target: Dictionary) -> Array:
	var segments: Variant = target.get("collision_segments", [])
	if segments is Array and not segments.is_empty():
		return segments
	return _fighter_target_collision_segments(target, _fighter_current_move_data(target))

func _point_segment_distance_squared(point: Vector2, start_point: Vector2, end_point: Vector2) -> float:
	var segment := end_point - start_point
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_squared_to(start_point)
	var projection := clampf((point - start_point).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_squared_to(start_point + segment * projection)

func _segments_within_distance(a_start: Vector2, a_end: Vector2, b_start: Vector2, b_end: Vector2, distance: float) -> bool:
	var a_axis := a_end - a_start
	var b_axis := b_end - b_start
	var denominator := a_axis.cross(b_axis)
	if absf(denominator) > 0.000001:
		var offset := b_start - a_start
		var a_ratio := offset.cross(b_axis) / denominator
		var b_ratio := offset.cross(a_axis) / denominator
		if a_ratio >= 0.0 and a_ratio <= 1.0 and b_ratio >= 0.0 and b_ratio <= 1.0:
			return true
	var distance_squared := minf(
		minf(_point_segment_distance_squared(a_start, b_start, b_end), _point_segment_distance_squared(a_end, b_start, b_end)),
		minf(_point_segment_distance_squared(b_start, a_start, a_end), _point_segment_distance_squared(b_end, a_start, a_end))
	)
	return distance_squared <= distance * distance

func _fighter_projectile_hits_target(start_point: Vector2, end_point: Vector2, projectile_radius: float, target: Dictionary) -> bool:
	for region in _fighter_target_body_regions(target):
		if region is Dictionary and region.get("point") is Vector2:
			if _segment_hits_circle(start_point, end_point, region["point"], projectile_radius + float(region.get("radius", 0.0))):
				return true
	for segment in _fighter_target_segments(target):
		if not segment is Dictionary:
			continue
		if _segments_within_distance(start_point, end_point, Vector2(segment.get("start", Vector2.ZERO)), Vector2(segment.get("end", Vector2.ZERO)), projectile_radius + float(segment.get("radius", 0.0))):
			return true
	return false

func _fighter_area_hits_target(center: Vector2, area_radius: float, target: Dictionary) -> bool:
	for region in _fighter_target_body_regions(target):
		if region is Dictionary and region.get("point") is Vector2:
			var reach := area_radius + float(region.get("radius", 0.0))
			if center.distance_squared_to(region["point"]) <= reach * reach:
				return true
	for segment in _fighter_target_segments(target):
		if not segment is Dictionary:
			continue
		var reach := area_radius + float(segment.get("radius", 0.0))
		if _point_segment_distance_squared(center, Vector2(segment.get("start", Vector2.ZERO)), Vector2(segment.get("end", Vector2.ZERO))) <= reach * reach:
			return true
	return false

func _fighter_target_collision_segments(f: Dictionary, move: Dictionary) -> Array[Dictionary]:
	var arm_width_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18)
	var leg_stance_scale := clampf(float(f.get("leg_stance", 1.0)), 0.85, 1.3)
	var front_arm := _fighter_front_arm_pose(f)
	var back_arm := _fighter_back_arm_pose(f)
	var legs := _fighter_leg_pose(f, move)
	var arm_radius := 5.0 * arm_width_scale
	var leg_radius := 6.0 * leg_stance_scale
	return [
		{"start":back_arm["shoulder"],"end":back_arm["elbow"],"radius":arm_radius},
		{"start":back_arm["elbow"],"end":back_arm["wrist"],"radius":arm_radius * 0.85},
		{"start":front_arm["shoulder"],"end":front_arm["elbow"],"radius":arm_radius * 1.15},
		{"start":front_arm["elbow"],"end":front_arm["wrist"],"radius":arm_radius},
		{"start":legs["rear_hip"],"end":legs["rear_knee"],"radius":leg_radius * 1.15},
		{"start":legs["rear_knee"],"end":legs["rear_foot"],"radius":leg_radius},
		{"start":legs["front_hip"],"end":legs["front_knee"],"radius":leg_radius * 1.15},
		{"start":legs["front_knee"],"end":legs["front_foot"],"radius":leg_radius}
	]

func _fighter_leg_pose(f: Dictionary, move: Dictionary = {}) -> Dictionary:
	var p: Vector2 = f.get("pos", Vector2.ZERO)
	var facing := -1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0
	var crouching := bool(f.get("crouching", false))
	var stride := clampf(float(f.get("leg_stride", 1.0)), 0.85, 1.2)
	var stance := clampf(float(f.get("leg_stance", 1.0)), 0.85, 1.3)
	var gait := sin(float(Time.get_ticks_msec()) * 0.012 * signf(float(f.get("vel", Vector2.ZERO).x)))
	var gait_amount := clampf(absf(float(f.get("vel", Vector2.ZERO).x)) / 280.0, 0.0, 1.0) * 8.0 * stride if bool(f.get("grounded", false)) else 0.0
	var front_hip := p + Vector2(facing * 8.0 * stance, -8.0)
	var rear_hip := p + Vector2(-facing * 8.0 * stance, -8.0)
	var front_knee := p + Vector2(facing * (13.0 * stance + gait * gait_amount), 15.0 if crouching else 10.0)
	var rear_knee := p + Vector2(-facing * 13.0 * stance - gait * gait_amount, 15.0 if crouching else 10.0)
	var front_foot := front_knee + Vector2(facing * (5.0 + gait * gait_amount * 0.55), 17.0)
	var rear_foot := rear_knee + Vector2(-facing * 5.0 - gait * gait_amount * 0.55, 17.0)
	if str(f.get("strike_part", move.get("strike_part", "ARM"))) == "LEG" and float(f.get("attack", 0.0)) > 0.0:
		var duration := maxf(0.05, float(f.get("attack_startup", 0.08)) + float(f.get("attack_active", 0.06)))
		var progress := clampf(float(f.get("attack_elapsed", 0.0)) / duration, 0.0, 1.0)
		var extension := sin(progress * PI)
		var hitbox: Dictionary = move.get("hitbox", {})
		var offset: Vector2 = hitbox.get("offset", Vector2.ZERO)
		var low_strike := float(offset.y) > 0.0
		front_knee += Vector2(facing * 18.0 * extension, (-10.0 if not low_strike else 4.0) * extension)
		front_foot += Vector2(facing * 36.0 * extension, (-22.0 if not low_strike else 5.0) * extension)
	return {"front_hip":front_hip,"front_knee":front_knee,"front_foot":front_foot,"rear_hip":rear_hip,"rear_knee":rear_knee,"rear_foot":rear_foot}

func _fighter_attack_hitbox_basis(f: Dictionary, move: Dictionary) -> Dictionary:
	var strike_part := str(move.get("strike_part", "ARM"))
	var start_point := Vector2.ZERO
	var end_point := Vector2.ZERO
	if strike_part == "LEG":
		var leg_pose := _fighter_leg_pose(f, move)
		start_point = leg_pose.get("front_knee", Vector2.ZERO)
		end_point = leg_pose.get("front_foot", Vector2.ZERO)
	else:
		var arm_pose := _fighter_front_arm_pose(f)
		start_point = arm_pose.get("elbow", Vector2.ZERO)
		end_point = arm_pose.get("wrist", Vector2.ZERO)
	var axis := (end_point - start_point).normalized()
	if axis.length_squared() < 0.001:
		axis = Vector2(-1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0, 0.0)
	return {"center":_fighter_attack_hitbox_center(f, move),"axis":axis,"normal":Vector2(-axis.y, axis.x),"start":start_point,"end":end_point}

func _fighter_attack_hits_target(f: Dictionary, move: Dictionary, target: Dictionary) -> bool:
	var hitbox: Dictionary = move.get("hitbox", {})
	if hitbox.is_empty() or not target.has("pos") or typeof(target.get("pos")) != TYPE_VECTOR2:
		return false
	var basis := _fighter_attack_hitbox_basis(f, move)
	var axis: Vector2 = basis["axis"]
	var normal: Vector2 = basis["normal"]
	var strike_part := str(move.get("strike_part", "ARM"))
	var width_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18) if strike_part == "ARM" else clampf(float(f.get("leg_stride", 1.0)), 0.85, 1.2)
	var height_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18) if strike_part == "ARM" else clampf(float(f.get("leg_stance", 1.0)), 0.85, 1.3)
	var half_along := maxf(1.0, float(hitbox.get("width", 0.0)) * width_scale * 0.5)
	var half_across := maxf(1.0, float(hitbox.get("height", 0.0)) * height_scale * 0.5)
	var center: Vector2 = basis["center"]
	var target_position: Vector2 = target["pos"]
	# Prefer the exact sample-time pose during lag compensation. Local/offline
	# contacts derive the same geometry from the target's current rendered pose.
	var body_joints: Array = _fighter_target_body_regions(target)
	for joint in body_joints:
		if joint is Dictionary and joint.get("point") is Vector2:
			if _attack_box_contains_point(joint["point"], center, axis, normal, half_along, half_across, float(joint.get("radius", 0.0))):
				return true
	var target_segments: Array = _fighter_target_segments(target)
	for segment in target_segments:
		if not segment is Dictionary:
			continue
		if _segment_intersects_attack_box(Vector2(segment.get("start", Vector2.ZERO)), Vector2(segment.get("end", Vector2.ZERO)), center, axis, normal, half_along, half_across, float(segment.get("radius", 7.0))):
			return true
	return false

func _attack_box_contains_point(point: Vector2, center: Vector2, axis: Vector2, normal: Vector2, half_along: float, half_across: float, radius: float = 0.0) -> bool:
	var relative := point - center
	return absf(relative.dot(axis)) <= half_along + radius and absf(relative.dot(normal)) <= half_across + radius

func _segment_intersects_attack_box(start_point: Vector2, end_point: Vector2, center: Vector2, axis: Vector2, normal: Vector2, half_along: float, half_across: float, padding: float = 0.0) -> bool:
	var start_delta := start_point - center
	var end_delta := end_point - center
	var local_start := Vector2(start_delta.dot(axis), start_delta.dot(normal))
	var local_end := Vector2(end_delta.dot(axis), end_delta.dot(normal))
	var half_x := half_along + padding
	var half_y := half_across + padding
	var delta := local_end - local_start
	var p_values: Array[float] = [-delta.x, delta.x, -delta.y, delta.y]
	var q_values: Array[float] = [local_start.x + half_x, half_x - local_start.x, local_start.y + half_y, half_y - local_start.y]
	var minimum_t := 0.0
	var maximum_t := 1.0
	for index in range(4):
		var p_value := p_values[index]
		var q_value := q_values[index]
		if absf(p_value) < 0.000001:
			if q_value < 0.0:
				return false
			continue
		var ratio := q_value / p_value
		if p_value < 0.0:
			minimum_t = maxf(minimum_t, ratio)
		else:
			maximum_t = minf(maximum_t, ratio)
		if minimum_t > maximum_t:
			return false
	return true

func _fighter_attack_hitbox_center(f: Dictionary, move: Dictionary) -> Vector2:
	var facing := -1.0 if float(f.get("facing", 1.0)) < 0.0 else 1.0
	var hitbox: Dictionary = move.get("hitbox", {})
	var offset: Vector2 = hitbox.get("offset", Vector2.ZERO)
	if str(move.get("strike_part", "ARM")) == "LEG":
		var leg_pose := _fighter_leg_pose(f, move)
		var foot: Vector2 = leg_pose.get("front_foot", Vector2.ZERO)
		return foot + Vector2(facing * (offset.x - 16.0), offset.y - 5.0)
	var pose := _fighter_front_arm_pose(f)
	var wrist: Vector2 = pose.get("wrist", Vector2.ZERO)
	var arm_reach_scale := clampf(float(f.get("arm_reach", 1.0)), 0.9, 1.16)
	# Move hitboxes stay attached to the animated wrist rather than a fixed torso point.
	return wrist + Vector2(facing * (offset.x - 42.0 * arm_reach_scale), offset.y + 18.0)

func _draw_fighter(f: Dictionary) -> void:
	var p: Vector2 = f["pos"]
	var tint: Color = f["color"]
	var accent: Color = Color(str(GameState.mech.get("accent", "#f3c956"))) if int(f["id"]) == 0 else tint.lightened(0.42)
	var facing: int = int(f["facing"])
	var invuln: bool = float(f["invuln"]) > 0.0 and int(Time.get_ticks_msec() / 90.0) % 2 == 0
	if invuln:
		tint = Color.WHITE
	var crouching := bool(f.get("crouching", false))
	var guarding := bool(f.get("guarding", false))
	var torso_height := 29.0 if crouching else 38.0
	var torso_top := p + Vector2(0, -torso_height)
	var torso_bottom := p + Vector2(0, -7)
	var head_center := p + Vector2(0, -torso_height - 15.0)
	var gait := sin(float(Time.get_ticks_msec()) * 0.012 * signf(float(f.get("vel", Vector2.ZERO).x)))
	var arm_reach_scale := clampf(float(f.get("arm_reach", 1.0)), 0.9, 1.16)
	var arm_width_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18)
	var leg_stride_scale := clampf(float(f.get("leg_stride", 1.0)), 0.85, 1.2)
	var leg_stance_scale := clampf(float(f.get("leg_stance", 1.0)), 0.85, 1.3)
	var gait_amount := clampf(absf(float(f.get("vel", Vector2.ZERO).x)) / 280.0, 0.0, 1.0) * 8.0 * leg_stride_scale if bool(f.get("grounded", false)) else 0.0
	var strike := 0.0
	if str(f.get("strike_part", "ARM")) == "ARM" and float(f.get("attack", 0.0)) > 0.0:
		var attack_duration := maxf(0.05, float(f.get("attack_startup", 0.08)) + float(f.get("attack_active", 0.06)))
		var attack_progress := clampf(float(f.get("attack_elapsed", 0.0)) / attack_duration, 0.0, 1.0)
		strike = sin(attack_progress * PI)
	var dodge_lean := 13.0 if float(f.get("dodge_timer", 0.0)) > 0.0 else 0.0
	var dodge_shift := Vector2(-float(facing) * dodge_lean * 0.35, 0.0)
	torso_top += dodge_shift
	torso_bottom += dodge_shift
	head_center += dodge_shift
	var chest_center := (torso_top + torso_bottom) * 0.5
	draw_line(torso_top, torso_bottom, Color("#101b32"), 30.0)
	draw_line(torso_top, torso_bottom, tint.darkened(0.18), 23.0)
	draw_rect(Rect2(chest_center + Vector2(-10, -7), Vector2(20, 15)), tint.lightened(0.12))
	draw_rect(Rect2(chest_center + Vector2(-8, -4), Vector2(16, 3)), accent)
	draw_circle(head_center, 15.0, Color("#101b32"))
	draw_circle(head_center, 12.0, tint)
	draw_line(head_center + Vector2(facing * -7, 1), head_center + Vector2(facing * 8, 1), accent, 3.0)
	var front_arm_pose := _fighter_front_arm_pose(f)
	var shoulder_front: Vector2 = front_arm_pose["shoulder"]
	var elbow_front: Vector2 = front_arm_pose["elbow"]
	var wrist_front: Vector2 = front_arm_pose["wrist"]
	var back_arm_pose := _fighter_back_arm_pose(f)
	var shoulder_back: Vector2 = back_arm_pose["shoulder"]
	var elbow_back: Vector2 = back_arm_pose["elbow"]
	var wrist_back: Vector2 = back_arm_pose["wrist"]
	_draw_mech_segment(shoulder_back, elbow_back, tint, accent, 8.0 * arm_width_scale)
	_draw_mech_segment(elbow_back, wrist_back, tint, accent, 7.0 * arm_width_scale)
	_draw_mech_segment(shoulder_front, elbow_front, tint, accent, 10.0 * arm_width_scale)
	_draw_mech_segment(elbow_front, wrist_front, tint, accent, 9.0 * arm_width_scale)
	var current_move_name := "Driving Palm"
	if int(f["id"]) == 0:
		var local_moves: Array = GameState.get_full_mech_moves()
		var local_slot := clampi(int(f.get("move_slot", 0)), 0, local_moves.size() - 1)
		current_move_name = str(local_moves[local_slot])
	elif NetworkSession.has_remote_peer() or network_client_mode:
		var remote_moves: Array = remote_loadout.get("moves", [])
		var remote_slot := clampi(int(f.get("move_slot", 0)), 0, maxi(0, remote_moves.size() - 1))
		if not remote_moves.is_empty():
			current_move_name = str(remote_moves[remote_slot])
	var attack_move: Dictionary = GameState.move_data(current_move_name)
	var leg_pose := _fighter_leg_pose(f, attack_move)
	var front_hip: Vector2 = leg_pose["front_hip"]
	var front_knee: Vector2 = leg_pose["front_knee"]
	var front_foot: Vector2 = leg_pose["front_foot"]
	var rear_hip: Vector2 = leg_pose["rear_hip"]
	var rear_knee: Vector2 = leg_pose["rear_knee"]
	var rear_foot: Vector2 = leg_pose["rear_foot"]
	_draw_mech_segment(rear_hip, rear_knee, tint, accent, 11.0)
	_draw_mech_segment(rear_knee, rear_foot, tint, accent, 9.0)
	_draw_mech_segment(front_hip, front_knee, tint, accent, 11.0)
	_draw_mech_segment(front_knee, front_foot, tint, accent, 9.0)
	draw_circle(shoulder_front, 6.0, accent)
	draw_circle(shoulder_back, 5.0, accent)
	draw_circle(front_hip, 5.0, Color("#101b32"))
	draw_circle(rear_hip, 5.0, Color("#101b32"))
	if guarding:
		draw_arc(p + Vector2(facing * 24.0, -torso_height * 0.55), 38.0, -1.8, 1.8, 24, Color("#8bd8ff"), 4.0)
	if float(f.get("grab_timer", 0.0)) > 0.0:
		var grab_slot := int(f.get("grab_move_slot", 15))
		var grab_color := GameState.move_element_color(GameState.get_mech_move_elements()[grab_slot]) if int(f["id"]) == 0 else Color("#fff1a6")
		draw_arc(p + Vector2(facing * 40.0, -8), 36.0, -1.4, 1.4, 20, grab_color, 4.0)
	if float(f["attack"]) > 0.0:
		var attack_center := _fighter_attack_hitbox_center(f, attack_move)
		var element_color := Color("#fff1a6")
		if int(f["id"]) == 0:
			var local_elements: Array = GameState.get_mech_move_elements()
			var local_element_slot := clampi(int(f.get("move_slot", 0)), 0, local_elements.size() - 1)
			element_color = GameState.move_element_color(str(local_elements[local_element_slot]))
		elif NetworkSession.has_remote_peer() or network_client_mode:
			var remote_elements: Array = remote_loadout.get("elements", [])
			var remote_element_slot := clampi(int(f.get("move_slot", 0)), 0, maxi(0, remote_elements.size() - 1))
			if not remote_elements.is_empty():
				element_color = GameState.move_element_color(str(remote_elements[remote_element_slot]))
		var attack_basis := _fighter_attack_hitbox_basis(f, attack_move)
		var attack_axis: Vector2 = attack_basis["axis"]
		var attack_normal: Vector2 = attack_basis["normal"]
		var attack_hitbox: Dictionary = attack_move.get("hitbox", {})
		var attack_strike_part := str(attack_move.get("strike_part", "ARM"))
		var attack_width_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18) if attack_strike_part == "ARM" else clampf(float(f.get("leg_stride", 1.0)), 0.85, 1.2)
		var attack_height_scale := clampf(float(f.get("arm_width", 1.0)), 0.9, 1.18) if attack_strike_part == "ARM" else clampf(float(f.get("leg_stance", 1.0)), 0.85, 1.3)
		var half_hitbox_width := float(attack_hitbox.get("width", 44.0)) * attack_width_scale * 0.5
		var half_hitbox_height := float(attack_hitbox.get("height", 36.0)) * attack_height_scale * 0.5
		var hitbox_corners := PackedVector2Array([
			attack_center - attack_axis * half_hitbox_width - attack_normal * half_hitbox_height,
			attack_center + attack_axis * half_hitbox_width - attack_normal * half_hitbox_height,
			attack_center + attack_axis * half_hitbox_width + attack_normal * half_hitbox_height,
			attack_center - attack_axis * half_hitbox_width + attack_normal * half_hitbox_height
		])
		draw_colored_polygon(hitbox_corners, Color(element_color.r, element_color.g, element_color.b, 0.18))
		var hitbox_outline := hitbox_corners.duplicate()
		hitbox_outline.append(hitbox_corners[0])
		draw_polyline(hitbox_outline, element_color, 3.0, true)
		if bool(f.get("attack_pogo", false)) and float(f["attack"]) > 0.23:
			draw_arc(attack_center, 34, -1.5, 1.5, 24, element_color, 5.0)
	draw_string(ThemeDB.fallback_font, p + Vector2(-28, -torso_height - 29.0), "%s  %.0f HP" % [f["label"], f["health"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	var bar_x: float = p.x - 28.0
	draw_rect(Rect2(bar_x, p.y - 39, 56, 5), Color(0.12, 0.15, 0.2))
	draw_rect(Rect2(bar_x, p.y - 39, clampf(float(f["health"]) / 100.0, 0.0, 1.0) * 56, 5), Color("#ff8e59"))
	draw_string(ThemeDB.fallback_font, p + Vector2(-18, 58), "◆ %d" % int(f["stocks"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#fff0b8"))

func _draw_mech_segment(start: Vector2, finish: Vector2, base_color: Color, accent_color: Color, width: float) -> void:
	draw_line(start, finish, Color("#101b32"), width + 4.0)
	draw_line(start, finish, base_color.darkened(0.22), width)
	var midpoint := (start + finish) * 0.5
	draw_circle(midpoint, width * 0.28, accent_color)
	draw_circle(finish, width * 0.42, Color("#101b32"))
	draw_circle(finish, width * 0.27, accent_color)
