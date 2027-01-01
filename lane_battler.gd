extends Node2D

class_name LaneBattler

const LANE_Y: Array[float] = [245.0, 345.0, 445.0, 545.0]
const CARD_COSTS: Array[int] = [2, 3, 4, 5]
const CARD_NAMES: Array[String] = ["SPARK SCOUT", "BULWARK", "ARC CASTER", "SIGNAL SABOTEUR"]
const MAP_CONNECTOR_PRESETS := [[405.0,790.0],[445.0,835.0],[485.0,875.0],[385.0,905.0]]
const MAP_COLUMN_PRESETS := [
	{"name":"SCRAP FIELD","lanes":["COVER","HAZARD","OPEN","BOOST"]},
	{"name":"RELAY SPINES","lanes":["BOOST","COVER","HAZARD","OPEN"]},
	{"name":"FOUNDRY RUN","lanes":["HAZARD","OPEN","COVER","BOOST"]},
	{"name":"SALVAGE CANAL","lanes":["OPEN","BOOST","COVER","HAZARD"]},
	{"name":"FURNACE CROSSING","lanes":["HAZARD","COVER","BOOST","OPEN"]},
	{"name":"CARGO CHASM","lanes":["OPEN","HAZARD","BOOST","COVER"]},
	{"name":"ION SPINES","lanes":["BOOST","OPEN","HAZARD","COVER"]},
	{"name":"RECLAIMER YARD","lanes":["COVER","BOOST","OPEN","HAZARD"]},
	{"name":"DEAD SIGNAL ARRAY","lanes":["COVER","BOOST","HAZARD","OPEN"]},
	{"name":"DRIFTING GANTRY","lanes":["HAZARD","COVER","OPEN","BOOST"]},
	{"name":"COOLANT SPILLWAY","lanes":["BOOST","HAZARD","COVER","OPEN"]},
	{"name":"REACTOR SPUR","lanes":["OPEN","COVER","BOOST","HAZARD"]},
	{"name":"FREIGHT MAZE","lanes":["COVER","GRAVITY","HAZARD","ION"]},
	{"name":"ION STORM SHELF","lanes":["HAZARD","BOOST","GRAVITY","ION"]},
	{"name":"BLACK ICE TRANSIT","lanes":["OPEN","HAZARD","COVER","GRAVITY"]},
	{"name":"RELAY DEBRIS FIELD","lanes":["BOOST","COVER","ION","GRAVITY"]},
	{"name":"REACTOR FALLOUT","lanes":["RADIATION","COVER","GRAVITY","BOOST"]},
	{"name":"MAGNETIC CROSSCURRENT","lanes":["ION","RADIATION","OPEN","HAZARD"]},
	{"name":"BROKEN RING","lanes":["RADIATION","HAZARD","ION","COVER"]},
	{"name":"SHATTERED ARRAY","lanes":["BOOST","RADIATION","GRAVITY","ION"]},
	{"name":"TIDAL GRAVITY WELL","lanes":["GRAVITY","ION","BOOST","HAZARD"]},
	{"name":"FALLEN REACTOR SPAN","lanes":["RADIATION","GRAVITY","COVER","ION"]},
	{"name":"MAG-LOCK FOUNDRY","lanes":["BOOST","ION","RADIATION","GRAVITY"]},
	{"name":"SHATTERED DOCK APPROACH","lanes":["HAZARD","RADIATION","COVER","GRAVITY"]},
	{"name":"CAPACITOR GARDEN","lanes":["OVERCHARGE","COVER","BOOST","EMP"]},
	{"name":"BLACKOUT CAUSEWAY","lanes":["EMP","HAZARD","ION","OVERCHARGE"]},
	{"name":"ARC-FED TRANSIT","lanes":["BOOST","OVERCHARGE","RADIATION","EMP"]},
	{"name":"DEAD CORE EXCHANGE","lanes":["GRAVITY","EMP","COVER","OVERCHARGE"]},
	{"name":"FIELD MEDICAL CAUSEWAY","lanes":["REPAIR","COVER","HAZARD","BOOST"]},
	{"name":"NANITE RECOVERY SPAN","lanes":["REPAIR","ION","GRAVITY","COVER"]},
	{"name":"SALVAGE TRIAGE ROUTE","lanes":["REPAIR","OVERCHARGE","EMP","HAZARD"]},
	{"name":"FORGEWARD SERVICE LINE","lanes":["REPAIR","RADIATION","BOOST","COVER"]},
	{"name":"KESTREL RELAY CROWN","lanes":["COVER","BOOST","ION","OPEN"]},
	{"name":"KESTREL SIGNAL CAUSEWAY","lanes":["BOOST","HAZARD","COVER","OPEN"]},
	{"name":"VANTA SCRAP TRENCH","lanes":["HAZARD","COVER","OPEN","BOOST"]},
	{"name":"VANTA TETHER YARD","lanes":["OPEN","GRAVITY","COVER","HAZARD"]},
	{"name":"ASHFALL SLAG APPROACH","lanes":["RADIATION","HAZARD","COVER","BOOST"]},
	{"name":"ASHFALL MAG-LOCK SPAN","lanes":["ION","BOOST","GRAVITY","COVER"]},
	{"name":"NULL MERIDIAN SHARDWAY","lanes":["EMP","GRAVITY","HAZARD","OVERCHARGE"]},
	{"name":"NULL MERIDIAN BLACK VEIL","lanes":["COVER","EMP","RADIATION","OPEN"]}
]
var energy: float = 5.0
var match_time: float = 90.0
var units: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var result_text: String = ""
var selected_card: int = 0
var notice: String = "Choose a card then a lane"
var pilot_controlled := true
var pilot_position := Vector2(430, 445)
var pilot_lane := 2
var pilot_lane_target := -1
var pilot_lane_input_latched := false
var pilot_integrity := 100
var pilot_destroyed := false
var pilot_respawn_timer := 0.0
var pilot_respawns := 0
var pilot_attack_cooldown := 0.0
var pilot_terrain_damage_timer := 0.0
var pilot_counter_timer := 0.0
var pilot_counter_damage := 0.0
var pilot_pending_strike := false
var pilot_pending_timer := 0.0
var pilot_pending_pogo := false
var pilot_move_name := "Driving Palm"
var pilot_facing := 1.0
var pilot_projectiles: Array[Dictionary] = []
var pilot_traps: Array[Dictionary] = []
var orb_timer := 2.0
var resource_orbs: Array[Vector2] = []
var touch_axis := 0.0
var touch_vertical := 0.0
var touch_move_index := -1
var touch_origin := Vector2.ZERO
var touch_attack_button := -1
var dragging_card_index := -1
var deployment_drag_origin := Vector2.ZERO
var deployment_drag_position := Vector2.ZERO
var deployment_drag_active := false
var enemy_core_destroyed := false
var initial_player_core_hp := 320.0
var enemy_final_pilot_spawned := false
var player_support_disruption_timer := 0.0
var player_support_disruption_type := ""
var enemy_support_disruption_timer := 0.0
var enemy_support_disruption_type := ""
var enemy_pilot_respawn_timer := 0.0
var enemy_pilot_respawn_pending := false
var enemy_pilot_respawns := 0
var breach_transition_pending := false
var breach_transition_timer := 0.0
var terrain_features: Array[Dictionary] = []
var battlefield_columns: Array[String] = []
var lane_connectors: Array[float] = []

func _ready() -> void:
	var shield_multiplier := 1.3 if GameState.has_goliath_installation("Shield Projector") else 1.0
	initial_player_core_hp = 320.0 * shield_multiplier
	var core_integrity := initial_player_core_hp * float(GameState.goliath_integrity) / 100.0
	pilot_integrity = GameState.pilot_integrity
	if pilot_integrity <= 0 and core_integrity > 0.0:
		pilot_integrity = 100
		GameState.set_pilot_integrity(100)
		notice = "GOLIATH CORE ONLINE // REPLACEMENT PILOT MECH DEPLOYED"
	towers = [{"x":150.0,"y":395.0,"hp":core_integrity,"team":0,"name":"CORE"},{"x":1130.0,"y":395.0,"hp":320.0,"team":1,"name":"CORE"}]
	for lane in range(4):
		towers.append({"x":330.0,"y":LANE_Y[lane],"hp":145.0,"team":0,"name":"SENTRY"})
	for lane in range(4):
		towers.append({"x":950.0,"y":LANE_Y[lane],"hp":145.0,"team":1,"name":"SENTRY"})
	units.append({"team":1,"lane":2,"x":850.0,"hp":100.0,"max_hp":100.0,"speed":54.0,"range":82.0,"damage":12.0,"cooldown":0.8,"card":2,"enemy_pilot":true,"name":"ENEMY PILOT"})
	_build_battlefield_columns()
	_add_ui()

func battlefield_column_presets() -> Array:
	return MAP_COLUMN_PRESETS.duplicate(true)

func battlefield_connector_positions() -> Array[float]:
	return lane_connectors.duplicate()

func _build_battlefield_columns() -> void:
	terrain_features.clear()
	battlefield_columns.clear()
	lane_connectors.clear()
	var connector_preset: Array = MAP_CONNECTOR_PRESETS[randi_range(0, MAP_CONNECTOR_PRESETS.size() - 1)]
	for connector_x in connector_preset:
		lane_connectors.append(float(connector_x))
	var preset_pool: Array = MAP_COLUMN_PRESETS.duplicate(true)
	preset_pool.shuffle()
	for column in range(4):
		var preset: Dictionary = preset_pool[column]
		battlefield_columns.append(str(preset["name"]))
		var lane_types: Array = preset["lanes"]
		for lane in range(4):
			var feature_type := str(lane_types[lane])
			if feature_type != "OPEN":
				terrain_features.append({"x":350.0 + float(column) * 190.0,"lane":lane,"type":feature_type,"name":str(preset["name"])})

func _terrain_at(x_position: float, lane: int) -> String:
	for feature in terrain_features:
		if int(feature["lane"]) == lane and absf(float(feature["x"]) - x_position) < 62.0:
			return str(feature["type"])
	return "OPEN"

func _terrain_damage_multiplier(x_position: float, lane: int) -> float:
	return 0.65 if _terrain_at(x_position, lane) == "COVER" else 1.0

func _terrain_speed_multiplier(terrain: String) -> float:
	match terrain:
		"BOOST": return 1.35
		"GRAVITY": return 0.65
		"EMP": return 0.78
		"OVERCHARGE": return 1.12
	return 1.0

func _terrain_energy_multiplier(terrain: String) -> float:
	if terrain == "ION": return 0.5
	if terrain == "EMP": return 0.65
	if terrain == "OVERCHARGE": return 1.45
	return 1.0

func _terrain_pilot_damage(terrain: String) -> int:
	return 4 if terrain == "RADIATION" else 0

func _terrain_pilot_repair(terrain: String) -> int:
	return 5 if terrain == "REPAIR" else 0

func _add_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	var control_button := Button.new()
	control_button.text = "PILOT: DIRECT CONTROL"
	control_button.position = Vector2(250, 20)
	control_button.size = Vector2(245, 48)
	control_button.pressed.connect(_toggle_pilot_control)
	layer.add_child(control_button)
	var joystick_hint := Label.new()
	joystick_hint.text = "PILOT JOYSTICK"
	joystick_hint.position = Vector2(30, 465)
	joystick_hint.size = Vector2(230, 24)
	joystick_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_hint.add_theme_font_size_override("font_size", 12)
	joystick_hint.add_theme_color_override("font_color", Color("#9ec6d7"))
	layer.add_child(joystick_hint)
	var action_a := Button.new()
	action_a.text = "A"
	action_a.position = Vector2(1010, 515)
	action_a.size = Vector2(92, 82)
	action_a.add_theme_font_size_override("font_size", 24)
	action_a.button_down.connect(func(): touch_attack_button = 0)
	action_a.button_up.connect(func(): touch_attack_button = -1)
	layer.add_child(action_a)
	var action_b := Button.new()
	action_b.text = "B"
	action_b.position = Vector2(1115, 515)
	action_b.size = Vector2(92, 82)
	action_b.add_theme_font_size_override("font_size", 24)
	action_b.button_down.connect(func(): touch_attack_button = 1)
	action_b.button_up.connect(func(): touch_attack_button = -1)
	layer.add_child(action_b)
	add_child(layer)
	var back: Button = Button.new()
	back.text = "← MECH JOCKEYS"
	back.position = Vector2(28, 20)
	back.size = Vector2(210, 48)
	back.pressed.connect(_return_to_arena)
	layer.add_child(back)
	for i in range(CARD_NAMES.size()):
		var card_button: Button = Button.new()
		card_button.position = Vector2(20 + i * 145, 625)
		card_button.size = Vector2(135, 68)
		card_button.text = "%s\n%d ENERGY\nDRAG TO ROAD" % [CARD_NAMES[i], CARD_COSTS[i]]
		card_button.pressed.connect(_select_card.bind(i))
		layer.add_child(card_button)
	for lane in range(4):
		var lane_button: Button = Button.new()
		lane_button.position = Vector2(610 + lane * 160, 625)
		lane_button.size = Vector2(150, 68)
		lane_button.text = "ROAD %d" % (lane + 1)
		lane_button.pressed.connect(_deploy.bind(lane))
		layer.add_child(lane_button)

func _input(event: InputEvent) -> void:
	if result_text != "":
		return
	if pilot_controlled:
		if event is InputEventScreenTouch:
			if event.pressed and event.position.x < 270.0 and event.position.y > 430.0:
				touch_move_index = event.index
				touch_origin = event.position
				touch_axis = 0.0
				touch_vertical = 0.0
			elif not event.pressed and event.index == touch_move_index:
				touch_move_index = -1
				touch_axis = 0.0
				touch_vertical = 0.0
		elif event is InputEventScreenDrag and event.index == touch_move_index:
			var offset: Vector2 = event.position - touch_origin
			touch_axis = clampf(offset.x / 88.0, -1.0, 1.0)
			touch_vertical = clampf(offset.y / 88.0, -1.0, 1.0)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_deployment_drag(event.position)
		else:
			_finish_deployment_drag(event.position)
	elif event is InputEventScreenDrag:
		_update_deployment_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_deployment_drag(event.position)
		else:
			_finish_deployment_drag(event.position)
	elif event is InputEventMouseMotion:
		_update_deployment_drag(event.position)

func _begin_deployment_drag(position: Vector2) -> void:
	if pilot_controlled:
		return
	for card_index in range(CARD_NAMES.size()):
		var card_rect := Rect2(Vector2(20.0 + float(card_index) * 145.0, 625.0), Vector2(135.0, 68.0))
		if card_rect.has_point(position):
			dragging_card_index = card_index
			deployment_drag_origin = position
			deployment_drag_position = position
			deployment_drag_active = false
			notice = "DRAG %s TO ONE OF THE FOUR ROADS" % CARD_NAMES[card_index]
			queue_redraw()
			return

func _update_deployment_drag(position: Vector2) -> void:
	if dragging_card_index < 0:
		return
	deployment_drag_position = position
	if deployment_drag_origin.distance_to(position) >= 18.0:
		deployment_drag_active = true
		notice = "DROP %s ON A ROAD TO DEPLOY" % CARD_NAMES[dragging_card_index]
	queue_redraw()

func _finish_deployment_drag(position: Vector2) -> void:
	if dragging_card_index < 0:
		return
	var card_index := dragging_card_index
	var was_dragging := deployment_drag_active
	dragging_card_index = -1
	deployment_drag_active = false
	if was_dragging:
		var lane := deployment_lane_at(position)
		if lane >= 0:
			_deploy_card(lane, card_index)
		else:
			notice = "DEPLOYMENT CANCELLED // DROP ON ONE OF THE FOUR ROADS"
	queue_redraw()

func deployment_lane_at(position: Vector2) -> int:
	if position.x < 285.0 or position.x > 980.0 or position.y < 195.0 or position.y > 595.0:
		return -1
	var nearest_lane := 0
	var nearest_distance := INF
	for lane in range(LANE_Y.size()):
		var distance := absf(position.y - LANE_Y[lane])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_lane = lane
	return nearest_lane if nearest_distance <= 52.0 else -1

func _select_card(index: int) -> void:
	selected_card = index
	notice = "%s selected — drag it onto a road or choose a road button" % CARD_NAMES[index]
	queue_redraw()

func _deploy(lane: int) -> void:
	_deploy_card(lane, selected_card)

func _deploy_card(lane: int, card_index: int) -> void:
	if pilot_controlled:
		notice = "SWITCH TO GOLIATH COMMAND BEFORE DEPLOYING SUPPORT UNITS"
		queue_redraw()
		return
	if lane < 0 or lane >= LANE_Y.size() or card_index < 0 or card_index >= CARD_NAMES.size():
		return
	var cost: int = CARD_COSTS[card_index]
	if energy < cost:
		notice = "Not enough energy yet"
		queue_redraw()
		return
	energy -= cost
	_spawn(0, lane, card_index)
	selected_card = card_index
	notice = "%s deployed on ROAD %d" % [CARD_NAMES[card_index], lane + 1]
	queue_redraw()

func _spawn(team: int, lane: int, card: int) -> void:
	var x: float = 225.0 if team == 0 else 1055.0
	var fabrication_bonus := 1.0 + float(GameState.goliath_level("fabrication") - 1) * 0.12
	if team == 0 and GameState.has_location_support("ashfall_foundry_freehold") and not _player_support_disrupted("ashfall_foundry_freehold"):
		fabrication_bonus *= 1.1
	if team == 1 and enemy_support_disruption_timer > 0.0 and enemy_support_disruption_type == "FABRICATION":
		fabrication_bonus *= 0.9
	var unit_hp := (85.0 + card * 28.0) * fabrication_bonus
	var unit_speed := 68.0 if card == 1 else 82.0
	var unit_range := 155.0 if card == 2 else 36.0
	var unit_damage := (17.0 if card == 1 else 13.0) * fabrication_bonus
	if card == 3:
		unit_hp = 76.0
		unit_speed = 112.0
		unit_range = 26.0
		unit_damage = 7.0
	if team == 1 and enemy_support_disruption_timer > 0.0:
		if enemy_support_disruption_type == "RECON":
			unit_range *= 0.8
		elif enemy_support_disruption_type == "RESOURCE":
			unit_speed *= 0.9
	units.append({"team":team,"lane":lane,"x":x,"hp":unit_hp,"speed":unit_speed,"range":unit_range,"damage":unit_damage,"cooldown":0.0,"card":card,"disrupts_support":card == 3})

func _process(delta: float) -> void:
	if breach_transition_pending:
		breach_transition_timer -= delta
		if breach_transition_timer <= 0.0:
			get_tree().change_scene_to_file("res://boarding_defense.tscn")
			return
		queue_redraw()
		return
	if result_text != "":
		queue_redraw()
		return
	player_support_disruption_timer = maxf(0.0, player_support_disruption_timer - delta)
	if player_support_disruption_timer <= 0.0:
		player_support_disruption_type = ""
	enemy_support_disruption_timer = maxf(0.0, enemy_support_disruption_timer - delta)
	if enemy_support_disruption_timer <= 0.0:
		enemy_support_disruption_type = ""
	var command_regen := 0.55 * (1.2 if GameState.has_goliath_installation("Command Uplink") else 1.0) * (1.0 + float(GameState.jockey_level("mind") - 1) * 0.02) * GameState.jockey_command_regen_multiplier()
	command_regen *= _terrain_energy_multiplier(_terrain_at(pilot_position.x, pilot_lane))
	command_regen *= GameState.goliath_compartment_role_multiplier("COMMAND") * GameState.goliath_compartment_role_multiplier("POWER")
	if player_support_disruption_timer > 0.0 and player_support_disruption_type == "COMMAND LINK":
		command_regen *= 0.8
	energy = minf(10.0, energy + delta * command_regen)
	_pilot_update(delta)
	pilot_terrain_damage_timer = maxf(0.0, pilot_terrain_damage_timer - delta)
	if not pilot_destroyed and pilot_terrain_damage_timer <= 0.0:
		var pilot_terrain := _terrain_at(pilot_position.x, pilot_lane)
		var radiation_damage := _terrain_pilot_damage(pilot_terrain)
		if radiation_damage > 0:
			_damage_player_pilot(radiation_damage)
			pilot_terrain_damage_timer = 1.0
			notice = "RADIATION FIELD // PILOT INTEGRITY %d/100" % pilot_integrity
		else:
			var repair_amount := _terrain_pilot_repair(pilot_terrain)
			if repair_amount > 0 and pilot_integrity < 100:
				pilot_integrity = mini(100, pilot_integrity + repair_amount)
				GameState.set_pilot_integrity(pilot_integrity)
				pilot_terrain_damage_timer = 1.0
				notice = "FIELD REPAIR // PILOT INTEGRITY %d/100" % pilot_integrity
	orb_timer -= delta
	if orb_timer <= 0.0:
		resource_orbs.append(Vector2(randf_range(390.0, 890.0), LANE_Y[randi_range(0, 3)] - 48.0))
		orb_timer = 4.0
	_update_orb_collection()
	if not enemy_core_destroyed:
		match_time = maxf(0.0, match_time - delta)
	if match_time <= 0.0 and not enemy_core_destroyed:
		result_text = "TIME — BLUE WINS" if towers[0]["hp"] > towers[1]["hp"] else "TIME — AMBER WINS"
	_ai_update(delta)
	_combat_update(delta)
	_update_pilot_respawn(delta)
	_update_enemy_pilot_respawn(delta)
	_update_pilot_projectiles(delta)
	_update_pilot_traps(delta)
	if towers[0]["hp"] > 0.0:
		GameState.set_goliath_integrity(roundi(float(towers[0]["hp"]) / initial_player_core_hp * 100.0))
	if towers[0]["hp"] <= 0.0:
		GameState.begin_goliath_breach()
		result_text = "AMBER TEAM WINS // GOLIATH BOARDING ALERT"
		notice = "CORE BREACH // TRANSFERRING TO INTERNAL DEFENSE"
		breach_transition_pending = true
		breach_transition_timer = 2.0
	elif towers[1]["hp"] <= 0.0 and not enemy_core_destroyed:
		enemy_core_destroyed = true
		_spawn_final_pilot()
		notice = "ENEMY GOLIATH CORE DESTROYED // ELIMINATE ITS FINAL PILOT"
	if enemy_core_destroyed and not _enemy_final_pilot_alive():
		result_text = "BLUE TEAM WINS // FINAL PILOT ELIMINATED"
	queue_redraw()

func _toggle_pilot_control() -> void:
	pilot_controlled = not pilot_controlled
	notice = "DIRECT PILOT CONTROL — collect orbs and fight" if pilot_controlled else "GOLIATH COMMAND — Pilot Mech is autonomous"
	queue_redraw()

func _pilot_update(delta: float) -> void:
	if pilot_destroyed:
		return
	pilot_attack_cooldown = maxf(0.0, pilot_attack_cooldown - delta)
	pilot_counter_timer = maxf(0.0, pilot_counter_timer - delta)
	if pilot_pending_strike:
		pilot_pending_timer -= delta
		if pilot_pending_timer <= 0.0:
			pilot_pending_strike = false
			_resolve_pilot_strike(pilot_move_name, pilot_pending_pogo)
	if pilot_controlled:
		var axis := touch_axis if touch_axis != 0.0 else Input.get_axis("ui_left", "ui_right")
		if Input.is_key_pressed(KEY_A): axis = -1.0
		elif Input.is_key_pressed(KEY_D): axis = 1.0
		if absf(axis) > 0.1:
			pilot_facing = signf(axis)
		var vertical := touch_vertical if touch_vertical != 0.0 else Input.get_axis("ui_up", "ui_down")
		if Input.is_key_pressed(KEY_W): vertical = -1.0
		elif Input.is_key_pressed(KEY_S): vertical = 1.0
		var pilot_terrain_speed := _terrain_speed_multiplier(_terrain_at(pilot_position.x, pilot_lane))
		pilot_position.x = clampf(pilot_position.x + axis * 290.0 * float(GameState.mech.get("speed", 1.0)) * pilot_terrain_speed * delta, 270.0, 1010.0)
		_update_pilot_lane(vertical, delta)
		var attack_slot := touch_attack_button * 4 if touch_attack_button >= 0 else -1
		if touch_attack_button >= 0:
			if touch_vertical < -0.35:
				attack_slot += 2
			elif touch_vertical > 0.35:
				attack_slot += 3
			elif absf(touch_axis) > 0.35:
				attack_slot += 1
		elif Input.is_key_pressed(KEY_F):
			attack_slot = 0 if not Input.is_key_pressed(KEY_D) and not Input.is_key_pressed(KEY_W) and not Input.is_key_pressed(KEY_S) else (2 if Input.is_key_pressed(KEY_W) else (3 if Input.is_key_pressed(KEY_S) else 1))
		elif Input.is_key_pressed(KEY_H):
			attack_slot = 4 if not Input.is_key_pressed(KEY_D) and not Input.is_key_pressed(KEY_W) and not Input.is_key_pressed(KEY_S) else (6 if Input.is_key_pressed(KEY_W) else (7 if Input.is_key_pressed(KEY_S) else 5))
		if attack_slot >= 0 and pilot_attack_cooldown <= 0.0:
			_pilot_strike(attack_slot)
	else:
		var target_x := 1030.0
		for unit in units:
			if int(unit["team"]) == 1:
				target_x = minf(target_x, float(unit["x"]))
		pilot_facing = signf(target_x - pilot_position.x) if absf(target_x - pilot_position.x) > 1.0 else pilot_facing
		var autopilot_terrain_speed := _terrain_speed_multiplier(_terrain_at(pilot_position.x, pilot_lane))
		pilot_position.x = move_toward(pilot_position.x, target_x - 75.0, 125.0 * autopilot_terrain_speed * delta)
		if pilot_attack_cooldown <= 0.0 and absf(target_x - pilot_position.x) < 120.0:
			_pilot_strike()

func _pilot_near_lane_connector() -> bool:
	for connector_x in lane_connectors:
		if absf(pilot_position.x - connector_x) <= 58.0:
			return true
	return false

func _update_pilot_lane(vertical: float, delta: float) -> void:
	if absf(vertical) < 0.25:
		pilot_lane_input_latched = false
	if pilot_lane_target >= 0:
		pilot_position.y = move_toward(pilot_position.y, LANE_Y[pilot_lane_target], 260.0 * delta)
		if absf(pilot_position.y - LANE_Y[pilot_lane_target]) <= 1.0:
			pilot_lane = pilot_lane_target
			pilot_lane_target = -1
	elif absf(vertical) > 0.45 and not pilot_lane_input_latched and _pilot_near_lane_connector():
		pilot_lane_input_latched = true
		var next_lane := clampi(pilot_lane + (1 if vertical > 0.0 else -1), 0, LANE_Y.size() - 1)
		if next_lane != pilot_lane:
			pilot_lane_target = next_lane
			notice = "BACK-ROAD CONNECTOR // SWITCHING TO ROAD %d" % (next_lane + 1)
	else:
		pilot_position.y = LANE_Y[pilot_lane]

func _pilot_strike(move_slot: int = 0) -> void:
	if pilot_attack_cooldown > 0.0 or pilot_pending_strike:
		return
	var moves := GameState.get_full_mech_moves()
	var pogo_moves := GameState.get_mech_pogo_moves()
	var safe_slot := clampi(move_slot, 0, moves.size() - 1)
	pilot_move_name = str(moves[safe_slot])
	pilot_pending_pogo = safe_slot < pogo_moves.size() and bool(pogo_moves[safe_slot]) and GameState.move_is_pogo_eligible(pilot_move_name)
	var move := GameState.move_data(pilot_move_name)
	pilot_attack_cooldown = float(move["cooldown"]) + (10.0 / 60.0 if pilot_pending_pogo else 0.0)
	if pilot_pending_pogo:
		pilot_pending_strike = true
		pilot_pending_timer = 10.0 / 60.0
		notice = "%s // POGO ANTICIPATION" % pilot_move_name.to_upper()
	else:
		_resolve_pilot_strike(pilot_move_name, false)

func _resolve_pilot_strike(move_name: String, pogo: bool) -> void:
	var move := GameState.move_data(move_name)
	var damage := float(move["damage"]) * float(GameState.mech.get("arm_power", 1.0)) * (1.5 if pogo else 1.0)
	var kind := str(move.get("kind", "MELEE"))
	if kind == "PROJECTILE" or kind == "BARRAGE":
		var spreads: Array = [-1.0, 0.0, 1.0] if kind == "BARRAGE" else [0.0]
		for spread in spreads:
			pilot_projectiles.append({"x":pilot_position.x + pilot_facing * 38.0,"y":pilot_position.y - 18.0 + spread * 14.0,"vx":pilot_facing * float(move.get("projectile_speed", 480.0)),"vy":spread * 120.0,"radius":float(move.get("projectile_radius", 10.0)),"damage":damage,"life":3.0,"color":GameState.move_element_color(GameState.get_mech_move_elements()[0])})
		notice = "PILOT MECH // %s PROJECTILE RELEASED" % move_name.to_upper()
		return
	if kind == "TRAP":
		pilot_traps.append({"x":pilot_position.x + pilot_facing * float(move["reach"]) * 0.7,"y":pilot_position.y,"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8)),"damage":damage})
		notice = "PILOT MECH // %s FIELD DEPLOYED" % move_name.to_upper()
		return
	if kind == "COUNTER":
		pilot_counter_timer = 0.42
		pilot_counter_damage = damage * (1.5 if pogo else 1.0)
		notice = "PILOT MECH // %s COUNTER WINDOW ACTIVE" % move_name.to_upper()
		return
	if kind == "PULL":
		var pulled := false
		for i in range(units.size() - 1, -1, -1):
			if int(units[i]["team"]) == 1 and absf(float(units[i]["x"]) - pilot_position.x) < float(move["reach"]) + 35.0 and absf(float(LANE_Y[int(units[i]["lane"])]) - pilot_position.y) < 115.0:
				units[i]["hp"] = float(units[i]["hp"]) - damage
				units[i]["x"] = move_toward(float(units[i]["x"]), pilot_position.x + pilot_facing * 40.0, 110.0)
				if float(units[i]["hp"]) <= 0.0:
					units.remove_at(i)
				pulled = true
		if pulled:
			notice = "PILOT MECH // %s PULL CONNECTED" % move_name.to_upper()
			return
	if kind == "DASH":
		var movement: Vector2 = move.get("movement", Vector2(90.0, 0.0))
		pilot_position.x = clampf(pilot_position.x + pilot_facing * movement.x, 270.0, 1010.0)
	for i in range(units.size() - 1, -1, -1):
		if int(units[i]["team"]) == 1 and absf(float(units[i]["x"]) - pilot_position.x) < float(move["reach"]) and absf(float(LANE_Y[int(units[i]["lane"])]) - pilot_position.y) < 115.0:
			units[i]["hp"] = float(units[i]["hp"]) - damage
			if float(units[i]["hp"]) <= 0.0:
				units.remove_at(i)
			notice = "PILOT MECH // %s CONNECTED // %.0f DAMAGE" % [move_name.to_upper(), damage]
			return
	notice = "PILOT STRIKE MISSED // " + move_name.to_upper()

func _update_pilot_projectiles(delta: float) -> void:
	for i in range(pilot_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = pilot_projectiles[i]
		shot["x"] = float(shot["x"]) + float(shot["vx"]) * delta
		shot["y"] = float(shot["y"]) + float(shot["vy"]) * delta
		shot["life"] = float(shot["life"]) - delta
		if float(shot["life"]) <= 0.0 or float(shot["x"]) < 230.0 or float(shot["x"]) > 1050.0:
			pilot_projectiles.remove_at(i)
			continue
		var hit := false
		for unit_index in range(units.size() - 1, -1, -1):
			var unit: Dictionary = units[unit_index]
			if int(unit["team"]) == 1 and absf(float(unit["x"]) - float(shot["x"])) < float(shot["radius"]) + 20.0 and absf(float(LANE_Y[int(unit["lane"])]) - float(shot["y"])) < float(shot["radius"]) + 40.0:
				unit["hp"] = float(unit["hp"]) - float(shot["damage"])
				if float(unit["hp"]) <= 0.0:
					units.remove_at(unit_index)
				else:
					units[unit_index] = unit
				hit = true
				break
		if not hit:
			for tower_index in range(towers.size() - 1, -1, -1):
				var tower: Dictionary = towers[tower_index]
				if int(tower["team"]) == 1 and absf(float(tower["x"]) - float(shot["x"])) < float(shot["radius"]) + 26.0 and absf(float(tower["y"]) - float(shot["y"])) < float(shot["radius"]) + 45.0:
					tower["hp"] = maxf(0.0, float(tower["hp"]) - float(shot["damage"]))
					towers[tower_index] = tower
					hit = true
					break
		if hit:
			pilot_projectiles.remove_at(i)
		else:
			pilot_projectiles[i] = shot

func _update_pilot_traps(delta: float) -> void:
	for i in range(pilot_traps.size() - 1, -1, -1):
		var trap: Dictionary = pilot_traps[i]
		trap["life"] = float(trap["life"]) - delta
		var triggered := false
		for unit_index in range(units.size() - 1, -1, -1):
			var unit: Dictionary = units[unit_index]
			if int(unit["team"]) == 1 and Vector2(float(trap["x"]), float(trap["y"])).distance_to(Vector2(float(unit["x"]), LANE_Y[int(unit["lane"])])) < float(trap["radius"]):
				unit["hp"] = float(unit["hp"]) - float(trap["damage"])
				if float(unit["hp"]) <= 0.0:
					units.remove_at(unit_index)
				else:
					units[unit_index] = unit
				triggered = true
				break
		if triggered or float(trap["life"]) <= 0.0:
			pilot_traps.remove_at(i)
		else:
			pilot_traps[i] = trap

func _update_orb_collection() -> void:
	if pilot_destroyed:
		return
	if not pilot_controlled:
		return
	for i in range(resource_orbs.size() - 1, -1, -1):
		if pilot_position.distance_to(resource_orbs[i]) < 48.0:
			resource_orbs.remove_at(i)
			var intake_bonus := (1.2 if GameState.has_goliath_installation("Salvage Processor") else 1.0) * (1.0 + float(GameState.goliath_level("resource_intake") - 1) * 0.25)
			intake_bonus *= GameState.jockey_resource_multiplier()
			if GameState.has_location_support("vanta_salvage_cooperative") and not _player_support_disrupted("vanta_salvage_cooperative"):
				intake_bonus *= 1.2
			var orb_value := 1.5 * intake_bonus
			energy = minf(10.0, energy + orb_value)
			notice = "RESOURCE ORB COLLECTED // +%.1f ENERGY" % orb_value

func _spawn_final_pilot() -> void:
	if enemy_final_pilot_spawned:
		return
	enemy_final_pilot_spawned = true
	for i in range(units.size()):
		var unit: Dictionary = units[i]
		if bool(unit.get("enemy_pilot", false)) and float(unit["hp"]) > 0.0:
			unit["final_pilot"] = true
			unit["name"] = "FINAL PILOT"
			unit["damage"] = 18.0
			unit["range"] = 96.0
			units[i] = unit
			return

func _enemy_final_pilot_alive() -> bool:
	for unit in units:
		if bool(unit.get("final_pilot", false)) and float(unit["hp"]) > 0.0:
			return true
	return false

func _update_enemy_pilot_respawn(delta: float) -> void:
	if enemy_core_destroyed or towers.size() < 2 or float(towers[1]["hp"]) <= 0.0:
		return
	var enemy_pilot_exists := false
	for unit in units:
		if bool(unit.get("enemy_pilot", false)) and float(unit["hp"]) > 0.0:
			enemy_pilot_exists = true
			break
	if enemy_pilot_exists:
		enemy_pilot_respawn_pending = false
		enemy_pilot_respawn_timer = 0.0
		return
	if not enemy_pilot_respawn_pending:
		enemy_pilot_respawn_pending = true
		enemy_pilot_respawn_timer = 3.0
		return
	enemy_pilot_respawn_timer = maxf(0.0, enemy_pilot_respawn_timer - delta)
	if enemy_pilot_respawn_timer <= 0.0:
		units.append({"team":1,"lane":randi_range(0, 3),"x":850.0,"hp":100.0,"max_hp":100.0,"speed":54.0,"range":82.0,"damage":12.0,"cooldown":0.8,"card":2,"enemy_pilot":true,"name":"ENEMY PILOT"})
		enemy_pilot_respawn_pending = false
		enemy_pilot_respawns += 1
		notice = "ENEMY GOLIATH CORE // REPLACEMENT PILOT DEPLOYED"

func _ai_update(delta: float) -> void:
	if enemy_core_destroyed:
		return
	var timer: float = float(get_meta("ai_timer", 0.8)) - delta
	if timer <= 0.0:
		var lane: int = randi_range(0, 3)
		var enemy_card := 3 if randf() < 0.18 else randi_range(0, 2)
		_spawn(1, lane, enemy_card)
		timer = 2.5 if GameState.has_goliath_installation("Signal Scrambler") else 2.0
	set_meta("ai_timer", timer)

func _apply_pilot_counter(incoming_unit: Dictionary) -> Dictionary:
	var unit := incoming_unit.duplicate(true)
	if pilot_counter_timer <= 0.0:
		return {"intercepted":false,"unit":unit}
	unit["hp"] = float(unit.get("hp", 0.0)) - pilot_counter_damage
	unit["x"] = clampf(float(unit.get("x", pilot_position.x)) + pilot_facing * 76.0, 195.0, 1085.0)
	pilot_counter_timer = 0.0
	notice = "PILOT MECH // COUNTER CONNECTED"
	return {"intercepted":true,"unit":unit}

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
		var lane_tower: int = 6 + lane if team == 0 else 2 + lane
		var enemy_tower: int = lane_tower if float(towers[lane_tower]["hp"]) > 0.0 else (1 if team == 0 else 0)
		var tower: Dictionary = towers[enemy_tower]
		var tower_distance: float = absf(float(tower["x"]) - float(unit["x"]))
		var cooldown: float = maxf(0.0, float(unit["cooldown"]) - delta)
		var pilot_distance := Vector2(float(unit["x"]), LANE_Y[lane]).distance_to(pilot_position)
		if bool(unit.get("disrupts_support", false)) and target_unit < 0 and tower_distance < 82.0:
			_trigger_support_disruption(team)
			unit["hp"] = 0.0
			units[i] = unit
			continue
		if team == 1 and not pilot_destroyed and pilot_distance < float(unit["range"]) + 34.0:
			if cooldown <= 0.0:
				var counter_result := _apply_pilot_counter(unit)
				if bool(counter_result.get("intercepted", false)):
					unit = counter_result.get("unit", unit)
				else:
					_damage_player_pilot(maxi(1, roundi(float(unit["damage"]) * 0.65)))
				cooldown = 0.9
		elif target_unit >= 0 and target_distance < float(unit["range"]) + 25.0:
			if cooldown <= 0.0:
				var enemy: Dictionary = units[target_unit]
				var cover_factor := _terrain_damage_multiplier(float(enemy["x"]), int(enemy["lane"]))
				enemy["hp"] = float(enemy["hp"]) - float(unit["damage"]) * cover_factor
				units[target_unit] = enemy
				cooldown = 0.8
		elif tower_distance < float(unit["range"]) + 30.0:
			if cooldown <= 0.0:
				tower["hp"] = float(tower["hp"]) - float(unit["damage"])
				towers[enemy_tower] = tower
				cooldown = 0.9
		else:
			var terrain := _terrain_at(float(unit["x"]), lane)
			if terrain == "HAZARD":
				unit["hp"] = float(unit["hp"]) - 10.0 * delta
			elif terrain == "RADIATION":
				unit["hp"] = float(unit["hp"]) - 6.0 * delta
			var terrain_speed := _terrain_speed_multiplier(terrain)
			unit["x"] = clampf(float(unit["x"]) + direction * float(unit["speed"]) * terrain_speed * delta, 195.0, 1085.0)
		unit["cooldown"] = cooldown
		units[i] = unit
	for j in range(units.size() - 1, -1, -1):
		if float(units[j]["hp"]) <= 0.0:
			units.remove_at(j)

func _player_support_disrupted(support_id: String) -> bool:
	return player_support_disruption_timer > 0.0 and player_support_disruption_type == support_id

func _trigger_support_disruption(attacking_team: int) -> void:
	if attacking_team == 1:
		var active_supports: Array[String] = []
		for support_id in ["kestrel_relay_authority", "vanta_salvage_cooperative", "ashfall_foundry_freehold"]:
			if GameState.has_location_support(support_id):
				active_supports.append(support_id)
		if active_supports.is_empty():
			player_support_disruption_type = "COMMAND LINK"
		else:
			player_support_disruption_type = active_supports[randi_range(0, active_supports.size() - 1)]
		player_support_disruption_timer = 12.0
		notice = "ENEMY SIGNAL SABOTEUR // %s SUPPORT JAMMED FOR 12s" % player_support_disruption_type.replace("_", " ").to_upper()
	else:
		enemy_support_disruption_type = ["FABRICATION", "RECON", "RESOURCE"][randi_range(0, 2)]
		enemy_support_disruption_timer = 12.0
		notice = "ENEMY SUPPORT LINK DISRUPTED // %s DOWN FOR 12s" % enemy_support_disruption_type

func _damage_player_pilot(amount: int) -> void:
	if pilot_destroyed or amount <= 0:
		return
	var adjusted_damage := maxi(1, roundi(float(amount) * GameState.jockey_damage_multiplier()))
	pilot_integrity = maxi(0, pilot_integrity - adjusted_damage)
	GameState.set_pilot_integrity(pilot_integrity)
	if pilot_integrity <= 0:
		pilot_destroyed = true
		pilot_respawn_timer = 3.0
		pilot_pending_strike = false
		notice = "PILOT MECH DESTROYED // GOLIATH CORE %s // REPLACEMENT INBOUND" % ("ONLINE" if towers[0]["hp"] > 0.0 else "OFFLINE")

func _update_pilot_respawn(delta: float) -> void:
	if not pilot_destroyed or towers.is_empty() or float(towers[0]["hp"]) <= 0.0:
		return
	pilot_respawn_timer = maxf(0.0, pilot_respawn_timer - delta)
	if pilot_respawn_timer <= 0.0:
		pilot_destroyed = false
		pilot_integrity = 100
		pilot_respawns += 1
		pilot_position = Vector2(430, 445)
		pilot_lane = 2
		pilot_lane_target = -1
		pilot_lane_input_latched = false
		pilot_attack_cooldown = 0.5
		GameState.set_pilot_integrity(100)
		notice = "REPLACEMENT PILOT MECH DEPLOYED // CORE FABRICATION COMPLETE"

func _hostile_is_revealed(hostile_position: Vector2) -> bool:
	var vision_range := 300.0 + float(GameState.goliath_level("vision")) * 110.0
	if pilot_controlled:
		vision_range *= float(GameState.mech.get("sensor_range", 1.0))
	if GameState.has_location_support("kestrel_relay_authority") and not _player_support_disrupted("kestrel_relay_authority"):
		vision_range += 120.0
	vision_range *= 1.0 + float(GameState.jockey_level("perception") - 1) * 0.03
	vision_range *= GameState.jockey_sensor_multiplier()
	if pilot_position.distance_to(hostile_position) <= vision_range:
		return true
	for unit in units:
		if int(unit["team"]) == 0:
			var friendly_position := Vector2(float(unit["x"]), LANE_Y[int(unit["lane"])])
			if friendly_position.distance_to(hostile_position) <= vision_range:
				return true
	return false

func _return_to_arena() -> void:
	get_tree().change_scene_to_file("res://hub.tscn")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#11182b"))
	draw_rect(Rect2(70, 90, 1140, 500), Color("#305c52"))
	draw_rect(Rect2(70, 90, 1140, 500), Color(0.08, 0.16, 0.2, 0.24), false, 3.0)
	for lane_y in LANE_Y:
		draw_rect(Rect2(80, lane_y - 22, 1120, 44), Color("#3e7566"))
		draw_line(Vector2(80, lane_y - 24), Vector2(1200, lane_y - 24), Color("#77a78a"), 2.0)
	draw_rect(Rect2(632, 90, 16, 500), Color("#2650a0"))
	draw_string(ThemeDB.fallback_font, Vector2(600, 115), "FOUR-ROAD FRONT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#c9e5ff"))
	for feature in terrain_features:
		var fx := float(feature["x"])
		var fy := LANE_Y[int(feature["lane"])]
		var feature_type := str(feature["type"])
		var feature_color := Color("#d6b477")
		match feature_type:
			"HAZARD": feature_color = Color("#ff6c78")
			"BOOST": feature_color = Color("#68d8ed")
			"GRAVITY": feature_color = Color("#a98be8")
			"ION": feature_color = Color("#7c9dff")
			"RADIATION": feature_color = Color("#a6e56c")
			"OVERCHARGE": feature_color = Color("#e5c65b")
			"EMP": feature_color = Color("#7e8b9c")
			"REPAIR": feature_color = Color("#70e2a0")
		draw_rect(Rect2(fx - 38, fy - 25, 76, 50), feature_color.darkened(0.42))
		draw_rect(Rect2(fx - 31, fy - 18, 62, 36), feature_color)
		draw_string(ThemeDB.fallback_font, Vector2(fx - 35, fy + 5), feature_type, HORIZONTAL_ALIGNMENT_LEFT, 70, 10, Color("#142238"))
	for connector_x in lane_connectors:
		draw_line(Vector2(connector_x, 230), Vector2(connector_x, 560), Color(0.45, 0.8, 0.95, 0.42), 3.0)
		draw_circle(Vector2(connector_x, 230), 7, Color("#9ce7f2"))
		draw_circle(Vector2(connector_x, 560), 7, Color("#9ce7f2"))
	for tower in towers:
		var tower_pos: Vector2 = Vector2(tower["x"], tower["y"])
		var tint: Color = Color("#36d6d1") if tower["team"] == 0 else Color("#ff9868")
		var size: Vector2 = Vector2(74, 90) if tower["name"] == "CORE" else Vector2(52, 64)
		draw_rect(Rect2(tower_pos - size * 0.5, size), tint.darkened(0.45))
		draw_rect(Rect2(tower_pos - size * 0.5 + Vector2(6, 6), size - Vector2(12, 12)), tint)
		draw_string(ThemeDB.fallback_font, tower_pos + Vector2(-35, -size.y * 0.5 - 10), "%s %d" % [tower["name"], int(tower["hp"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for orb in resource_orbs:
		draw_circle(orb, 12, Color("#ffe08a"))
		draw_circle(orb, 5, Color("#fff8d6"))
	var mech_color := Color(str(GameState.mech.get("primary", "#23d8cf")))
	if not pilot_destroyed:
		draw_rect(Rect2(pilot_position - Vector2(17, 28), Vector2(34, 48)), mech_color)
		draw_rect(Rect2(pilot_position - Vector2(12, 39), Vector2(24, 15)), Color("#eaf5ff"))
		draw_circle(pilot_position + Vector2(0, -30), 12, mech_color.lightened(0.25))
		draw_rect(Rect2(pilot_position + Vector2(-22, -53), Vector2(44, 5)), Color("#172333"))
		draw_rect(Rect2(pilot_position + Vector2(-22, -53), Vector2(44.0 * float(pilot_integrity) / 100.0, 5)), Color("#65dfb0") if pilot_integrity > 35 else Color("#ff8c72"))
	else:
		draw_circle(pilot_position, 28, Color(0.8, 0.3, 0.25, 0.28))
		draw_arc(pilot_position, 34, 0.0, TAU, 24, Color("#ff8069"), 3.0)
	var pilot_reach := float(GameState.move_data(GameState.get_mech_moves()[0])["reach"]) * 0.55
	var pilot_effect_color := GameState.move_element_color(GameState.get_mech_move_elements()[0])
	if pilot_pending_strike:
		draw_arc(pilot_position + Vector2(75, -4), 38, -1.5, 1.5, 24, pilot_effect_color, 5.0)
	else:
		draw_arc(pilot_position + Vector2(pilot_reach, -4), 23, -1.1, 1.1, 18, pilot_effect_color, 3.0)
	var tracked_hostiles := 0
	for shot in pilot_projectiles:
		draw_circle(Vector2(float(shot["x"]), float(shot["y"])), float(shot["radius"]), shot["color"])
	for trap in pilot_traps:
		draw_arc(Vector2(float(trap["x"]), float(trap["y"])), float(trap["radius"]), 0.0, TAU, 24, Color("#75e6df"), 3.0)
	for unit in units:
		var p: Vector2 = Vector2(unit["x"], LANE_Y[int(unit["lane"])])
		if int(unit["team"]) == 1 and not bool(unit.get("final_pilot", false)) and not _hostile_is_revealed(p):
			continue
		if int(unit["team"]) == 1:
			tracked_hostiles += 1
		var tint: Color = Color("#36d6d1") if unit["team"] == 0 else Color("#ff8069")
		if bool(unit.get("disrupts_support", false)):
			tint = Color("#f3c66f")
			draw_arc(p, 27.0, 0.0, TAU, 24, Color("#ffe7a5"), 3.0)
		draw_circle(p, 25 if bool(unit.get("final_pilot", false)) else 19, tint.darkened(0.3))
		draw_circle(p, 19 if bool(unit.get("final_pilot", false)) else 14, tint)
		if bool(unit.get("disrupts_support", false)):
			draw_string(ThemeDB.fallback_font, p + Vector2(-35, -35), "SABOTEUR", HORIZONTAL_ALIGNMENT_LEFT, 85, 10, Color("#ffe7a5"))
		if bool(unit.get("final_pilot", false)):
			draw_string(ThemeDB.fallback_font, p + Vector2(-52, -34), "FINAL PILOT", HORIZONTAL_ALIGNMENT_LEFT, 110, 12, Color("#fff0a8"))
		draw_rect(Rect2(p.x - 18, p.y - 27, 36.0 * clampf(float(unit["hp"]) / 140.0, 0.0, 1.0), 4), Color("#b0ffd5"))
	draw_string(ThemeDB.fallback_font, Vector2(800, 83), "RECON TRACKING  %d HOSTILES" % tracked_hostiles, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a9d7ff"))
	draw_string(ThemeDB.fallback_font, Vector2(800, 105), "COLUMNS  " + " / ".join(battlefield_columns), HORIZONTAL_ALIGNMENT_LEFT, 450, 11, Color("#9eb4cf"))
	draw_string(ThemeDB.fallback_font, Vector2(330, 48), "SCRAP CIRCUIT  /  PILOT + GOLIATH BATTLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#f1e8d4"))
	draw_string(ThemeDB.fallback_font, Vector2(980, 48), "TIME %02d:%02d" % [int(match_time / 60.0), int(match_time) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(500, 600), "ENERGY %.1f / 10     •     %s" % [energy, CARD_NAMES[selected_card]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffdf8a"))
	if player_support_disruption_timer > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(500, 560), "SUPPORT JAMMED // %s // %.1fs" % [player_support_disruption_type.to_upper(), player_support_disruption_timer], HORIZONTAL_ALIGNMENT_LEFT, 550, 13, Color("#ff8069"))
	elif enemy_support_disruption_timer > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(500, 560), "ENEMY SUPPORT JAMMED // %s // %.1fs" % [enemy_support_disruption_type, enemy_support_disruption_timer], HORIZONTAL_ALIGNMENT_LEFT, 550, 13, Color("#74e6a5"))
	draw_string(ThemeDB.fallback_font, Vector2(500, 580), "PILOT MECH  %s" % ("REPLACEMENT IN %.1f" % pilot_respawn_timer if pilot_destroyed else "%d / 100 INTEGRITY" % pilot_integrity), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#7ee7d2"))
	draw_string(ThemeDB.fallback_font, Vector2(500, 625), "GOLIATH  VISION %d  /  FABRICATION %d  /  RESOURCE INTAKE %d" % [GameState.goliath_level("vision"), GameState.goliath_level("fabrication"), GameState.goliath_level("resource_intake")], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#c7d7e8"))
	draw_string(ThemeDB.fallback_font, Vector2(430, 83), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#e8f4ff"))
	if result_text != "":
		draw_rect(Rect2(260, 250, 760, 160), Color(0.02, 0.04, 0.09, 0.94))
		draw_string(ThemeDB.fallback_font, Vector2(410, 330), result_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#fff0b8"))
