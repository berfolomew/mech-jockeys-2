extends Node2D
class_name GoliathInterior

const GRAVITY := 1500.0
const WALK_SPEED := 280.0
const JUMP_SPEED := -560.0
const GOLIATH_PLAYER_BODY_HEIGHT := 95.0
const GOLIATH_MIN_WALKABLE_CLEARANCE := 2.1
var player := Vector2(180, 500)
var player_deck := 0
var preferred_build_compartment: Dictionary = {}
var velocity := Vector2.ZERO
var camera_x := 0.0
var notice := "GOLIATH DECKS // Move with A/D or arrows. Tap stations to interact."
var morrow_ambient_timer := 0.0
var morrow_ambient_label: Label
var morrow_auto_voice_enabled := false
var morrow_auto_voice_button: Button
var morrow_last_event_key := ""
var morrow_pending_event_line := ""
var morrow_event_check_timer := 0.0
var morrow_event_voice_cooldown := 0.0
var interactables := [
	{"rect": Rect2(220, 390, 90, 100), "name": "DECK ELEVATOR", "detail": "Transfers the Pilot Jockey between the lower and upper service decks."},
	{"rect": Rect2(360, 420, 100, 90), "name": "FABRICATION BAY", "detail": "Fabrication level improves the durability and effectiveness of deployed support units."},
	{"rect": Rect2(560, 420, 110, 90), "name": "REPAIR GANTRY", "detail": "Restores Pilot Mech integrity before the next deployment."},
	{"rect": Rect2(760, 390, 120, 120), "name": "RECON ARRAY", "detail": "Vision upgrades improve battlefield intelligence and target acquisition."},
	{"rect": Rect2(1010, 420, 110, 90), "name": "RESOURCE RECLAIMER", "detail": "Resource Intake improves the yield from battlefield material orbs."},
	{"rect": Rect2(1210, 420, 110, 90), "name": "DEPLOYMENT CONSOLE", "detail": "Launch the live four-road Goliath battle. Fabrication and resource intake upgrades apply."},
	{"rect": Rect2(1640, 390, 130, 120), "name": "COCKPIT", "detail": "The cockpit is your travel gateway. Choose a destination and deploy on a mission."},
	{"rect": Rect2(1400, 405, 125, 105), "name": "CONSTRUCTION BAY", "detail": "Install additional Goliath systems. New installations persist and alter battlefield performance."},
	{"rect": Rect2(2580, 405, 125, 105), "name": "SECURITY CONSOLE", "detail": "Shipboard security, breach alerts and internal defense deployment."},
	{"rect": Rect2(2800, 380, 145, 130), "name": "MORROW // SHIP INTELLIGENCE", "detail": "The Goliath intelligence overseeing navigation, operations and shipboard security."}
]
var touch_axis := 0.0
var arrange_mode := false
var cutaway_enabled := false
var cutaway_toggle_button: Button
var compartment_connectivity_label: Label
var dragging_index := -1
var selected_index := -1
var drag_offset := Vector2.ZERO
var drag_start_position := Vector2.ZERO
var rotate_selected_button: Button

func _ready() -> void:
	_sync_installation_positions()
	_add_ui()
	morrow_last_event_key = str(_morrow_event_state().get("key", "STABLE"))
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		touch_axis = 0.0
		velocity.x = 0.0
		if dragging_index >= 0:
			_cancel_drag()

func _sync_installation_positions() -> void:
	for item in interactables:
		var key := str(item["name"])
		var r: Rect2 = item["rect"]
		r.position = GameState.goliath_placement_2d(key, r.position)
		item["rect"] = r
	var physical_systems := [
		{"name":"SHIELD PROJECTOR", "detail":"Projects a defensive field that increases the Goliath core's starting integrity."},
		{"name":"COMMAND UPLINK", "detail":"Coordinates command traffic and improves passive command energy regeneration."},
		{"name":"SALVAGE PROCESSOR", "detail":"Processes collected battlefield material and increases energy yield."},
		{"name":"BULKHEAD GRID", "detail":"Reinforces internal doors and slows hostile boarders before they reach the core."},
		{"name":"AUTOMATED SENTRY", "detail":"Adds a dedicated internal defense turret to the Goliath security network."},
		{"name":"SIGNAL SCRAMBLER", "detail":"Disrupts hostile deployment coordination and slows enemy reinforcement waves."}
	]
	for i in range(physical_systems.size()):
		var system: Dictionary = physical_systems[i]
		var system_name := str(system["name"]).capitalize()
		if GameState.is_goliath_installation_built(system_name) and not _has_interactable(system_name):
			var default_position := GameState.goliath_compatible_module_position(system_name, 120.0)
			var system_position := GameState.goliath_placement_2d(system_name, default_position)
			if not GameState.can_place_goliath_installation(system_name, system_position, 120.0):
				system_position = default_position
				GameState.set_goliath_placement_2d(system_name, system_position)
			interactables.append({"rect":Rect2(system_position, Vector2(120, 110)), "name":system_name, "detail":str(system["detail"]), "installation":true})
	var interior_objects: Array = GameState.goliath.get("interior_objects", [])
	for object_value in interior_objects:
		var object_name := str(object_value)
		if _has_interactable(object_name):
			continue
		var object_spec := GameState.goliath_interior_object_spec(object_name)
		var object_size: Vector2 = object_spec.get("size", Vector2(100, 90))
		var rotations: Dictionary = GameState.goliath.get("rotations_90", {})
		if bool(rotations.get(object_name, false)):
			object_size = Vector2(object_size.y, object_size.x)
		var object_mounting := str(object_spec.get("mounting", "FLOOR"))
		var object_clearance := float(object_spec.get("clearance", GOLIATH_MIN_WALKABLE_CLEARANCE))
		var default_position := _find_default_object_position(object_size, object_mounting, object_clearance)
		var saved_positions: Dictionary = GameState.goliath.get("placements_2d", {})
		var has_saved_position := saved_positions.has(object_name)
		var object_position := GameState.goliath_placement_2d(object_name, default_position)
		_register_interior_object(object_name, object_spec, object_size, object_mounting, object_clearance, has_saved_position, object_position, default_position)

func _register_interior_object(object_name: String, object_spec: Dictionary, object_size: Vector2, object_mounting: String, object_clearance: float, has_saved_position: bool, saved_position: Vector2, default_position: Vector2) -> void:
	var item := {
		"rect":Rect2(saved_position, object_size),
		"name":object_name,
		"detail":str(object_spec.get("function", "")),
		"interior_object":true,
		"mounting":object_mounting,
		"occupancy":str(object_spec.get("occupancy", "BLOCKING")),
		"blocks_floor":GameState.goliath_interior_object_blocks_floor(object_name),
		"deck_connector":object_spec.has("connector_type"),
		"connector_type":str(object_spec.get("connector_type", ""))
	}
	interactables.append(item)
	var item_index := interactables.size() - 1
	if _is_interactable_placement_valid(item_index, Rect2(saved_position, object_size)):
		if not has_saved_position:
			GameState.set_goliath_placement_2d(object_name, saved_position)
		return
	interactables.remove_at(item_index)
	var recovered_position := default_position
	if recovered_position.x < 0.0:
		recovered_position = _find_default_object_position(object_size, object_mounting, object_clearance)
	if recovered_position.x >= 220.0:
		item["rect"] = Rect2(recovered_position, object_size)
		interactables.append(item)
		item_index = interactables.size() - 1
		if _is_interactable_placement_valid(item_index, Rect2(recovered_position, object_size)):
			GameState.set_goliath_placement_2d(object_name, recovered_position)
			notice = "INTERIOR PLACEMENT RECOVERED // %s MOVED TO A NON-OVERLAPPING HULL POSITION" % object_name.to_upper()
			return
		interactables.remove_at(item_index)
	_append_pending_interior_object(item, object_size)
	notice = "MANUAL PLACEMENT REQUIRED // %s IS STAGED OUTSIDE THE HULL UNTIL CLEARANCE IS AVAILABLE" % object_name.to_upper()

func _append_pending_interior_object(item: Dictionary, object_size: Vector2) -> void:
	var pending_count := 0
	for existing in interactables:
		if bool(existing.get("placement_pending", false)):
			pending_count += 1
	var shelf_column := pending_count % 5
	var shelf_row := int(pending_count / 5)
	item["rect"] = Rect2(Vector2(camera_x + 35.0 + float(shelf_column) * 190.0, 125.0 + float(shelf_row) * 92.0), object_size)
	item["placement_pending"] = true
	item["blocks_floor"] = false
	interactables.append(item)

func _refresh_pending_interior_shelf() -> void:
	var pending_count := 0
	for index in range(interactables.size()):
		var item: Dictionary = interactables[index]
		if not bool(item.get("placement_pending", false)):
			continue
		var rect: Rect2 = item.get("rect", Rect2())
		var shelf_column := pending_count % 5
		var shelf_row := int(pending_count / 5)
		rect.position = Vector2(camera_x + 35.0 + float(shelf_column) * 190.0, 125.0 + float(shelf_row) * 92.0)
		item["rect"] = rect
		interactables[index] = item
		pending_count += 1

func _find_default_object_position(object_size: Vector2, mounting: String = "FLOOR", minimum_clearance: float = GOLIATH_MIN_WALKABLE_CLEARANCE, preferred_room: Dictionary = {}) -> Vector2:
	if not is_finite(object_size.x) or not is_finite(object_size.y) or object_size.x <= 0.0 or object_size.y <= 0.0 or not is_finite(minimum_clearance):
		return Vector2(-1.0, -1.0)
	var min_x := 220.0
	var max_x := GameState.goliath_ship_length() - object_size.x - 220.0
	var floor_levels: Array[float] = [320.0, 505.0]
	if not preferred_room.is_empty():
		var target_room: Dictionary = {}
		for compartment in GameState.goliath_compartment_layout():
			if str(compartment.get("module", "")) == str(preferred_room.get("module", "")) and int(compartment.get("deck", -1)) == int(preferred_room.get("deck", -2)) and int(compartment.get("bay", -1)) == int(preferred_room.get("bay", -2)):
				target_room = compartment
				break
		if target_room.is_empty():
			return Vector2(-1.0, -1.0)
		min_x = maxf(min_x, float(target_room.get("x", 0.0)) + 20.0)
		max_x = minf(max_x, float(target_room.get("x", 0.0)) + float(target_room.get("width", 0.0)) - object_size.x - 20.0)
		if max_x < min_x:
			return Vector2(-1.0, -1.0)
		floor_levels = [320.0 if int(preferred_room.get("deck", 0)) == 1 else 505.0]
	var compartment_layout: Array[Dictionary] = GameState.goliath_compartment_layout()
	for floor_y in floor_levels:
		var deck := 1 if float(floor_y) < 400.0 else 0
		var x := min_x
		while x <= max_x:
			var wall_offset := 10.0 if mounting == "WALL" else 0.0
			var candidate := Rect2(Vector2(x, float(floor_y) - object_size.y - wall_offset), object_size)
			var blocked := absf(candidate.get_center().x - player.x) < 110.0
			var fits_compartment := false
			for compartment in compartment_layout:
				if int(compartment.get("deck", -1)) == deck and x >= float(compartment.get("x", 0.0)) and x + object_size.x <= float(compartment.get("x", 0.0)) + float(compartment.get("width", 0.0)):
					fits_compartment = true
					break
			if not _goliath_footprint_fits_hull(candidate, deck, minimum_clearance) or not fits_compartment:
				blocked = true
			for item in interactables:
				if blocked:
					break
				if bool(item.get("placement_pending", false)):
					continue
				if str(item.get("mounting", "FLOOR")) != mounting:
					continue
				var existing_rect: Rect2 = item["rect"]
				if candidate.grow(18.0).intersects(existing_rect.grow(18.0)):
					blocked = true
					break
			if not blocked:
				return candidate.position
			x += 20.0
	if not preferred_room.is_empty():
		return Vector2(-1.0, -1.0)
	return Vector2(-1.0, -1.0)

func _has_interactable(item_name: String) -> bool:
	for item in interactables:
		if str(item["name"]) == item_name:
			return true
	return false

func _add_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := Button.new()
	back.text = "← COMMAND DECK"
	back.position = Vector2(18, 16)
	back.size = Vector2(190, 48)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	layer.add_child(back)
	var ambient := Label.new()
	ambient.name = "MorrowAmbientGuidance"
	ambient.position = Vector2(230, 16)
	ambient.size = Vector2(640, 48)
	ambient.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ambient.add_theme_font_size_override("font_size", 13)
	ambient.add_theme_color_override("font_color", Color("#a9c9dc"))
	ambient.text = "MORROW // SHIPWIDE GUIDANCE INITIALIZING"
	morrow_ambient_label = ambient
	layer.add_child(ambient)
	var ambient_voice := Button.new()
	ambient_voice.name = "MorrowAmbientSpeakButton"
	ambient_voice.text = "SPEAK GUIDANCE"
	ambient_voice.position = Vector2(880, 16)
	ambient_voice.size = Vector2(145, 48)
	ambient_voice.add_theme_font_size_override("font_size", 11)
	ambient_voice.pressed.connect(_speak_morrow_ambient_guidance)
	layer.add_child(ambient_voice)
	morrow_auto_voice_button = Button.new()
	morrow_auto_voice_button.name = "MorrowAutoVoiceToggle"
	morrow_auto_voice_button.text = "AUTO VOICE // OFF"
	morrow_auto_voice_button.position = Vector2(880, 72)
	morrow_auto_voice_button.size = Vector2(145, 38)
	morrow_auto_voice_button.add_theme_font_size_override("font_size", 10)
	morrow_auto_voice_button.pressed.connect(_toggle_morrow_auto_voice)
	layer.add_child(morrow_auto_voice_button)
	var morrow_call := Button.new()
	morrow_call.name = "MorrowShipwideCallButton"
	morrow_call.text = "CALL MORROW"
	morrow_call.position = Vector2(1040, 16)
	morrow_call.size = Vector2(190, 48)
	morrow_call.pressed.connect(_open_morrow_dialogue)
	layer.add_child(morrow_call)
	var compartment_plan_button := Button.new()
	compartment_plan_button.name = "GoliathCompartmentPlanner"
	compartment_plan_button.text = "COMPARTMENT PLAN"
	compartment_plan_button.position = Vector2(650, 72)
	compartment_plan_button.size = Vector2(210, 38)
	compartment_plan_button.add_theme_font_size_override("font_size", 10)
	compartment_plan_button.pressed.connect(_open_compartment_planner)
	layer.add_child(compartment_plan_button)
	cutaway_toggle_button = Button.new()
	cutaway_toggle_button.name = "GoliathCutawayToggle"
	cutaway_toggle_button.text = "CUTAWAY // OFF"
	cutaway_toggle_button.position = Vector2(1040, 72)
	cutaway_toggle_button.size = Vector2(190, 38)
	cutaway_toggle_button.add_theme_font_size_override("font_size", 10)
	cutaway_toggle_button.pressed.connect(_toggle_cutaway)
	layer.add_child(cutaway_toggle_button)
	rotate_selected_button = Button.new()
	rotate_selected_button.name = "RotateSelectedInteriorObject"
	rotate_selected_button.text = "ROTATE SELECTED 90°"
	rotate_selected_button.position = Vector2(820, 630)
	rotate_selected_button.size = Vector2(205, 58)
	rotate_selected_button.visible = false
	rotate_selected_button.pressed.connect(_rotate_selected_interactable)
	layer.add_child(rotate_selected_button)
	var interact := Button.new()
	interact.text = "INTERACT"
	interact.position = Vector2(1040, 630)
	interact.size = Vector2(190, 58)
	interact.pressed.connect(_interact)
	layer.add_child(interact)
	var left := Button.new()
	left.text = "◀"
	left.position = Vector2(20, 620)
	left.size = Vector2(85, 65)
	left.button_down.connect(func(): touch_axis = -1.0)
	left.button_up.connect(func(): touch_axis = 0.0)
	layer.add_child(left)
	var right := Button.new()
	right.text = "▶"
	right.position = Vector2(115, 620)
	right.size = Vector2(85, 65)
	right.button_down.connect(func(): touch_axis = 1.0)
	right.button_up.connect(func(): touch_axis = 0.0)
	layer.add_child(right)
	var jump := Button.new()
	jump.text = "JUMP"
	jump.position = Vector2(215, 620)
	jump.size = Vector2(100, 65)
	jump.pressed.connect(func(): velocity.y = JUMP_SPEED)
	layer.add_child(jump)

func _physics_process(delta: float) -> void:
	var axis := touch_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): axis = -1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): axis = 1.0
	velocity.x = move_toward(velocity.x, axis * WALK_SPEED, 1500.0 * delta)
	velocity.y += GRAVITY * delta
	var previous_player_x := player.x
	var previous_player_y := player.y
	player += velocity * delta
	player.x = clampf(player.x, 100.0, _ship_length() - 100.0)
	player.x = _clamp_player_to_compartment_doors(previous_player_x, player.x, player_deck)
	player.x = _clamp_player_to_hull_clearance(previous_player_x, player.x, player_deck)
	player.x = _clamp_player_to_furnishing_clearance(previous_player_x, player.x, player_deck)
	_resolve_furnishing_vertical_collision(previous_player_y)
	var active_floor_y := 320.0 if player_deck == 1 else 500.0
	if player_deck == 0 or player_deck == 1:
		var minimum_player_y := _goliath_player_minimum_y(player.x, player_deck)
		if player.y < minimum_player_y:
			player.y = minimum_player_y
			if velocity.y < 0.0:
				velocity.y = 0.0
	if player.y >= active_floor_y:
		player.y = active_floor_y
		velocity.y = 0.0
	camera_x = clampf(player.x - 400.0, 0.0, _ship_length() - 1280.0)
	_refresh_pending_interior_shelf()
	if Input.is_key_pressed(KEY_W) and player.y >= active_floor_y - 1.0:
		velocity.y = JUMP_SPEED
	morrow_ambient_timer -= delta
	if morrow_ambient_timer <= 0.0:
		morrow_ambient_timer = 1.0
		if is_instance_valid(morrow_ambient_label):
			morrow_ambient_label.text = _morrow_contextual_line()
	_monitor_morrow_events(delta)
	queue_redraw()

func _resolve_furnishing_vertical_collision(previous_y: float) -> void:
	if velocity.y < 0.0:
		return
	var landing_y := INF
	const PLAYER_HALF_WIDTH := 18.0
	for item in interactables:
		if not bool(item.get("interior_object", false)) or not bool(item.get("blocks_floor", false)):
			continue
		var obstacle: Rect2 = item.get("rect", Rect2())
		var obstacle_deck := 1 if obstacle.get_center().y < 330.0 else 0
		if obstacle_deck != player_deck:
			continue
		if previous_y <= obstacle.position.y and player.y >= obstacle.position.y and player.x + PLAYER_HALF_WIDTH > obstacle.position.x and player.x - PLAYER_HALF_WIDTH < obstacle.end.x:
			landing_y = minf(landing_y, obstacle.position.y)
	if is_finite(landing_y):
		player.y = landing_y
		velocity.y = 0.0

func _clamp_player_to_furnishing_clearance(previous_x: float, desired_x: float, deck: int) -> float:
	if deck < 0 or deck > 1 or is_equal_approx(previous_x, desired_x):
		return desired_x
	var clamped_x := desired_x
	const PLAYER_HALF_WIDTH := 18.0
	for item in interactables:
		if not bool(item.get("interior_object", false)) or not bool(item.get("blocks_floor", false)):
			continue
		var obstacle: Rect2 = item.get("rect", Rect2())
		var obstacle_deck := 1 if obstacle.get_center().y < 330.0 else 0
		if obstacle_deck != deck:
			continue
		var player_top := player.y - GOLIATH_PLAYER_BODY_HEIGHT
		if player.y <= obstacle.position.y or player_top >= obstacle.end.y:
			continue
		var obstacle_left := obstacle.position.x - PLAYER_HALF_WIDTH
		var obstacle_right := obstacle.end.x + PLAYER_HALF_WIDTH
		if desired_x > previous_x:
			if previous_x <= obstacle_left and clamped_x > obstacle_left:
				clamped_x = minf(clamped_x, obstacle_left)
			elif previous_x > obstacle_left and previous_x < obstacle_right:
				clamped_x = minf(clamped_x, previous_x)
		else:
			if previous_x >= obstacle_right and clamped_x < obstacle_right:
				clamped_x = maxf(clamped_x, obstacle_right)
			elif previous_x > obstacle_left and previous_x < obstacle_right:
				clamped_x = maxf(clamped_x, previous_x)
	return clamped_x

func _goliath_player_can_occupy_x(world_x: float, deck: int) -> bool:
	if deck < 0 or deck > 1 or not is_finite(world_x):
		return false
	# Evaluate every authored contour vertex beneath the complete player body.
	const BODY_HALF_WIDTH := 18.0
	return GameState.goliath_clearance_for_world_footprint(world_x - BODY_HALF_WIDTH, BODY_HALF_WIDTH * 2.0) >= GOLIATH_MIN_WALKABLE_CLEARANCE

func _goliath_player_minimum_y(world_x: float, deck: int) -> float:
	const BODY_HALF_WIDTH := 18.0
	var floor_y := 320.0 if deck == 1 else 500.0
	if deck < 0 or deck > 1:
		return floor_y - 80.0 + GOLIATH_PLAYER_BODY_HEIGHT
	var clearance := GameState.goliath_clearance_for_world_footprint(world_x - BODY_HALF_WIDTH, BODY_HALF_WIDTH * 2.0)
	if clearance <= 0.0:
		return floor_y - 75.0 + GOLIATH_PLAYER_BODY_HEIGHT
	return floor_y - clearance / 2.4 * 80.0 + GOLIATH_PLAYER_BODY_HEIGHT

func _clamp_player_to_hull_clearance(previous_x: float, desired_x: float, deck: int) -> float:
	if deck < 0 or deck > 1 or is_equal_approx(previous_x, desired_x):
		return desired_x
	var distance := absf(desired_x - previous_x)
	var direction := signf(desired_x - previous_x)
	var steps := maxi(1, int(ceil(distance / 4.0)))
	var last_valid_x := previous_x
	var previous_valid := _goliath_player_can_occupy_x(previous_x, deck)
	if not previous_valid:
		for step in range(1, steps + 1):
			var exit_candidate := previous_x + direction * distance * float(step) / float(steps)
			if _goliath_player_can_occupy_x(exit_candidate, deck):
				return exit_candidate
		return previous_x
	for step in range(1, steps + 1):
		var candidate := lerpf(previous_x, desired_x, float(step) / float(steps))
		if not _goliath_player_can_occupy_x(candidate, deck):
			return last_valid_x
		last_valid_x = candidate
	return desired_x

func _goliath_ceiling_y_at(world_x: float, deck: int) -> float:
	var floor_y := 320.0 if deck == 1 else 500.0
	if deck < 0 or deck > 1:
		return floor_y - 80.0
	var section := GameState.goliath_module_section_at_x(world_x)
	if section.is_empty():
		return floor_y - 75.0
	var local_x := world_x - float(section.get("start", 0.0))
	var clearance := GameState.goliath_module_clearance_at_local_x(str(section.get("name", "")), local_x)
	return floor_y - clearance / 2.4 * 80.0

func _clamp_player_to_compartment_doors(previous_x: float, desired_x: float, deck: int) -> float:
	if is_equal_approx(previous_x, desired_x) or deck < 0 or deck > 1:
		return desired_x
	var layout := GameState.goliath_compartment_layout()
	var deck_layout: Array[Dictionary] = []
	for compartment in layout:
		if int(compartment["deck"]) == deck:
			deck_layout.append(compartment)
	const PLAYER_DOOR_CLEARANCE := 24.0
	var clamped_x := desired_x
	for index in range(deck_layout.size() - 1):
		var left: Dictionary = deck_layout[index]
		var right: Dictionary = deck_layout[index + 1]
		var left_module := str(left["module"])
		var right_module := str(right["module"])
		var left_bay := int(left["bay"])
		var right_bay := int(right["bay"])
		if GameState.goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay):
			continue
		var boundary_x := float(right["x"])
		if desired_x > previous_x and previous_x <= boundary_x and clamped_x > boundary_x - PLAYER_DOOR_CLEARANCE:
			clamped_x = minf(clamped_x, boundary_x - PLAYER_DOOR_CLEARANCE)
		elif desired_x < previous_x and previous_x >= boundary_x and clamped_x < boundary_x + PLAYER_DOOR_CLEARANCE:
			clamped_x = maxf(clamped_x, boundary_x + PLAYER_DOOR_CLEARANCE)
	return clamped_x

func _safe_connector_landing_x(connector_x: float, destination_deck: int, connector_name: String = "") -> float:
	var floor_y := 320.0 if destination_deck == 1 else 500.0
	var candidates: Array[float] = [connector_x, connector_x - 48.0, connector_x + 48.0, connector_x - 96.0, connector_x + 96.0, connector_x - 144.0, connector_x + 144.0]
	for candidate in candidates:
		candidate = clampf(candidate, 100.0, _ship_length() - 100.0)
		if not _goliath_player_can_occupy_x(candidate, destination_deck):
			continue
		var player_footprint := Rect2(Vector2(candidate - 18.0, floor_y - GOLIATH_PLAYER_BODY_HEIGHT), Vector2(36.0, GOLIATH_PLAYER_BODY_HEIGHT))
		var blocked := false
		for item in interactables:
			if not bool(item.get("blocks_floor", false)):
				continue
			if bool(item.get("deck_connector", false)) or str(item.get("name", "")) == connector_name or str(item.get("name", "")) == "DECK ELEVATOR":
				continue
			var item_rect: Rect2 = item["rect"]
			if player_footprint.intersects(item_rect):
				blocked = true
				break
		if not blocked:
			return candidate
	return -1.0

func _toggle_cutaway() -> void:
	cutaway_enabled = not cutaway_enabled
	if is_instance_valid(cutaway_toggle_button):
		cutaway_toggle_button.text = "CUTAWAY // ON" if cutaway_enabled else "CUTAWAY // OFF"
	notice = "CUTAWAY PLANNER // MODULE BAYS, DECK PASSAGES AND CONNECTORS VISIBLE" if cutaway_enabled else "CUTAWAY PLANNER // STANDARD WALKABLE VIEW"
	queue_redraw()

func _cutaway_compartment_layout() -> Array[Dictionary]:
	return GameState.goliath_compartment_layout()

func _open_compartment_planner() -> void:
	var existing := get_node_or_null("CompartmentPlannerLayer")
	if existing != null:
		existing.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "CompartmentPlannerLayer"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(260.0, 105.0)
	panel.size = Vector2(760.0, 510.0)
	layer.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	var heading := Label.new()
	heading.text = "GOLIATH COMPARTMENT PLAN // TWO-DECK OPERATIONS"
	heading.add_theme_font_size_override("font_size", 18)
	box.add_child(heading)
	var guidance := Label.new()
	guidance.text = "Create or merge physical bays with ADD ROOM / MERGE NEXT ROOM, adjust wall positions, assign operational roles and control doors. Walls require 180 units of clearance and cannot cross existing fit-out; affected door states reset open after a topology edit. Bay roles follow rooms when boundaries move, split or merge. Physical vertical links remain governed by the construction catalogue."
	guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(guidance)
	var role_guide := Label.new()
	role_guide.name = "CompartmentRoleGuide"
	role_guide.text = "ROLE EFFECTS // COMMAND + POWER: ENERGY REGEN • FABRICATION: CUSTOM HULL COST • REPAIR + MEDICAL + UTILITY: PILOT REPAIR • CREW: JOCKEY XP • CARGO: RESOURCE INTAKE • SECURITY: BOARDING DAMAGE REDUCTION • SENSOR: SENSOR EFFECTIVENESS. EACH ASSIGNED BAY ADDS 2%, CAPPED AT 10% PER ROLE."
	role_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_guide.add_theme_font_size_override("font_size", 11)
	role_guide.add_theme_color_override("font_color", Color("#a8bad0"))
	box.add_child(role_guide)
	var layout := _cutaway_compartment_layout()
	for deck in range(2):
		var deck_layout: Array[Dictionary] = []
		for compartment in layout:
			if int(compartment["deck"]) == deck:
				deck_layout.append(compartment)
		for compartment_index in range(deck_layout.size()):
			var compartment: Dictionary = deck_layout[compartment_index]
			var module_name := str(compartment["module"])
			var bay_index := int(compartment["bay"])
			var row := HBoxContainer.new()
			box.add_child(row)
			var label := Label.new()
			label.text = "DECK %d // %s // BAY %02d" % [deck + 1, module_name.to_upper(), bay_index + 1]
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(label)
			var role_picker := OptionButton.new()
			for role in GameState.GOLIATH_COMPARTMENT_ROLES:
				role_picker.add_item(role)
			var current_role := GameState.goliath_compartment_role(module_name, deck, bay_index)
			role_picker.select(maxi(0, GameState.GOLIATH_COMPARTMENT_ROLES.find(current_role)))
			role_picker.item_selected.connect(_set_compartment_role.bind(module_name, deck, bay_index))
			role_picker.custom_minimum_size = Vector2(150.0, 38.0)
			row.add_child(role_picker)
			var door_button := Button.new()
			door_button.name = "CompartmentDoor_D%d_B%d" % [deck + 1, compartment_index + 1]
			door_button.custom_minimum_size = Vector2(145.0, 38.0)
			if compartment_index + 1 < deck_layout.size():
				var next_compartment: Dictionary = deck_layout[compartment_index + 1]
				var next_module := str(next_compartment["module"])
				var next_bay := int(next_compartment["bay"])
				var door_open := GameState.goliath_compartment_door_open(module_name, deck, bay_index, next_module, next_bay)
				door_button.text = "DOOR TO NEXT // " + ("OPEN" if door_open else "CLOSED")
				door_button.pressed.connect(_toggle_compartment_door.bind(module_name, deck, bay_index, next_module, next_bay, door_button))
			else:
				door_button.text = "END OF DECK"
				door_button.disabled = true
			row.add_child(door_button)
			var build_here_button := Button.new()
			build_here_button.text = "BUILD HERE"
			build_here_button.custom_minimum_size = Vector2(105.0, 38.0)
			build_here_button.pressed.connect(_select_compartment_for_building.bind(module_name, deck, bay_index))
			row.add_child(build_here_button)
			var contents := GameState.goliath_compartment_contents(module_name, deck, bay_index)
			var contents_entries: Array[String] = []
			for furnishing_name in contents.get("furnishings", []):
				contents_entries.append(str(furnishing_name).to_upper())
			for installation_name in contents.get("installations", []):
				contents_entries.append(str(installation_name).to_upper())
			var contents_label := Label.new()
			contents_label.add_theme_font_size_override("font_size", 11)
			contents_label.add_theme_color_override("font_color", Color("#a8bad0"))
			contents_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			contents_label.text = "ROOM CONTENTS // " + (", ".join(PackedStringArray(contents_entries)) if not contents_entries.is_empty() else "EMPTY / READY FOR FIT-OUT")
			box.add_child(contents_label)
	var partition_heading := Label.new()
	partition_heading.text = "EDITABLE DECK PARTITIONS // ADJUST BAY BOUNDARIES WITH STRUCTURAL CLEARANCE"
	partition_heading.add_theme_color_override("font_color", Color("#67dcd4"))
	box.add_child(partition_heading)
	var module_list: Array = GameState.goliath.get("modules", [])
	for module_index in range(module_list.size()):
		var partition_module := str(module_list[module_index])
		var partition_length := 1000.0 if module_index < 3 else float(GameState.goliath_module_spec(partition_module).get("length", 420.0))
		for partition_deck in range(2):
			var partition_positions: Array[float] = GameState.goliath_compartment_partition_positions(partition_module, partition_deck)
			for boundary_index in range(partition_positions.size()):
				var minimum_position := 180.0 if boundary_index == 0 else partition_positions[boundary_index - 1] + 180.0
				var maximum_position := partition_length - 180.0 if boundary_index == partition_positions.size() - 1 else partition_positions[boundary_index + 1] - 180.0
				var partition_row := HBoxContainer.new()
				partition_row.add_theme_constant_override("separation", 10)
				box.add_child(partition_row)
				var partition_label := Label.new()
				partition_label.text = "DECK %d // %s // PARTITION %02d // LOCAL X" % [partition_deck + 1, partition_module.to_upper(), boundary_index + 1]
				partition_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				partition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				partition_row.add_child(partition_label)
				var partition_control := SpinBox.new()
				partition_control.name = "CompartmentPartition_D%d_%s_%02d" % [partition_deck + 1, partition_module.replace(" ", ""), boundary_index + 1]
				partition_control.min_value = minimum_position
				partition_control.max_value = maximum_position
				partition_control.step = 10.0
				partition_control.value = partition_positions[boundary_index]
				partition_control.custom_minimum_size = Vector2(155.0, 38.0)
				partition_control.value_changed.connect(_set_compartment_partition.bind(partition_module, partition_deck, boundary_index, partition_control))
				partition_row.add_child(partition_control)
				var merge_button := Button.new()
				merge_button.name = "CompartmentMerge_D%d_%s_%02d" % [partition_deck + 1, partition_module.replace(" ", ""), boundary_index + 1]
				merge_button.text = "MERGE NEXT ROOM"
				merge_button.custom_minimum_size = Vector2(145.0, 38.0)
				merge_button.pressed.connect(_remove_compartment_partition.bind(partition_module, partition_deck, boundary_index))
				partition_row.add_child(merge_button)
			var add_room_row := HBoxContainer.new()
			add_room_row.add_theme_constant_override("separation", 8)
			box.add_child(add_room_row)
			var room_count_label := Label.new()
			room_count_label.text = "DECK %d // %s // %d BAYS" % [partition_deck + 1, partition_module.to_upper(), partition_positions.size() + 1]
			room_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			room_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			add_room_row.add_child(room_count_label)
			var add_room_button := Button.new()
			add_room_button.name = "CompartmentAddRoom_D%d_%s" % [partition_deck + 1, partition_module.replace(" ", "")]
			add_room_button.text = "ADD ROOM"
			add_room_button.custom_minimum_size = Vector2(145.0, 38.0)
			var maximum_boundaries := mini(4, maxi(0, int(floor(partition_length / 180.0)) - 1))
			add_room_button.disabled = partition_positions.size() >= maximum_boundaries
			add_room_button.pressed.connect(_add_compartment_partition.bind(partition_module, partition_deck))
			add_room_row.add_child(add_room_button)
	var connector_records: Array[Dictionary] = GameState.goliath_deck_connector_records()
	var connector_heading := Label.new()
	connector_heading.text = "PHYSICAL VERTICAL LINKS // SELECTIVELY OPEN OR SEAL EACH INSTALLED CONNECTOR"
	connector_heading.add_theme_color_override("font_color", Color("#67dcd4"))
	box.add_child(connector_heading)
	for connector_record in connector_records:
		var connector_name := str(connector_record.get("name", "UNKNOWN LINK"))
		var connector_position: Vector2 = connector_record.get("position", Vector2.ZERO)
		var connector_row := HBoxContainer.new()
		box.add_child(connector_row)
		var connector_detail := Label.new()
		connector_detail.text = "%s // %s // X %.0f" % [connector_name.to_upper(), _compartment_label_at_x(connector_position.x), connector_position.x]
		connector_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		connector_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		connector_row.add_child(connector_detail)
		var connector_button := Button.new()
		connector_button.name = "VerticalLink_" + connector_name.replace(" ", "")
		connector_button.custom_minimum_size = Vector2(150.0, 38.0)
		connector_button.text = "LINK // " + ("OPEN" if bool(connector_record.get("open", true)) else "SEALED")
		connector_button.pressed.connect(_toggle_deck_connector.bind(connector_name, connector_button))
		connector_row.add_child(connector_button)
	compartment_connectivity_label = Label.new()
	compartment_connectivity_label.name = "CompartmentConnectivityStatus"
	compartment_connectivity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compartment_connectivity_label.add_theme_font_size_override("font_size", 13)
	box.add_child(compartment_connectivity_label)
	_refresh_compartment_connectivity_label()
	var close := Button.new()
	close.text = "CLOSE COMPARTMENT PLAN"
	close.pressed.connect(func(): layer.queue_free())
	box.add_child(close)

func _add_compartment_partition(module_name: String, deck: int) -> void:
	var module_index := (GameState.goliath.get("modules", []) as Array).find(module_name)
	if module_index < 0:
		return
	var module_length := 1000.0 if module_index < 3 else float(GameState.goliath_module_spec(module_name).get("length", 420.0))
	var boundaries: Array[float] = GameState.goliath_compartment_partition_positions(module_name, deck)
	var positions: Array[float] = [0.0]
	positions.append_array(boundaries)
	positions.append(module_length)
	var widest_start := 0.0
	var widest_width := 0.0
	for index in range(positions.size() - 1):
		var width := positions[index + 1] - positions[index]
		if width > widest_width:
			widest_width = width
			widest_start = positions[index]
	if widest_width < 360.0:
		notice = "ROOM EXPANSION BLOCKED // EACH NEW BAY REQUIRES 180 UNITS OF STRUCTURAL CLEARANCE"
		queue_redraw()
		return
	var split_position := widest_start + widest_width * 0.5
	if GameState.add_goliath_compartment_partition(module_name, deck, split_position):
		notice = "%s // DECK %d ROOM SPLIT CREATED" % [module_name.to_upper(), deck + 1]
		var layer := get_node_or_null("CompartmentPlannerLayer")
		if layer != null:
			layer.queue_free()
		_open_compartment_planner()
		queue_redraw()
	else:
		notice = "ROOM EXPANSION BLOCKED // MOVE FIT-OUT CLEAR OF THE PROPOSED WALL"
		queue_redraw()

func _remove_compartment_partition(module_name: String, deck: int, boundary_index: int) -> void:
	if GameState.remove_goliath_compartment_partition(module_name, deck, boundary_index):
		notice = "%s // DECK %d ADJACENT ROOMS MERGED" % [module_name.to_upper(), deck + 1]
		var layer := get_node_or_null("CompartmentPlannerLayer")
		if layer != null:
			layer.queue_free()
		_open_compartment_planner()
		queue_redraw()

func _toggle_deck_connector(connector_name: String, button: Button) -> void:
	var next_open := not GameState.goliath_deck_connector_is_open(connector_name)
	if not next_open and _player_blocks_vertical_connector_closure(connector_name):
		notice = "VERTICAL LINK CLOSURE BLOCKED // MOVE CLEAR OF THE ACCESS PLATFORM BEFORE SEALING"
		queue_redraw()
		return
	if GameState.set_goliath_deck_connector_open(connector_name, next_open):
		button.text = "LINK // " + ("OPEN" if next_open else "SEALED")
		notice = "%s // VERTICAL PASSAGE %s" % [connector_name.to_upper(), "OPEN" if next_open else "SEALED"]
		_refresh_compartment_connectivity_label()
		queue_redraw()

func _player_blocks_vertical_connector_closure(connector_name: String) -> bool:
	for connector_record in GameState.goliath_deck_connector_records():
		if str(connector_record.get("name", "")) != connector_name:
			continue
		var connector_position: Vector2 = connector_record.get("position", Vector2.ZERO)
		return absf(player.x - connector_position.x) < 48.0
	return false

func _toggle_compartment_door(left_module: String, deck: int, left_bay: int, right_module: String, right_bay: int, button: Button) -> void:
	var next_open := not GameState.goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay)
	if not next_open and _player_blocks_door_closure(deck, right_module, right_bay):
		notice = "DOOR CLOSURE BLOCKED // MOVE CLEAR OF THE THRESHOLD BEFORE SEALING THIS COMPARTMENT"
		queue_redraw()
		return
	if GameState.set_goliath_compartment_door(left_module, deck, left_bay, right_module, right_bay, next_open):
		button.text = "DOOR TO NEXT // " + ("OPEN" if next_open else "CLOSED")
		notice = "%s BAY %d / %s BAY %d // DOOR %s" % [left_module.to_upper(), left_bay + 1, right_module.to_upper(), right_bay + 1, "OPEN" if next_open else "CLOSED"]
		_refresh_compartment_connectivity_label()
		queue_redraw()

func _player_blocks_door_closure(deck: int, right_module: String, right_bay: int) -> bool:
	if player_deck != deck:
		return false
	for compartment in _cutaway_compartment_layout():
		if int(compartment["deck"]) != deck:
			continue
		if str(compartment["module"]) != right_module or int(compartment["bay"]) != right_bay:
			continue
		var boundary_x := float(compartment["x"])
		return absf(player.x - boundary_x) < 42.0
	return false

func _refresh_compartment_connectivity_label() -> void:
	if not is_instance_valid(compartment_connectivity_label):
		return
	if GameState.goliath_compartment_plan_connected():
		compartment_connectivity_label.text = "CONNECTIVITY // ALL COMPARTMENTS REACHABLE THROUGH OPEN DOORS AND INSTALLED DECK LINKS"
		compartment_connectivity_label.add_theme_color_override("font_color", Color("#69d9a7"))
	else:
		compartment_connectivity_label.text = "WARNING // ISOLATED COMPARTMENT DETECTED // OPEN A PLANNED DOOR OR INSTALL AN ADDITIONAL VERTICAL LINK"
		compartment_connectivity_label.add_theme_color_override("font_color", Color("#f07872"))

func _set_compartment_partition(local_position: float, module_name: String, deck: int, boundary_index: int, control: SpinBox) -> void:
	if GameState.set_goliath_compartment_partition(module_name, deck, boundary_index, local_position):
		notice = "%s // DECK %d PARTITION %d MOVED TO X %.0f" % [module_name.to_upper(), deck + 1, boundary_index + 1, local_position]
		_refresh_compartment_connectivity_label()
		queue_redraw()
		return
	var current_positions: Array[float] = GameState.goliath_compartment_partition_positions(module_name, deck)
	if boundary_index >= 0 and boundary_index < current_positions.size():
		control.set_value_no_signal(current_positions[boundary_index])
	notice = "PARTITION MOVE REJECTED // MAINTAIN 180-UNIT MINIMUM BAY CLEARANCE"
	queue_redraw()

func _select_compartment_for_building(module_name: String, deck: int, bay_index: int) -> void:
	preferred_build_compartment = {"module":module_name,"deck":deck,"bay":bay_index}
	notice = "ROOM BUILD TARGET // DECK %d // %s // BAY %02d" % [deck + 1, module_name.to_upper(), bay_index + 1]
	var planner := get_node_or_null("CompartmentPlannerLayer")
	if planner != null:
		planner.queue_free()
	call_deferred("_open_build_menu")

func _set_compartment_role(selected_index_value: int, module_name: String, deck: int, bay_index: int) -> void:
	if selected_index_value < 0 or selected_index_value >= GameState.GOLIATH_COMPARTMENT_ROLES.size():
		return
	var role := GameState.GOLIATH_COMPARTMENT_ROLES[selected_index_value]
	if GameState.set_goliath_compartment_role(module_name, deck, bay_index, role):
		notice = "%s // DECK %d BAY %d ASSIGNED %s" % [module_name.to_upper(), deck + 1, bay_index + 1, role]
	else:
		notice = "COMPARTMENT ASSIGNMENT REJECTED // INVALID HULL BAY"
	queue_redraw()

func _compartment_label_at_x(world_x: float) -> String:
	for compartment in _cutaway_compartment_layout():
		var bay_start := float(compartment["x"])
		var bay_end := bay_start + float(compartment["width"])
		if world_x >= bay_start and world_x <= bay_end:
			return "%s BAY %02d" % [str(compartment["module"]).to_upper(), int(compartment["bay"]) + 1]
	return "UNMAPPED HULL SECTION"


func _compartment_wall_render_records() -> Array[Dictionary]:
	var layout: Array[Dictionary] = GameState.goliath_compartment_layout()
	var records: Array[Dictionary] = []
	for deck in range(2):
		var deck_layout: Array[Dictionary] = []
		for compartment in layout:
			if int(compartment.get("deck", -1)) == deck:
				deck_layout.append(compartment)
		for index in range(deck_layout.size() - 1):
			var left: Dictionary = deck_layout[index]
			var right: Dictionary = deck_layout[index + 1]
			var left_module := str(left.get("module", ""))
			var right_module := str(right.get("module", ""))
			var left_bay := int(left.get("bay", -1))
			var right_bay := int(right.get("bay", -1))
			var floor_y := 320.0 if deck == 1 else 505.0
			var ceiling_y := 115.0 if deck == 1 else 320.0
			var opening_height := minf(112.0, floor_y - ceiling_y - 24.0)
			var door_open := GameState.goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay)
			records.append({
				"deck":deck,
				"boundary_x":float(right.get("x", 0.0)),
				"ceiling_y":ceiling_y,
				"floor_y":floor_y,
				"opening_top":floor_y - opening_height,
				"open":door_open,
				"left_module":left_module,
				"left_bay":left_bay,
				"right_module":right_module,
				"right_bay":right_bay
			})
	return records

func _module_contour_offset_at(spec: Dictionary, contour_key: String, normalized_x: float) -> float:
	var contour: Array = spec.get(contour_key, [])
	if contour.size() < 2:
		return 0.0
	var x_key := "geometry_lower_contour_x" if contour_key == "geometry_lower_contour" else "geometry_contour_x"
	var x_positions: Array = spec.get(x_key, spec.get("geometry_contour_x", []))
	var sample_x := clampf(normalized_x, 0.0, 100.0)
	for index in range(contour.size() - 1):
		var left_x := float(x_positions[index]) if x_positions.size() == contour.size() else 100.0 * float(index) / float(contour.size() - 1)
		var right_x := float(x_positions[index + 1]) if x_positions.size() == contour.size() else 100.0 * float(index + 1) / float(contour.size() - 1)
		if sample_x <= right_x:
			var amount := clampf((sample_x - left_x) / maxf(0.001, right_x - left_x), 0.0, 1.0)
			return lerpf(float(contour[index]), float(contour[index + 1]), amount)
	return float(contour[contour.size() - 1])

func _draw_compartment_architecture() -> void:
	for record in _compartment_wall_render_records():
		var boundary_x := float(record.get("boundary_x", 0.0)) - camera_x
		if boundary_x < -24.0 or boundary_x > 1304.0:
			continue
		var ceiling_y := float(record.get("ceiling_y", 0.0))
		var floor_y := float(record.get("floor_y", 0.0))
		var opening_top := float(record.get("opening_top", floor_y - 112.0))
		if bool(record.get("open", true)):
			draw_rect(Rect2(boundary_x - 7.0, ceiling_y, 14.0, opening_top - ceiling_y), Color("#29475b"))
			draw_rect(Rect2(boundary_x - 10.0, ceiling_y, 20.0, opening_top - ceiling_y), Color("#76a8b8"), false, 2.0)
			draw_line(Vector2(boundary_x - 18.0, opening_top), Vector2(boundary_x + 18.0, opening_top), Color("#69d9a7"), 3.0)
			draw_line(Vector2(boundary_x - 18.0, floor_y - 4.0), Vector2(boundary_x + 18.0, floor_y - 4.0), Color("#69d9a7"), 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(boundary_x + 13.0, opening_top + 22.0), "OPEN", HORIZONTAL_ALIGNMENT_LEFT, 48.0, 8, Color("#69d9a7"))
		else:
			draw_rect(Rect2(boundary_x - 9.0, ceiling_y, 18.0, floor_y - ceiling_y), Color("#472d38"))
			draw_rect(Rect2(boundary_x - 9.0, ceiling_y, 18.0, floor_y - ceiling_y), Color("#f07872"), false, 2.0)
			for slash_index in range(3):
				var slash_y := ceiling_y + 24.0 + float(slash_index) * (floor_y - ceiling_y - 48.0) / 2.0
				draw_line(Vector2(boundary_x - 7.0, slash_y + 7.0), Vector2(boundary_x + 7.0, slash_y - 7.0), Color("#f5b0a8"), 2.0)
			draw_string(ThemeDB.fallback_font, Vector2(boundary_x + 14.0, floor_y - 18.0), "SEALED", HORIZONTAL_ALIGNMENT_LEFT, 54.0, 8, Color("#f07872"))

func _draw_cutaway_overlay() -> void:
	var layout := _cutaway_compartment_layout()
	for compartment in layout:
		var deck := int(compartment["deck"])
		var bay_x := float(compartment["x"]) - camera_x
		var bay_width := float(compartment["width"])
		if bay_x + bay_width < 0.0 or bay_x > 1280.0:
			continue
		var bay_top := 132.0 if deck == 1 else 510.0
		var bay_bottom := 315.0 if deck == 1 else 710.0
		var bay_rect := Rect2(bay_x, bay_top, bay_width, bay_bottom - bay_top)
		var tint := Color(0.12, 0.48, 0.58, 0.055) if int(compartment["bay"]) % 2 == 0 else Color(0.65, 0.43, 0.18, 0.045)
		draw_rect(bay_rect, tint)
		draw_rect(bay_rect, Color(0.42, 0.76, 0.82, 0.48), false, 1.0)
		var module_label := str(compartment["module"]).to_upper()
		var bay_label := "%s // BAY %02d" % [module_label, int(compartment["bay"]) + 1]
		draw_string(ThemeDB.fallback_font, Vector2(bay_x + 12.0, bay_top + 20.0), bay_label, HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, bay_width - 24.0), 10, Color("#9bdce2"))
		var assigned_role := GameState.goliath_compartment_role(str(compartment["module"]), deck, int(compartment["bay"]))
		draw_string(ThemeDB.fallback_font, Vector2(bay_x + 12.0, bay_top + 38.0), assigned_role, HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, bay_width - 24.0), 12, Color("#f4c66e") if assigned_role != "UNASSIGNED" else Color("#7895a8"))
		draw_line(Vector2(bay_x + 12.0, bay_bottom - 24.0), Vector2(bay_x + bay_width - 12.0, bay_bottom - 24.0), Color(0.45, 0.86, 0.82, 0.5), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(bay_x + 14.0, bay_bottom - 31.0), "WALKABLE SPINE", HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, bay_width - 28.0), 9, Color("#72c9c7"))
	for deck in range(2):
		var deck_layout: Array[Dictionary] = []
		for compartment in layout:
			if int(compartment["deck"]) == deck:
				deck_layout.append(compartment)
		for door_index in range(deck_layout.size() - 1):
			var left: Dictionary = deck_layout[door_index]
			var right: Dictionary = deck_layout[door_index + 1]
			var left_module := str(left["module"])
			var right_module := str(right["module"])
			var left_bay := int(left["bay"])
			var right_bay := int(right["bay"])
			var door_open := GameState.goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay)
			var boundary_x := float(right["x"]) - camera_x
			if boundary_x < -30.0 or boundary_x > 1310.0:
				continue
			var door_top := 132.0 if deck == 1 else 505.0
			var door_bottom := 315.0 if deck == 1 else 710.0
			var center_y := (door_top + door_bottom) * 0.5
			var door_color := Color("#69d9a7") if door_open else Color("#f07872")
			if door_open:
				draw_line(Vector2(boundary_x, door_top), Vector2(boundary_x, center_y - 22.0), door_color, 5.0)
				draw_line(Vector2(boundary_x, center_y + 22.0), Vector2(boundary_x, door_bottom), door_color, 5.0)
				draw_circle(Vector2(boundary_x, center_y), 6.0, door_color)
			else:
				draw_rect(Rect2(boundary_x - 7.0, door_top, 14.0, door_bottom - door_top), Color(0.45, 0.18, 0.2, 0.92))
				draw_line(Vector2(boundary_x - 12.0, door_top + 8.0), Vector2(boundary_x + 12.0, door_top + 8.0), door_color, 3.0)
				draw_line(Vector2(boundary_x - 12.0, door_bottom - 8.0), Vector2(boundary_x + 12.0, door_bottom - 8.0), door_color, 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(boundary_x + 15.0, center_y + 4.0), "OPEN" if door_open else "SEALED", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 9, door_color)
	for item in interactables:
		if not bool(item.get("deck_connector", false)) and str(item.get("name", "")) != "DECK ELEVATOR":
			continue
		var connector_rect: Rect2 = item["rect"]
		var connector_x := connector_rect.get_center().x - camera_x
		if connector_x < -40.0 or connector_x > 1320.0:
			continue
		var connector_open := GameState.goliath_deck_connector_is_open(str(item["name"]))
		var connector_color := Color("#f4c66e") if connector_open else Color("#f07872")
		draw_line(Vector2(connector_x, 300.0), Vector2(connector_x, 535.0), connector_color, 3.0 if connector_open else 1.5)
		draw_circle(Vector2(connector_x, 320.0), 7.0, connector_color)
		draw_circle(Vector2(connector_x, 505.0), 7.0, connector_color)
		draw_string(ThemeDB.fallback_font, Vector2(connector_x + 10.0, 420.0), "LINK OPEN" if connector_open else "LINK SEALED", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 9, connector_color)

func _toggle_morrow_auto_voice() -> void:
	morrow_auto_voice_enabled = not morrow_auto_voice_enabled
	if is_instance_valid(morrow_auto_voice_button):
		morrow_auto_voice_button.text = "AUTO VOICE // ON" if morrow_auto_voice_enabled else "AUTO VOICE // OFF"
	if not morrow_auto_voice_enabled:
		morrow_pending_event_line = ""
		DisplayServer.tts_stop()

func _morrow_event_state() -> Dictionary:
	if GameState.breach_active:
		return {"key":"BOARDING_BREACH","line":"Morrow alert. Hostile boarders have entered the Goliath. Protect the core and intercept the breach team."}
	if GameState.goliath_integrity <= 30:
		return {"key":"HULL_CRITICAL","line":"Morrow alert. Goliath hull integrity is critical. Proceed to the Construction Bay for repairs."}
	if GameState.pilot_integrity <= 30:
		return {"key":"PILOT_CRITICAL","line":"Morrow alert. Pilot Mech integrity is critical. The Repair Gantry is recommended before redeployment."}
	var disabled_systems: Array[String] = []
	for system_name in GameState.goliath.get("installed", []):
		if GameState.goliath_installation_integrity(str(system_name)) <= 0:
			disabled_systems.append(str(system_name))
	if not disabled_systems.is_empty():
		return {"key":"INSTALLATIONS_OFFLINE:" + "|".join(disabled_systems),"line":"Morrow alert. Critical ship installations are offline: " + ", ".join(disabled_systems) + ". Review the Security Console and Construction Bay."}
	return {"key":"STABLE","line":""}

func _monitor_morrow_events(delta: float) -> void:
	morrow_event_check_timer -= delta
	morrow_event_voice_cooldown = maxf(0.0, morrow_event_voice_cooldown - delta)
	if morrow_event_check_timer <= 0.0:
		morrow_event_check_timer = 0.5
		var event_state := _morrow_event_state()
		var event_key := str(event_state.get("key", "STABLE"))
		if event_key != morrow_last_event_key:
			morrow_last_event_key = event_key
			if morrow_auto_voice_enabled and event_key != "STABLE":
				morrow_pending_event_line = str(event_state.get("line", ""))
	if morrow_auto_voice_enabled and morrow_event_voice_cooldown <= 0.0 and not morrow_pending_event_line.is_empty():
		_speak_morrow_event(morrow_pending_event_line)
		morrow_pending_event_line = ""
		morrow_event_voice_cooldown = 5.0

func _speak_morrow_event(line: String) -> void:
	var voices: Array = DisplayServer.tts_get_voices()
	if voices.is_empty():
		notice = "MORROW EVENT VOICE // NO SYSTEM SPEECH ENGINE AVAILABLE"
		return
	var voice_id := str(voices[0].get("id", ""))
	for voice in voices:
		if str(voice.get("language", "")).to_lower().begins_with("en"):
			voice_id = str(voice.get("id", voice_id))
			break
	if voice_id.is_empty():
		notice = "MORROW EVENT VOICE // NO COMPATIBLE VOICE FOUND"
		return
	DisplayServer.tts_speak(line, voice_id, 58, 0.9, 0.92, 1, true)
	notice = "MORROW EVENT VOICE // PRIORITY ALERT TRANSMITTING"

func _morrow_contextual_line() -> String:
	if GameState.breach_active:
		return "MORROW // BOARDING ALERT: protect the core and intercept active boarders."
	if GameState.goliath_integrity <= 30:
		return "MORROW // HULL INTEGRITY CRITICAL: Construction Bay repair is the immediate priority."
	if GameState.pilot_integrity <= 30:
		return "MORROW // PILOT INTEGRITY CRITICAL: use the Repair Gantry before redeployment."
	var active_floor := 320.0 if player_deck == 1 else 500.0
	var nearest_name := ""
	var nearest_distance := 285.0
	var nearest_detail := ""
	for item in interactables:
		var item_rect: Rect2 = item["rect"]
		var item_center := item_rect.get_center()
		if absf(item_center.y - active_floor) > 110.0:
			continue
		var distance := player.distance_to(item_center)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_name = str(item["name"])
			nearest_detail = str(item.get("detail", ""))
	if nearest_name != "":
		var object_spec := GameState.goliath_interior_object_spec(nearest_name)
		if not object_spec.is_empty():
			nearest_detail = str(object_spec.get("function", nearest_detail))
		return "MORROW // %s: %s" % [nearest_name.to_upper(), nearest_detail]
	var unassigned_bays := 0
	for compartment in _cutaway_compartment_layout():
		if GameState.goliath_compartment_role(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"])) == "UNASSIGNED":
			unassigned_bays += 1
	if unassigned_bays > 0:
		return "MORROW // %d COMPARTMENT BAYS UNASSIGNED // OPEN COMPARTMENT PLAN TO DEFINE THEIR OPERATIONAL PURPOSES." % unassigned_bays
	return "MORROW // " + GameState.morrow_shipwide_status()

func _ship_length() -> float:
	return GameState.goliath_ship_length()

func _interact() -> void:
	for item in interactables:
		var r: Rect2 = item["rect"]
		if player.distance_to(r.get_center()) < 155.0:
			var installation_key := str(item["name"]).to_lower().capitalize()
			if GameState.is_goliath_installation_built(installation_key) and not GameState.has_goliath_installation(installation_key):
				notice = "%s DISABLED // REPAIR AT CONSTRUCTION BAY" % installation_key.to_upper()
				queue_redraw()
				return
			notice = str(item["name"]) + " // " + str(item["detail"])
			if bool(item.get("deck_connector", false)) or str(item["name"]) == "DECK ELEVATOR":
				var connector_access: Dictionary = GameState.goliath_deck_connector_access(player.x, 100.0, str(item["name"]))
				if connector_access.is_empty():
					notice = "VERTICAL TRANSFER UNAVAILABLE // NO CONNECTOR AT THIS POSITION"
					queue_redraw()
					return
				var connector_position: Vector2 = connector_access["position"]
				var destination_deck := 1 - player_deck
				var landing_x := _safe_connector_landing_x(connector_position.x, destination_deck, str(item["name"]))
				if landing_x < 0.0:
					notice = "VERTICAL TRANSFER BLOCKED // DESTINATION LANDING OBSTRUCTED"
					queue_redraw()
					return
				player_deck = destination_deck
				player.x = landing_x
				player.y = 320.0 if player_deck == 1 else 500.0
				velocity = Vector2.ZERO
				camera_x = clampf(player.x - 400.0, 0.0, _ship_length() - 1280.0)
				notice = "%s // %s DECK TRANSFER // %s" % [str(item["name"]).to_upper(), "UPPER" if player_deck == 1 else "LOWER", str(connector_access["lower_compartment"])]
				queue_redraw()
				return
			match str(item["name"]):
				"FABRICATION BAY":
					_upgrade_station("fabrication", 120)
				"REPAIR GANTRY":
					_repair_pilot_mech()
				"RECON ARRAY":
					_upgrade_station("vision", 100)
				"RESOURCE RECLAIMER":
					_upgrade_station("resource_intake", 140)
				"DEPLOYMENT CONSOLE":
					get_tree().change_scene_to_file("res://lane_battler.tscn")
				"COCKPIT":
					GameState.save_profile()
					get_tree().change_scene_to_file("res://campaign.tscn")
				"CONSTRUCTION BAY":
					_open_build_menu()
				"MORROW // SHIP INTELLIGENCE":
					_open_morrow_dialogue()
				"SECURITY CONSOLE":
					if GameState.breach_active:
						get_tree().change_scene_to_file("res://boarding_defense.tscn")
					else:
						notice = "SECURITY CONSOLE // ALL DECKS SECURE // NO ACTIVE BOARDING ALERT"
				"SHIELD PROJECTOR", "COMMAND UPLINK", "SALVAGE PROCESSOR", "BULKHEAD GRID", "AUTOMATED SENTRY", "SIGNAL SCRAMBLER":
					notice = str(item["name"]) + " // " + str(item["detail"]) + " // STATUS: ONLINE"
			queue_redraw()
			return
	notice = "Move close to an installation to inspect it."

func _open_morrow_dialogue() -> void:
	var existing := get_node_or_null("MorrowDialogue")
	if existing != null:
		existing.queue_free()
		return
	var layer := CanvasLayer.new()
	layer.name = "MorrowDialogue"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(330, 70)
	panel.size = Vector2(620, 580)
	layer.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var title := Label.new()
	title.text = "MORROW  //  GOLIATH SHIP INTELLIGENCE"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#62e5dc"))
	box.add_child(title)
	var dialogue := Label.new()
	dialogue.name = "MorrowDialogueText"
	dialogue.text = _morrow_response("GREETING")
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.custom_minimum_size = Vector2(0, 115)
	dialogue.add_theme_font_size_override("font_size", 17)
	box.add_child(dialogue)
	for topic in ["SHIP STATUS", "INTERIOR CONSTRUCTION", "PILOT STATUS", "JOCKEY DEVELOPMENT", "MANUFACTURER NETWORK", "DEPLOYMENT ASSESSMENT", "FIELD CONTRACT", "BOARDING DOCTRINE", "SYSTEM PRIORITY", "MORROW // OPERATIONAL LOG", "VERIFIED CASE INTELLIGENCE", "HULL JOINT DIAGNOSTICS", "COMPARTMENT PLAN", "APPROVED CONTENT ARCHIVE"]:
		var topic_button := Button.new()
		topic_button.text = topic
		topic_button.custom_minimum_size = Vector2(0, 48)
		topic_button.pressed.connect(_set_morrow_topic.bind(topic))
		box.add_child(topic_button)
	var speak_button := Button.new()
	speak_button.name = "MorrowSpeakButton"
	speak_button.text = "HEAR MORROW // SPOKEN RESPONSE"
	speak_button.custom_minimum_size = Vector2(0, 48)
	speak_button.pressed.connect(_speak_morrow_response)
	box.add_child(speak_button)
	var stop_voice_button := Button.new()
	stop_voice_button.name = "MorrowStopVoiceButton"
	stop_voice_button.text = "STOP VOICE"
	stop_voice_button.custom_minimum_size = Vector2(0, 42)
	stop_voice_button.pressed.connect(func(): DisplayServer.tts_stop())
	box.add_child(stop_voice_button)
	if GameState.breach_active:
		var defend := Button.new()
		defend.text = "BOARDING ALERT // DEFEND THE GOLIATH"
		defend.custom_minimum_size = Vector2(0, 52)
		defend.pressed.connect(func(): get_tree().change_scene_to_file("res://boarding_defense.tscn"))
		box.add_child(defend)
	var close := Button.new()
	close.text = "END CONVERSATION"
	close.pressed.connect(func(): layer.queue_free())
	box.add_child(close)

func _speak_morrow_response() -> void:
	var dialogue := get_node_or_null("MorrowDialogue/PanelContainer/ScrollContainer/VBoxContainer/MorrowDialogueText") as Label
	if dialogue == null or dialogue.text.strip_edges().is_empty():
		return
	var voices: Array = DisplayServer.tts_get_voices()
	if voices.is_empty():
		notice = "MORROW VOICE // NO SYSTEM SPEECH ENGINE AVAILABLE"
		queue_redraw()
		return
	var voice_id := str(voices[0].get("id", ""))
	for voice in voices:
		if str(voice.get("language", "")).to_lower().begins_with("en"):
			voice_id = str(voice.get("id", voice_id))
			break
	if voice_id.is_empty():
		notice = "MORROW VOICE // NO COMPATIBLE VOICE FOUND"
		queue_redraw()
		return
	DisplayServer.tts_speak(dialogue.text, voice_id, 58, 0.9, 0.92, 1, true)
	notice = "MORROW VOICE // OPERATIONAL RESPONSE TRANSMITTING"
	queue_redraw()

func _speak_morrow_ambient_guidance() -> void:
	if not is_instance_valid(morrow_ambient_label) or morrow_ambient_label.text.strip_edges().is_empty():
		return
	var voices: Array = DisplayServer.tts_get_voices()
	if voices.is_empty():
		notice = "MORROW VOICE // NO SYSTEM SPEECH ENGINE AVAILABLE"
		queue_redraw()
		return
	var voice_id := str(voices[0].get("id", ""))
	for voice in voices:
		if str(voice.get("language", "")).to_lower().begins_with("en"):
			voice_id = str(voice.get("id", voice_id))
			break
	if voice_id.is_empty():
		notice = "MORROW VOICE // NO COMPATIBLE VOICE FOUND"
		queue_redraw()
		return
	DisplayServer.tts_speak(morrow_ambient_label.text, voice_id, 58, 0.9, 0.92, 1, true)
	notice = "MORROW VOICE // AMBIENT GUIDANCE TRANSMITTING"
	queue_redraw()

func _set_morrow_topic(topic: String) -> void:
	var layer := get_node_or_null("MorrowDialogue")
	if layer == null:
		return
	var dialogue := layer.get_node_or_null("PanelContainer/ScrollContainer/VBoxContainer/MorrowDialogueText") as Label
	if dialogue != null:
		dialogue.text = _morrow_response(topic)

func _morrow_event_assessment(event_text: String) -> String:
	var event_lower := event_text.to_lower()
	if event_lower.contains("boss defeated"):
		return "Assessment: the command threat is neutralized, but the event is not proof that the wider theatre is secure. Confirm extraction conditions and remaining objectives."
	if event_lower.contains("boss phase escalation"):
		return "Assessment: the opponent changed its attack pattern under pressure. Treat the new telegraph cadence as the current threat model; do not reuse the phase-one timing."
	if event_lower.contains("boarding") or event_lower.contains("boarder"):
		return "Assessment: internal security has been tested. Recheck the core route, transfer points and defensive installation integrity before the next deployment."
	if event_lower.contains("repair"):
		return "Assessment: restored integrity improves readiness, but repair completion does not replace a pre-deployment systems check."
	if event_lower.contains("installation"):
		return "Assessment: installation state changes the ship's defensive options. Confirm the system is operational before relying on its support."
	if event_lower.contains("contract") or event_lower.contains("mission"):
		return "Assessment: recorded contract progress should be separated from regional control and organization standing; verify the briefing before committing."
	if event_lower.contains("bounty") or event_lower.contains("set win") or event_lower.contains("set loss"):
		return "Assessment: competitive results are useful evidence of matchup performance, not a universal measure of readiness. Review the opponent's range, your move choices and the next set's conditions."
	if event_lower.contains("regional operation") or event_lower.contains("location support"):
		return "Assessment: regional completion can secure local support, but that advantage is location-bound. Confirm the current theatre before assuming the relationship applies."
	if event_lower.contains("standing") or event_lower.contains("organization"):
		return "Assessment: organizational standing changes access and contract terms. Treat it as a relationship with a specific organization, not a global reputation score."
	if event_lower.contains("capstone") or event_lower.contains("skill unlock") or event_lower.contains("jockey development"):
		return "Assessment: operator development improves the Jockey's own capabilities; it does not change the Pilot Mech's installed hardware. Keep those progression layers distinct."
	if event_lower.contains("world foundry") or event_lower.contains("approved content") or event_lower.contains("content archive"):
		return "Assessment: generated material remains subject to owner review. Only explicitly approved entries belong in the active content archive."
	if event_lower.contains("hull joint") or event_lower.contains("connector"):
		return "Assessment: a valid hull connection is a measured structural relationship. Check connector family, offset, angle and passage width before changing the section order."
	return "Assessment: event retained in the operational record. I will use verified outcomes to refine future recommendations, not infer facts that telemetry has not established."

func _morrow_response(topic: String) -> String:
	var rapport_line := "Operational rapport: %d/100." % GameState.morrow_rapport
	var recent_line := "Most recent event: " + GameState.morrow_recent_event() + "."
	match topic:
		"SHIP STATUS":
			var online_count := 0
			var damaged_systems: Array[String] = []
			for system_name in GameState.goliath.get("installed", []):
				var integrity := GameState.goliath_installation_integrity(str(system_name))
				if integrity > 0:
					online_count += 1
				if integrity < 100:
					damaged_systems.append("%s %d%%" % [str(system_name).to_upper(), integrity])
			var repair_report := "All installed systems report nominal integrity." if damaged_systems.is_empty() else "Systems requiring repair: " + ", ".join(damaged_systems) + "."
			var response := "Hull integrity is %d percent. %d of %d installations are online. %s %s" % [GameState.goliath_integrity, online_count, GameState.goliath.get("installed", []).size(), repair_report, ("Boarders are inside the ship. I need you at the security console." if GameState.breach_active else "No hostile boarding signatures detected.")]
			return "MORROW: %s I am maintaining deck telemetry and routing power around damaged systems. %s" % [response, rapport_line]
		"INTERIOR CONSTRUCTION":
			var modules: Array = GameState.goliath.get("modules", [])
			var compartments: Array[Dictionary] = GameState.goliath_compartment_layout()
			var furnishings: Array = GameState.goliath.get("interior_objects", [])
			var installations: Array = GameState.goliath.get("installed", [])
			var unassigned_bays := 0
			var security_bays := 0
			for compartment in compartments:
				var role := GameState.goliath_compartment_role(str(compartment.get("module", "")), int(compartment.get("deck", 0)), int(compartment.get("bay", 0)))
				if role == "UNASSIGNED":
					unassigned_bays += 1
				elif role == "SECURITY":
					security_bays += 1
			var connector_records: Array[Dictionary] = GameState.goliath_deck_connector_records()
			var open_connectors := 0
			for connector in connector_records:
				if GameState.goliath_deck_connector_is_open(str(connector.get("name", ""))):
					open_connectors += 1
			var layout_state := "connected" if GameState.goliath_compartment_plan_connected() else "has isolated bays"
			var assignment_advice := "All bays have an assigned operational role." if unassigned_bays == 0 else "%d bays still need an operational role; assign them according to the work planned there." % unassigned_bays
			var connector_advice := "All installed vertical connectors are open." if open_connectors == connector_records.size() else "%d of %d vertical connectors are open; sealed links can isolate the decks." % [open_connectors, connector_records.size()]
			return "MORROW: The Goliath currently has %d hull modules, %d physical compartments across both decks, %d furnishings and %d installations; its installation capacity is %d. The compartment plan is %s. %s %d bays are assigned to security, and %s I recommend checking each furnishing footprint and each vertical connection after a hull change. Room roles influence ship operations; they do not replace the physical fit and access checks. %s" % [modules.size(), compartments.size(), furnishings.size(), installations.size(), GameState.goliath_installation_capacity(), layout_state, assignment_advice, security_bays, connector_advice, rapport_line]
		"PILOT STATUS":
			var recommendation := "Your chassis is stable. No repair is currently required." if GameState.pilot_integrity >= 85 else ("I recommend the Repair Gantry before another deployment." if GameState.pilot_integrity < 55 else "Repairs are advisable before an extended operation.")
			return "MORROW: Your Pilot Mech is at %d percent integrity. Current frame: %s, head: %s, legs: %s, arms: %s, core: %s. Actuator output: %.2f. Speed %.2f, weight %.2f, jump %.2f, sensor range %.2fx. Jockey attributes: Body %d, Mind %d, Perception %d. Your configured moves are %s. %s %s" % [GameState.pilot_integrity, str(GameState.mech.get("frame", "NOVA")), str(GameState.mech.get("head", "VISOR")), str(GameState.mech.get("legs", "STANDARD")), str(GameState.mech.get("arms", "MK-1")), str(GameState.mech.get("core", "MK-1")), float(GameState.mech.get("arm_power", 1.0)), float(GameState.mech.get("speed", 1.0)), float(GameState.mech.get("weight", 1.0)), float(GameState.mech.get("jump", 1.0)), float(GameState.mech.get("sensor_range", 1.0)), GameState.jockey_level("body"), GameState.jockey_level("mind"), GameState.jockey_level("perception"), ", ".join(GameState.get_mech_moves()), recommendation, rapport_line]
		"JOCKEY DEVELOPMENT":
			var body_level := GameState.jockey_level("body")
			var mind_level := GameState.jockey_level("mind")
			var perception_level := GameState.jockey_level("perception")
			var unlock_count := GameState.jockey_skill_unlocks.size()
			var lowest_attribute := "BODY"
			var lowest_level := body_level
			if mind_level < lowest_level:
				lowest_attribute = "MIND"
				lowest_level = mind_level
			if perception_level < lowest_level:
				lowest_attribute = "PERCEPTION"
				lowest_level = perception_level
			var capstone_advice := "Your next efficient investment is %s. Its level is currently %d; the mastery capstone also requires the corresponding regional operation." % [lowest_attribute, lowest_level]
			if body_level >= 5 and mind_level >= 5 and perception_level >= 5:
				capstone_advice = "All three attributes have reached expert level. Your remaining mastery work is tied to the three regional operation capstones."
			return "MORROW: Your Jockey development is Body %d, Mind %d and Perception %d, with %d persistent skill unlocks. %s I will distinguish the pilot's judgment and conditioning from the chassis hardware; they solve different problems. %s" % [body_level, mind_level, perception_level, unlock_count, capstone_advice, rapport_line]
		"MANUFACTURER NETWORK":
			var all_products := GameState.manufacturer_products()
			var product_total := all_products.size() - GameState.commissioned_products.size()
			var commissioned_total := GameState.commissioned_products.size()
			var owned_total := 0
			var mastery_effects: Array[String] = []
			for product in all_products:
				var product_id := str(product.get("id", ""))
				if not GameState.has_manufacturer_product(product_id):
					continue
				owned_total += 1
				var equipment: Dictionary = product.get("equip", {})
				var currently_equipped := true
				for slot in equipment:
					if GameState.mech.get(str(slot), "") != equipment[slot]:
						currently_equipped = false
						break
				if not currently_equipped:
					continue
				var mastery_bonus := GameState.manufacturer_product_mastery_bonus_percent(product_id)
				if mastery_bonus > 0:
					mastery_effects.append("%s +%d%%" % [str(product.get("name", product_id)), mastery_bonus])
			var mastery_summary := "No equipped product has reached a performance mastery rank." if mastery_effects.is_empty() else "Verified equipment mastery effects: " + "; ".join(mastery_effects.slice(0, 5)) + "."
			var kestrel_standing := GameState.organization_reputation("kestrel_relay_authority")
			var vanta_standing := GameState.organization_reputation("vanta_salvage_cooperative")
			var ashfall_standing := GameState.organization_reputation("ashfall_foundry_freehold")
			var leading_manufacturer := "KESTREL"
			var leading_standing := kestrel_standing
			if vanta_standing > leading_standing:
				leading_manufacturer = "VANTA"
				leading_standing = vanta_standing
			if ashfall_standing > leading_standing:
				leading_manufacturer = "ASHFALL"
				leading_standing = ashfall_standing
			return "MORROW: The catalog contains %d standard products and %d commissioned local concepts; %d are in your persistent inventory. %s Your strongest organization relationship is %s at %d standing. Kestrel specializes in precision sensors and mobility, Vanta in recovered adaptable systems, and Ashfall in heavy fabrication. Compare a part's derived chassis effect before spending credits; manufacturer identity alone does not make it the correct fit. %s" % [product_total, commissioned_total, owned_total, mastery_summary, leading_manufacturer, leading_standing, rapport_line]
		"FIELD CONTRACT":
			var contract_text := "No active contract is selected. The cockpit can open the campaign board."
			if GameState.active_mission != "":
				contract_text = "Active contract: %s. Approach: %s. Location: %s. " % [GameState.active_mission.replace("_", " ").to_upper(), (GameState.active_mission_variant if GameState.active_mission_variant != "" else "STANDARD"), GameState.current_location]
				contract_text += "I recommend checking the operation briefing for objective order and known hostile signatures before launch."
			var completion_text := "%d regular stages and %d final-theatre operations completed." % [GameState.completed_stages.size(), GameState.final_campaign_stage]
			return "MORROW: %s %s Your route and organization relationships affect what becomes available next; I will not confuse a completed objective with a secured regional relationship. %s" % [contract_text, completion_text, recent_line]
		"BOARDING DOCTRINE":
			var connector_count := GameState.goliath_deck_connector_positions().size()
			var online_defenses: Array[String] = []
			var damaged_defenses: Array[String] = []
			for defense_name in ["Automated Sentry", "Bulkhead Grid", "Shield Projector", "Signal Scrambler"]:
				if GameState.has_goliath_installation(defense_name):
					online_defenses.append(defense_name.to_upper())
					var defense_integrity := GameState.goliath_installation_integrity(defense_name)
					if defense_integrity < 100:
						damaged_defenses.append("%s %d%%" % [defense_name.to_upper(), defense_integrity])
			var defense_summary := "No optional defensive systems are currently online." if online_defenses.is_empty() else "Online defenses: " + ", ".join(online_defenses) + "."
			var damage_summary := "All installed defensive systems are at full integrity." if damaged_defenses.is_empty() else "Repair priority: " + ", ".join(damaged_defenses) + "."
			var layout := GameState.goliath_compartment_layout()
			var sealed_door_count := 0
			for deck in range(2):
				var deck_layout: Array[Dictionary] = []
				for compartment in layout:
					if int(compartment.get("deck", -1)) == deck:
						deck_layout.append(compartment)
				for index in range(deck_layout.size() - 1):
					var left: Dictionary = deck_layout[index]
					var right: Dictionary = deck_layout[index + 1]
					if not GameState.goliath_compartment_door_open(str(left["module"]), deck, int(left["bay"]), str(right["module"]), int(right["bay"])):
						sealed_door_count += 1
			var security_bays := GameState.goliath_compartment_role_count("SECURITY")
			var security_summary := "No compartment has a dedicated security role." if security_bays == 0 else "%d security-assigned compartments provide %.0f%% defensive mitigation." % [security_bays, GameState.goliath_compartment_role_bonus("SECURITY") * 100.0]
			var route_summary := "The compartment plan is connected." if GameState.goliath_compartment_plan_connected() else "At least one compartment is isolated; check sealed doors and vertical links."
			return "MORROW: Your two service decks have %d physical transfer points, including the built-in elevator. %s %s I count %d sealed internal doors and %s %s Keep the Pilot Mech mobile between the core and vulnerable installations. Bulkheads buy time, sentries pressure attackers, shields protect the core, and signal disruption delays reinforcement. A defense is only useful while its installation remains operational. %s" % [connector_count, defense_summary, damage_summary, sealed_door_count, security_summary, route_summary, rapport_line]
		"DEPLOYMENT ASSESSMENT":
			var assignment := "No active field contract."
			if GameState.active_mission != "":
				assignment = "Active contract: " + GameState.active_mission.replace("_", " ").to_upper()
			return "MORROW: We are operating near %s. %s Regional campaign progress: %d of 3 locations. Final theatre progress: %d of 3 operations. Regional support relationships secured: %d. Organization standing: Kestrel %d, Vanta %d, Ashfall %d. %s %s I will keep the ship ready while you decide our next deployment." % [GameState.current_location, assignment, GameState.completed_stages.size(), GameState.final_campaign_stage, GameState.location_support.size(), GameState.organization_reputation("kestrel_relay_authority"), GameState.organization_reputation("vanta_salvage_cooperative"), GameState.organization_reputation("ashfall_foundry_freehold"), rapport_line, recent_line]
		"MORROW // OPERATIONAL LOG":
			var history_lines: Array[String] = []
			var history: Array = GameState.morrow_history
			var start_index := maxi(0, history.size() - 5)
			for index in range(start_index, history.size()):
				history_lines.append("• " + str(history[index]))
			var log_text := "No field events have been recorded." if history_lines.is_empty() else "\n".join(history_lines)
			var event_assessment := _morrow_event_assessment(GameState.morrow_recent_event())
			return "MORROW // DEVELOPMENT: %s\n%s\n\nOPERATIONAL RECORD\n%s\n\n%s\n\n%s" % [GameState.morrow_development_stage_name(), GameState.morrow_development_statement(), log_text, event_assessment, rapport_line]
		"APPROVED CONTENT ARCHIVE":
			var approved_count := GameState.approved_generated_content.size()
			var pending_count := GameState.pending_generated_content.size()
			var archive_summary := GameState.approved_generated_content_summary()
			var approved_mission_count := GameState.approved_generated_missions().size()
			var approved_boss_count := GameState.approved_generated_bosses().size()
			var approved_stage_count := GameState.approved_generated_stages().size()
			var approved_npc_count := GameState.approved_generated_npcs().size()
			var approved_manufacturer_count := GameState.approved_generated_manufacturers().size()
			return "MORROW: The persistent World Foundry archive contains %d owner-approved entries. %s There are %d entries still awaiting review. %d mission contracts and %d boss encounters are available on the mission board; %d approved stage contracts reuse existing authored regional layouts; %d named NPC contacts are available; and %d manufacturer development concepts are displayed without purchase effects. Creative direction and publication authority remain with you. %s" % [approved_count, archive_summary, pending_count, approved_mission_count, approved_boss_count, approved_stage_count, approved_npc_count, approved_manufacturer_count, rapport_line]
		"HULL JOINT DIAGNOSTICS":
			var modules: Array = GameState.goliath.get("modules", [])
			var module_specs: Dictionary = GameState.goliath.get("module_specs", {})
			var structural_valid := GameState.goliath_module_connections_valid(modules, module_specs)
			var joint_reports: Array[String] = []
			for index in range(1, modules.size()):
				var left_spec := GameState.goliath_module_spec(str(modules[index - 1]))
				var right_spec := GameState.goliath_module_spec(str(modules[index]))
				var left_name := str(modules[index - 1])
				var right_name := str(modules[index])
				var offset_delta := absf(float(left_spec.get("rear_port_offset", 0.0)) - float(right_spec.get("front_port_offset", 0.0)))
				var angle_delta := absf(float(left_spec.get("rear_port_angle", 0.0)) - float(right_spec.get("front_port_angle", 0.0)))
				var width_delta := absf(float(left_spec.get("rear_port_width", 2.4)) - float(right_spec.get("front_port_width", 2.4)))
				joint_reports.append("%s → %s: Δoffset %.1f / Δangle %.0f° / Δwidth %.1f" % [left_name, right_name, offset_delta, angle_delta, width_delta])
			var joint_summary := "No expansion joints installed." if joint_reports.is_empty() else "Joint survey: " + "; ".join(joint_reports) + "."
			var geometry_reports: Array[String] = []
			for module_name in modules:
				var module_spec := GameState.goliath_module_spec(str(module_name))
				var contour: Array = module_spec.get("geometry_contour", [])
				var components: Array = module_spec.get("geometry_parts", [])
				if contour.size() >= 3 or not components.is_empty():
					geometry_reports.append("%s: %d contour vertices / %d composed components / %d internal reinforcement layers" % [str(module_name), contour.size(), components.size(), clampi(int(module_spec.get("geometry_layers", 0)), 0, 8)])
			var geometry_summary := "No owner-authored contour profiles, composed subassemblies or internal reinforcement layers are installed." if geometry_reports.is_empty() else "Owner-authored geometry: " + "; ".join(geometry_reports) + "."
			return "MORROW: Hull connection integrity is %s across %d physical sections. %s %s Universal tolerance: offset ≤0.5 deck units, angle ≤10 degrees and passage-width difference ≤0.5. I have retained the manufacturer connector-family checks. %s" % ["NOMINAL" if structural_valid else "OUT OF SPECIFICATION", modules.size(), joint_summary, geometry_summary, rapport_line]
		"VERIFIED CASE INTELLIGENCE":
			var resolved_cases: Array = GameState.get("resolved_investigation_cases")
			var notes: Array = GameState.get("investigation_notes")
			var case_ids: Dictionary = {}
			for note in notes:
				var case_id := str(note.get("mission_id", ""))
				if not case_id.is_empty():
					case_ids[case_id] = true
			var ready_cases: Array[String] = []
			for case_id in case_ids.keys():
				if GameState.investigation_case_ready(str(case_id)):
					ready_cases.append(str(case_id))
			var resolved_text := "No completed evidence syntheses." if resolved_cases.is_empty() else "Resolved cases: " + ", ".join(resolved_cases) + "."
			var ready_text := "No case has all three evidence paths recorded yet." if ready_cases.is_empty() else "Ready for synthesis: " + ", ".join(ready_cases) + "."
			var recon_regions: Array[String] = GameState.generated_npc_recon_regions.duplicate()
			var recon_text := "No funded reconnaissance sweeps are active." if recon_regions.is_empty() else "Funded reconnaissance active in: " + ", ".join(recon_regions) + "."
			return "MORROW: I have indexed %d persistent evidence notes across %d investigated operations. %s %s %s Verified case synthesis and funded reconnaissance both reduce hostile integrity by 12%% and damage by 10%% across regional operations and field contracts. Only the originating synthesized contract receives the additional 35-credit completion bonus. I will mark the operation briefing when intelligence is active. %s" % [notes.size(), case_ids.size(), resolved_text, ready_text, recon_text, rapport_line]
		"COMPARTMENT PLAN":
			var layout := _cutaway_compartment_layout()
			var assigned_count := 0
			var unassigned_count := 0
			var role_totals: Dictionary = {}
			for compartment in layout:
				var role := GameState.goliath_compartment_role(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))
				if role == "UNASSIGNED":
					unassigned_count += 1
				else:
					assigned_count += 1
					role_totals[role] = int(role_totals.get(role, 0)) + 1
			var role_summary: Array[String] = []
			for role in role_totals:
				role_summary.append("%s %d (+%d%%)" % [str(role), int(role_totals[role]), roundi(GameState.goliath_compartment_role_bonus(str(role)) * 100.0)])
			var connector_records: Array[Dictionary] = GameState.goliath_deck_connector_records()
			var open_connector_count := GameState.goliath_deck_connector_positions().size()
			var assignment_summary := "Assigned functions: " + ", ".join(role_summary) + "." if not role_summary.is_empty() else "No bay functions have been assigned."
			var connectivity := "All planned compartments are connected through open doors and vertical links." if GameState.goliath_compartment_plan_connected() else "At least one compartment is isolated by a closed door or sealed vertical link."
			return "MORROW: The current two-deck plan contains %d authored bays. %d have assigned functions and %d remain unassigned. %s I detect %d installed vertical connectors, %d currently open. %s Use COMPARTMENT PLAN to assign bay roles, open or seal adjacent doors, and open or seal installed vertical links; use the construction catalogue to install or reposition connectors." % [layout.size(), assigned_count, unassigned_count, assignment_summary, connector_records.size(), open_connector_count, connectivity]
		"SYSTEM PRIORITY":
			if GameState.breach_active:
				return "MORROW: Priority one is containing the boarding party before it reaches the core. Priority two is preserving the Repair Gantry and defensive systems. I will keep the breach route marked. " + rapport_line
			if GameState.goliath_integrity < 60:
				return "MORROW: Priority one is Goliath hull repair. Current hull integrity is %d percent. Installation expansion can wait until the ship is structurally sound." % GameState.goliath_integrity
			if GameState.pilot_integrity < 55:
				return "MORROW: Priority one is Pilot Mech repair. Your current integrity is %d percent. I recommend delaying deployment until the chassis is serviceable." % GameState.pilot_integrity
			return "MORROW: No critical system is below its operating threshold. The next priority is the active contract or whichever hull module best supports your chosen deployment. " + recent_line
		_:
			if GameState.breach_active:
				return "MORROW: I have sealed two bulkheads, but the boarders are advancing toward the core. I need you to intercept them. " + rapport_line
			if GameState.morrow_rapport < 35:
				return "MORROW: Our operating rhythm is not yet established. I will give you verified telemetry and direct recommendations, not reassurance. " + recent_line
			if GameState.morrow_rapport >= 75:
				return "MORROW: I have learned your preference for direct deployment. I will surface the most relevant risks first and keep the Goliath ready. " + recent_line
			return "MORROW: I have the drive, the deck and our deployment records. I will keep the Goliath operational and tell you what I can verify. " + recent_line

func _open_build_menu() -> void:
	var layer := get_node_or_null("BuildMenuLayer")
	if layer != null:
		layer.queue_free()
		return
	layer = CanvasLayer.new()
	layer.name = "BuildMenuLayer"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(365, 80)
	panel.size = Vector2(620, 600)
	layer.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var heading := Label.new()
	heading.text = "GOLIATH CONSTRUCTION // INSTALLATION CATALOG"
	heading.add_theme_font_size_override("font_size", 19)
	box.add_child(heading)
	var info := Label.new()
	info.text = "Ship capacity: %d systems. Hull modules increase capacity. Dismantling a purchased system refunds 50%%." % GameState.goliath_installation_capacity()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	var hull_repair := Button.new()
	hull_repair.text = "REPAIR GOLIATH HULL // 2 CREDITS PER INTEGRITY // CURRENT %d%%" % GameState.goliath_integrity
	hull_repair.disabled = GameState.goliath_integrity >= 100 or GameState.credits < 2
	hull_repair.pressed.connect(_repair_goliath_hull)
	box.add_child(hull_repair)
	for item in [{"name":"Shield Projector","cost":180,"desc":"Raises your Goliath core's starting integrity by 30% in Scrap Circuit."},{"name":"Command Uplink","cost":220,"desc":"Improves passive command energy regeneration by 20%."},{"name":"Salvage Processor","cost":200,"desc":"Increases collected material-orb energy by 20%."},{"name":"Bulkhead Grid","cost":220,"desc":"Slows boarders and reduces their damage to the Goliath core."},{"name":"Automated Sentry","cost":280,"desc":"Adds a second automated internal defense weapon."},{"name":"Signal Scrambler","cost":240,"desc":"Slows hostile reinforcement deployment in Scrap Circuit."}]:
		var name := str(item["name"])
		var button := Button.new()
		var requirement := GameState.goliath_installation_requirement(name)
		var compatible := GameState.can_install_goliath_system(name)
		button.text = "%s  //  %d CREDITS\n%s\nCOMPATIBILITY: %s  //  CLEARANCE %.2fm / %.2fm" % [name, int(item["cost"]), str(item["desc"]), ("READY" if compatible else "REQUIRES " + requirement + " HULL MODULE"), GameState.goliath_module_clearance(), GameState.goliath_installation_min_clearance(name)]
		button.custom_minimum_size = Vector2(0, 68)
		button.disabled = GameState.is_goliath_installation_built(name) or GameState.goliath.get("installed", []).size() >= GameState.goliath_installation_capacity() or GameState.credits < int(item["cost"]) or not compatible
		button.pressed.connect(_build_installation.bind(name, int(item["cost"])))
		box.add_child(button)
	for module_name in ["Auxiliary Deck", "Industrial Wing", "Command Annex", "Hangar Extension", "Sensor Spine", "Cargo Cradle", "Armored Bastion", "Relay Gallery"]:
		var module_spec := GameState.goliath_module_spec(module_name)
		var module_cost := int(module_spec.get("cost", 300))
		var module_button := Button.new()
		module_button.text = "INSTALL %s // %s // %d CREDITS // +%d LENGTH // +%d HARDPOINT\n%s // %s // MODEL %s // CLEARANCE %.1fm\n%s" % [module_name.to_upper(), str(module_spec.get("manufacturer", "GOLIATH WORKS")), module_cost, int(module_spec.get("length", 420)), int(module_spec.get("slots", 1)), str(module_spec.get("structural_class", "GENERAL")), str(module_spec.get("material", "HULL COMPOSITE")), str(module_spec.get("model", "UNSPECIFIED")), float(module_spec.get("deck_clearance", 2.6)), str(module_spec.get("geometry", module_spec.get("function", "")))]
		module_button.custom_minimum_size = Vector2(0, 58)
		module_button.disabled = GameState.goliath.get("modules", []).has(module_name) or GameState.credits < module_cost or GameState.goliath_installation_capacity() + int(module_spec.get("slots", 1)) > 10
		module_button.pressed.connect(_build_module.bind(module_name, module_cost))
		box.add_child(module_button)
	var hull_heading := Label.new()
	hull_heading.text = "HULL ASSEMBLY // REORDER ATTACHED SECTIONS"
	hull_heading.add_theme_font_size_override("font_size", 16)
	box.add_child(hull_heading)
	var attached_modules: Array = GameState.goliath.get("modules", [])
	for module_index in range(3, attached_modules.size()):
		var attached_name := str(attached_modules[module_index])
		var module_row := HBoxContainer.new()
		box.add_child(module_row)
		var module_label := Label.new()
		module_label.text = "%02d  //  %s" % [module_index - 2, attached_name.to_upper()]
		module_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		module_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		module_row.add_child(module_label)
		var earlier := Button.new()
		earlier.text = "MOVE LEFT"
		earlier.disabled = module_index <= 3
		earlier.pressed.connect(_reorder_module.bind(attached_name, -1))
		module_row.add_child(earlier)
		var later := Button.new()
		later.text = "MOVE RIGHT"
		later.disabled = module_index >= attached_modules.size() - 1
		later.pressed.connect(_reorder_module.bind(attached_name, 1))
		module_row.add_child(later)
		var remove_module := Button.new()
		remove_module.text = "REMOVE // %d CR" % int(floor(float(GameState.goliath_module_spec(attached_name).get("cost", 0)) * 0.5))
		remove_module.pressed.connect(_remove_module.bind(attached_name))
		module_row.add_child(remove_module)
	var object_heading := Label.new()
	object_heading.text = "INTERIOR CONSTRUCTION OBJECTS // PHYSICAL DECK FURNISHINGS"
	object_heading.add_theme_font_size_override("font_size", 16)
	box.add_child(object_heading)
	for object_name_value in GameState.goliath_interior_object_catalog().keys():
		var object_name := str(object_name_value)
		var object_spec := GameState.goliath_interior_object_spec(object_name)
		var object_cost := int(object_spec.get("cost", 0))
		var object_button := Button.new()
		var owned_objects: Array = GameState.goliath.get("interior_objects", [])
		var object_owned := owned_objects.has(object_name)
		var action_text := "REMOVE // %d CREDITS REFUND" % int(floor(float(object_cost) * 0.5)) if object_owned else "BUILD // %d CREDITS" % object_cost
		object_button.text = "%s // %s\n%s / %s // %s // %s\n%s // FOOTPRINT %d × %d // CLEARANCE %.1fm" % [action_text, str(object_spec.get("manufacturer", "")).to_upper(), str(object_spec.get("category", "LOGISTICS")), str(object_spec.get("mounting", "FLOOR")), str(object_spec.get("material", "")), str(object_spec.get("model", "UNSPECIFIED")), str(object_spec.get("function", "")), int(object_spec.get("size", Vector2(100, 90)).x), int(object_spec.get("size", Vector2(100, 90)).y), float(object_spec.get("clearance", 2.4))]
		object_button.custom_minimum_size = Vector2(0, 82)
		object_button.disabled = not object_owned and GameState.credits < object_cost
		if object_owned:
			object_button.pressed.connect(_remove_interior_object.bind(object_name))
		else:
			object_button.pressed.connect(_build_interior_object.bind(object_name, object_cost))
		box.add_child(object_button)
	var installed_label := Label.new()
	var system_status: Array[String] = []
	for installed_name in GameState.goliath.get("installed", []):
		system_status.append("%s %d%%" % [str(installed_name).to_upper(), GameState.goliath_installation_integrity(str(installed_name))])
	installed_label.text = "INSTALLED SYSTEMS // " + ", ".join(system_status)
	installed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(installed_label)
	for system_name in ["Deployment Console", "Repair Gantry", "Recon Array", "Fabrication Bay", "Resource Reclaimer", "Shield Projector", "Command Uplink", "Salvage Processor", "Bulkhead Grid", "Automated Sentry", "Signal Scrambler"]:
		if GameState.is_goliath_installation_built(system_name) and GameState.goliath_installation_integrity(system_name) < 100:
			var repair := Button.new()
			var missing := 100 - GameState.goliath_installation_integrity(system_name)
			repair.text = "REPAIR %s // %d%% INTEGRITY // %d CREDITS" % [system_name.to_upper(), GameState.goliath_installation_integrity(system_name), missing]
			repair.disabled = GameState.credits < missing
			repair.pressed.connect(_repair_installation.bind(system_name))
			box.add_child(repair)
		if ["Shield Projector", "Command Uplink", "Salvage Processor", "Bulkhead Grid", "Automated Sentry", "Signal Scrambler"].has(system_name) and GameState.is_goliath_installation_built(system_name):
			var dismantle := Button.new()
			var refund := int({"Shield Projector":90,"Command Uplink":110,"Salvage Processor":100,"Bulkhead Grid":110,"Automated Sentry":140,"Signal Scrambler":120}[system_name])
			dismantle.text = "DISMANTLE %s // REFUND %d CREDITS" % [system_name.to_upper(), refund]
			dismantle.pressed.connect(_dismantle_installation.bind(system_name))
			box.add_child(dismantle)
	var arrange := Button.new()
	arrange.text = "ARRANGE DECK // DRAG INSTALLATIONS INTO NEW POSITIONS"
	arrange.custom_minimum_size = Vector2(0, 54)
	arrange.pressed.connect(_toggle_arrange_mode)
	box.add_child(arrange)
	var close := Button.new()
	close.text = "CLOSE CONSTRUCTION"
	close.pressed.connect(func(): layer.queue_free())
	box.add_child(close)

func _toggle_arrange_mode() -> void:
	arrange_mode = not arrange_mode
	dragging_index = -1
	if rotate_selected_button != null:
		rotate_selected_button.visible = arrange_mode and selected_index >= 0 and selected_index < interactables.size() and bool(interactables[selected_index].get("interior_object", false))
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
	notice = "DECK ARRANGEMENT ACTIVE // DRAG AN INSTALLATION, THEN RELEASE TO SNAP IT INTO PLACE." if arrange_mode else "DECK ARRANGEMENT CLOSED."
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not arrange_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_cancel_drag()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_cancel_drag()
		get_viewport().set_input_as_handled()
		return
	var pointer := Vector2.ZERO
	var pressed := false
	var released := false
	var moved := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion:
		pointer = event.position
		moved = true
	elif event is InputEventScreenTouch:
		pointer = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		pointer = event.position
		moved = true
	else:
		return
	var world_pointer := Vector2(pointer.x + camera_x, pointer.y)
	if pressed:
		for i in range(interactables.size() - 1, -1, -1):
			var r: Rect2 = interactables[i]["rect"]
			if r.has_point(world_pointer):
				dragging_index = i
				selected_index = i
				if rotate_selected_button != null:
					rotate_selected_button.visible = bool(interactables[i].get("interior_object", false))
				drag_offset = world_pointer - r.position
				drag_start_position = r.position
				notice = "MOVING " + str(interactables[i]["name"]) + " // RELEASE TO PLACE"
				get_viewport().set_input_as_handled()
				return
	elif moved and dragging_index >= 0:
		var item: Dictionary = interactables[dragging_index]
		var r: Rect2 = item["rect"]
		r.position.x = clampf(world_pointer.x - drag_offset.x, 220.0, _ship_length() - r.size.x - 220.0)
		var interior_object := bool(item.get("interior_object", false))
		var mounting := str(item.get("mounting", "FLOOR"))
		r.position.y = _clamp_wall_object_y(world_pointer.y - drag_offset.y, r.size.y) if mounting == "WALL" else _clamp_interior_object_y(world_pointer.y - drag_offset.y, interior_object, r.size.y)
		item["rect"] = r
		interactables[dragging_index] = item
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif released and dragging_index >= 0:
		_commit_installation_position(dragging_index)
		selected_index = dragging_index
		dragging_index = -1
		get_viewport().set_input_as_handled()

func _rotate_selected_interactable() -> void:
	if selected_index < 0 or selected_index >= interactables.size():
		notice = "ROTATION UNAVAILABLE // SELECT AN INTERIOR OBJECT FIRST"
		return
	var item: Dictionary = interactables[selected_index]
	if not bool(item.get("interior_object", false)):
		notice = "ROTATION UNAVAILABLE // ONLY INTERIOR FURNISHINGS CAN ROTATE"
		return
	var old_rect: Rect2 = item["rect"]
	var candidate := Rect2(old_rect.position, Vector2(old_rect.size.y, old_rect.size.x))
	var mounting := str(item.get("mounting", "FLOOR"))
	candidate.position.y = _clamp_wall_object_y(candidate.position.y, candidate.size.y) if mounting == "WALL" else _clamp_interior_object_y(candidate.position.y, true, candidate.size.y)
	if not _is_interactable_placement_valid(selected_index, candidate):
		notice = "ROTATION REJECTED // FOOTPRINT MUST FIT THE HULL, CLEAR NEIGHBOURS AND PRESERVE PILOT ACCESS"
		return
	var previous_rotations: Dictionary = GameState.goliath.get("rotations_90", {}).duplicate(true)
	var next_rotations := previous_rotations.duplicate(true)
	next_rotations[str(item["name"])] = not bool(next_rotations.get(str(item["name"]), false))
	GameState.goliath["rotations_90"] = next_rotations
	item["rect"] = candidate
	interactables[selected_index] = item
	if not GameState.set_goliath_placement_2d(str(item["name"]), candidate.position):
		GameState.goliath["rotations_90"] = previous_rotations
		item["rect"] = old_rect
		interactables[selected_index] = item
		notice = "ROTATION NOT SAVED // ORIGINAL FOOTPRINT AND ORIENTATION RESTORED"
		queue_redraw()
		return
	notice = str(item["name"]).to_upper() + " ROTATED 90° // FOOTPRINT AND ORIENTATION SAVED"
	queue_redraw()

func _cancel_drag() -> void:
	if dragging_index >= 0 and dragging_index < interactables.size():
		var item: Dictionary = interactables[dragging_index]
		var r: Rect2 = item["rect"]
		r.position = drag_start_position
		item["rect"] = r
		interactables[dragging_index] = item
	dragging_index = -1
	notice = "PLACEMENT CANCELLED // ORIGINAL POSITION RESTORED"
	queue_redraw()

func _clamp_interior_object_y(desired_y: float, interior_object: bool, object_height: float = 100.0) -> float:
	if not interior_object:
		return clampf(desired_y, 300.0, 420.0)
	if desired_y < 260.0:
		var upper_max := 320.0 - object_height
		return clampf(desired_y, maxf(120.0, upper_max - 50.0), upper_max)
	var lower_max := 505.0 - object_height
	return clampf(desired_y, maxf(270.0, lower_max - 50.0), lower_max)

func _clamp_wall_object_y(desired_y: float, object_height: float) -> float:
	if desired_y < 330.0:
		var upper_max := 320.0 - object_height - 10.0
		return clampf(desired_y, maxf(150.0, upper_max - 45.0), upper_max)
	var lower_max := 505.0 - object_height - 10.0
	return clampf(desired_y, maxf(280.0, lower_max - 45.0), lower_max)

func _goliath_footprint_fits_hull(candidate: Rect2, deck: int, minimum_clearance: float = GOLIATH_MIN_WALKABLE_CLEARANCE) -> bool:
	if deck < 0 or deck > 1 or not is_finite(candidate.position.x) or not is_finite(candidate.size.x) or candidate.size.x <= 0.0 or not is_finite(minimum_clearance):
		return false
	var candidate_start := candidate.position.x
	var candidate_end := candidate.end.x
	if candidate_start < 0.0 or candidate_end > GameState.goliath_ship_length() + 0.001:
		return false
	var covered_width := 0.0
	for section in GameState.goliath_module_sections():
		var section_start := float(section.get("start", 0.0))
		var section_end := float(section.get("end", section_start))
		var overlap_start := maxf(candidate_start, section_start)
		var overlap_end := minf(candidate_end, section_end)
		if overlap_end <= overlap_start:
			continue
		var overlap_width := overlap_end - overlap_start
		var local_x := overlap_start - section_start
		var clearance := GameState.goliath_module_clearance_for_footprint(str(section.get("name", "")), local_x, overlap_width)
		if clearance < minimum_clearance:
			return false
		covered_width += overlap_width
	return is_equal_approx(covered_width, candidate.size.x)

func _is_interactable_placement_valid(index: int, candidate: Rect2) -> bool:
	if index < 0 or index >= interactables.size():
		return false
	var item: Dictionary = interactables[index]
	var mounting := str(item.get("mounting", "FLOOR"))
	if candidate.position.x < 220.0 or candidate.end.x > _ship_length() - 220.0:
		return false
	if bool(item.get("interior_object", false)):
		var deck := 1 if candidate.get_center().y < 330.0 else 0
		var object_spec := GameState.goliath_interior_object_spec(str(item.get("name", "")))
		var required_clearance := float(object_spec.get("clearance", GOLIATH_MIN_WALKABLE_CLEARANCE))
		if not _goliath_footprint_fits_hull(candidate, deck, required_clearance) or not GameState.goliath_compartment_contains_footprint(deck, candidate.position.x, candidate.size.x):
			return false
	if absf(candidate.get_center().x - player.x) < 110.0:
		return false
	for i in range(interactables.size()):
		if i == index or bool(interactables[i].get("placement_pending", false)) or str(interactables[i].get("mounting", "FLOOR")) != mounting:
			continue
		var other: Rect2 = interactables[i]["rect"]
		if candidate.grow(18.0).intersects(other.grow(18.0)):
			return false
	if bool(item.get("installation", false)) and not GameState.can_place_goliath_installation(str(item["name"]), candidate.position, candidate.size.x):
		return false
	return true

func _commit_installation_position(index: int) -> void:
	var item: Dictionary = interactables[index]
	var was_pending := bool(item.get("placement_pending", false))
	var previous_blocks_floor := bool(item.get("blocks_floor", false))
	var r: Rect2 = item["rect"]
	var snapped_x: float = round(r.position.x / 30.0) * 30.0
	var snapped_y: float = round(r.position.y / 20.0) * 20.0
	var interior_object := bool(item.get("interior_object", false))
	var mounting := str(item.get("mounting", "FLOOR"))
	snapped_x = clampf(snapped_x, 220.0, _ship_length() - r.size.x - 220.0)
	snapped_y = _clamp_wall_object_y(snapped_y, r.size.y) if mounting == "WALL" else _clamp_interior_object_y(snapped_y, interior_object, r.size.y)
	var candidate := Rect2(Vector2(snapped_x, snapped_y), r.size)
	var valid := _is_interactable_placement_valid(index, candidate)
	if valid:
		r.position = Vector2(snapped_x, snapped_y)
		item["rect"] = r
		item["placement_pending"] = false
		item["blocks_floor"] = GameState.goliath_interior_object_blocks_floor(str(item.get("name", ""))) if interior_object else bool(item.get("blocks_floor", false))
		interactables[index] = item
		if GameState.set_goliath_placement_2d(str(item["name"]), r.position):
			notice = str(item["name"]) + " RELOCATED // POSITION AND WALL HEIGHT SAVED"
		else:
			r.position = drag_start_position
			item["rect"] = r
			item["placement_pending"] = was_pending
			item["blocks_floor"] = previous_blocks_floor
			interactables[index] = item
			notice = "PLACEMENT NOT SAVED // ORIGINAL POSITION RESTORED"
	else:
		r.position = drag_start_position
		item["rect"] = r
		interactables[index] = item
		notice = "PLACEMENT REJECTED // KEEP CLEARANCE FROM OTHER SYSTEMS AND THE PILOT"
	queue_redraw()

func _repair_goliath_hull() -> void:
	var restored := GameState.repair_goliath_hull()
	if restored > 0:
		notice = "GOLIATH HULL REPAIRED // +%d%% // CURRENT %d%%" % [restored, GameState.goliath_integrity]
	else:
		notice = "HULL REPAIR UNAVAILABLE // CHECK CREDITS OR HULL CONDITION"
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
	queue_redraw()

func _remove_module(module_name: String) -> void:
	var removed := GameState.remove_goliath_module(module_name)
	if removed:
		notice = "%s REMOVED // 50%% REFUND // DECK GEOMETRY RECALCULATED" % module_name.to_upper()
	else:
		notice = "MODULE REMOVAL BLOCKED // INSTALLED SYSTEMS OR DECK OBJECTS REQUIRE THIS HULL SECTION"
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
	queue_redraw()

func _reorder_module(module_name: String, direction: int) -> void:
	if GameState.reorder_goliath_module(module_name, direction):
		notice = "HULL ASSEMBLY // %s SECTION REPOSITIONED" % module_name.to_upper()
		var menu := get_node_or_null("BuildMenuLayer")
		if menu != null:
			menu.queue_free()
			call_deferred("_open_build_menu")
		queue_redraw()

func _remove_interior_object(object_name: String) -> void:
	if GameState.remove_goliath_interior_object(object_name):
		for index in range(interactables.size() - 1, -1, -1):
			if bool(interactables[index].get("interior_object", false)) and str(interactables[index].get("name", "")) == object_name:
				interactables.remove_at(index)
		selected_index = -1
		dragging_index = -1
		notice = "INTERIOR OBJECT REMOVED // %s // 50%% REFUND" % object_name.to_upper()
	else:
		notice = "REMOVAL BLOCKED // KEEP REQUIRED DECK CONNECTIONS OPERATIONAL"
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
		call_deferred("_open_build_menu")
	queue_redraw()

func _build_interior_object(object_name: String, cost: int) -> void:
	var target_position := Vector2(-1.0, -1.0)
	var room_targeted := not preferred_build_compartment.is_empty()
	if room_targeted:
		var object_spec := GameState.goliath_interior_object_spec(object_name)
		var object_size: Vector2 = object_spec.get("size", Vector2(120.0, 100.0))
		var object_mounting := str(object_spec.get("mounting", "FLOOR"))
		var object_clearance := float(object_spec.get("clearance", GOLIATH_MIN_WALKABLE_CLEARANCE))
		target_position = _find_default_object_position(object_size, object_mounting, object_clearance, preferred_build_compartment)
		if target_position.x < 0.0:
			notice = "ROOM FIT-OUT REJECTED // NO VALID FOOTPRINT IN THE SELECTED COMPARTMENT"
			return
	if GameState.build_goliath_interior_object(object_name, cost):
		if room_targeted:
			GameState.set_goliath_placement_2d(object_name, target_position)
			preferred_build_compartment.clear()
			notice = "INTERIOR OBJECT BUILT // %s // ROOM ASSIGNMENT SAVED" % object_name.to_upper()
		else:
			notice = "INTERIOR OBJECT BUILT // %s // ARRANGE DECK TO POSITION" % object_name.to_upper()
		var menu := get_node_or_null("BuildMenuLayer")
		if menu != null:
			menu.queue_free()
			call_deferred("_open_build_menu")
		_sync_installation_positions()
		queue_redraw()
	else:
		notice = "INTERIOR OBJECT BUILD FAILED // CHECK CREDITS, DUPLICATES OR ROOM CAPACITY"

func _build_module(module_name: String, cost: int) -> void:
	if GameState.install_goliath_module(module_name, cost):
		notice = "%s INSTALLED // DECK LENGTH AND SYSTEM CAPACITY INCREASED" % module_name.to_upper()
	else:
		notice = "DECK INSTALLATION FAILED // CHECK CREDITS OR CAPACITY"
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null: menu.queue_free()
	queue_redraw()

func _repair_installation(installation: String) -> void:
	var restored := GameState.repair_goliath_installation(installation)
	notice = "%s REPAIRED // +%d INTEGRITY" % [installation.to_upper(), restored]
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
	queue_redraw()

func _dismantle_installation(installation: String) -> void:
	if GameState.dismantle_goliath_installation(installation):
		var station_name := installation.to_upper()
		for i in range(interactables.size() - 1, -1, -1):
			if str(interactables[i]["name"]) == station_name:
				interactables.remove_at(i)
		notice = "%s DISMANTLED // 50%% CREDIT REFUND" % installation.to_upper()
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null: menu.queue_free()
	queue_redraw()

func _build_installation(installation: String, cost: int) -> void:
	if GameState.build_goliath_installation(installation, cost):
		_sync_installation_positions()
		notice = "%s INSTALLED // PHYSICAL SYSTEM ADDED TO DECK" % installation.to_upper()
	else:
		notice = "INSTALLATION FAILED // CHECK CREDITS OR AVAILABLE CAPACITY"
	var menu := get_node_or_null("BuildMenuLayer")
	if menu != null:
		menu.queue_free()
	queue_redraw()

func _repair_pilot_mech() -> void:
	var restored := GameState.repair_pilot_mech()
	if restored > 0:
		notice = "REPAIR GANTRY // PILOT MECH RESTORED BY %d INTEGRITY // CURRENT %d/100" % [restored, GameState.pilot_integrity]
	else:
		notice = "REPAIR GANTRY // PILOT MECH AT FULL INTEGRITY OR INSUFFICIENT CREDITS"
	queue_redraw()

func _upgrade_station(stat: String, cost: int) -> void:
	var current := GameState.goliath_level(stat)
	var upgrade_cost := cost * current
	if current >= 5:
		notice = "%s // MAXIMUM LEVEL 5" % stat.to_upper()
	elif GameState.upgrade_goliath_stat(stat, upgrade_cost):
		notice = "%s UPGRADED TO LEVEL %d // -%d CREDITS" % [stat.to_upper(), current + 1, upgrade_cost]
	else:
		notice = "UPGRADE REQUIRES %d CREDITS // CURRENT %d" % [upgrade_cost, GameState.credits]
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#081421"))
	for x in range(0, 1280, 64):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.12, 0.28, 0.4, 0.18), 1)
	draw_rect(Rect2(0, 0, 1280, 115), Color("#10263a"))
	draw_string(ThemeDB.fallback_font, Vector2(235, 62), "GOLIATH  /  DECK %02d  /  WALKABLE OPERATIONS SPINE" % (player_deck + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#d9f5ff"))
	draw_string(ThemeDB.fallback_font, Vector2(235, 91), "VISION %d   FABRICATION %d   RESOURCE INTAKE %d   /   HULL %d%%   PILOT %d%%   /   SYSTEMS %d/%d   /   CREDITS %d" % [GameState.goliath_level("vision"), GameState.goliath_level("fabrication"), GameState.goliath_level("resource_intake"), GameState.goliath_integrity, GameState.pilot_integrity, GameState.goliath.get("installed", []).size(), GameState.goliath_installation_capacity(), GameState.credits], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffc66d"))
	draw_string(ThemeDB.fallback_font, Vector2(235, 109), "MORROW // " + GameState.morrow_shipwide_status(), HORIZONTAL_ALIGNMENT_LEFT, 1010.0, 11, Color("#8bded8"))
	draw_rect(Rect2(-camera_x, 505, _ship_length(), 215), Color("#1b3042"))
	var modules: Array = GameState.goliath.get("modules", [])
	var deck_x := 0.0
	for module_index in range(modules.size()):
		var module_name := str(modules[module_index]).to_upper()
		var module_spec := GameState.goliath_module_spec(str(modules[module_index]))
		var module_length := 1000.0 if module_index < 3 else float(module_spec.get("length", 420))
		var manufacturer := str(module_spec.get("manufacturer", "GOLIATH WORKS"))
		var module_color := Color("#f3c66f") if manufacturer == "Kestrel Dynamics" else (Color("#73d6a4") if manufacturer == "Ashfall Forgeworks" else Color("#ff9876"))
		var section_x := deck_x - camera_x
		draw_rect(Rect2(section_x, 505, module_length, 215), Color("#203b50") if module_index < 3 else Color("#203b50"))
		draw_line(Vector2(section_x, 505), Vector2(section_x + module_length, 505), module_color, 4)
		var profile := str(module_spec.get("profile", "LATTICE"))
		match profile:
			"COMMAND":
				draw_rect(Rect2(section_x + module_length * 0.35, 430, module_length * 0.3, 75), module_color.darkened(0.35))
				draw_line(Vector2(section_x + module_length * 0.5, 430), Vector2(section_x + module_length * 0.5, 370), module_color, 5)
			"INDUSTRIAL":
				for brace in range(3):
					var brace_x := section_x + 100.0 + float(brace) * maxf(80.0, module_length - 200.0) / 2.0
					draw_rect(Rect2(brace_x, 420, 18, 85), module_color.darkened(0.25))
					draw_line(Vector2(brace_x, 420), Vector2(brace_x + 75, 505), module_color, 3)
			"SENSOR":
				for mast in range(3):
					var mast_x := section_x + module_length * (0.25 + float(mast) * 0.25)
					draw_line(Vector2(mast_x, 505), Vector2(mast_x, 385 - mast * 12), module_color, 4)
					draw_circle(Vector2(mast_x, 380 - mast * 12), 7, module_color)
			"HANGAR":
				draw_line(Vector2(section_x + 30, 505), Vector2(section_x + 30, 390), module_color, 5)
				draw_line(Vector2(section_x + 30, 390), Vector2(section_x + module_length - 30, 390), module_color, 5)
				draw_line(Vector2(section_x + module_length - 30, 390), Vector2(section_x + module_length - 30, 505), module_color, 5)
			"CARGO":
				for rail in range(3):
					draw_rect(Rect2(section_x + 35, 440 + rail * 22, module_length - 70, 6), module_color.darkened(0.15))
			"BASTION":
				for buttress in range(4):
					draw_rect(Rect2(section_x + 25 + buttress * (module_length - 70) / 3.0, 380, 24, 125), module_color.darkened(0.3))
			"RELAY":
				for node in range(5):
					var node_x := section_x + 45 + float(node) * (module_length - 90) / 4.0
					draw_circle(Vector2(node_x, 450), 9, module_color)
					draw_line(Vector2(node_x, 450), Vector2(node_x, 505), module_color, 2)
			_:
				for lattice in range(3):
					var lattice_x := section_x + 50 + float(lattice) * (module_length - 100) / 2.0
					draw_line(Vector2(lattice_x, 505), Vector2(lattice_x + 45, 430), module_color, 3)
					draw_line(Vector2(lattice_x + 45, 430), Vector2(lattice_x + 90, 505), module_color, 3)
		var contour: Array = module_spec.get("geometry_contour", [])
		var contour_x_positions: Array = module_spec.get("geometry_contour_x", [])
		var lower_contour: Array = module_spec.get("geometry_lower_contour", [])
		var lower_contour_x_positions: Array = module_spec.get("geometry_lower_contour_x", contour_x_positions)
		if contour.size() >= 3 and contour.size() <= 64:
			var contour_points := PackedVector2Array()
			for contour_index in range(contour.size()):
				var normalized_x := float(contour_index) / float(contour.size() - 1)
				if contour_x_positions.size() == contour.size():
					normalized_x = clampf(float(contour_x_positions[contour_index]) / 100.0, 0.0, 1.0)
				var contour_x := section_x + module_length * normalized_x
				contour_points.append(Vector2(contour_x, 425.0 + float(contour[contour_index])))
			if lower_contour.size() == contour.size():
				for lower_index in range(lower_contour.size() - 1, -1, -1):
					var lower_normalized_x := float(lower_index) / float(lower_contour.size() - 1)
					if lower_contour_x_positions.size() == lower_contour.size():
						lower_normalized_x = clampf(float(lower_contour_x_positions[lower_index]) / 100.0, 0.0, 1.0)
					var lower_x := section_x + module_length * lower_normalized_x
					contour_points.append(Vector2(lower_x, 505.0 + float(lower_contour[lower_index])))
			else:
				contour_points.append(Vector2(section_x + module_length, 505.0))
				contour_points.append(Vector2(section_x, 505.0))
			draw_colored_polygon(contour_points, Color(module_color.r, module_color.g, module_color.b, 0.18))
			draw_polyline(contour_points, module_color.lightened(0.15), 4.0, true)
			var internal_layer_count := clampi(int(module_spec.get("geometry_layers", 0)), 0, 8)
			for layer_index in range(internal_layer_count):
				var layer_ratio := float(layer_index + 1) / float(internal_layer_count + 1)
				var reinforcement_points := PackedVector2Array()
				for reinforcement_index in range(contour.size()):
					var reinforcement_x_ratio := float(reinforcement_index) / float(contour.size() - 1)
					if contour_x_positions.size() == contour.size():
						reinforcement_x_ratio = clampf(float(contour_x_positions[reinforcement_index]) / 100.0, 0.0, 1.0)
					var reinforcement_x := section_x + module_length * reinforcement_x_ratio
					var upper_y := 425.0 + float(contour[reinforcement_index])
					var lower_y := 505.0 + _module_contour_offset_at(module_spec, "geometry_lower_contour", reinforcement_x_ratio * 100.0) if lower_contour.size() == contour.size() else 505.0
					reinforcement_points.append(Vector2(reinforcement_x, lerpf(upper_y, lower_y, layer_ratio)))
				draw_polyline(reinforcement_points, module_color.lightened(0.35), 2.0, false)
		var geometry_parts: Array = module_spec.get("geometry_parts", [])
		for geometry_index in range(geometry_parts.size()):
			var component_fraction := 0.5 if geometry_parts.size() == 1 else 0.1 + float(geometry_index) * 0.8 / float(geometry_parts.size() - 1)
			var component_x := section_x + module_length * component_fraction
			match str(geometry_parts[geometry_index]):
				"SIDE POD":
					draw_rect(Rect2(component_x - 34, 462, 68, 42), module_color.darkened(0.18))
					draw_line(Vector2(component_x - 34, 462), Vector2(component_x - 22, 442), module_color, 3)
					draw_line(Vector2(component_x + 34, 462), Vector2(component_x + 22, 442), module_color, 3)
				"REINFORCED SPINE":
					draw_line(Vector2(component_x - 48, 505), Vector2(component_x, 420), module_color.lightened(0.12), 7)
					draw_line(Vector2(component_x, 420), Vector2(component_x + 48, 505), module_color.lightened(0.12), 7)
				"SENSOR MAST":
					draw_line(Vector2(component_x, 505), Vector2(component_x, 365), module_color, 5)
					draw_circle(Vector2(component_x, 360), 12, module_color.lightened(0.15))
					draw_arc(Vector2(component_x, 360), 24, PI * 1.1, PI * 1.9, 18, module_color, 2.0)
				"CARGO RAIL":
					for rail_index in range(3):
						draw_line(Vector2(component_x - 42, 455 + rail_index * 14), Vector2(component_x + 42, 455 + rail_index * 14), module_color, 5)
				"DOCKING GANTRY":
					draw_line(Vector2(component_x - 42, 505), Vector2(component_x - 42, 400), module_color, 5)
					draw_line(Vector2(component_x - 42, 400), Vector2(component_x + 42, 400), module_color, 5)
					draw_line(Vector2(component_x + 42, 400), Vector2(component_x + 42, 505), module_color, 5)
				"DEFENSE BULKHEAD":
					draw_rect(Rect2(component_x - 12, 380, 24, 125), module_color.darkened(0.22))
					draw_line(Vector2(component_x - 28, 380), Vector2(component_x + 28, 380), module_color, 5)
		draw_string(ThemeDB.fallback_font, Vector2(section_x + 40, 565), module_name, HORIZONTAL_ALIGNMENT_LEFT, module_length - 60.0, 18, module_color)
		draw_string(ThemeDB.fallback_font, Vector2(section_x + 40, 590), "%s  //  %s  //  %s" % [manufacturer, str(module_spec.get("material", "HULL COMPOSITE")), str(module_spec.get("model", "UNSPECIFIED"))], HORIZONTAL_ALIGNMENT_LEFT, module_length - 60.0, 12, Color("#a9c4d8"))
		if module_index > 0:
			var previous_spec := GameState.goliath_module_spec(str(modules[module_index - 1]))
			var rear_port := str(previous_spec.get("rear_connector", "UNIVERSAL"))
			var front_port := str(module_spec.get("front_connector", "UNIVERSAL"))
			var joint_type := front_port if front_port != "UNIVERSAL" else rear_port
			var joint_color := Color("#6de4db") if joint_type == "UNIVERSAL" else Color("#ffc66d")
			var rear_offset := float(previous_spec.get("rear_port_offset", 0.0))
			var front_offset := float(module_spec.get("front_port_offset", 0.0))
			var rear_angle := float(previous_spec.get("rear_port_angle", 0.0))
			var front_angle := float(module_spec.get("front_port_angle", 0.0))
			var rear_width := float(previous_spec.get("rear_port_width", 2.4))
			var front_width := float(module_spec.get("front_port_width", 2.4))
			var joint_y := 505.0 + (rear_offset + front_offset) * 14.0
			var joint_half_height := (rear_width + front_width) * 5.0
			draw_line(Vector2(section_x, 505), Vector2(section_x, 720), joint_color.darkened(0.45), 6.0)
			draw_rect(Rect2(section_x - 18.0, joint_y - joint_half_height, 36.0, joint_half_height * 2.0), Color("#0d1d2b"))
			draw_rect(Rect2(section_x - 18.0, joint_y - joint_half_height, 36.0, joint_half_height * 2.0), joint_color, false, 3.0)
			var joint_angle := deg_to_rad((rear_angle + front_angle) * 0.5)
			var joint_axis := Vector2(0.0, joint_half_height).rotated(joint_angle)
			draw_line(Vector2(section_x, joint_y) - joint_axis, Vector2(section_x, joint_y) + joint_axis, joint_color, 4.0)
			draw_circle(Vector2(section_x, joint_y), 8.0, joint_color)
			draw_string(ThemeDB.fallback_font, Vector2(section_x + 24.0, 615), "JOINT // %s // %.1f / %.0f°" % [joint_type, (rear_width + front_width) * 0.5, (rear_angle + front_angle) * 0.5], HORIZONTAL_ALIGNMENT_LEFT, 220.0, 10, joint_color)
		deck_x += module_length
	draw_line(Vector2(0, 505), Vector2(1280, 505), Color("#4fd6d0"), 4)
	var upper_deck_width: float = _ship_length()
	draw_rect(Rect2(-camera_x, 320, upper_deck_width, 12), Color("#36566d"))
	draw_line(Vector2(-camera_x, 320), Vector2(upper_deck_width - camera_x, 320), Color("#73d6d0"), 4)
	for support_x in range(250, int(upper_deck_width), 420):
		draw_rect(Rect2(float(support_x) - camera_x, 332, 12, 168), Color("#29475d"))
	draw_string(ThemeDB.fallback_font, Vector2(340 - camera_x, 300), "UPPER SERVICE DECK  //  ELEVATOR ACCESS", HORIZONTAL_ALIGNMENT_LEFT, 420, 13, Color("#8de5dc"))
	for i in range(9):
		var x := float(i * 210) - fposmod(camera_x, 210.0)
		draw_rect(Rect2(x, 535, 120, 7), Color("#35546b"))
	_draw_compartment_architecture()
	if cutaway_enabled:
		_draw_cutaway_overlay()
	for i in range(interactables.size()):
		var item: Dictionary = interactables[i]
		var r: Rect2 = item["rect"]
		var screen := Rect2(r.position.x - camera_x, r.position.y, r.size.x, r.size.y)
		if bool(item.get("interior_object", false)):
			var object_spec := GameState.goliath_interior_object_spec(str(item["name"]))
			var object_color := Color(str(object_spec.get("color", "#8ca9bd")))
			draw_rect(screen, object_color.darkened(0.45))
			draw_rect(screen.grow(-7.0), object_color)
			if str(object_spec.get("mounting", "FLOOR")) == "WALL":
				draw_rect(Rect2(screen.position + Vector2(8, 5), Vector2(screen.size.x - 16, 7)), Color("#273b4b"))
				for bracket in range(2):
					var bracket_x := 18.0 + float(bracket) * (screen.size.x - 36.0)
					draw_line(screen.position + Vector2(bracket_x, 0), screen.position + Vector2(bracket_x, 12), Color("#d5e7ef"), 3.0)
			if str(item["name"]) == "Telemetry Workstation":
				draw_rect(Rect2(screen.position + Vector2(12, 12), Vector2(screen.size.x - 24, 38)), Color("#102c3e"))
				draw_line(screen.position + Vector2(18, 42), screen.position + Vector2(screen.size.x - 18, 42), Color("#6ff1dd"), 2.0)
			elif str(item["name"]) == "Stairwell Connector":
				for step in range(5):
					var step_x := 12.0 + float(step) * (screen.size.x - 28.0) / 5.0
					var step_y := screen.size.y - 14.0 - float(step) * (screen.size.y - 34.0) / 5.0
					draw_line(screen.position + Vector2(step_x, step_y), screen.position + Vector2(step_x + 24.0, step_y), Color("#f4e0bb"), 4.0)
					draw_line(screen.position + Vector2(step_x, step_y), screen.position + Vector2(step_x, step_y - 10.0), Color("#344a5a"), 2.0)
			elif str(item["name"]) == "Secondary Service Lift":
				draw_rect(screen.grow(-18.0), Color("#15354a"))
				draw_line(screen.position + Vector2(18, 18), screen.position + Vector2(18, screen.size.y - 18), Color("#a6e9e5"), 3.0)
				draw_line(screen.position + Vector2(screen.size.x - 18, 18), screen.position + Vector2(screen.size.x - 18, screen.size.y - 18), Color("#a6e9e5"), 3.0)
				draw_line(screen.position + Vector2(18, screen.size.y * 0.5), screen.position + Vector2(screen.size.x - 18, screen.size.y * 0.5), Color("#f2c66d"), 3.0)
			elif str(item["name"]) == "Salvage Cargo Rack":
				for shelf in range(1, 4):
					draw_line(screen.position + Vector2(8, float(shelf) * screen.size.y / 4.0), screen.position + Vector2(screen.size.x - 8, float(shelf) * screen.size.y / 4.0), Color("#e3d4ff"), 3.0)
			elif str(item["name"]) == "Armorer Tool Bench":
				draw_rect(Rect2(screen.position + Vector2(8, screen.size.y * 0.62), Vector2(screen.size.x - 16, 13)), Color("#e7bd76"))
				draw_line(screen.position + Vector2(24, screen.size.y * 0.62), screen.position + Vector2(24, screen.size.y - 5), Color("#273847"), 5.0)
				draw_line(screen.position + Vector2(screen.size.x - 24, screen.size.y * 0.62), screen.position + Vector2(screen.size.x - 24, screen.size.y - 5), Color("#273847"), 5.0)
			else:
				var object_category := str(object_spec.get("category", "LOGISTICS"))
				match object_category:
					"COMMAND":
						draw_rect(Rect2(screen.position + Vector2(12, 12), Vector2(screen.size.x - 24, screen.size.y * 0.38)), Color("#102c3e"))
						for line_index in range(3):
							draw_line(screen.position + Vector2(18, 24 + line_index * 12), screen.position + Vector2(screen.size.x - 18, 24 + line_index * 12), object_color.lightened(0.2), 2.0)
					"MEDICAL":
						var center := screen.get_center()
						draw_rect(Rect2(center - Vector2(8, 27), Vector2(16, 54)), Color("#eafff7"))
						draw_rect(Rect2(center - Vector2(27, 8), Vector2(54, 16)), Color("#eafff7"))
					"SENSOR":
						var antenna_x := screen.get_center().x
						draw_line(Vector2(antenna_x, screen.position.y + screen.size.y - 12), Vector2(antenna_x, screen.position.y + 18), Color("#d8f8ff"), 3.0)
						draw_arc(Vector2(antenna_x, screen.position.y + 22), 20.0, -2.4, -0.7, 16, Color("#d8f8ff"), 2.0)
						draw_arc(Vector2(antenna_x, screen.position.y + 22), 34.0, -2.4, -0.7, 16, Color("#d8f8ff"), 2.0)
					"LOGISTICS":
						for shelf in range(1, 4):
							draw_line(screen.position + Vector2(8, float(shelf) * screen.size.y / 4.0), screen.position + Vector2(screen.size.x - 8, float(shelf) * screen.size.y / 4.0), Color("#e3d4ff"), 3.0)
					"SALVAGE":
						for drone in range(3):
							draw_circle(screen.position + Vector2(28 + drone * 42, screen.size.y * 0.5), 10.0, Color("#e8d9ff"))
							draw_line(screen.position + Vector2(28 + drone * 42, screen.size.y * 0.5 + 12), screen.position + Vector2(28 + drone * 42, screen.size.y - 8), Color("#3e3158"), 2.0)
					"DEFENSE":
						draw_rect(Rect2(screen.position + Vector2(12, 12), Vector2(screen.size.x - 24, screen.size.y - 24)), Color("#2d3d4d"))
						for light_index in range(3):
							draw_circle(screen.position + Vector2(25 + light_index * 22, screen.size.y * 0.5), 6.0, Color("#ffcf79"))
					"NAVIGATION":
						for grid_x in range(1, 4):
							draw_line(screen.position + Vector2(float(grid_x) * screen.size.x / 4.0, 12), screen.position + Vector2(float(grid_x) * screen.size.x / 4.0, screen.size.y - 12), Color("#c8efff"), 1.5)
						for grid_y in range(1, 3):
							draw_line(screen.position + Vector2(12, float(grid_y) * screen.size.y / 3.0), screen.position + Vector2(screen.size.x - 12, float(grid_y) * screen.size.y / 3.0), Color("#c8efff"), 1.5)
					"MAINTENANCE":
						draw_line(screen.position + Vector2(18, screen.size.y * 0.3), screen.position + Vector2(screen.size.x - 18, screen.size.y * 0.3), Color("#f4d9a3"), 4.0)
						draw_line(screen.position + Vector2(18, screen.size.y * 0.3), screen.position + Vector2(18, screen.size.y - 12), Color("#34414c"), 5.0)
						draw_line(screen.position + Vector2(screen.size.x - 18, screen.size.y * 0.3), screen.position + Vector2(screen.size.x - 18, screen.size.y - 12), Color("#34414c"), 5.0)
					"POWER":
						for meter in range(4):
							draw_rect(Rect2(screen.position + Vector2(18 + meter * 17, 20), Vector2(10, screen.size.y - 40)), Color("#e5f6ff") if meter < 3 else Color("#f2c66d"))
					"ENVIRONMENT":
						draw_line(screen.position + Vector2(14, 22), screen.position + Vector2(screen.size.x - 14, 22), Color("#e8c5a7"), 5.0)
						draw_line(screen.position + Vector2(14, 22), screen.position + Vector2(14, screen.size.y - 18), Color("#e8c5a7"), 5.0)
						for vent in range(3):
							draw_line(screen.position + Vector2(26 + vent * 24, screen.size.y - 18), screen.position + Vector2(26 + vent * 24, screen.size.y - 34), Color("#c4e9e9"), 3.0)
			if bool(item.get("placement_pending", false)):
				draw_rect(screen, Color("#f2c66d", 0.14), true)
				draw_rect(screen, Color("#f2c66d"), false, 3.0)
				draw_string(ThemeDB.fallback_font, screen.position + Vector2(4.0, 16.0), "UNPLACED // DRAG INTO HULL", HORIZONTAL_ALIGNMENT_LEFT, maxf(90.0, screen.size.x - 8.0), 10, Color("#ffe0a1"))
		else:
			if str(item["name"]) == "MORROW // SHIP INTELLIGENCE":
				draw_circle(screen.get_center(), 50, Color(0.28, 0.85, 0.85, 0.13))
				draw_circle(screen.get_center(), 34, Color("#4ccdc8"))
				draw_circle(screen.get_center(), 23, Color("#b6fff7"))
				draw_arc(screen.get_center(), 58, 0.0, TAU, 48, Color("#73e7df"), 2.0)
			elif str(item["name"]) == "DECK ELEVATOR":
				draw_rect(screen, Color("#274d64"))
				draw_rect(screen.grow(-9), Color("#3d7890"))
				draw_line(screen.get_center() + Vector2(0, -30), screen.get_center() + Vector2(0, 30), Color("#a6f3eb"), 4.0)
				draw_string(ThemeDB.fallback_font, screen.position + Vector2(10, 55), "DECK %d" % (player_deck + 1), HORIZONTAL_ALIGNMENT_LEFT, 90, 12, Color.WHITE)
			else:
				draw_rect(screen, Color("#244c60"))
				draw_rect(screen.grow(-8), Color("#32758a"))
				draw_rect(Rect2(screen.position + Vector2(12, 10), Vector2(screen.size.x - 24, 8)), Color("#73e7df"))
				draw_circle(screen.get_center(), 13, Color("#f3c66f"))
		var installation_key := str(item["name"]).to_lower().capitalize()
		if GameState.is_goliath_installation_built(installation_key):
			var integrity := GameState.goliath_installation_integrity(installation_key)
			var bar_position := screen.position + Vector2(10, -7)
			var bar_width := screen.size.x - 20.0
			draw_rect(Rect2(bar_position, Vector2(bar_width, 5)), Color("#101b28"))
			var integrity_color := Color("#63d8a2") if integrity > 65 else (Color("#f2c66d") if integrity > 30 else Color("#f07872"))
			draw_rect(Rect2(bar_position, Vector2(bar_width * float(integrity) / 100.0, 5)), integrity_color)
		draw_string(ThemeDB.fallback_font, screen.position + Vector2(-5, -12), str(item["name"]), HORIZONTAL_ALIGNMENT_LEFT, 230, 14, Color("#e5f6ff"))
		if arrange_mode and i == selected_index:
			draw_rect(screen.grow(7.0), Color("#6de4db"), false, 2.0)
		if arrange_mode and i == dragging_index:
			draw_rect(screen.grow(10.0), Color("#f3c66f"), false, 3.0)
	draw_rect(Rect2(player.x - camera_x - 18, player.y - 70, 36, 70), Color("#2dd7d0"))
	draw_rect(Rect2(player.x - camera_x - 12, player.y - 58, 24, 17), Color("#102438"))
	draw_circle(Vector2(player.x - camera_x, player.y - 77), 18, Color("#e7f3ff"))
	draw_rect(Rect2(320, 625, 610, 68), Color(0.02, 0.06, 0.12, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(340, 652), notice, HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Color("#f1f6ff"))
	draw_string(ThemeDB.fallback_font, Vector2(340, 678), "Explore the ship physically. Stations provide real strategic functions.", HORIZONTAL_ALIGNMENT_LEFT, 560, 13, Color("#8eacc7"))
	if arrange_mode:
		for grid_x in range(220, int(_ship_length()) - 220, 30):
			var screen_x := float(grid_x) - camera_x
			if screen_x >= 0.0 and screen_x <= 1280.0:
				draw_line(Vector2(screen_x, 120), Vector2(screen_x, 720), Color(0.35, 0.72, 0.82, 0.12), 1.0)
		for grid_y in range(140, 721, 20):
			draw_line(Vector2(0, float(grid_y)), Vector2(1280, float(grid_y)), Color(0.35, 0.72, 0.82, 0.10), 1.0)
		draw_rect(Rect2(850, 15, 410, 48), Color(0.02, 0.08, 0.12, 0.92))
		draw_string(ThemeDB.fallback_font, Vector2(865, 45), "DECK EDIT // DRAG TO MOVE // ESC / RIGHT-CLICK CANCEL", HORIZONTAL_ALIGNMENT_LEFT, 390, 12, Color("#f3c66f"))
