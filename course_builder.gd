extends Node2D

class_name CourseBuilder

const CELL: float = 40.0
const GRID_ORIGIN: Vector2 = Vector2(80.0, 230.0)
const GRID_W: int = 28
const GRID_H: int = 10
const TOOL_NAMES: Array[String] = ["PLATFORM", "HAZARD", "BOOST", "GOAL", "ERASE"]
const TOOL_COLORS: Array[Color] = [Color("#4fc3dc"), Color("#ff6577"), Color("#ffd166"), Color("#93e179"), Color("#56627a")]
const RUNNER_FIXED_STEP: float = 1.0 / 120.0
const RUNNER_MAX_FRAME_DELTA: float = 0.1

var cells: Dictionary = {}
var selected_tool: int = 0
var playing: bool = false
var runner_x: float = 130.0
var runner_y: float = 500.0
var runner_v: Vector2 = Vector2.ZERO
var play_message: String = ""
var palette_buttons: Array[Button] = []
var course_name_input: LineEdit
var saved_course_list: OptionButton
var course_status_label: Label
var objective_mode_select: OptionButton
var hazard_resets: int = 0
var playtest_elapsed: float = 0.0
var focus_paused := false
var activated_boosts: Dictionary = {}
var boost_contact_state: Dictionary = {}
var physics_accumulator: float = 0.0
var course_code_input: LineEdit
var touch_left := false
var touch_right := false
var touch_jump := false
var touch_left_button: Button
var touch_right_button: Button
var touch_jump_button: Button

func _ready() -> void:
	for x in range(GRID_W):
		cells[Vector2i(x, GRID_H - 1)] = 0
	cells[Vector2i(GRID_W - 3, GRID_H - 2)] = 3
	_add_ui()
	queue_redraw()

func _add_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var back: Button = Button.new()
	back.text = "← RINGOUT LAB"
	back.position = Vector2(24, 18)
	back.size = Vector2(190, 44)
	back.pressed.connect(_go_back)
	layer.add_child(back)
	var title: Label = Label.new()
	title.text = "COURSE FORGE  /  BUILD & RUN"
	title.position = Vector2(440, 20)
	title.add_theme_font_size_override("font_size", 24)
	layer.add_child(title)
	for i in range(TOOL_NAMES.size()):
		var button: Button = Button.new()
		button.text = TOOL_NAMES[i]
		button.position = Vector2(225 + i * 125, 82)
		button.size = Vector2(112, 48)
		button.name = "Tool_%s" % TOOL_NAMES[i].replace(" ", "_")
		button.pressed.connect(_choose_tool.bind(i))
		layer.add_child(button)
		palette_buttons.append(button)
	var run_button: Button = Button.new()
	run_button.text = "▶  TEST COURSE"
	run_button.name = "TestCourseButton"
	run_button.position = Vector2(900, 82)
	run_button.size = Vector2(170, 48)
	run_button.pressed.connect(_toggle_play)
	layer.add_child(run_button)
	var clear_button: Button = Button.new()
	clear_button.text = "CLEAR"
	clear_button.position = Vector2(1080, 82)
	clear_button.size = Vector2(110, 48)
	clear_button.pressed.connect(_clear_course)
	layer.add_child(clear_button)
	course_name_input = LineEdit.new()
	course_name_input.name = "CourseNameInput"
	course_name_input.placeholder_text = "COURSE NAME"
	course_name_input.text = "My Course"
	course_name_input.position = Vector2(24, 140)
	course_name_input.size = Vector2(210, 38)
	layer.add_child(course_name_input)
	var save_button := Button.new()
	save_button.name = "SaveCourseButton"
	save_button.text = "SAVE COURSE"
	save_button.position = Vector2(244, 140)
	save_button.size = Vector2(145, 38)
	save_button.pressed.connect(_save_course)
	layer.add_child(save_button)
	saved_course_list = OptionButton.new()
	saved_course_list.name = "SavedCourseList"
	saved_course_list.position = Vector2(405, 140)
	saved_course_list.size = Vector2(250, 38)
	layer.add_child(saved_course_list)
	var load_button := Button.new()
	load_button.name = "LoadCourseButton"
	load_button.text = "LOAD"
	load_button.position = Vector2(665, 140)
	load_button.size = Vector2(90, 38)
	load_button.pressed.connect(_load_course)
	layer.add_child(load_button)
	var delete_button := Button.new()
	delete_button.name = "DeleteCourseButton"
	delete_button.text = "DELETE"
	delete_button.position = Vector2(765, 140)
	delete_button.size = Vector2(100, 38)
	delete_button.pressed.connect(_delete_course)
	layer.add_child(delete_button)
	var objective_label := Label.new()
	objective_label.text = "OBJECTIVE"
	objective_label.position = Vector2(880, 145)
	objective_label.size = Vector2(78, 34)
	objective_label.add_theme_font_size_override("font_size", 12)
	layer.add_child(objective_label)
	objective_mode_select = OptionButton.new()
	objective_mode_select.name = "CourseObjectiveMode"
	objective_mode_select.position = Vector2(888, 140)
	objective_mode_select.size = Vector2(235, 38)
	objective_mode_select.add_item("GOAL ONLY", 0)
	objective_mode_select.add_item("ALL BOOSTS", 1)
	objective_mode_select.add_item("CLEAN RUN", 2)
	objective_mode_select.add_item("SPEEDRUN // 60S", 3)
	objective_mode_select.add_item("BOOSTS + CLEAN", 4)
	objective_mode_select.add_item("BOOSTS + SPEED", 5)
	objective_mode_select.add_item("CLEAN + SPEED", 6)
	objective_mode_select.add_item("ALL CONDITIONS", 7)
	layer.add_child(objective_mode_select)
	course_status_label = Label.new()
	course_status_label.name = "CourseLibraryStatus"
	course_status_label.position = Vector2(1128, 145)
	course_status_label.size = Vector2(145, 34)
	course_status_label.add_theme_font_size_override("font_size", 12)
	course_status_label.add_theme_color_override("font_color", Color("#93e179"))
	layer.add_child(course_status_label)
	course_code_input = LineEdit.new()
	course_code_input.name = "CourseShareCodeInput"
	course_code_input.placeholder_text = "PASTE A MECH JOCKEYS COURSE CODE"
	course_code_input.max_length = 16000
	course_code_input.position = Vector2(24, 184)
	course_code_input.size = Vector2(850, 36)
	layer.add_child(course_code_input)
	var export_code_button := Button.new()
	export_code_button.name = "ExportCourseCodeButton"
	export_code_button.text = "COPY SHARE CODE"
	export_code_button.position = Vector2(888, 184)
	export_code_button.size = Vector2(170, 38)
	export_code_button.pressed.connect(_export_course_code)
	layer.add_child(export_code_button)
	var import_code_button := Button.new()
	import_code_button.name = "ImportCourseCodeButton"
	import_code_button.text = "IMPORT CODE"
	import_code_button.position = Vector2(1068, 184)
	import_code_button.size = Vector2(170, 38)
	import_code_button.pressed.connect(_import_course_code)
	layer.add_child(import_code_button)
	_refresh_saved_courses()
	touch_left_button = _make_touch_button(layer, "◀", Vector2(900, 650))
	touch_right_button = _make_touch_button(layer, "▶", Vector2(990, 650))
	touch_jump_button = _make_touch_button(layer, "JUMP", Vector2(1080, 650))
	touch_left_button.button_down.connect(func(): touch_left = true)
	touch_left_button.button_up.connect(func(): touch_left = false)
	touch_right_button.button_down.connect(func(): touch_right = true)
	touch_right_button.button_up.connect(func(): touch_right = false)
	touch_jump_button.button_down.connect(func(): touch_jump = true)
	touch_jump_button.button_up.connect(func(): touch_jump = false)
	touch_left_button.visible = false
	touch_right_button.visible = false
	touch_jump_button.visible = false
	_update_palette()

func _make_touch_button(layer: CanvasLayer, label: String, button_position: Vector2) -> Button:
	var button := Button.new()
	button.text = label
	button.name = "TouchControl_" + label.replace("◀", "Left").replace("▶", "Right").replace("JUMP", "Jump")
	button.custom_minimum_size = Vector2(78, 48)
	button.position = button_position
	button.size = Vector2(78, 48)
	layer.add_child(button)
	return button

func _refresh_saved_courses() -> void:
	saved_course_list.clear()
	var courses: Array[Dictionary] = GameState.get_custom_courses()
	if courses.is_empty():
		saved_course_list.add_item("NO SAVED COURSES")
		saved_course_list.set_item_disabled(0, true)
	else:
		for course in courses:
			var objective_suffix := ""
			if bool(course.get("require_all_boosts", false)):
				objective_suffix += "  //  ALL BOOSTS"
			if bool(course.get("require_no_hazard_resets", false)):
				objective_suffix += "  //  CLEAN RUN"
			var time_limit := int(course.get("time_limit_seconds", 0))
			if time_limit > 0:
				objective_suffix += "  //  %dS SPEEDRUN" % time_limit
			saved_course_list.add_item("%s  //  P%d H%d B%d%s" % [str(course.name), int(course.platforms), int(course.hazards), int(course.boosts), objective_suffix])
			saved_course_list.set_item_metadata(saved_course_list.item_count - 1, str(course.id))
	course_status_label.text = "%d / 12 SAVED COURSES" % courses.size()

func _save_course() -> void:
	var conditions := _current_course_conditions()
	var result := GameState.custom_course_validate(cells, conditions)
	if not bool(result.get("valid", false)):
		course_status_label.text = "SAVE BLOCKED // " + str(result.get("reason", "INVALID COURSE"))
		play_message = course_status_label.text
		return
	if GameState.save_custom_course(course_name_input.text, cells, conditions):
		course_status_label.text = "COURSE SAVED // " + course_name_input.text.strip_edges()
		_refresh_saved_courses()
	else:
		course_status_label.text = "SAVE BLOCKED // CHECK NAME, LIBRARY LIMIT OR PROFILE STORAGE"
		play_message = course_status_label.text

func _export_course_code() -> void:
	var code := GameState.export_custom_course_code(course_name_input.text, cells, _current_course_conditions())
	if code.is_empty():
		course_status_label.text = "EXPORT BLOCKED // CHECK COURSE NAME AND VALIDATION"
		return
	course_code_input.text = code
	DisplayServer.clipboard_set(code)
	course_status_label.text = "SHARE CODE COPIED // SEND IT TO ANOTHER PLAYER"

func _import_course_code() -> void:
	var imported := GameState.import_custom_course_code(course_code_input.text)
	if not bool(imported.get("valid", false)):
		course_status_label.text = "IMPORT BLOCKED // " + str(imported.get("reason", "INVALID CODE"))
		return
	cells = (imported.get("cells", {}) as Dictionary).duplicate(true)
	_apply_course_conditions(imported.get("conditions", {}))
	activated_boosts.clear()
	boost_contact_state.clear()
	course_name_input.text = str(imported.get("name", "Imported Course"))
	playing = false
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_left_button.visible = false
	touch_right_button.visible = false
	touch_jump_button.visible = false
	play_message = "Imported %s // edit, test or save your course" % course_name_input.text
	queue_redraw()
	course_status_label.text = "COURSE CODE IMPORTED // SAVE TO YOUR LIBRARY"

func _load_course() -> void:
	if saved_course_list.item_count == 0 or saved_course_list.is_item_disabled(saved_course_list.selected):
		return
	var course_id := str(saved_course_list.get_item_metadata(saved_course_list.selected))
	var saved := GameState.load_custom_course(course_id)
	if saved.is_empty():
		course_status_label.text = "LOAD FAILED // SAVED COURSE DID NOT PASS VALIDATION"
		return
	cells = (saved.cells as Dictionary).duplicate(true)
	_apply_course_conditions(saved.get("conditions", {}))
	activated_boosts.clear()
	boost_contact_state.clear()
	course_name_input.text = str(saved.name)
	playing = false
	play_message = "Loaded %s // edit, test or save your course" % str(saved.name)
	queue_redraw()
	course_status_label.text = "LOADED // " + str(saved.name)

func _delete_course() -> void:
	if saved_course_list.item_count == 0 or saved_course_list.is_item_disabled(saved_course_list.selected):
		return
	var course_id := str(saved_course_list.get_item_metadata(saved_course_list.selected))
	if GameState.delete_custom_course(course_id):
		_refresh_saved_courses()
		course_status_label.text = "COURSE DELETED"

func _current_course_conditions() -> Dictionary:
	var mode := objective_mode_select.selected if objective_mode_select != null else 0
	return {
		"require_all_boosts":mode in [1, 4, 5, 7],
		"require_no_hazard_resets":mode in [2, 4, 6, 7],
		"time_limit_seconds":60 if mode in [3, 5, 6, 7] else 0
	}

func _apply_course_conditions(conditions: Variant) -> void:
	var require_all := false
	var require_clean := false
	var require_speed := false
	if conditions is Dictionary:
		if typeof(conditions.get("require_all_boosts", false)) == TYPE_BOOL:
			require_all = conditions.get("require_all_boosts", false)
		if typeof(conditions.get("require_no_hazard_resets", false)) == TYPE_BOOL:
			require_clean = conditions.get("require_no_hazard_resets", false)
		require_speed = int(conditions.get("time_limit_seconds", 0)) > 0
	if objective_mode_select != null:
		objective_mode_select.select(7 if require_all and require_clean and require_speed else 5 if require_all and require_speed else 4 if require_all and require_clean else 6 if require_clean and require_speed else 1 if require_all else 2 if require_clean else 3 if require_speed else 0)

func _choose_tool(index: int) -> void:
	if playing:
		return
	selected_tool = index
	_update_palette()
	queue_redraw()

func _update_palette() -> void:
	for i in range(palette_buttons.size()):
		palette_buttons[i].modulate = Color.WHITE if i == selected_tool else Color(0.68, 0.73, 0.84)

func _toggle_play() -> void:
	if not playing:
		var validation := GameState.custom_course_validate(cells, _current_course_conditions())
		if not bool(validation.get("valid", false)):
			play_message = "TEST BLOCKED // " + str(validation.get("reason", "INVALID COURSE"))
			course_status_label.text = play_message
			return
	playing = not playing
	objective_mode_select.disabled = playing
	if playing:
		focus_paused = false
		activated_boosts.clear()
		boost_contact_state.clear()
		hazard_resets = 0
		playtest_elapsed = 0.0
		physics_accumulator = 0.0
		runner_x = GRID_ORIGIN.x + CELL * 1.5
		runner_y = GRID_ORIGIN.y + CELL * (GRID_H - 1) - 20.0
		runner_v = Vector2.ZERO
		play_message = "Use the on-screen controls or A/D + Space • reach the green goal"
		course_status_label.text = play_message
	else:
		touch_left = false
		touch_right = false
		touch_jump = false
		play_message = "Course editor — choose a tile then tap the grid"
		course_status_label.text = play_message
	touch_left_button.visible = playing
	touch_right_button.visible = playing
	touch_jump_button.visible = playing
	queue_redraw()

func _clear_course() -> void:
	if not playing:
		cells.clear()
		activated_boosts.clear()
		play_message = "Course cleared"
		queue_redraw()

func _go_back() -> void:
	get_tree().change_scene_to_file("res://hub.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_set_focus_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_set_focus_paused(false)

func _set_focus_paused(paused: bool) -> void:
	if paused:
		if playing:
			focus_paused = true
			play_message = "PLAYTEST PAUSED // APP LOST FOCUS"
			if is_instance_valid(course_status_label):
				course_status_label.text = play_message
		touch_left = false
		touch_right = false
		touch_jump = false
		physics_accumulator = 0.0
	else:
		if focus_paused and playing:
			play_message = "PLAYTEST RESUMED // CONTINUE THE COURSE"
			if is_instance_valid(course_status_label):
				course_status_label.text = play_message
		focus_paused = false

func _unhandled_input(event: InputEvent) -> void:
	if playing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_edit_course_at(get_global_mouse_position())
		elif not event.pressed:
			return
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_edit_course_at(get_global_mouse_position())
	elif event is InputEventScreenTouch and event.pressed:
		_edit_course_at(get_global_transform().affine_inverse() * event.position)
	elif event is InputEventScreenDrag:
		_edit_course_at(get_global_transform().affine_inverse() * event.position)

func _edit_course_at(local_position: Vector2) -> void:
	var grid_pos := local_position - GRID_ORIGIN
	var gx := int(floor(grid_pos.x / CELL))
	var gy := int(floor(grid_pos.y / CELL))
	if gx < 0 or gx >= GRID_W or gy < 0 or gy >= GRID_H:
		return
	var key := Vector2i(gx, gy)
	if selected_tool == 4:
		cells.erase(key)
	else:
		cells[key] = selected_tool
	queue_redraw()

func _process(delta: float) -> void:
	if not playing or focus_paused:
		physics_accumulator = 0.0
		return
	var frame_delta := minf(maxf(0.0, delta), RUNNER_MAX_FRAME_DELTA)
	playtest_elapsed += frame_delta
	var time_limit := int(_current_course_conditions().get("time_limit_seconds", 0))
	if time_limit > 0:
		var remaining_seconds := maxi(0, int(ceil(float(time_limit) - playtest_elapsed)))
		course_status_label.text = "SPEEDRUN // %02d:%02d REMAINING" % [int(remaining_seconds / 60), remaining_seconds % 60]
		if playtest_elapsed >= float(time_limit):
			playing = false
			physics_accumulator = 0.0
			play_message = "SPEEDRUN FAILED // %d-SECOND LIMIT EXCEEDED. RESTART THE TEST TO TRY AGAIN." % time_limit
			course_status_label.text = play_message
			objective_mode_select.disabled = false
			touch_left = false
			touch_right = false
			touch_jump = false
			touch_left_button.visible = false
			touch_right_button.visible = false
			touch_jump_button.visible = false
			queue_redraw()
			return
	physics_accumulator += frame_delta
	var steps := 0
	while physics_accumulator >= RUNNER_FIXED_STEP and steps < 12 and playing:
		_step_runner(RUNNER_FIXED_STEP)
		physics_accumulator -= RUNNER_FIXED_STEP
		steps += 1
	if steps > 0:
		queue_redraw()

func _step_runner(step_delta: float) -> void:
	var axis: float = Input.get_axis("ui_left", "ui_right")
	if touch_left or Input.is_key_pressed(KEY_A):
		axis = -1.0
	elif touch_right or Input.is_key_pressed(KEY_D):
		axis = 1.0
	runner_v.x = move_toward(runner_v.x, axis * 260.0, 1400.0 * step_delta)
	if (touch_jump or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_action_just_pressed("ui_accept")) and _runner_on_ground():
		runner_v.y = -540.0
		touch_jump = false
	runner_v.y += 1350.0 * step_delta
	runner_x += runner_v.x * step_delta
	_clamp_runner_to_course_bounds()
	var previous_runner_y := runner_y
	runner_y += runner_v.y * step_delta
	_resolve_runner(previous_runner_y)
	if runner_y > 610.0:
		hazard_resets += 1
		runner_x = GRID_ORIGIN.x + CELL * 1.5
		runner_y = GRID_ORIGIN.y + CELL * (GRID_H - 1) - 20.0
		runner_v = Vector2.ZERO
		boost_contact_state.clear()
		play_message = "Reset! Avoid hazards and try again"

func _clamp_runner_to_course_bounds() -> void:
	var previous_x := runner_x
	runner_x = clampf(runner_x, GRID_ORIGIN.x + 18.0, GRID_ORIGIN.x + float(GRID_W) * CELL - 18.0)
	if not is_equal_approx(previous_x, runner_x):
		runner_v.x = 0.0

func _runner_overlaps_rect(rect: Rect2) -> bool:
	var closest := Vector2(clampf(runner_x, rect.position.x, rect.end.x), clampf(runner_y, rect.position.y, rect.end.y))
	return closest.distance_squared_to(Vector2(runner_x, runner_y)) <= 17.0 * 17.0

func _runner_on_ground() -> bool:
	if runner_v.y < 0.0:
		return false
	var foot_row := int(floor((runner_y + 18.0 - GRID_ORIGIN.y) / CELL))
	if foot_row < 0 or foot_row >= GRID_H:
		return false
	var min_col := clampi(int(floor((runner_x - 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
	var max_col := clampi(int(floor((runner_x + 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
	for cell_x in range(min_col, max_col + 1):
		var tile_rect := Rect2(GRID_ORIGIN + Vector2(cell_x * CELL, foot_row * CELL), Vector2(CELL, CELL))
		if int(cells.get(Vector2i(cell_x, foot_row), -1)) == 0 and runner_y + 17.0 >= tile_rect.position.y - 1.0 and runner_y + 17.0 <= tile_rect.position.y + 18.0 and _runner_overlaps_rect(tile_rect):
			return true
	return false

func _resolve_runner(previous_y: float = INF) -> void:
	if runner_v.y >= 0.0:
		var platform_min_col := clampi(int(floor((runner_x - 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
		var platform_max_col := clampi(int(floor((runner_x + 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
		var foot_row := int(floor((runner_y + 17.0 - GRID_ORIGIN.y) / CELL))
		var landing_top := INF
		if foot_row >= 0 and foot_row < GRID_H:
			for cell_x in range(platform_min_col, platform_max_col + 1):
				if int(cells.get(Vector2i(cell_x, foot_row), -1)) != 0:
					continue
				var tile_top := GRID_ORIGIN.y + foot_row * CELL
				var crossed_platform := is_finite(previous_y) and previous_y + 17.0 <= tile_top and runner_y + 17.0 >= tile_top
				var already_supported := not is_finite(previous_y) and runner_y + 17.0 >= tile_top - 1.0 and runner_y + 17.0 <= tile_top + 18.0
				if (crossed_platform or already_supported) and _runner_overlaps_rect(Rect2(GRID_ORIGIN + Vector2(cell_x * CELL, foot_row * CELL), Vector2(CELL, CELL))):
					landing_top = minf(landing_top, tile_top)
		if is_finite(landing_top):
			runner_y = landing_top - 17.0
			runner_v.y = 0.0
	var min_col := clampi(int(floor((runner_x - 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
	var max_col := clampi(int(floor((runner_x + 17.0 - GRID_ORIGIN.x) / CELL)), 0, GRID_W - 1)
	var min_row := clampi(int(floor((runner_y - 17.0 - GRID_ORIGIN.y) / CELL)), 0, GRID_H - 1)
	var max_row := clampi(int(floor((runner_y + 17.0 - GRID_ORIGIN.y) / CELL)), 0, GRID_H - 1)
	var hazards: Array[Vector2i] = []
	var boosts: Array[Vector2i] = []
	var goals: Array[Vector2i] = []
	for cell_y in range(min_row, max_row + 1):
		for cell_x in range(min_col, max_col + 1):
			var cell := Vector2i(cell_x, cell_y)
			var tile := int(cells.get(cell, -1))
			if tile < 1 or tile > 3:
				continue
			var tile_rect := Rect2(GRID_ORIGIN + Vector2(cell_x * CELL, cell_y * CELL), Vector2(CELL, CELL))
			if not _runner_overlaps_rect(tile_rect):
				continue
			if tile == 1:
				hazards.append(cell)
			elif tile == 2:
				boosts.append(cell)
			elif tile == 3:
				goals.append(cell)
	if not hazards.is_empty():
		hazard_resets += 1
		runner_x = GRID_ORIGIN.x + CELL * 1.5
		runner_y = GRID_ORIGIN.y + CELL * (GRID_H - 1) - 20.0
		runner_v = Vector2.ZERO
		boost_contact_state.clear()
		play_message = "Hazard! Try a different route"
		touch_jump = false
		return
	var current_boost_contacts: Dictionary = {}
	for boost_cell in boosts:
		current_boost_contacts[boost_cell] = true
		if not boost_contact_state.has(boost_cell):
			activated_boosts[boost_cell] = true
			runner_v.y = -720.0
	boost_contact_state = current_boost_contacts
	if not goals.is_empty():
		var conditions := _current_course_conditions()
		if bool(conditions.get("require_all_boosts", false)):
			var required_boosts := int(cells.values().count(2))
			if activated_boosts.size() < required_boosts:
				play_message = "OBJECTIVES REMAINING // ACTIVATE ALL %d BOOST TILES (%d / %d)" % [required_boosts, activated_boosts.size(), required_boosts]
				return
		if bool(conditions.get("require_no_hazard_resets", false)) and hazard_resets > 0:
			play_message = "CLEAN-RUN OBJECTIVE FAILED // %d RESET(S). RESTART THE TEST TO TRY AGAIN." % hazard_resets
			return
		play_message = "COURSE CLEARED // ALL REQUIRED OBJECTIVES COMPLETE. TAP TEST COURSE TO RUN AGAIN"
		course_status_label.text = play_message
		playing = false
		physics_accumulator = 0.0
		boost_contact_state.clear()
		objective_mode_select.disabled = false
		touch_left = false
		touch_right = false
		touch_jump = false
		touch_left_button.visible = false
		touch_right_button.visible = false
		touch_jump_button.visible = false

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#151c32"))
	draw_rect(Rect2(GRID_ORIGIN - Vector2(8, 8), Vector2(GRID_W * CELL + 16, GRID_H * CELL + 16)), Color("#222d49"))
	for y in range(GRID_H):
		for x in range(GRID_W):
			var rect: Rect2 = Rect2(GRID_ORIGIN + Vector2(x * CELL, y * CELL), Vector2(CELL, CELL))
			draw_rect(rect, Color(0.55, 0.68, 0.85, 0.08), false, 1.0)
			var tool: int = int(cells.get(Vector2i(x, y), -1))
			if tool >= 0:
				_draw_tile(rect, tool)
	if playing:
		draw_circle(Vector2(runner_x, runner_y), 17, Color("#ffe28a"))
		draw_circle(Vector2(runner_x + 5, runner_y - 4), 3, Color("#1c2440"))
	draw_string(ThemeDB.fallback_font, Vector2(160, 610), "Tap or drag to place tiles • Platforms support you • Hazards reset • Boosts launch you", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#c0d5f1"))
	draw_string(ThemeDB.fallback_font, Vector2(420, 665), play_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#fff0b8"))

func _draw_tile(rect: Rect2, tool: int) -> void:
	var inset: Rect2 = rect.grow(-3.0)
	if tool == 0:
		draw_rect(inset, TOOL_COLORS[tool].darkened(0.22))
		draw_rect(Rect2(inset.position, Vector2(inset.size.x, 7)), TOOL_COLORS[tool])
	elif tool == 1:
		var points: PackedVector2Array = PackedVector2Array([rect.position + Vector2(3, 36), rect.position + Vector2(20, 5), rect.position + Vector2(37, 36)])
		draw_colored_polygon(points, TOOL_COLORS[tool])
	elif tool == 2:
		draw_circle(rect.get_center(), 15, TOOL_COLORS[tool])
		draw_line(rect.get_center() + Vector2(-8, 0), rect.get_center() + Vector2(8, 0), Color.WHITE, 3.0)
	elif tool == 3:
		draw_rect(inset, TOOL_COLORS[tool])
		draw_circle(rect.get_center(), 8, Color("#f7fff1"))
