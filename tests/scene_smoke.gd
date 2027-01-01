extends SceneTree

const SCRIPTS := [
	"res://game_state.gd",
	"res://hub.gd",
	"res://goliath.gd",
	"res://arena.gd",
	"res://lane_battler.gd",
	"res://campaign.gd",
	"res://boarding_defense.gd",
	"res://mission_board.gd",
	"res://manufacturer_market.gd",
	"res://move_lab.gd",
	"res://robot_customizer.gd",
	"res://course_builder.gd"
]

const SCENES := [
	"res://hub.tscn",
	"res://goliath.tscn",
	"res://arena.tscn",
	"res://lane_battler.tscn",
	"res://campaign.tscn",
	"res://boarding_defense.tscn",
	"res://mission_board.tscn",
	"res://manufacturer_market.tscn",
	"res://move_lab.tscn",
	"res://robot_customizer.tscn",
	"res://course_builder.tscn"
]

func _initialize() -> void:
	call_deferred("_run_scene_smoke")

func _run_scene_smoke() -> void:
	var state: Node = get_root().get_node_or_null("GameState")
	if state == null:
		state = Node.new()
		state.name = "GameState"
		state.set_script(load("res://game_state.gd"))
		get_root().add_child(state)
		await process_frame
	for script_path in SCRIPTS:
		var script_resource := load(script_path) as Script
		if script_resource == null or not script_resource.can_instantiate():
			push_error("SCRIPT_SMOKE_FAIL // " + script_path)
			quit(1)
			return
		print("SCRIPT_SMOKE_PASS // " + script_path)
	var baseline_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "STANDARD", "MK-1", "MK-1")
	var full_moves: Array = state.call("get_full_mech_moves")
	var elements: Array = state.call("get_mech_move_elements")
	var pogo: Array = state.call("get_mech_pogo_moves")
	if full_moves.size() != 19 or elements.size() != 19 or pogo.size() != 19:
		push_error("LOGIC_SMOKE_FAIL // Expected 19 configured combat inputs")
		quit(1)
		return
	if absf(float(baseline_stats["speed"]) - 1.0) > 0.001 or absf(float(baseline_stats["weight"]) - 1.0) > 0.001:
		push_error("LOGIC_SMOKE_FAIL // Baseline Pilot Mech stat calculation")
		quit(1)
		return
	if int(state.call("goliath_installation_capacity")) != 6 or not bool(state.call("can_install_goliath_system", "Command Uplink")) or bool(state.call("can_install_goliath_system", "Shield Projector")):
		push_error("LOGIC_SMOKE_FAIL // Goliath hull compatibility rules")
		quit(1)
		return
	var industrial_spec: Dictionary = state.call("goliath_module_spec", "Industrial Wing")
	var original_goliath: Dictionary = state.get("goliath").duplicate(true)
	var test_goliath: Dictionary = original_goliath.duplicate(true)
	var test_modules: Array = test_goliath.get("modules", []).duplicate()
	test_modules.append("Industrial Wing")
	test_goliath["modules"] = test_modules
	state.set("goliath", test_goliath)
	var industrial_compatibility_ok := bool(state.call("can_install_goliath_system", "Shield Projector")) and int(state.call("goliath_installation_capacity")) == 7
	state.set("goliath", original_goliath)
	if not industrial_spec.get("install_tags", []).has("DEFENSE") or not industrial_compatibility_ok:
		push_error("LOGIC_SMOKE_FAIL // Hull module compatibility metadata")
		quit(1)
		return
	var damaged_integrity := int(state.call("damage_goliath_installation", "Recon Array", 100))
	if damaged_integrity != 0 or bool(state.call("has_goliath_installation", "Recon Array")):
		push_error("LOGIC_SMOKE_FAIL // Installation disable state")
		quit(1)
		return
	var restored_integrity := int(state.call("repair_goliath_installation", "Recon Array"))
	if restored_integrity != 100 or not bool(state.call("has_goliath_installation", "Recon Array")):
		push_error("LOGIC_SMOKE_FAIL // Installation repair state")
		quit(1)
		return
	if not bool(state.call("is_mech_part_unlocked", "frame", "NOVA")) or bool(state.call("is_mech_part_unlocked", "legs", "ANCHOR")):
		push_error("LOGIC_SMOKE_FAIL // Manufacturer component ownership gating")
		quit(1)
		return
	var heavy_stats: Dictionary = state.call("calculate_mech_stats", "TANK", "ANCHOR", "MK-3", "MK-3")
	if float(heavy_stats["speed"]) >= float(baseline_stats["speed"]) or float(heavy_stats["arm_power"]) <= float(baseline_stats["arm_power"]):
		push_error("LOGIC_SMOKE_FAIL // Modular Pilot Mech stat derivation")
		quit(1)
		return
	var charged_nova: Dictionary = state.call("move_data", "Charged Nova")
	if str(charged_nova.get("kind", "")) != "PROJECTILE" or not charged_nova.has("startup_frames") or not charged_nova.has("hitbox") or int(charged_nova.get("pogo_delay_frames", 0)) != 10:
		push_error("LOGIC_SMOKE_FAIL // Shared combat move specification metadata")
		quit(1)
		return
	print("LOGIC_SMOKE_PASS // move slots, derived stats, hull compatibility and move metadata")
	for scene_path in SCENES:
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("SCENE_SMOKE_FAIL // Could not load " + scene_path)
			quit(1)
			return
		var instance := packed.instantiate()
		if instance == null:
			push_error("SCENE_SMOKE_FAIL // Could not instantiate " + scene_path)
			quit(1)
			return
		get_root().add_child(instance)
		await process_frame
		if scene_path == "res://goliath.tscn":
			var ship_report := str(instance.call("_morrow_response", "SHIP STATUS"))
			var pilot_report := str(instance.call("_morrow_response", "PILOT STATUS"))
			var deployment_report := str(instance.call("_morrow_response", "DEPLOYMENT ASSESSMENT"))
			if ship_report.is_empty() or pilot_report.is_empty() or deployment_report.is_empty():
				push_error("SCENE_SMOKE_FAIL // Morrow status dialogue")
				quit(1)
				return
		instance.queue_free()
		await process_frame
		print("SCENE_SMOKE_PASS // " + scene_path)
	print("MECH_JOCKEYS_SCENE_SMOKE_PASS")
	quit(0)
