extends SceneTree

const CombatHitbox = preload("res://combat_hitbox.gd")

const SCRIPTS := [
	"res://game_state.gd",
	"res://network_session.gd",
	"res://combat_hitbox.gd",
	"res://skill_tree.gd",
	"res://world_content_framework.gd",
	"res://world_foundry.gd",
	"res://hull_assembler.gd",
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
	"res://course_builder.tscn",
	"res://network_lobby.tscn",
	"res://skill_tree.tscn",
	"res://world_foundry.tscn",
	"res://hull_assembler.tscn"
]

func _initialize() -> void:
	call_deferred("_run_scene_smoke")

func _total_jockey_experience(state: Node, stat: String) -> int:
	var jockey: Dictionary = state.get("jockey")
	var level := int(state.call("jockey_level", stat))
	var total := 0
	for prior_level in range(1, level):
		total += prior_level * 100
	return total + int(jockey.get(stat + "_xp", 0))

func _run_scene_smoke() -> void:
	var state: Node = get_root().get_node_or_null("GameState")
	if state == null:
		state = Node.new()
		state.name = "GameState"
		state.set_script(load("res://game_state.gd"))
		get_root().add_child(state)
		await process_frame
	var arm_hitbox_profile := CombatHitbox.profile({"reach":100.0,"strike_part":"ARM","hitbox":{"width":80.0,"height":50.0,"offset":Vector2(50.0,-10.0)}}, {"arm_reach":1.16,"arm_width":1.18})
	var leg_hitbox_profile := CombatHitbox.profile({"reach":100.0,"strike_part":"LEG","hitbox":{"width":80.0,"height":50.0,"offset":Vector2(50.0,-10.0)}}, {"leg_stride":1.2,"leg_stance":1.3})
	var bounded_hitbox_profile := CombatHitbox.profile({"reach":100.0,"strike_part":"ARM","hitbox":{"width":80.0,"height":50.0,"offset":Vector2(50.0,-10.0)}}, {"arm_reach":9.0,"arm_width":-4.0})
	var shared_combat_geometry_valid := is_equal_approx(float(arm_hitbox_profile.get("reach", 0.0)), 116.0) and is_equal_approx(float(arm_hitbox_profile.get("width", 0.0)), 94.4) and is_equal_approx(float(arm_hitbox_profile.get("height", 0.0)), 59.0) and Vector2(arm_hitbox_profile.get("offset", Vector2.ZERO)).distance_to(Vector2(58.0, -11.8)) < 0.001 and is_equal_approx(float(leg_hitbox_profile.get("reach", 0.0)), 120.0) and is_equal_approx(float(leg_hitbox_profile.get("width", 0.0)), 96.0) and is_equal_approx(float(leg_hitbox_profile.get("height", 0.0)), 65.0) and Vector2(leg_hitbox_profile.get("offset", Vector2.ZERO)).distance_to(Vector2(60.0, -13.0)) < 0.001 and is_equal_approx(float(bounded_hitbox_profile.get("reach", 0.0)), 116.0) and is_equal_approx(float(bounded_hitbox_profile.get("width", 0.0)), 72.0)
	if not shared_combat_geometry_valid:
		push_error("LOGIC_SMOKE_FAIL // Shared combat geometry arm=%s leg=%s bounded=%s" % [str(arm_hitbox_profile), str(leg_hitbox_profile), str(bounded_hitbox_profile)])
		quit(1)
		return
	var network_session: Node = get_root().get_node_or_null("NetworkSession")
	if network_session == null:
		network_session = Node.new()
		network_session.name = "NetworkSession"
		network_session.set_script(load("res://network_session.gd"))
		get_root().add_child(network_session)
		await process_frame
	var foundry_probe: Control = load("res://world_foundry.gd").new() as Control
	get_root().add_child(foundry_probe)
	await process_frame
	var direct_agent_payload := {"title":"Agent Transport Probe","summary":"A deterministic transport parsing test."}
	var direct_agent_response := JSON.stringify(direct_agent_payload).to_utf8_buffer()
	var direct_agent_parse_valid: Dictionary = foundry_probe.call("_extract_agent_payload", direct_agent_response)
	var wrapped_agent_response := {"choices":[{"message":{"content":JSON.stringify(direct_agent_payload)}}]}
	var wrapped_agent_parse_valid: Dictionary = foundry_probe.call("_extract_agent_payload", JSON.stringify(wrapped_agent_response).to_utf8_buffer())
	var fenced_agent_response := {"choices":[{"message":{"content":"```json\n" + JSON.stringify(direct_agent_payload) + "\n```"}}]}
	var fenced_agent_parse_valid: Dictionary = foundry_probe.call("_extract_agent_payload", JSON.stringify(fenced_agent_response).to_utf8_buffer())
	var malformed_agent_response: Dictionary = foundry_probe.call("_extract_agent_payload", "{not-json".to_utf8_buffer())
	var agent_http_request := foundry_probe.get("agent_request") as HTTPRequest
	var agent_transport_hardened := agent_http_request != null and agent_http_request.max_redirects == 0 and agent_http_request.body_size_limit == 262144
	var agent_https_endpoint_accepted := bool(foundry_probe.call("_is_secure_agent_endpoint", "https://agent.example/v1"))
	var agent_loopback_http_accepted := bool(foundry_probe.call("_is_secure_agent_endpoint", "http://127.0.0.1:8080/v1")) and bool(foundry_probe.call("_is_secure_agent_endpoint", "http://[::1]:8080/v1"))
	var agent_remote_http_rejected := not bool(foundry_probe.call("_is_secure_agent_endpoint", "http://agent.example/v1"))
	var saved_pending_content: Array = state.get("pending_generated_content").duplicate(true)
	var foundry_category_control := foundry_probe.get("category_select") as OptionButton
	var foundry_location_control := foundry_probe.get("location_select") as OptionButton
	var foundry_ordinal_control := foundry_probe.get("ordinal_input") as SpinBox
	foundry_category_control.select(2)
	foundry_ordinal_control.value = 999
	foundry_probe.call("_generate_seed")
	var captured_foundry_seed: Dictionary = foundry_probe.call("_selected_seed")
	var captured_foundry_payload := {"title":"Captured Seed Validation","summary":"A payload validated against the seed captured when the request began.","product_family":str(captured_foundry_seed.get("product_family", "")),"design_philosophy":str(captured_foundry_seed.get("design_philosophy", ""))}
	foundry_location_control.select(1)
	foundry_category_control.select(3)
	foundry_ordinal_control.value = 1
	foundry_probe.call("_generate_seed")
	foundry_probe.call("_ingest_payload", captured_foundry_payload, captured_foundry_seed)
	var pending_after_snapshot_test: Array = state.get("pending_generated_content")
	var foundry_seed_snapshot_valid := pending_after_snapshot_test.size() == saved_pending_content.size() + 1 and str(pending_after_snapshot_test.back().get("location_id", "")) == str(captured_foundry_seed.get("location_id", "")) and str(pending_after_snapshot_test.back().get("category", "")) == "MANUFACTURER"
	state.set("pending_generated_content", saved_pending_content)
	state.call("save_profile")
	var world_foundry_transport_valid := direct_agent_parse_valid == direct_agent_payload and wrapped_agent_parse_valid == direct_agent_payload and fenced_agent_parse_valid == direct_agent_payload and malformed_agent_response.is_empty() and foundry_probe.find_child("WorldFoundryRunAgent", true, false) != null and foundry_probe.find_child("WorldFoundryAgentEndpoint", true, false) != null and agent_transport_hardened and agent_https_endpoint_accepted and agent_loopback_http_accepted and agent_remote_http_rejected and foundry_seed_snapshot_valid
	foundry_probe.queue_free()
	await process_frame
	if not world_foundry_transport_valid:
		push_error("LOGIC_SMOKE_FAIL // World Foundry direct/wrapped/fenced agent response parsing or endpoint controls")
		quit(1)
		return
	var market_saved_approved: Array = state.get("approved_generated_content").duplicate(true)
	var market_saved_commissioned: Array = state.get("commissioned_products").duplicate(true)
	var market_saved_morrow_history: Array = state.get("morrow_history").duplicate(true)
	var market_saved_morrow_rapport := int(state.get("morrow_rapport"))
	var market_saved_morrow_arc_stage := int(state.get("morrow_arc_stage"))
	var market_test_concept: Dictionary = captured_foundry_seed.duplicate(true)
	market_test_concept["title"] = "Manufacturer UI Smoke Concept"
	market_test_concept["summary"] = "A temporary owner-approved concept used to verify commissioning controls."
	market_test_concept["product_family"] = str(captured_foundry_seed.get("product_family", ""))
	market_test_concept["design_philosophy"] = str(captured_foundry_seed.get("design_philosophy", ""))
	market_test_concept["review_status"] = "OWNER APPROVED"
	var market_framework := WorldContentFramework.new()
	var market_candidate_validation: Dictionary = market_framework.validate_complete_candidate(market_test_concept)
	var market_test_concept_id := str(market_test_concept.get("id", ""))
	var market_picker_valid := false
	var market_commission_valid := false
	var market_commission_action := false
	var market_commission_failure_rejected := false
	var market_commission_failure_rollback := false
	var market_credits_valid := false
	var market_arms_part_occupied := not (state.call("manufacturer_product_for_part", "ARMS", "MK-8") as Dictionary).is_empty()
	var market_approved_count := 0
	var market_all_categories_commissioned := false
	var market_all_categories_purchased := false
	var market_all_category_effects_valid := false
	if bool(market_candidate_validation.get("valid", false)) and not market_test_concept_id.is_empty():
		var market_approved: Array = market_saved_approved.duplicate(true)
		market_approved.append(market_test_concept)
		state.set("approved_generated_content", market_approved)
		var market_probe: Control = load("res://manufacturer_market.tscn").instantiate() as Control
		get_root().add_child(market_probe)
		await process_frame
		var market_credits_label := market_probe.find_child("CreditsLabel", true, false) as Label
		market_credits_valid = market_credits_label != null and market_credits_label.text == "CREDITS %d" % int(state.get("credits"))
		var market_picker := market_probe.find_child("CommissionCategory_" + market_test_concept_id.replace("-", "_"), true, false) as OptionButton
		var market_button := market_probe.find_child("CommissionButton_" + market_test_concept_id.replace("-", "_"), true, false) as Button
		var market_stats_input := market_probe.find_child("CommissionStats_" + market_test_concept_id.replace("-", "_"), true, false) as TextEdit
		var category_specs := {
			"FRAME":{"speed":1.10,"weight":1.00,"jump":1.05},
			"HEAD":{"sensor_range":1.08},
			"ARMS":{"weight":1.22,"power":1.68,"reach":1.16,"width":1.20},
			"LEGS":{"speed":1.10,"weight":0.96,"jump":1.12,"stride":1.12,"stance":0.94},
			"CORE":{"weight":0.92,"power":1.30}
		}
		if market_picker != null and market_button != null and market_stats_input != null and market_picker.item_count == 5 and market_picker.get_item_text(2) == "ARMS":
			market_picker.select(2)
			market_probe.call("_update_commission_button", 2, market_test_concept_id, market_picker, market_button)
			market_picker_valid = market_button.text == "COMMISSION ARMS // 260 CR" and not market_button.disabled
			market_approved_count = (state.call("approved_generated_manufacturers") as Array).size()
			market_stats_input.text = "weight=1.22;power=1.68;reach=1.16;width=1.20"
			market_probe.call("_commission_concept", market_test_concept_id, market_picker, market_stats_input)
			await process_frame
			var commissioned_id := "commissioned_" + market_test_concept_id.to_lower().replace("-", "_").replace(" ", "_") + "_arms"
			var commissioned_spec: Dictionary = state.call("manufacturer_product_spec", commissioned_id)
			market_commission_action = not commissioned_spec.is_empty()
			market_commission_valid = market_commission_action and str(commissioned_spec.get("category", "")) == "ARMS" and (commissioned_spec.get("equip", {}) as Dictionary).has("arms")
			var market_failure_part_available := (state.call("manufacturer_product_for_part", "FRAME", "AEROLANCE") as Dictionary).is_empty() or (state.call("manufacturer_product_for_part", "FRAME", "BULWARK") as Dictionary).is_empty()
			if market_failure_part_available:
				var failure_products_before: Array = state.get("commissioned_products").duplicate(true)
				var failure_history_before: Array = state.get("morrow_history").duplicate(true)
				var failure_rapport_before := int(state.get("morrow_rapport"))
				var failure_arc_before := int(state.get("morrow_arc_stage"))
				var failure_save_path := str(state.get("profile_save_path"))
				state.set("profile_save_path", "user://mj_missing_commission_directory_%d/profile.cfg" % Time.get_ticks_usec())
				market_commission_failure_rejected = not bool(state.call("commission_generated_manufacturer_product", market_test_concept_id, "FRAME", category_specs["FRAME"]))
				market_commission_failure_rollback = (state.get("commissioned_products") as Array) == failure_products_before and (state.get("morrow_history") as Array) == failure_history_before and int(state.get("morrow_rapport")) == failure_rapport_before and int(state.get("morrow_arc_stage")) == failure_arc_before
				state.set("profile_save_path", failure_save_path)
			var market_saved_credits := int(state.get("credits"))
			var market_saved_owned: Array = state.get("owned_products").duplicate()
			var market_saved_mech: Dictionary = state.get("mech").duplicate(true)
			var category_commission_results: Dictionary = {"ARMS":market_commission_valid}
			for category in ["FRAME", "HEAD", "LEGS", "CORE"]:
				category_commission_results[category] = bool(state.call("commission_generated_manufacturer_product", market_test_concept_id, category, category_specs[category]))
			market_all_categories_commissioned = true
			var category_product_ids: Dictionary = {}
			for category in ["FRAME", "HEAD", "ARMS", "LEGS", "CORE"]:
				var category_product: Dictionary = {}
				for commissioned in state.get("commissioned_products"):
					if str(commissioned.get("source_concept_id", "")) == market_test_concept_id and str(commissioned.get("category", "")) == category:
						category_product = commissioned.duplicate(true)
						break
				if category_product.is_empty() or not bool(category_commission_results.get(category, false)):
					market_all_categories_commissioned = false
				else:
					category_product_ids[category] = str(category_product.get("id", ""))
			state.set("credits", 5000)
			market_all_categories_purchased = market_all_categories_commissioned
			for category in ["FRAME", "HEAD", "ARMS", "LEGS", "CORE"]:
				var category_product_id := str(category_product_ids.get(category, ""))
				if category_product_id.is_empty() or not bool(state.call("purchase_manufacturer_product", category_product_id)):
					market_all_categories_purchased = false
			var equipped_mech: Dictionary = state.get("mech").duplicate(true)
			var expected_equipped_stats: Dictionary = state.call("calculate_mech_stats", str(equipped_mech.get("frame", "NOVA")), str(equipped_mech.get("legs", "STANDARD")), str(equipped_mech.get("core", "MK-1")), str(equipped_mech.get("arms", "MK-1")), str(equipped_mech.get("head", "VISOR")))
			var baseline_mech: Dictionary = market_saved_mech
			var baseline_stats: Dictionary = state.call("calculate_mech_stats", str(baseline_mech.get("frame", "NOVA")), str(baseline_mech.get("legs", "STANDARD")), str(baseline_mech.get("core", "MK-1")), str(baseline_mech.get("arms", "MK-1")), str(baseline_mech.get("head", "VISOR")))
			var expected_category_keys := {"FRAME":"frame","HEAD":"head","ARMS":"arms","LEGS":"legs","CORE":"core"}
			var expected_effect_stats := {"FRAME":"speed","HEAD":"sensor_range","ARMS":"arm_power","LEGS":"leg_stride","CORE":"arm_power"}
			market_all_category_effects_valid = market_all_categories_purchased
			for category in ["FRAME", "HEAD", "ARMS", "LEGS", "CORE"]:
				var part_key := str(expected_category_keys[category])
				var effect_key := str(expected_effect_stats[category])
				var product_id := str(category_product_ids.get(category, ""))
				var product_spec: Dictionary = state.call("manufacturer_product_spec", product_id)
				var product_equipment: Dictionary = product_spec.get("equip", {})
				var expected_part := str(product_equipment.get(part_key, ""))
				if expected_part.is_empty() or str(equipped_mech.get(part_key, "")) != expected_part or absf(float(equipped_mech.get(effect_key, 0.0)) - float(expected_equipped_stats.get(effect_key, 0.0))) > 0.001 or absf(float(expected_equipped_stats.get(effect_key, 0.0)) - float(baseline_stats.get(effect_key, 0.0))) < 0.001:
					market_all_category_effects_valid = false
			state.set("credits", market_saved_credits)
			state.set("owned_products", market_saved_owned)
			state.set("mech", market_saved_mech)
			state.call("recalculate_mech_stats")
		market_probe.queue_free()
		await process_frame
	state.set("approved_generated_content", market_saved_approved)
	state.set("commissioned_products", market_saved_commissioned)
	state.set("morrow_history", market_saved_morrow_history)
	state.set("morrow_rapport", market_saved_morrow_rapport)
	state.set("morrow_arc_stage", market_saved_morrow_arc_stage)
	state.call("save_profile")
	if not market_picker_valid or not market_commission_valid or not market_credits_valid or not market_commission_failure_rejected or not market_commission_failure_rollback or not market_all_categories_commissioned or not market_all_categories_purchased or not market_all_category_effects_valid:
		push_error("LOGIC_SMOKE_FAIL // Manufacturer Network five-category commissioning/purchase/effects // candidate=%s picker=%s commissioned=%s action=%s credits=%s occupied=%s approved=%d id=%s failure=%s/%s all_categories=%s/%s/%s" % [str(market_candidate_validation), str(market_picker_valid), str(market_commission_valid), str(market_commission_action), str(market_credits_valid), str(market_arms_part_occupied), market_approved_count, market_test_concept_id, str(market_commission_failure_rejected), str(market_commission_failure_rollback), str(market_all_categories_commissioned), str(market_all_categories_purchased), str(market_all_category_effects_valid)])
		quit(1)
		return
	var course_cells := {Vector2i(0,9):0,Vector2i(1,9):0,Vector2i(10,8):1,Vector2i(12,8):2,Vector2i(25,8):3}
	var course_validation: Dictionary = state.call("custom_course_validate", course_cells)
	var all_boost_conditions := {"require_all_boosts":true}
	var all_boost_validation: Dictionary = state.call("custom_course_validate", course_cells, all_boost_conditions)
	var combined_course_conditions := {"require_all_boosts":true,"require_no_hazard_resets":true,"time_limit_seconds":60}
	var combined_course_validation: Dictionary = state.call("custom_course_validate", course_cells, combined_course_conditions)
	var unsupported_course_conditions_rejected := not bool((state.call("custom_course_validate", course_cells, {"unknown":true}) as Dictionary).get("valid", false))
	var malformed_course_conditions_rejected := not bool((state.call("custom_course_validate", course_cells, {"require_all_boosts":1}) as Dictionary).get("valid", false))
	var unsupported_course_save_rejected := not bool(state.call("save_custom_course", "Unsupported Conditions", course_cells, {"unknown":true}))
	var unsupported_course_export_rejected := str(state.call("export_custom_course_code", "Unsupported Conditions", course_cells, {"unknown":true})).is_empty()
	var no_boost_objective_rejected := not bool(state.call("custom_course_validate", {Vector2i(1,9):0,Vector2i(25,8):3}, all_boost_conditions).get("valid", false))
	var missing_goal_rejected := not bool(state.call("custom_course_validate", {Vector2i(0,9):0,Vector2i(1,9):0}).get("valid", false))
	var missing_start_platform_rejected := not bool(state.call("custom_course_validate", {Vector2i(0,9):0,Vector2i(25,8):3}).get("valid", false))
	var out_of_bounds_rejected := not bool(state.call("custom_course_validate", {Vector2i(0,9):0,Vector2i(1,9):0,Vector2i(28,8):3}).get("valid", false))
	var invalid_tile_rejected := not bool(state.call("custom_course_validate", {Vector2i(0,9):0,Vector2i(1,9):0,Vector2i(25,8):1.5,Vector2i(26,8):3}).get("valid", false))
	var corrupt_course_data_rejected := (state.call("_sanitize_saved_custom_courses", {"broken":{"name":"Broken Course","cells":[{"x":99,"y":99,"tile":3}]}}) as Dictionary).is_empty()
	var custom_course_saved := bool(state.call("save_custom_course", "Smoke Test Course", course_cells, all_boost_conditions))
	state.call("save_profile")
	state.call("load_profile")
	var custom_course_loaded: Dictionary = state.call("load_custom_course", "smoke_test_course")
	var course_roundtrip_valid := custom_course_saved and str(custom_course_loaded.get("name", "")) == "Smoke Test Course" and (custom_course_loaded.get("cells", {}) as Dictionary).size() == course_cells.size() and bool(custom_course_loaded.get("conditions", {}).get("require_all_boosts", false))
	var course_share_code := str(state.call("export_custom_course_code", "Smoke Test Course", course_cells, all_boost_conditions))
	var imported_course: Dictionary = state.call("import_custom_course_code", course_share_code)
	var course_share_roundtrip := course_share_code.begins_with("MJCF2:") and bool(imported_course.get("valid", false)) and str(imported_course.get("name", "")) == "Smoke Test Course" and (imported_course.get("cells", {}) as Dictionary) == course_cells and bool(imported_course.get("conditions", {}).get("require_all_boosts", false))
	var legacy_course_payload := {"format":"MECH_JOCKEYS_COURSE","version":1,"name":"Legacy Course","cells":course_validation["cells"]}
	var legacy_course_code := "MJCF1:" + Marshalls.raw_to_base64(JSON.stringify(legacy_course_payload).to_utf8_buffer())
	var legacy_course_compatibility: Dictionary = state.call("import_custom_course_code", legacy_course_code)
	var legacy_course_compatibility_valid := bool(legacy_course_compatibility.get("valid", false)) and not bool(legacy_course_compatibility.get("conditions", {}).get("require_all_boosts", false))
	var unsupported_objective_payload := {"format":"MECH_JOCKEYS_COURSE","version":2,"name":"Bad Objective","cells":course_validation["cells"],"conditions":{"unknown":true}}
	var unsupported_objective_code := "MJCF2:" + Marshalls.raw_to_base64(JSON.stringify(unsupported_objective_payload).to_utf8_buffer())
	var unsupported_objective_rejected := not bool((state.call("import_custom_course_code", unsupported_objective_code) as Dictionary).get("valid", false))
	var malformed_course_code_rejected := not bool((state.call("import_custom_course_code", "MJCF1:not-valid-base64!") as Dictionary).get("valid", false))
	var unsupported_course_payload := {"format":"MECH_JOCKEYS_COURSE","version":2,"name":"Smoke Test Course","cells":[{"x":0,"y":9,"tile":0},{"x":25,"y":8,"tile":3}]}
	var unsupported_course_code := "MJCF1:" + Marshalls.raw_to_base64(JSON.stringify(unsupported_course_payload).to_utf8_buffer())
	var unsupported_course_version_rejected := not bool((state.call("import_custom_course_code", unsupported_course_code) as Dictionary).get("valid", false))
	var duplicate_course_payload := {"format":"MECH_JOCKEYS_COURSE","version":1,"name":"Duplicate Course","cells":[{"x":0,"y":9,"tile":0},{"x":0,"y":9,"tile":0},{"x":25,"y":8,"tile":3}]}
	var duplicate_course_code := "MJCF1:" + Marshalls.raw_to_base64(JSON.stringify(duplicate_course_payload).to_utf8_buffer())
	var duplicate_course_cells_rejected := not bool((state.call("import_custom_course_code", duplicate_course_code) as Dictionary).get("valid", false))
	var extra_course_field_payload := {"format":"MECH_JOCKEYS_COURSE","version":1,"name":"Extra Field Course","cells":[{"x":0,"y":9,"tile":0},{"x":25,"y":8,"tile":3}],"author":"untrusted"}
	var extra_course_field_code := "MJCF1:" + Marshalls.raw_to_base64(JSON.stringify(extra_course_field_payload).to_utf8_buffer())
	var extra_course_field_rejected := not bool((state.call("import_custom_course_code", extra_course_field_code) as Dictionary).get("valid", false))

	var custom_course_deleted := bool(state.call("delete_custom_course", "smoke_test_course"))
	var course_physics_a := load("res://course_builder.tscn").instantiate() as Node2D
	var course_physics_b := load("res://course_builder.tscn").instantiate() as Node2D
	get_root().add_child(course_physics_a)
	get_root().add_child(course_physics_b)
	await process_frame
	course_physics_a.set("touch_left", true)
	course_physics_a.set("touch_right", true)
	course_physics_a.set("touch_jump", true)
	course_physics_a.set("physics_accumulator", 0.04)
	course_physics_a.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var course_touch_focus_release := not bool(course_physics_a.get("touch_left")) and not bool(course_physics_a.get("touch_right")) and not bool(course_physics_a.get("touch_jump")) and is_zero_approx(float(course_physics_a.get("physics_accumulator")))
	for physics_probe in [course_physics_a, course_physics_b]:
		physics_probe.set("cells", {})
		physics_probe.set("playing", true)
		physics_probe.set("runner_x", 200.0)
		physics_probe.set("runner_y", 300.0)
		physics_probe.set("runner_v", Vector2(100.0, 20.0))
	course_physics_a.call("_process", 0.05)
	course_physics_b.call("_process", 0.025)
	course_physics_b.call("_process", 0.025)
	var course_frame_independent := absf(float(course_physics_a.get("runner_x")) - float(course_physics_b.get("runner_x"))) < 0.001 and absf(float(course_physics_a.get("runner_y")) - float(course_physics_b.get("runner_y"))) < 0.001 and (course_physics_a.get("runner_v") as Vector2).distance_to(course_physics_b.get("runner_v")) < 0.001
	course_physics_a.set("playing", false)
	course_physics_a.set("cells", {Vector2i(2, 8):2,Vector2i(25, 8):3})
	var course_test_origin := Vector2(80.0, 230.0)
	var course_test_cell := 40.0
	course_physics_a.set("runner_x", course_test_origin.x + course_test_cell * 2.5)
	course_physics_a.set("runner_y", course_test_origin.y + course_test_cell * 8.5)
	course_physics_a.set("runner_v", Vector2.ZERO)
	course_physics_a.call("_resolve_runner")
	var boost_first_contact := float((course_physics_a.get("runner_v") as Vector2).y) < -700.0
	course_physics_a.set("runner_v", Vector2.ZERO)
	course_physics_a.call("_resolve_runner")
	var boost_does_not_repeat_while_contacting := is_zero_approx((course_physics_a.get("runner_v") as Vector2).y)
	course_physics_a.set("runner_x", course_test_origin.x + course_test_cell * 5.5)
	course_physics_a.call("_resolve_runner")
	course_physics_a.set("runner_x", course_test_origin.x + course_test_cell * 2.5)
	course_physics_a.call("_resolve_runner")
	var boost_retriggers_on_reentry := float((course_physics_a.get("runner_v") as Vector2).y) < -700.0 and (course_physics_a.get("activated_boosts") as Dictionary).size() == 1
	course_physics_a.queue_free()
	course_physics_b.queue_free()
	var course_physics_valid := course_touch_focus_release and course_frame_independent and boost_first_contact and boost_does_not_repeat_while_contacting and boost_retriggers_on_reentry
	var original_courses_for_failure: Dictionary = state.get("custom_courses").duplicate(true)
	var original_profile_save_path := str(state.get("profile_save_path"))
	state.set("profile_save_path", "user://mj_missing_save_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var failed_course_save_rejected := not bool(state.call("save_custom_course", "Rollback Save Course", course_cells, {}))
	var failed_course_save_rolled_back := (state.get("custom_courses") as Dictionary) == original_courses_for_failure
	var delete_failure_fixture: Dictionary = original_courses_for_failure.duplicate(true)
	delete_failure_fixture["rollback_delete_course"] = {"name":"Rollback Delete Course","cells":[],"conditions":{},"platforms":1,"hazards":0,"boosts":0}
	state.set("custom_courses", delete_failure_fixture.duplicate(true))
	var failed_course_delete_rejected := not bool(state.call("delete_custom_course", "rollback_delete_course"))
	var failed_course_delete_rolled_back := (state.get("custom_courses") as Dictionary) == delete_failure_fixture
	state.set("custom_courses", original_courses_for_failure)
	state.set("profile_save_path", original_profile_save_path)
	var course_builder_probe: Node2D = load("res://course_builder.gd").new() as Node2D
	get_root().add_child(course_builder_probe)
	await process_frame
	course_builder_probe.set("cells", course_cells.duplicate(true))
	var course_objective_picker := course_builder_probe.get("objective_mode_select") as OptionButton
	course_objective_picker.select(7)
	course_builder_probe.call("_toggle_play")
	course_builder_probe.call("_set_focus_paused", true)
	course_builder_probe.call("_process", 5.0)
	var course_focus_pause_valid := bool(course_builder_probe.get("playing")) and bool(course_builder_probe.get("focus_paused")) and is_zero_approx(float(course_builder_probe.get("playtest_elapsed")))
	course_builder_probe.call("_set_focus_paused", false)
	course_builder_probe.call("_process", 5.0)
	var course_focus_resume_valid := not bool(course_builder_probe.get("focus_paused")) and float(course_builder_probe.get("playtest_elapsed")) <= 0.1001 and float(course_builder_probe.get("playtest_elapsed")) > 0.0
	course_builder_probe.queue_free()
	await process_frame
	var course_forge_valid := course_physics_valid and bool(course_validation.get("valid", false)) and int(course_validation.get("platforms", 0)) == 2 and int(course_validation.get("hazards", 0)) == 1 and int(course_validation.get("boosts", 0)) == 1 and missing_goal_rejected and missing_start_platform_rejected and out_of_bounds_rejected and invalid_tile_rejected and corrupt_course_data_rejected and course_roundtrip_valid and course_share_roundtrip and bool(all_boost_validation.get("valid", false)) and bool(combined_course_validation.get("valid", false)) and unsupported_course_conditions_rejected and malformed_course_conditions_rejected and unsupported_course_save_rejected and unsupported_course_export_rejected and no_boost_objective_rejected and legacy_course_compatibility_valid and unsupported_objective_rejected and malformed_course_code_rejected and unsupported_course_version_rejected and duplicate_course_cells_rejected and extra_course_field_rejected and custom_course_deleted and failed_course_save_rejected and failed_course_save_rolled_back and failed_course_delete_rejected and failed_course_delete_rolled_back and course_focus_pause_valid and course_focus_resume_valid
	if not course_forge_valid:
		push_error("LOGIC_SMOKE_FAIL // Course Forge validation, persistence and physics // physics=%s valid=%s all_boost=%s combined=%s no_boost_rejected=%s missing_goal=%s missing_spawn=%s bounds=%s tile=%s corrupt=%s saved=%s roundtrip=%s share=%s legacy=%s unknown_objective=%s malformed=%s version=%s duplicate=%s extra=%s deleted=%s failed_save=%s save_rollback=%s failed_delete=%s delete_rollback=%s focus_pause=%s focus_resume=%s" % [str(course_physics_valid), str(course_validation), str(all_boost_validation), str(combined_course_validation), str(no_boost_objective_rejected), str(missing_goal_rejected), str(missing_start_platform_rejected), str(out_of_bounds_rejected), str(invalid_tile_rejected), str(corrupt_course_data_rejected), str(custom_course_saved), str(course_roundtrip_valid), str(course_share_roundtrip), str(legacy_course_compatibility_valid), str(unsupported_objective_rejected), str(malformed_course_code_rejected), str(unsupported_course_version_rejected), str(duplicate_course_cells_rejected), str(extra_course_field_rejected), str(custom_course_deleted), str(failed_course_save_rejected), str(failed_course_save_rolled_back), str(failed_course_delete_rejected), str(failed_course_delete_rolled_back), str(course_focus_pause_valid), str(course_focus_resume_valid)])
		quit(1)
		return
	var goliath_before_module_rollback: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
	var credits_before_module_rollback := int(state.get("credits"))
	var jockey_before_module_rollback: Dictionary = (state.get("jockey") as Dictionary).duplicate(true)
	var unlocks_before_module_rollback: Array = (state.get("jockey_skill_unlocks") as Array).duplicate(true)
	var module_rollback_path := str(state.get("profile_save_path"))
	var module_test_name := ""
	var module_test_cost := 0
	for candidate_module in ["Auxiliary Deck", "Industrial Wing", "Command Annex", "Hangar Extension", "Sensor Spine", "Cargo Cradle", "Armored Bastion", "Relay Gallery"]:
		var candidate_spec: Dictionary = state.call("goliath_module_spec", candidate_module)
		if not (goliath_before_module_rollback.get("modules", []) as Array).has(candidate_module) and state.call("goliath_installation_capacity") + int(candidate_spec.get("slots", 1)) <= 10:
			module_test_name = candidate_module
			module_test_cost = int(candidate_spec.get("cost", 0))
			break
	var failed_module_install_rejected := true
	var failed_module_install_rolled_back := true
	var module_install_for_remove := true
	var failed_module_remove_rejected := true
	var failed_module_remove_rolled_back := true
	if not module_test_name.is_empty():
		state.set("credits", maxi(5000, credits_before_module_rollback))
		state.set("profile_save_path", "user://mj_missing_module_install_directory_%d/profile.cfg" % Time.get_ticks_usec())
		failed_module_install_rejected = not bool(state.call("install_goliath_module", module_test_name, module_test_cost))
		failed_module_install_rolled_back = (state.get("goliath") as Dictionary) == goliath_before_module_rollback and (state.get("jockey") as Dictionary) == jockey_before_module_rollback and (state.get("jockey_skill_unlocks") as Array) == unlocks_before_module_rollback and int(state.get("credits")) == 5000
		state.set("profile_save_path", module_rollback_path)
		module_install_for_remove = bool(state.call("install_goliath_module", module_test_name, module_test_cost))
		var installed_module_snapshot: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
		var installed_module_credits := int(state.get("credits"))
		state.set("profile_save_path", "user://mj_missing_module_remove_directory_%d/profile.cfg" % Time.get_ticks_usec())
		failed_module_remove_rejected = not bool(state.call("remove_goliath_module", module_test_name))
		failed_module_remove_rolled_back = (state.get("goliath") as Dictionary) == installed_module_snapshot and int(state.get("credits")) == installed_module_credits
	state.set("profile_save_path", module_rollback_path)
	state.set("goliath", goliath_before_module_rollback)
	state.set("credits", credits_before_module_rollback)
	state.set("jockey", jockey_before_module_rollback)
	state.set("jockey_skill_unlocks", unlocks_before_module_rollback)
	state.call("save_profile")
	var goliath_module_transaction_valid := failed_module_install_rejected and failed_module_install_rolled_back and module_install_for_remove and failed_module_remove_rejected and failed_module_remove_rolled_back
	if not goliath_module_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Goliath module persistence rollback module=%s install=%s install_rollback=%s install_fixture=%s remove=%s remove_rollback=%s" % [module_test_name, str(failed_module_install_rejected), str(failed_module_install_rolled_back), str(module_install_for_remove), str(failed_module_remove_rejected), str(failed_module_remove_rolled_back)])
		quit(1)
		return
	var goliath_before_installation_rollback: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
	var credits_before_installation_rollback := int(state.get("credits"))
	var history_before_installation_rollback: Array = (state.get("morrow_history") as Array).duplicate(true)
	var rapport_before_installation_rollback := int(state.get("morrow_rapport"))
	var arc_before_installation_rollback := int(state.get("morrow_arc_stage"))
	var installation_rollback_path := str(state.get("profile_save_path"))
	var installation_test_name := ""
	var installation_test_cost := 0
	for candidate_installation in ["Shield Projector", "Command Uplink", "Salvage Processor", "Bulkhead Grid", "Automated Sentry", "Signal Scrambler"]:
		if not (goliath_before_installation_rollback.get("installed", []) as Array).has(candidate_installation) and bool(state.call("can_install_goliath_system", candidate_installation)):
			installation_test_name = candidate_installation
			installation_test_cost = int({"Shield Projector":180,"Command Uplink":220,"Salvage Processor":200,"Bulkhead Grid":220,"Automated Sentry":280,"Signal Scrambler":240}[candidate_installation])
			break
	var installation_price_guard_valid := true
	var failed_installation_build_rejected := true
	var failed_installation_build_rolled_back := true
	var installation_build_fixture := true
	var failed_installation_dismantle_rejected := true
	var failed_installation_dismantle_rolled_back := true
	if not installation_test_name.is_empty():
		state.set("credits", maxi(5000, credits_before_installation_rollback))
		installation_price_guard_valid = not bool(state.call("build_goliath_installation", installation_test_name, 0))
		if bool(state.call("can_install_goliath_system", installation_test_name)):
			state.set("profile_save_path", "user://mj_missing_installation_build_directory_%d/profile.cfg" % Time.get_ticks_usec())
			failed_installation_build_rejected = not bool(state.call("build_goliath_installation", installation_test_name, installation_test_cost))
			failed_installation_build_rolled_back = (state.get("goliath") as Dictionary) == goliath_before_installation_rollback and int(state.get("credits")) == 5000 and (state.get("morrow_history") as Array) == history_before_installation_rollback and int(state.get("morrow_rapport")) == rapport_before_installation_rollback and int(state.get("morrow_arc_stage")) == arc_before_installation_rollback
			state.set("profile_save_path", installation_rollback_path)
			installation_build_fixture = bool(state.call("build_goliath_installation", installation_test_name, installation_test_cost))
			var built_installation_snapshot: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
			var built_installation_credits := int(state.get("credits"))
			var built_installation_history: Array = (state.get("morrow_history") as Array).duplicate(true)
			var built_installation_rapport := int(state.get("morrow_rapport"))
			var built_installation_arc := int(state.get("morrow_arc_stage"))
			state.set("profile_save_path", "user://mj_missing_installation_remove_directory_%d/profile.cfg" % Time.get_ticks_usec())
			failed_installation_dismantle_rejected = not bool(state.call("dismantle_goliath_installation", installation_test_name))
			failed_installation_dismantle_rolled_back = (state.get("goliath") as Dictionary) == built_installation_snapshot and int(state.get("credits")) == built_installation_credits and (state.get("morrow_history") as Array) == built_installation_history and int(state.get("morrow_rapport")) == built_installation_rapport and int(state.get("morrow_arc_stage")) == built_installation_arc
	state.set("profile_save_path", installation_rollback_path)
	state.set("goliath", goliath_before_installation_rollback)
	state.set("credits", credits_before_installation_rollback)
	state.set("morrow_history", history_before_installation_rollback)
	state.set("morrow_rapport", rapport_before_installation_rollback)
	state.set("morrow_arc_stage", arc_before_installation_rollback)
	state.call("save_profile")
	var goliath_installation_transaction_valid := installation_price_guard_valid and failed_installation_build_rejected and failed_installation_build_rolled_back and installation_build_fixture and failed_installation_dismantle_rejected and failed_installation_dismantle_rolled_back
	if not goliath_installation_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Goliath installation transaction name=%s price=%s build=%s rollback=%s fixture=%s dismantle=%s rollback=%s" % [installation_test_name, str(installation_price_guard_valid), str(failed_installation_build_rejected), str(failed_installation_build_rolled_back), str(installation_build_fixture), str(failed_installation_dismantle_rejected), str(failed_installation_dismantle_rolled_back)])
		quit(1)
		return
	var goliath_before_placement_rollback: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
	var credits_before_placement_rollback := int(state.get("credits"))
	var placement_rollback_path := str(state.get("profile_save_path"))
	state.set("profile_save_path", "user://mj_missing_placement_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var failed_placement_rejected := not bool(state.call("set_goliath_placement_2d", "ROLLBACK TEST OBJECT", Vector2(1440.0, 360.0)))
	var failed_placement_rolled_back := (state.get("goliath") as Dictionary) == goliath_before_placement_rollback
	var invalid_placement_rejected := not bool(state.call("set_goliath_placement_2d", "ROLLBACK TEST OBJECT", Vector2(INF, 360.0)))
	var failed_legacy_placement_rejected := not bool(state.call("set_goliath_placement", "DEPLOYMENT CONSOLE", 1440.0))
	var failed_legacy_placement_rolled_back := (state.get("goliath") as Dictionary) == goliath_before_placement_rollback
	var repair_fixture_name := ""
	for installed_system in goliath_before_placement_rollback.get("installed", []):
		repair_fixture_name = str(installed_system)
		break
	var failed_installation_repair_rejected := true
	var failed_installation_repair_rolled_back := true
	if not repair_fixture_name.is_empty():
		var damaged_repair_fixture: Dictionary = goliath_before_placement_rollback.duplicate(true)
		var damaged_integrity: Dictionary = damaged_repair_fixture.get("installation_integrity", {}).duplicate(true)
		damaged_integrity[repair_fixture_name] = 50
		damaged_repair_fixture["installation_integrity"] = damaged_integrity
		var expected_damaged_repair_fixture: Dictionary = damaged_repair_fixture.duplicate(true)
		state.set("goliath", damaged_repair_fixture)
		state.set("credits", maxi(5000, credits_before_placement_rollback))
		var repair_credits_before := int(state.get("credits"))
		state.set("profile_save_path", "user://mj_missing_installation_repair_directory_%d/profile.cfg" % Time.get_ticks_usec())
		failed_installation_repair_rejected = int(state.call("repair_goliath_installation", repair_fixture_name)) == 0
		failed_installation_repair_rolled_back = (state.get("goliath") as Dictionary) == expected_damaged_repair_fixture and int(state.get("credits")) == repair_credits_before
	state.set("profile_save_path", placement_rollback_path)
	state.set("goliath", goliath_before_placement_rollback)
	state.set("credits", credits_before_placement_rollback)
	state.call("save_profile")
	var goliath_placement_transaction_valid := failed_placement_rejected and failed_placement_rolled_back and invalid_placement_rejected and failed_legacy_placement_rejected and failed_legacy_placement_rolled_back and failed_installation_repair_rejected and failed_installation_repair_rolled_back
	if not goliath_placement_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Goliath placement/repair rollback placement=%s rollback=%s invalid=%s legacy=%s legacy_rollback=%s repair=%s repair_rollback=%s" % [str(failed_placement_rejected), str(failed_placement_rolled_back), str(invalid_placement_rejected), str(failed_legacy_placement_rejected), str(failed_legacy_placement_rolled_back), str(failed_installation_repair_rejected), str(failed_installation_repair_rolled_back)])
		quit(1)
		return
	var original_hull_integrity := int(state.get("goliath_integrity"))
	var original_pilot_integrity := int(state.get("pilot_integrity"))
	var original_repair_credits := int(state.get("credits"))
	var original_repair_history: Array = (state.get("morrow_history") as Array).duplicate(true)
	var original_repair_rapport := int(state.get("morrow_rapport"))
	var original_repair_arc := int(state.get("morrow_arc_stage"))
	var repair_failure_path := str(state.get("profile_save_path"))
	state.set("credits", maxi(5000, original_repair_credits))
	state.set("goliath_integrity", 50)
	state.set("pilot_integrity", 50)
	state.set("profile_save_path", "user://mj_missing_hull_repair_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var failed_hull_repair_rejected := int(state.call("repair_goliath_hull")) == 0
	var failed_hull_repair_rolled_back := int(state.get("goliath_integrity")) == 50 and int(state.get("credits")) == 5000 and (state.get("morrow_history") as Array) == original_repair_history and int(state.get("morrow_rapport")) == original_repair_rapport and int(state.get("morrow_arc_stage")) == original_repair_arc
	var failed_pilot_repair_rejected := int(state.call("repair_pilot_mech")) == 0
	var failed_pilot_repair_rolled_back := int(state.get("pilot_integrity")) == 50 and int(state.get("credits")) == 5000 and (state.get("morrow_history") as Array) == original_repair_history and int(state.get("morrow_rapport")) == original_repair_rapport and int(state.get("morrow_arc_stage")) == original_repair_arc
	state.set("profile_save_path", repair_failure_path)
	state.set("goliath_integrity", original_hull_integrity)
	state.set("pilot_integrity", original_pilot_integrity)
	state.set("credits", original_repair_credits)
	state.set("morrow_history", original_repair_history)
	state.set("morrow_rapport", original_repair_rapport)
	state.set("morrow_arc_stage", original_repair_arc)
	state.call("save_profile")
	var repair_transaction_valid := failed_hull_repair_rejected and failed_hull_repair_rolled_back and failed_pilot_repair_rejected and failed_pilot_repair_rolled_back
	if not repair_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Hull/Pilot repair persistence rollback hull=%s/%s pilot=%s/%s" % [str(failed_hull_repair_rejected), str(failed_hull_repair_rolled_back), str(failed_pilot_repair_rejected), str(failed_pilot_repair_rolled_back)])
		quit(1)
		return
	var upgrade_test_stat := ""
	for candidate_stat in ["vision", "fabrication", "resource_intake"]:
		if int(state.call("goliath_level", candidate_stat)) < 5:
			upgrade_test_stat = candidate_stat
			break
	var upgrade_price_guard_valid := true
	var failed_upgrade_rejected := true
	var failed_upgrade_rolled_back := true
	if not upgrade_test_stat.is_empty():
		var upgrade_level := int(state.call("goliath_level", upgrade_test_stat))
		var upgrade_base_cost := int({"vision":100,"fabrication":120,"resource_intake":140}[upgrade_test_stat])
		var upgrade_cost := upgrade_level * upgrade_base_cost
		var upgrade_goliath_before: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
		var upgrade_credits_before := int(state.get("credits"))
		var upgrade_path_before := str(state.get("profile_save_path"))
		upgrade_price_guard_valid = not bool(state.call("upgrade_goliath_stat", upgrade_test_stat, 0)) and (state.get("goliath") as Dictionary) == upgrade_goliath_before and int(state.get("credits")) == upgrade_credits_before
		state.set("credits", maxi(5000, upgrade_credits_before))
		state.set("profile_save_path", "user://mj_missing_goliath_upgrade_directory_%d/profile.cfg" % Time.get_ticks_usec())
		failed_upgrade_rejected = not bool(state.call("upgrade_goliath_stat", upgrade_test_stat, upgrade_cost))
		failed_upgrade_rolled_back = (state.get("goliath") as Dictionary) == upgrade_goliath_before and int(state.get("credits")) == 5000
		state.set("profile_save_path", upgrade_path_before)
		state.set("goliath", upgrade_goliath_before)
		state.set("credits", upgrade_credits_before)
		state.call("save_profile")
	var goliath_upgrade_transaction_valid := upgrade_price_guard_valid and failed_upgrade_rejected and failed_upgrade_rolled_back
	if not goliath_upgrade_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Goliath upgrade price/persistence stat=%s price=%s failure=%s rollback=%s" % [upgrade_test_stat, str(upgrade_price_guard_valid), str(failed_upgrade_rejected), str(failed_upgrade_rolled_back)])
		quit(1)
		return
	var valid_lan_beacon := {"game":"MECH_JOCKEYS_BOUNTY","protocol":1,"port":24590,"host":"Test Host"}
	var parsed_lan_beacon: Dictionary = network_session.call("_parse_lan_beacon", JSON.stringify(valid_lan_beacon), "192.168.1.50")
	var invalid_lan_beacon := valid_lan_beacon.duplicate(true)
	invalid_lan_beacon["protocol"] = 99
	var invalid_lan_beacon_rejected := (network_session.call("_parse_lan_beacon", JSON.stringify(invalid_lan_beacon), "192.168.1.51") as Dictionary).is_empty()
	var invalid_lan_port := valid_lan_beacon.duplicate(true)
	invalid_lan_port["port"] = 70000
	var invalid_lan_port_rejected := (network_session.call("_parse_lan_beacon", JSON.stringify(invalid_lan_port), "192.168.1.52") as Dictionary).is_empty()
	var lan_beacon_valid := str(parsed_lan_beacon.get("address", "")) == "192.168.1.50" and int(parsed_lan_beacon.get("port", 0)) == 24590 and not parsed_lan_beacon.is_empty() and invalid_lan_beacon_rejected and invalid_lan_port_rejected
	var local_ipv4_addresses: PackedStringArray = network_session.call("get_local_ipv4_addresses")
	var local_ipv4_list_valid := true
	for local_address in local_ipv4_addresses:
		local_ipv4_list_valid = local_ipv4_list_valid and bool(network_session.call("_is_valid_ipv4_address", str(local_address))) and not str(local_address).begins_with("127.") and not str(local_address).begins_with("169.254.")
	var relay_probe_session := "12345678-1234-4234-8234-123456789abc"
	var relay_probe_token := "a".repeat(64)
	var relay_probe_key := "b".repeat(64)
	var relay_host_bridge_started := bool(network_session.call("_start_relay_bridge", "host", 24590, "127.0.0.1", 24591, relay_probe_session, relay_probe_token, relay_probe_key))
	var relay_host_bridge_valid := relay_host_bridge_started and network_session.get("relay_bridge_socket") != null and (network_session.get("relay_bridge_socket") as PacketPeerUDP).is_bound() and str(network_session.get("relay_bridge_role")) == "host"
	network_session.call("_stop_relay_bridge")
	var relay_client_bridge_started := bool(network_session.call("_start_relay_bridge", "client", 0, "127.0.0.1", 24591, relay_probe_session, relay_probe_token, relay_probe_key))
	var relay_client_bridge_valid := relay_client_bridge_started and network_session.get("relay_bridge_socket") != null and (network_session.get("relay_bridge_socket") as PacketPeerUDP).is_bound() and str(network_session.get("relay_bridge_role")) == "client"
	var relay_plain_packet := PackedByteArray([0, 1, 2, 3, 255])
	var relay_encrypted_packet: PackedByteArray = network_session.call("_encrypt_relay_datagram", relay_plain_packet)
	network_session.set("relay_bridge_role", "host")
	var relay_decrypted_packet: PackedByteArray = network_session.call("_decrypt_relay_datagram", relay_encrypted_packet)
	var relay_tampered_packet := relay_encrypted_packet.duplicate()
	if not relay_tampered_packet.is_empty():
		relay_tampered_packet[relay_tampered_packet.size() - 1] = int(relay_tampered_packet[relay_tampered_packet.size() - 1]) ^ 1
	var relay_tamper_rejected := (network_session.call("_decrypt_relay_datagram", relay_tampered_packet) as PackedByteArray).is_empty()
	var relay_replay_rejected := (network_session.call("_decrypt_relay_datagram", relay_encrypted_packet) as PackedByteArray).is_empty()
	var relay_crypto_valid := relay_client_bridge_started and relay_encrypted_packet.size() > relay_plain_packet.size() and relay_decrypted_packet == relay_plain_packet and relay_tamper_rejected and relay_replay_rejected
	network_session.set("relay_bridge_role", "client")
	network_session.call("_stop_relay_bridge")
	var discovered_host_upserted := bool(network_session.call("_upsert_discovered_host", {"address":"192.168.1.50","port":24590,"host":"Test Host"}))
	var discovered_host_updated := bool(network_session.call("_upsert_discovered_host", {"address":"192.168.1.50","port":24591,"host":"Test Host 2"}))
	var discovered_hosts: Array = network_session.call("get_discovered_hosts")
	var discovered_host_update_valid := discovered_host_upserted and discovered_host_updated and discovered_hosts.size() == 1 and int(discovered_hosts[0].get("port", 0)) == 24591 and str(discovered_hosts[0].get("host", "")) == "Test Host 2"
	network_session.call("stop_lan_discovery")
	network_session.set("peer_ping_timestamps", {})
	var ping_first_allowed := bool(network_session.call("_ping_request_allowed", 77, 1000))
	var ping_burst_rejected := not bool(network_session.call("_ping_request_allowed", 77, 1100))
	var ping_after_interval_allowed := bool(network_session.call("_ping_request_allowed", 77, 1200))
	var ping_invalid_peer_rejected := not bool(network_session.call("_ping_request_allowed", 0, 2500))
	var network_rate_limit_valid := ping_first_allowed and ping_burst_rejected and ping_after_interval_allowed and ping_invalid_peer_rejected and relay_host_bridge_valid and relay_client_bridge_valid and relay_crypto_valid
	var prediction_probe: Node2D = load("res://arena.gd").new() as Node2D
	get_root().add_child(prediction_probe)
	await process_frame
	prediction_probe.set("network_client_mode", true)
	prediction_probe.set("remote_loadout", {"moves":state.call("get_full_mech_moves"),"pogo":state.call("get_mech_pogo_moves"),"stats":state.get("mech").duplicate(true)})
	var prediction_fighters: Array = prediction_probe.get("fighters")
	prediction_fighters[1] = prediction_probe.call("_make_fighter", 1, Vector2(750.0, 390.0), Color("#ff705f"), "P2")
	var clean_prediction_fighter: Dictionary = prediction_fighters[1]
	clean_prediction_fighter["grounded"] = true
	clean_prediction_fighter["invuln"] = 0.0
	prediction_fighters[1] = clean_prediction_fighter
	prediction_probe.set("fighters", prediction_fighters)
	var pending_prediction_inputs: Array = [
		{"sequence":4,"packet":{"axis":1.0},"delta":1.0/60.0},
		{"sequence":5,"packet":{"axis":1.0},"delta":1.0/60.0},
		{"sequence":6,"packet":{"axis":-1.0},"delta":1.0/60.0}
	]
	var pending_after_ack: Array = prediction_probe.call("_prediction_buffer_pending_after_ack", pending_prediction_inputs, 4)
	var prediction_buffer_ack_valid := pending_after_ack.size() == 2 and int(pending_after_ack[0].get("sequence", 0)) == 5 and int(pending_after_ack[1].get("sequence", 0)) == 6
	var leg_move_profile: Dictionary = state.call("move_data", "Reverse Heel")
	var arm_move_profile: Dictionary = state.call("move_data", "Driving Palm")
	var leg_profile_valid := str(leg_move_profile.get("strike_part", "")) == "LEG" and str(arm_move_profile.get("strike_part", "")) == "ARM"
	var strike_probe: Dictionary = prediction_probe.call("_make_fighter", 0, Vector2(500.0, 390.0), Color("#24d5d0"), "STRIKE")
	strike_probe["strike_part"] = "LEG"
	strike_probe["attack"] = 0.4
	strike_probe["attack_elapsed"] = 0.08
	strike_probe["grounded"] = true
	var leg_pose: Dictionary = prediction_probe.call("_fighter_leg_pose", strike_probe, leg_move_profile)
	var leg_hitbox_center: Vector2 = prediction_probe.call("_fighter_attack_hitbox_center", strike_probe, leg_move_profile)
	var arm_hitbox_center: Vector2 = prediction_probe.call("_fighter_attack_hitbox_center", strike_probe, arm_move_profile)
	var part_specific_hitbox_valid := leg_pose.has("front_foot") and leg_hitbox_center.distance_to(arm_hitbox_center) > 10.0
	var articulated_joint_segment_hit := bool(prediction_probe.call("_segment_intersects_attack_box", Vector2(-30.0, 0.0), Vector2(30.0, 0.0), Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, 10.0, 5.0, 0.0))
	var articulated_joint_segment_miss := not bool(prediction_probe.call("_segment_intersects_attack_box", Vector2(-30.0, 14.0), Vector2(30.0, 14.0), Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, 10.0, 5.0, 0.0))
	var articulated_joint_hitbox_valid := articulated_joint_segment_hit and articulated_joint_segment_miss
	var arm_strike_probe: Dictionary = strike_probe.duplicate(true)
	arm_strike_probe["strike_part"] = "ARM"
	var arm_strike_center: Vector2 = prediction_probe.call("_fighter_attack_hitbox_center", arm_strike_probe, arm_move_profile)
	var articulated_body_contact := bool(prediction_probe.call("_fighter_attack_hits_target", arm_strike_probe, arm_move_profile, {"pos":arm_strike_center + Vector2(0.0, 32.0),"crouching":false,"guarding":false}))
	var articulated_body_separation := not bool(prediction_probe.call("_fighter_attack_hits_target", arm_strike_probe, arm_move_profile, {"pos":Vector2(1100.0, 560.0),"crouching":false,"guarding":false}))
	var articulated_target_collision_valid := articulated_body_contact and articulated_body_separation
	var saved_combat_mech: Dictionary = (state.get("mech") as Dictionary).duplicate(true)
	var geometry_combat_mech: Dictionary = saved_combat_mech.duplicate(true)
	geometry_combat_mech["arm_reach"] = 1.16
	geometry_combat_mech["arm_width"] = 1.18
	geometry_combat_mech["leg_stride"] = 1.2
	geometry_combat_mech["leg_stance"] = 1.3
	state.set("mech", geometry_combat_mech)
	var campaign_geometry_probe: Node2D = load("res://campaign.gd").new() as Node2D
	var boarding_geometry_probe: Node2D = load("res://boarding_defense.gd").new() as Node2D
	var campaign_arm_hitbox: Dictionary = campaign_geometry_probe.call("_campaign_move_hitbox", arm_move_profile)
	var campaign_leg_hitbox: Dictionary = campaign_geometry_probe.call("_campaign_move_hitbox", leg_move_profile)
	var boarding_arm_hitbox: Dictionary = boarding_geometry_probe.call("_boarding_move_hitbox", arm_move_profile)
	var boarding_leg_hitbox: Dictionary = boarding_geometry_probe.call("_boarding_move_hitbox", leg_move_profile)
	var arm_geometry_parity := is_equal_approx(float(campaign_arm_hitbox.get("width", 0.0)), float(boarding_arm_hitbox.get("width", 0.0))) and is_equal_approx(float(campaign_arm_hitbox.get("height", 0.0)), float(boarding_arm_hitbox.get("height", 0.0))) and Vector2(campaign_arm_hitbox.get("offset", Vector2.ZERO)).distance_to(Vector2(boarding_arm_hitbox.get("offset", Vector2.ZERO))) <= 0.001
	var leg_geometry_parity := is_equal_approx(float(campaign_leg_hitbox.get("width", 0.0)), float(boarding_leg_hitbox.get("width", 0.0))) and is_equal_approx(float(campaign_leg_hitbox.get("height", 0.0)), float(boarding_leg_hitbox.get("height", 0.0))) and Vector2(campaign_leg_hitbox.get("offset", Vector2.ZERO)).distance_to(Vector2(boarding_leg_hitbox.get("offset", Vector2.ZERO))) <= 0.001
	var equipment_geometry_scales_combat := float(campaign_arm_hitbox.get("reach", 0.0)) > float(arm_move_profile.get("reach", 0.0)) and float(campaign_leg_hitbox.get("reach", 0.0)) > float(leg_move_profile.get("reach", 0.0)) and float(campaign_leg_hitbox.get("height", 0.0)) > float(leg_move_profile.get("hitbox", {}).get("height", 0.0)) and arm_geometry_parity and leg_geometry_parity
	boarding_geometry_probe.set("player_x", 500.0)
	boarding_geometry_probe.set("player_deck", 0)
	boarding_geometry_probe.set("player_facing", 1.0)
	boarding_geometry_probe.set("player_active_hitbox_width", float(boarding_leg_hitbox.get("width", 0.0)))
	boarding_geometry_probe.set("player_active_hitbox_height", float(boarding_leg_hitbox.get("height", 0.0)))
	boarding_geometry_probe.set("player_active_hitbox_offset", float(Vector2(boarding_leg_hitbox.get("offset", Vector2.ZERO)).x))
	boarding_geometry_probe.set("player_active_hitbox_vertical_offset", float(Vector2(boarding_leg_hitbox.get("offset", Vector2.ZERO)).y))
	var boarding_profile_width := float(boarding_geometry_probe.get("player_active_hitbox_width"))
	var boarding_profile_height := float(boarding_geometry_probe.get("player_active_hitbox_height"))
	var boarding_profile_offset := float(boarding_geometry_probe.get("player_active_hitbox_offset"))
	var boarding_contact_x := 500.0 + boarding_profile_offset
	var boarding_enemy_contact := bool(boarding_geometry_probe.call("_boarding_attack_hits_enemy", {"x":boarding_contact_x,"deck":0}))
	var boarding_vertical_miss := not bool(boarding_geometry_probe.call("_boarding_attack_hits_enemy", {"x":boarding_contact_x,"deck":1}))
	var boarding_bulkhead_contact := bool(boarding_geometry_probe.call("_boarding_attack_hits_bulkhead", {"x":boarding_contact_x,"deck":0,"open":false}))
	var boarding_open_bulkhead_ignored := not bool(boarding_geometry_probe.call("_boarding_attack_hits_bulkhead", {"x":boarding_contact_x,"deck":0,"open":true}))
	var boarding_full_footprint_valid := boarding_profile_width > 0.0 and boarding_profile_height > 0.0 and boarding_enemy_contact and boarding_vertical_miss and boarding_bulkhead_contact and boarding_open_bulkhead_ignored
	campaign_geometry_probe.free()
	boarding_geometry_probe.free()
	state.set("mech", saved_combat_mech)
	var predicted_start: Vector2 = prediction_probe.get("fighters")[1].get("pos", Vector2.ZERO)
	prediction_probe.call("_predict_network_client_step", {"axis":1.0,"vertical":0.0,"jump":false,"attack":false,"move_slot":0,"shield":false,"grab":false,"crouch":false,"throw_direction":0}, 1.0/60.0)
	var predicted_end: Vector2 = prediction_probe.get("fighters")[1].get("pos", Vector2.ZERO)
	var prediction_input_count := (prediction_probe.get("network_prediction_inputs") as Array).size()
	var local_prediction_valid := predicted_end.x > predicted_start.x and prediction_input_count == 1 and not (prediction_probe.get("network_predicted_fighter") as Dictionary).is_empty()
	var authoritative_fighters: Array = (prediction_probe.get("fighters") as Array).duplicate(true)
	var authoritative_local: Dictionary = authoritative_fighters[1]
	authoritative_local["pos"] = Vector2(600.0, 390.0)
	authoritative_local["vel"] = Vector2.ZERO
	authoritative_local["grounded"] = true
	authoritative_fighters[1] = authoritative_local
	var replay_input_buffer: Array[Dictionary] = [
		{"sequence":7,"packet":{"axis":1.0,"vertical":0.0,"jump":false,"attack":false,"move_slot":0,"shield":false,"grab":false,"crouch":false,"throw_direction":0},"delta":1.0/60.0},
		{"sequence":8,"packet":{"axis":1.0,"vertical":0.0,"jump":false,"attack":false,"move_slot":0,"shield":false,"grab":false,"crouch":false,"throw_direction":0},"delta":1.0/60.0}
	]
	prediction_probe.set("network_prediction_inputs", replay_input_buffer)
	prediction_probe.call("_reconcile_network_prediction", authoritative_fighters, 6)
	var reconciled_pending: Array = prediction_probe.get("network_prediction_inputs")
	var reconciled_fighter: Dictionary = prediction_probe.get("network_predicted_fighter")
	var reconciled_position: Vector2 = reconciled_fighter.get("pos", Vector2.ZERO)
	var prediction_replay_valid := reconciled_pending.size() == 2 and int(reconciled_pending[0].get("sequence", 0)) == 7 and reconciled_position.x > 600.0
	prediction_probe.queue_free()
	await process_frame
	var valid_ipv4_host := bool(network_session.call("_valid_host_address", "192.168.1.25"))
	var valid_ipv6_host := bool(network_session.call("_valid_host_address", "2001:db8::25"))
	var invalid_ipv6_host := not bool(network_session.call("_valid_host_address", "2001:db8:::25")) and not bool(network_session.call("_valid_host_address", "2001:db8::zz"))
	var valid_hostname := bool(network_session.call("_valid_host_address", "bounty-host.local"))
	var valid_localhost := bool(network_session.call("_valid_host_address", "localhost"))
	var invalid_host_empty := not bool(network_session.call("_valid_host_address", ""))
	var invalid_host_path := not bool(network_session.call("_valid_host_address", "host.example/path"))
	var invalid_host_whitespace := not bool(network_session.call("_valid_host_address", "host name"))
	var valid_port_range := bool(network_session.call("_valid_port", 1)) and bool(network_session.call("_valid_port", 65535))
	var invalid_port_range := not bool(network_session.call("_valid_port", 0)) and not bool(network_session.call("_valid_port", 65536))
	network_session.set("is_online", true)
	network_session.set("is_host", true)
	var invalid_join_preserves_session := not bool(network_session.call("join", "", 0)) and bool(network_session.get("is_online")) and bool(network_session.get("is_host"))
	var invalid_host_preserves_session := not bool(network_session.call("host", 0)) and bool(network_session.get("is_online")) and bool(network_session.get("is_host"))
	network_session.set("is_online", false)
	network_session.set("is_host", false)
	var endpoint_validation_valid := valid_ipv4_host and valid_ipv6_host and invalid_ipv6_host and valid_hostname and valid_localhost and invalid_host_empty and invalid_host_path and invalid_host_whitespace and valid_port_range and invalid_port_range and invalid_join_preserves_session and invalid_host_preserves_session
	var boarding_formation_probe: Node2D = load("res://boarding_defense.gd").new() as Node2D
	var formation_center := float(boarding_formation_probe.call("_squad_formation_offset", 0, 0))
	var formation_left := float(boarding_formation_probe.call("_squad_formation_offset", 0, 1))
	var formation_right := float(boarding_formation_probe.call("_squad_formation_offset", 0, 2))
	var mirrored_formation := float(boarding_formation_probe.call("_squad_formation_offset", 1, 1))
	var boarding_formation_valid := is_zero_approx(formation_center) and is_equal_approx(formation_left, -formation_right) and is_equal_approx(formation_left, -mirrored_formation) and absf(float(boarding_formation_probe.call("_squad_formation_offset", 0, 3))) > absf(formation_left)
	var breach_phase_probe: Node2D = load("res://boarding_defense.gd").new() as Node2D
	var breach_phase_enemies: Array[Dictionary] = [
		{"x":500.0,"deck":0,"target_x":500.0,"target_deck":0,"target_installation":"Command Uplink","squad_id":12},
		{"x":564.0,"deck":0,"target_x":564.0,"target_deck":0,"target_installation":"Command Uplink","squad_id":12}
	]
	breach_phase_probe.set("enemies", breach_phase_enemies)
	var breach_signal_start: Dictionary = breach_phase_probe.call("_advance_squad_breach_phases", 1.0 / 60.0)
	var breach_signal_hold := bool((breach_signal_start.get("12|Command Uplink", {}) as Dictionary).get("coordinated", false)) and not bool((breach_signal_start.get("12|Command Uplink", {}) as Dictionary).get("ready", false))
	var breach_signal_fire: Dictionary = breach_phase_probe.call("_advance_squad_breach_phases", 0.7)
	var breach_synchronized_strike := bool((breach_signal_fire.get("12|Command Uplink", {}) as Dictionary).get("ready", false))
	var breach_signal_cooldown: Dictionary = breach_phase_probe.call("_advance_squad_breach_phases", 0.1)
	var breach_single_strike_window := not bool((breach_signal_cooldown.get("12|Command Uplink", {}) as Dictionary).get("ready", false))
	var boarding_synchronized_breach_valid := breach_signal_hold and breach_synchronized_strike and breach_single_strike_window
	if not lan_beacon_valid or not local_ipv4_list_valid or not discovered_host_update_valid or not network_rate_limit_valid or not endpoint_validation_valid or not prediction_buffer_ack_valid or not local_prediction_valid or not prediction_replay_valid or not leg_profile_valid or not part_specific_hitbox_valid or not articulated_joint_hitbox_valid or not articulated_target_collision_valid or not boarding_formation_valid or not boarding_synchronized_breach_valid:
		push_error("LOGIC_SMOKE_FAIL // LAN=%s HOSTS=%s RATE=%s ENDPOINT=%s ACK=%s PREDICT=%s REPLAY=%s LIMB=%s HITBOX=%s JOINTS=%s TARGET=%s FORMATION=%s BREACH_SYNC=%s" % [lan_beacon_valid, discovered_host_update_valid, network_rate_limit_valid, endpoint_validation_valid, prediction_buffer_ack_valid, local_prediction_valid, prediction_replay_valid, leg_profile_valid, part_specific_hitbox_valid, articulated_joint_hitbox_valid, articulated_target_collision_valid, boarding_formation_valid, boarding_synchronized_breach_valid])
		quit(1)
		return
	for script_path in SCRIPTS:
		var script_resource := load(script_path) as Script
		if script_resource == null or not script_resource.can_instantiate():
			push_error("SCRIPT_SMOKE_FAIL // " + script_path)
			quit(1)
			return
		print("SCRIPT_SMOKE_PASS // " + script_path)
	var echo_product: Dictionary = state.call("manufacturer_product_for_part", "HEAD", "ECHO")
	var mag_anchor_product: Dictionary = state.call("manufacturer_product_for_part", "LEGS", "MAG-LOCK")
	var forgeheart_product: Dictionary = state.call("manufacturer_product_for_part", "CORE", "MK-6")
	var avatar_manufacturer_briefs_valid := str(echo_product.get("name", "")) == "Echo Spectrum Optic" and str(mag_anchor_product.get("manufacturer", "")) == "VANTA SALVAGE COOPERATIVE" and str(forgeheart_product.get("name", "")) == "Forgeheart Mk-VI Reactor"
	if not avatar_manufacturer_briefs_valid:
		push_error("LOGIC_SMOKE_FAIL // Avatar Lab selected manufacturer assembly briefs")
		quit(1)
		return
	var world_framework := WorldContentFramework.new()
	var world_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "MISSION", 1)
	var world_validation: Dictionary = world_framework.validate_seed(world_seed)
	var npc_seeds: Array = world_framework.generate_batch("vanta_reach", "NPC", 5)
	var mission_seeds: Array = world_framework.generate_batch("kestrel_reach", "MISSION", 5)
	var manufacturer_seeds: Array = world_framework.generate_batch("ashfall", "MANUFACTURER", 5)
	var all_expanded_content_seeds_valid := true
	var expanded_seed_ids: Dictionary = {}
	for seed_batch in [npc_seeds, mission_seeds, manufacturer_seeds]:
		for content_seed in seed_batch:
			if not bool(world_framework.validate_seed(content_seed)["valid"]) or expanded_seed_ids.has(str(content_seed.get("id", ""))):
				all_expanded_content_seeds_valid = false
			expanded_seed_ids[str(content_seed.get("id", ""))] = true
	var invalid_reward_seed: Dictionary = world_seed.duplicate(true)
	invalid_reward_seed["reward_product"] = "ashfall_hammer_arms"
	var invalid_reward_rejected := not bool(world_framework.validate_seed(invalid_reward_seed)["valid"])
	var world_repeat: Dictionary = world_framework.generate_seed("kestrel_reach", "MISSION", 1)
	var invalid_world_seed: Dictionary = world_seed.duplicate(true)
	invalid_world_seed["procedural_map_generation"] = true
	var invalid_world_validation: Dictionary = world_framework.validate_seed(invalid_world_seed)
	var final_location_seed: Dictionary = world_framework.generate_seed("null_meridian", "STAGE", 0)
	var final_location_rejected := not bool(final_location_seed.get("valid", false))
	var world_brief := world_framework.generate_agent_brief(world_seed)
	var accepted_payload := world_framework.validate_generated_payload(world_seed, {"summary":"A relay telemetry recovery contract with a controlled route and a high-risk interception option."})
	var rejected_payload := world_framework.validate_generated_payload(world_seed, {"summary":"A new mobility power is introduced.","new_movement_verbs":["wall jump"]})
	var unknown_field_payload := world_framework.validate_generated_payload(world_seed, {"title":"Relay Upgrade","summary":"A local relay mission.","new_player_ability":"Teleport"})
	var oversized_payload := world_framework.validate_generated_payload(world_seed, {"title":"X".repeat(100),"summary":"A relay mission."})
	var malformed_approach_payload := world_framework.validate_generated_payload(world_seed, {"title":"Relay Upgrade","summary":"A local relay mission.","approaches":"CONTROLLED"})
	var malformed_framework_array_payload := world_framework.validate_generated_payload(world_seed, {"title":"Relay Upgrade","summary":"A local relay mission.","new_stats":null})
	var forbidden_stats_payload := world_framework.validate_generated_payload(world_seed, {"title":"Relay Upgrade","summary":"A local relay mission.","new_stats":{"speed":99}})
	var forbidden_movement_payload := world_framework.validate_generated_payload(world_seed, {"title":"Relay Upgrade","summary":"A local relay mission.","new_movement_verbs":["wall jump"]})
	var boss_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "BOSS", 0)
	var boss_payload := world_framework.validate_generated_payload(boss_seed, {"title":"Relay Warden Encounter","summary":"A two-phase fixed-layout encounter built around readable signal attacks.","attack_patterns":["SIGNAL SWEEP","RELAY PULSE"],"phase_count":2})
	var original_boss_approved: Array = state.get("approved_generated_content").duplicate(true)
	var original_boss_pending: Array = state.get("pending_generated_content").duplicate(true)
	var original_npc_outcomes: Dictionary = state.get("generated_npc_outcomes").duplicate(true)
	var original_org_standing: Dictionary = state.get("organization_standing").duplicate(true)
	var original_content_credits := int(state.get("credits"))
	var original_content_owned_products: Array[String] = []
	for prior_product in state.get("owned_products"):
		original_content_owned_products.append(str(prior_product))
	var original_content_commissioned_products: Array[Dictionary] = state.get("commissioned_products").duplicate(true)
	var original_content_mastery: Dictionary = state.get("manufacturer_part_mastery").duplicate(true)
	var original_content_mech: Dictionary = state.get("mech").duplicate(true)
	var original_content_jockey: Dictionary = state.get("jockey").duplicate(true)
	var original_content_location_support: Array[String] = []
	for prior_support in state.get("location_support"):
		original_content_location_support.append(str(prior_support))
	var original_content_morrow_rapport := int(state.get("morrow_rapport"))
	var original_content_morrow_arc_stage := int(state.get("morrow_arc_stage"))
	var original_content_morrow_history: Array[String] = []
	for prior_morrow_event in state.get("morrow_history"):
		original_content_morrow_history.append(str(prior_morrow_event))
	var approved_boss_payload: Dictionary = boss_payload.get("candidate", {}).duplicate(true)
	var approved_boss_queued := bool(state.call("queue_generated_content", approved_boss_payload))
	var approved_boss_ok := approved_boss_queued and bool(state.call("approve_generated_content", str(approved_boss_payload.get("id", ""))))
	var approved_bosses: Array = state.call("approved_generated_bosses")
	var approved_boss_found := false
	for approved_boss in approved_bosses:
		if str(approved_boss.get("id", "")) == str(approved_boss_payload.get("id", "")):
			approved_boss_found = true
	var approved_boss_reward: Dictionary = state.call("mission_reward_profile", str(approved_boss_payload.get("id", "")))
	var approved_boss_reward_valid: bool = str(approved_boss_reward.get("organization_id", "")) == "kestrel_relay_authority" and str(approved_boss_reward.get("high_risk_product", "")) == str(approved_boss_payload.get("reward_product", ""))
	var npc_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "NPC", 0)
	var npc_payload_validation: Dictionary = world_framework.validate_generated_payload(npc_seed, {"title":"Tamsin Orr // Signal Cartographer","summary":"A relay cartographer with a fresh account of local interference.","name":"Tamsin Orr","motivation":"Protect the civic relay network from staged interference.","opportunity":"Offers a new field lead and access to relay telemetry."})
	var approved_npc_payload: Dictionary = npc_payload_validation.get("candidate", {}).duplicate(true)
	var approved_npc_ok := bool(npc_payload_validation.get("accepted", false)) and bool(state.call("queue_generated_content", approved_npc_payload)) and bool(state.call("approve_generated_content", str(approved_npc_payload.get("id", ""))))
	var approved_npcs: Array = state.call("approved_generated_npcs")
	var approved_npc_found := false
	for approved_npc in approved_npcs:
		if str(approved_npc.get("id", "")) == str(approved_npc_payload.get("id", "")):
			approved_npc_found = true
	var npc_id_for_opportunity := str(approved_npc_payload.get("id", ""))
	var npc_org_id := "kestrel_relay_authority"
	var npc_standing_fixture: Dictionary = (state.get("organization_standing") as Dictionary).duplicate(true)
	npc_standing_fixture[npc_org_id] = 4
	state.set("organization_standing", npc_standing_fixture)
	var npc_standing_before := int(state.call("organization_reputation", npc_org_id))
	var npc_credits_before := int(state.get("credits"))
	var npc_support_choice_ok := bool(state.call("resolve_generated_npc_opportunity", npc_id_for_opportunity, "SUPPORT"))
	var npc_saved_outcome: Dictionary = state.call("generated_npc_opportunity_outcome", npc_id_for_opportunity)
	state.call("load_profile")
	var npc_reloaded_outcome: Dictionary = state.call("generated_npc_opportunity_outcome", npc_id_for_opportunity)
	var npc_outcome_persisted := str(npc_reloaded_outcome.get("choice", "")) == "SUPPORT"
	var npc_duplicate_choice_rejected := not bool(state.call("resolve_generated_npc_opportunity", npc_id_for_opportunity, "SALVAGE"))
	var npc_opportunity_branch_valid := approved_npc_ok and approved_npc_found and npc_support_choice_ok and npc_duplicate_choice_rejected and npc_outcome_persisted and str(npc_saved_outcome.get("choice", "")) == "SUPPORT" and int(state.call("organization_reputation", npc_org_id)) == npc_standing_before + 2 and int(state.get("credits")) == npc_credits_before + 25 and (state.get("location_support") as Array).has("kestrel_relay_authority") and (state.get("owned_products") as Array).has("kestrel_wisp_frame")
	var training_npc_seed: Dictionary = world_framework.generate_seed("vanta_reach", "NPC", 1)
	var training_npc_validation: Dictionary = world_framework.validate_generated_payload(training_npc_seed, {"title":"Rell Varo // Salvage Rig Specialist","summary":"A recovery specialist offers hands-on pilot training drawn from hazardous wreck work.","name":"Rell Varo","motivation":"Field experience matters more than a clean simulator record.","opportunity":"Trade the immediate salvage payout for practical training and a modest field stipend."})
	var training_npc_payload: Dictionary = training_npc_validation.get("candidate", {}).duplicate(true)
	var training_npc_approved := bool(training_npc_validation.get("accepted", false)) and bool(state.call("queue_generated_content", training_npc_payload)) and bool(state.call("approve_generated_content", str(training_npc_payload.get("id", ""))))
	var training_npc_id := str(training_npc_payload.get("id", ""))
	var training_body_before := _total_jockey_experience(state, "body")
	var training_perception_before := _total_jockey_experience(state, "perception")
	var training_credits_before := int(state.get("credits"))
	var training_choice_ok := bool(state.call("resolve_generated_npc_opportunity", training_npc_id, "TRAIN"))
	var training_outcome: Dictionary = state.call("generated_npc_opportunity_outcome", training_npc_id)
	var training_choice_valid := training_npc_approved and training_choice_ok and str(training_outcome.get("choice", "")) == "TRAIN" and _total_jockey_experience(state, "body") == training_body_before + 35 and _total_jockey_experience(state, "perception") == training_perception_before + 20 and int(state.get("credits")) == training_credits_before + 15 and not bool(state.call("resolve_generated_npc_opportunity", training_npc_id, "SUPPORT"))
	var recon_npc_seed: Dictionary = world_framework.generate_seed("ashfall", "NPC", 2)
	var recon_npc_validation: Dictionary = world_framework.validate_generated_payload(recon_npc_seed, {"title":"Sera Vonn // Shift Safety Marshal","summary":"A safety marshal offers a verified patrol sweep through the foundry perimeter.","name":"Sera Vonn","motivation":"Prevent another avoidable loss by mapping blind approaches and hostile patrol rhythms.","opportunity":"Fund a local reconnaissance sweep and receive a verified patrol-intelligence advantage."})
	var recon_npc_payload: Dictionary = recon_npc_validation.get("candidate", {}).duplicate(true)
	var recon_npc_approved := bool(recon_npc_validation.get("accepted", false)) and bool(state.call("queue_generated_content", recon_npc_payload)) and bool(state.call("approve_generated_content", str(recon_npc_payload.get("id", ""))))
	var recon_npc_id := str(recon_npc_payload.get("id", ""))
	var recon_credits_before := int(state.get("credits"))
	var recon_standing_before := int(state.call("organization_reputation", "ashfall_freehold"))
	var recon_choice_ok := bool(state.call("resolve_generated_npc_opportunity", recon_npc_id, "RECON"))
	var recon_outcome: Dictionary = state.call("generated_npc_opportunity_outcome", recon_npc_id)
	state.call("load_profile")
	var recon_outcome_persisted: Dictionary = state.call("generated_npc_opportunity_outcome", recon_npc_id)
	var recon_choice_valid := recon_npc_approved and recon_choice_ok and str(recon_outcome.get("choice", "")) == "RECON" and str(recon_outcome_persisted.get("choice", "")) == "RECON" and int(state.get("credits")) == recon_credits_before + 20 and int(state.call("organization_reputation", "ashfall_freehold")) == recon_standing_before + 1 and bool(state.call("regional_investigation_intel_active", "ashfall")) and not bool(state.call("generated_npc_recon_available", "ashfall")) and bool(state.call("generated_npc_recon_available", "kestrel_reach")) and not bool(state.call("resolve_generated_npc_opportunity", recon_npc_id, "TRAIN"))
	var rollback_npc_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "NPC", 3)
	var rollback_npc_validation: Dictionary = world_framework.validate_generated_payload(rollback_npc_seed, {"title":"Iven Marr // Relay Auditor","summary":"A field auditor can provide a final persistence rollback test.","name":"Iven Marr","motivation":"Keep regional communications reliable.","opportunity":"A bounded test contact for persistence recovery."})
	var rollback_npc_payload: Dictionary = rollback_npc_validation.get("candidate", {}).duplicate(true)
	var rollback_npc_approved := bool(rollback_npc_validation.get("accepted", false)) and bool(state.call("queue_generated_content", rollback_npc_payload)) and bool(state.call("approve_generated_content", str(rollback_npc_payload.get("id", ""))))
	var rollback_npc_id := str(rollback_npc_payload.get("id", ""))
	var rollback_npc_credits := int(state.get("credits"))
	var rollback_npc_standing: Dictionary = (state.get("organization_standing") as Dictionary).duplicate(true)
	var rollback_npc_support: Array = (state.get("location_support") as Array).duplicate(true)
	var rollback_npc_owned: Array = (state.get("owned_products") as Array).duplicate(true)
	var rollback_npc_jockey: Dictionary = (state.get("jockey") as Dictionary).duplicate(true)
	var rollback_npc_history: Array = (state.get("morrow_history") as Array).duplicate(true)
	var rollback_npc_rapport := int(state.get("morrow_rapport"))
	var rollback_npc_arc := int(state.get("morrow_arc_stage"))
	var rollback_npc_save_path := str(state.get("profile_save_path"))
	state.set("profile_save_path", "user://mj_missing_npc_reward_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var failed_npc_reward_rejected := not bool(state.call("resolve_generated_npc_opportunity", rollback_npc_id, "SALVAGE"))
	var failed_npc_reward_rolled_back := int(state.get("credits")) == rollback_npc_credits and (state.get("organization_standing") as Dictionary) == rollback_npc_standing and (state.get("location_support") as Array) == rollback_npc_support and (state.get("owned_products") as Array) == rollback_npc_owned and (state.get("jockey") as Dictionary) == rollback_npc_jockey and (state.get("morrow_history") as Array) == rollback_npc_history and int(state.get("morrow_rapport")) == rollback_npc_rapport and int(state.get("morrow_arc_stage")) == rollback_npc_arc and (state.call("generated_npc_opportunity_outcome", rollback_npc_id) as Dictionary).is_empty()
	state.set("profile_save_path", rollback_npc_save_path)
	var npc_reward_transaction_valid := rollback_npc_approved and failed_npc_reward_rejected and failed_npc_reward_rolled_back
	
	var manufacturer_seed: Dictionary = world_framework.generate_seed("vanta_reach", "MANUFACTURER", 0)
	var manufacturer_payload_validation: Dictionary = world_framework.validate_generated_payload(manufacturer_seed, {"title":"Recovered Frame Initiative","summary":"A salvage-derived frame family built around adaptable industrial components.","product_family":str(manufacturer_seed.get("product_family", "")),"design_philosophy":"Modular recovered hardware with field-serviceable assemblies."})
	var approved_manufacturer_payload: Dictionary = manufacturer_payload_validation.get("candidate", {}).duplicate(true)
	var approved_manufacturer_ok := bool(manufacturer_payload_validation.get("accepted", false)) and bool(state.call("queue_generated_content", approved_manufacturer_payload)) and bool(state.call("approve_generated_content", str(approved_manufacturer_payload.get("id", ""))))
	var approved_manufacturers: Array = state.call("approved_generated_manufacturers")
	var approved_manufacturer_found := false
	for approved_manufacturer in approved_manufacturers:
		if str(approved_manufacturer.get("id", "")) == str(approved_manufacturer_payload.get("id", "")):
			approved_manufacturer_found = true
	var manufacturer_test_specs := {
		"HEAD":{"sensor_range":1.08},
		"FRAME":{"speed":1.10,"weight":1.00,"jump":1.05},
		"LEGS":{"speed":1.10,"weight":0.96,"jump":1.12,"stride":1.12,"stance":0.94},
		"CORE":{"weight":0.92,"power":1.30},
		"ARMS":{"weight":1.22,"power":1.68,"reach":1.16,"width":1.20}
	}
	var commissioned_manufacturer_ok := bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "HEAD", manufacturer_test_specs["HEAD"]))
	var commissioned_frame_ok := bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "FRAME", manufacturer_test_specs["FRAME"]))
	var commissioned_legs_ok := bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "LEGS", manufacturer_test_specs["LEGS"]))
	var commissioned_core_ok := bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "CORE", manufacturer_test_specs["CORE"]))
	var commissioned_arms_ok := bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "ARMS", manufacturer_test_specs["ARMS"]))
	var commissioned_category_count := 0
	for commissioned_entry in state.get("commissioned_products"):
		if str(commissioned_entry.get("source_concept_id", "")) == str(approved_manufacturer_payload.get("id", "")):
			commissioned_category_count += 1
	var commissioned_product_id := "commissioned_" + str(approved_manufacturer_payload.get("id", "")).to_lower().replace("-", "_").replace(" ", "_")
	var commissioned_product: Dictionary = state.call("manufacturer_product_spec", commissioned_product_id)
	state.call("load_profile")
	commissioned_product = state.call("manufacturer_product_spec", commissioned_product_id)
	var commissioned_persisted := not commissioned_product.is_empty()
	var commissioned_part := str((commissioned_product.get("equip", {}) as Dictionary).get("head", ""))
	var commissioned_product_purchased := bool(state.call("purchase_manufacturer_product", commissioned_product_id))
	var commissioned_arm_id := "commissioned_" + str(approved_manufacturer_payload.get("id", "")).to_lower().replace("-", "_").replace(" ", "_") + "_arms"
	var commissioned_arm_product: Dictionary = state.call("manufacturer_product_spec", commissioned_arm_id)
	var commissioned_arm_part := str((commissioned_arm_product.get("equip", {}) as Dictionary).get("arms", ""))
	var commissioned_arm_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "STANDARD", "MK-1", commissioned_arm_part)
	var commissioned_arm_geometry_valid := commissioned_arm_part == "MK-8" and absf(float(commissioned_arm_stats.get("arm_power", 0.0)) - 1.68) < 0.001 and absf(float(commissioned_arm_stats.get("arm_reach", 0.0)) - 1.16) < 0.001 and absf(float(commissioned_arm_stats.get("arm_width", 0.0)) - 1.2) < 0.001
	(state.get("manufacturer_part_mastery") as Dictionary)[commissioned_product_id] = 300
	var commissioned_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "STANDARD", "MK-1", "MK-1", commissioned_part)
	var commissioned_mastery_bonus := int(state.call("manufacturer_product_mastery_bonus_percent", commissioned_product_id))
	var duplicate_commission_rejected := not bool(state.call("commission_generated_manufacturer_product", str(approved_manufacturer_payload.get("id", "")), "HEAD", manufacturer_test_specs["HEAD"]))
	var commissioned_manufacturer_valid := commissioned_manufacturer_ok and commissioned_frame_ok and commissioned_legs_ok and commissioned_core_ok and commissioned_arms_ok and commissioned_category_count == 5 and commissioned_arm_geometry_valid and not commissioned_product.is_empty() and commissioned_part == "ANTENNA" and commissioned_persisted and absf(float(commissioned_stats.get("sensor_range", 0.0)) - 1.1232) < 0.001 and commissioned_mastery_bonus == 4 and commissioned_product_purchased and duplicate_commission_rejected and bool(state.call("is_mech_part_unlocked", "head", commissioned_part))
	var stage_seed_payload: Dictionary = world_framework.generate_seed("ashfall", "STAGE", 0)
	var stage_payload_validation: Dictionary = world_framework.validate_generated_payload(stage_seed_payload, {"title":"Ashfall Foundry // Alternate Entry","summary":"A new approach through the existing foundry layout.","authored_layout_reference":str(stage_seed_payload.get("authored_layout_reference", ""))})
	var approved_stage_payload: Dictionary = stage_payload_validation.get("candidate", {}).duplicate(true)
	var approved_stage_ok := bool(stage_payload_validation.get("accepted", false)) and bool(state.call("queue_generated_content", approved_stage_payload)) and bool(state.call("approve_generated_content", str(approved_stage_payload.get("id", ""))))
	var approved_stages: Array = state.call("approved_generated_stages")
	var approved_stage_found := false
	for approved_stage in approved_stages:
		if str(approved_stage.get("id", "")) == str(approved_stage_payload.get("id", "")):
			approved_stage_found = true
	var approved_stage_reward: Dictionary = state.call("mission_reward_profile", str(approved_stage_payload.get("id", "")))
	var approved_stage_reward_valid: bool = str(approved_stage_reward.get("organization_id", "")) == "ashfall_freehold" and not str(approved_stage_reward.get("high_risk_product", "")).is_empty()
	var campaign_probe: Node = load("res://campaign.gd").new()
	var prior_campaign_test_location := str(state.get("current_location"))
	state.set("current_location", "Ashfall")
	campaign_probe.set("mission_mode", false)
	campaign_probe.set("operation_reward", 100)
	campaign_probe.set("operation_brief", "REGIONAL TEST")
	var campaign_probe_enemies: Array[Dictionary] = [{ "x": 400.0, "y": 470.0, "hp": 100.0, "damage": 20.0 }]
	campaign_probe.set("enemies", campaign_probe_enemies)
	campaign_probe.call("_apply_regional_patrol_intelligence")
	var regional_recon_applies_to_campaign := bool(campaign_probe.get("investigation_intel_active")) and is_equal_approx(float((campaign_probe.get("enemies") as Array)[0].get("hp", 0.0)), 88.0) and is_equal_approx(float((campaign_probe.get("enemies") as Array)[0].get("damage", 0.0)), 18.0) and int(campaign_probe.get("operation_reward")) == 100 and str(campaign_probe.get("operation_brief")).contains("FUNDED REGIONAL RECON")
	state.set("current_location", prior_campaign_test_location)
	var boss_cleanup_fixture: Array[Dictionary] = [{"boss":true,"name":"AUTHORED DEFAULT"},{"boss":true,"owner_approved":true,"name":"OWNER APPROVED"}]
	campaign_probe.set("enemies", boss_cleanup_fixture)
	campaign_probe.call("_remove_default_stage_bosses")
	var approved_boss_survives_campaign_cleanup := (campaign_probe.get("enemies") as Array).size() == 1 and str(((campaign_probe.get("enemies") as Array)[0] as Dictionary).get("name", "")) == "OWNER APPROVED"
	if not approved_boss_survives_campaign_cleanup:
		push_error("LOGIC_SMOKE_FAIL // Campaign cleanup must preserve owner-approved generated bosses")
		quit(1)
		return
	(campaign_probe.get("enemies") as Array).clear()
	var generated_boss_flag := bool(campaign_probe.call("_spawn_approved_boss", approved_boss_payload, false))
	var generated_stage_boss_flag := bool(campaign_probe.call("_spawn_approved_boss", approved_stage_payload, false))
	var generated_boss_found := false
	for generated_enemy in campaign_probe.get("enemies"):
		if bool(generated_enemy.get("boss", false)) and str(generated_enemy.get("name", "")) == str(approved_boss_payload.get("boss_name", "")):
			generated_boss_found = true
	var generated_boss_spawned: bool = generated_boss_flag and generated_boss_found and generated_stage_boss_flag and bool(campaign_probe.get("mission_boss_required"))
	var generated_boss_enemy: Dictionary = (campaign_probe.get("enemies") as Array)[0]
	campaign_probe.call("_spawn_approved_boss_pattern", generated_boss_enemy, 1, -1.0, 466.0)
	var first_approved_pattern_count := (campaign_probe.get("projectiles") as Array).size()
	generated_boss_enemy["pattern_cycle"] = 1
	campaign_probe.call("_spawn_approved_boss_pattern", generated_boss_enemy, 2, -1.0, 466.0)
	var approved_pattern_cycle_valid: bool = first_approved_pattern_count == 3 and (campaign_probe.get("projectiles") as Array).size() == 8 and str(((campaign_probe.get("projectiles") as Array)[0]).get("kind", "")) == "BEAM"
	var final_pattern_counts: Array[int] = []
	for final_pattern in ["MERIDIAN LATTICE", "VAULT SEAL", "HEART NOVA"]:
		(campaign_probe.get("projectiles") as Array).clear()
		campaign_probe.call("_spawn_approved_boss_pattern", {"x":3070.0,"approved_patterns":[final_pattern],"pattern_cycle":0}, 1, -1.0, 466.0)
		final_pattern_counts.append((campaign_probe.get("projectiles") as Array).size())
	var final_patterns_valid := final_pattern_counts == [5, 3, 8]
	(campaign_probe.get("projectiles") as Array).clear()
	campaign_probe.call("_spawn_approved_boss_pattern", {"x":3070.0,"approved_patterns":["HEART NOVA"],"pattern_cycle":0}, 3, -1.0, 466.0)
	var final_phase_nova_valid := (campaign_probe.get("projectiles") as Array).size() == 14
	campaign_probe.free()
	var restore_boss_approved: Array = state.get("approved_generated_content")
	restore_boss_approved.clear()
	for prior_approved in original_boss_approved:
		restore_boss_approved.append((prior_approved as Dictionary).duplicate(true))
	var restore_boss_pending: Array = state.get("pending_generated_content")
	restore_boss_pending.clear()
	for prior_pending in original_boss_pending:
		restore_boss_pending.append((prior_pending as Dictionary).duplicate(true))
	state.set("generated_npc_outcomes", original_npc_outcomes)
	state.set("organization_standing", original_org_standing)
	state.set("credits", original_content_credits)
	state.set("owned_products", original_content_owned_products)
	state.set("commissioned_products", original_content_commissioned_products)
	state.set("manufacturer_part_mastery", original_content_mastery)
	state.set("mech", original_content_mech)
	state.set("jockey", original_content_jockey)
	state.call("recalculate_mech_stats")
	state.set("location_support", original_content_location_support)
	state.set("morrow_rapport", original_content_morrow_rapport)
	state.set("morrow_arc_stage", original_content_morrow_arc_stage)
	state.set("morrow_history", original_content_morrow_history)
	state.call("save_profile")
	var invalid_boss_seed: Dictionary = boss_seed.duplicate(true)
	invalid_boss_seed["attack_patterns"] = ["UNAPPROVED TELEPORT"]
	var invalid_boss_rejected := not bool(world_framework.validate_seed(invalid_boss_seed)["valid"])
	var stage_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "STAGE", 0)
	var invalid_layout_payload := world_framework.validate_generated_payload(stage_seed, {"title":"Relay Restoration","summary":"Restore the relay.","authored_layout_reference":"procedural_new_map"})
	var invalid_approach_value := world_framework.validate_generated_payload(world_seed, {"title":"Relay Recovery","summary":"A regional mission.","approaches":["TELEPORT"]})
	var unsupported_generated_objective := world_framework.validate_generated_payload(world_seed, {"title":"Relay Recovery","summary":"A regional mission.","objective":"defeat"})
	var generated_objective_runtime_aligned := str(world_seed.get("objective", "")) == "interact"
	var invalid_stage_hazard := world_framework.validate_generated_payload(stage_seed, {"title":"Relay Restoration","summary":"A regional stage.","hazard_motifs":["unapproved void hazard"]})
	var invalid_boss_phase_type := world_framework.validate_generated_payload(boss_seed, {"title":"Relay Warden","summary":"A regional boss.","phase_count":"2"})
	var invalid_boss_hazard := world_framework.validate_generated_payload(boss_seed, {"title":"Relay Warden","summary":"A regional boss.","arena_hazards":["unapproved void hazard"]})
	if not npc_opportunity_branch_valid or not training_choice_valid or not recon_choice_valid or not npc_reward_transaction_valid or not regional_recon_applies_to_campaign or not bool(boss_seed.get("valid", false)) or not bool(boss_payload["accepted"]) or not invalid_boss_rejected or not bool(world_validation["valid"]) or not all_expanded_content_seeds_valid or not invalid_reward_rejected or not bool(accepted_payload["accepted"]) or bool(rejected_payload["accepted"]) or bool(unknown_field_payload["accepted"]) or bool(oversized_payload["accepted"]) or bool(malformed_approach_payload["accepted"]) or bool(malformed_framework_array_payload["accepted"]) or bool(forbidden_stats_payload["accepted"]) or bool(forbidden_movement_payload["accepted"]) or bool(invalid_layout_payload["accepted"]) or bool(invalid_approach_value["accepted"]) or bool(unsupported_generated_objective["accepted"]) or not generated_objective_runtime_aligned or bool(invalid_stage_hazard["accepted"]) or bool(invalid_boss_phase_type["accepted"]) or bool(invalid_boss_hazard["accepted"]) or world_seed != world_repeat or bool(invalid_world_validation["valid"]) or not world_brief.contains("project owner") or not final_location_rejected:
		push_error("LOGIC_SMOKE_FAIL // World content framework expanded regional seed libraries and lore constraints // npc=%s training=%s recon=%s reward_tx=%s recon_campaign=%s boss_seed=%s boss_payload=%s invalid_boss=%s world=%s seed_batch=%s reward=%s accepted=%s rejected=%s unknown=%s oversized=%s approaches=%s array=%s stats=%s movement=%s layout=%s approach_value=%s objective=%s runtime=%s stage_hazard=%s phase_type=%s boss_hazard=%s deterministic=%s world_invalid=%s brief=%s final_location=%s" % [str(npc_opportunity_branch_valid), str(training_choice_valid), str(recon_choice_valid), str(npc_reward_transaction_valid), str(regional_recon_applies_to_campaign), str(boss_seed.get("valid", false)), str(boss_payload.get("accepted", false)), str(invalid_boss_rejected), str(world_validation.get("valid", false)), str(all_expanded_content_seeds_valid), str(invalid_reward_rejected), str(accepted_payload.get("accepted", false)), str(rejected_payload.get("accepted", false)), str(unknown_field_payload.get("accepted", false)), str(oversized_payload.get("accepted", false)), str(malformed_approach_payload.get("accepted", false)), str(malformed_framework_array_payload.get("accepted", false)), str(forbidden_stats_payload.get("accepted", false)), str(forbidden_movement_payload.get("accepted", false)), str(invalid_layout_payload.get("accepted", false)), str(invalid_approach_value.get("accepted", false)), str(unsupported_generated_objective.get("accepted", false)), str(generated_objective_runtime_aligned), str(invalid_stage_hazard.get("accepted", false)), str(invalid_boss_phase_type.get("accepted", false)), str(invalid_boss_hazard.get("accepted", false)), str(world_seed == world_repeat), str(invalid_world_validation.get("valid", false)), str(world_brief.contains("project owner")), str(final_location_rejected)])
		quit(1)
		return
	var arena_validator: Node = load("res://arena.gd").new()
	var validator_fighters: Array[Dictionary] = [{"arm_power":1.0},{"arm_power":1.0}]
	arena_validator.set("fighters", validator_fighters)
	var valid_network_packet := {"sequence":7,"axis":1.4,"vertical":-0.4,"jump":true,"attack":false,"move_slot":18,"shield":false,"grab":false,"crouch":false,"throw_direction":2,"loadout":{"stats":{"arm_power":8.0,"arm_reach":1.14,"arm_width":1.15,"leg_stride":1.1,"leg_stance":0.95,"speed":1.2,"jump":0.9,"weight":1.0},"primary":"#22ccaa"}}
	var sanitized_network_packet: Dictionary = arena_validator.call("_validate_remote_input_packet", valid_network_packet)
	var server_clock_now := Time.get_ticks_msec()
	var timed_network_packet := valid_network_packet.duplicate(true)
	timed_network_packet["server_time_ms"] = server_clock_now
	timed_network_packet["server_ping_ms"] = server_clock_now - 10
	var stale_network_packet := valid_network_packet.duplicate(true)
	stale_network_packet["server_time_ms"] = server_clock_now - 1000
	stale_network_packet["server_ping_ms"] = server_clock_now - 1010
	var future_network_packet := valid_network_packet.duplicate(true)
	future_network_packet["server_time_ms"] = server_clock_now + 500
	future_network_packet["server_ping_ms"] = server_clock_now - 10
	var timestamp_packet_valid := int((arena_validator.call("_validate_remote_input_packet", timed_network_packet) as Dictionary).get("server_time_ms", -1)) == server_clock_now
	var stale_timestamp_rejected := (arena_validator.call("_validate_remote_input_packet", stale_network_packet) as Dictionary).is_empty()
	var future_timestamp_rejected := (arena_validator.call("_validate_remote_input_packet", future_network_packet) as Dictionary).is_empty()
	var ping_challenge_probe: Node = load("res://network_session.gd").new()
	ping_challenge_probe.set("is_host", true)
	var ping_challenge_now := Time.get_ticks_msec()
	ping_challenge_probe.set("peer_ping_timestamps", {2:ping_challenge_now})
	var ping_challenge_valid := bool(ping_challenge_probe.call("remote_timestamp_is_valid", 2, ping_challenge_now, ping_challenge_now + 5))
	var ping_challenge_forgery_rejected := not bool(ping_challenge_probe.call("remote_timestamp_is_valid", 2, ping_challenge_now - 1, ping_challenge_now + 5)) and not bool(ping_challenge_probe.call("remote_timestamp_is_valid", 2, ping_challenge_now, ping_challenge_now - 1))
	ping_challenge_probe.free()
	var history_probe_fighters: Array[Dictionary] = [{"pos":Vector2(440.0, 360.0),"vel":Vector2(75.0, -20.0),"facing":-1.0,"grounded":true,"crouching":true,"guarding":false,"strike_part":"LEG","attack":0.4,"attack_elapsed":0.11,"attack_startup":0.08,"attack_active":0.12,"arm_reach":1.12,"arm_width":1.1,"leg_stride":1.15,"leg_stance":1.2},{"arm_power":1.0}]
	arena_validator.set("fighters", history_probe_fighters)
	arena_validator.call("_record_authoritative_target_state")
	var recorded_target_history: Array = arena_validator.get("authoritative_target_history")
	var history_clock_now := int(recorded_target_history[0].get("time_ms", -1)) if not recorded_target_history.is_empty() else -1
	var rewound_target: Dictionary = arena_validator.call("_historical_target_state", history_clock_now)
	var bounded_lag_compensation_valid := Vector2(rewound_target.get("pos", Vector2.ZERO)) == Vector2(440.0, 360.0) and Vector2(rewound_target.get("vel", Vector2.ZERO)) == Vector2(75.0, -20.0) and float(rewound_target.get("facing", 1.0)) == -1.0 and bool(rewound_target.get("grounded", false)) and bool(rewound_target.get("crouching", false)) and not bool(rewound_target.get("guarding", true)) and str(rewound_target.get("strike_part", "")) == "LEG" and is_equal_approx(float(rewound_target.get("attack_elapsed", 0.0)), 0.11) and is_equal_approx(float(rewound_target.get("leg_stride", 0.0)), 1.15) and is_equal_approx(float(rewound_target.get("leg_stance", 0.0)), 1.2)
	var invalid_sequence_rejected: bool = (arena_validator.call("_validate_remote_input_packet", {"sequence":"8"}) as Dictionary).is_empty()
	var invalid_axis_rejected: bool = (arena_validator.call("_validate_remote_input_packet", {"sequence":8,"axis":"fast"}) as Dictionary).is_empty()
	var invalid_move_rejected: bool = (arena_validator.call("_validate_remote_input_packet", {"sequence":9,"move_slot":99}) as Dictionary).is_empty()
	var invalid_move_type_rejected: bool = (arena_validator.call("_validate_remote_input_packet", {"sequence":10,"move_slot":"3"}) as Dictionary).is_empty()
	var invalid_boolean_type_rejected: bool = (arena_validator.call("_validate_remote_input_packet", {"sequence":11,"attack":"true"}) as Dictionary).is_empty()
	var remote_rate_first := bool(arena_validator.call("_remote_input_rate_allowed", 1000))
	var remote_rate_burst_rejected := not bool(arena_validator.call("_remote_input_rate_allowed", 1005))
	var remote_rate_recovered := bool(arena_validator.call("_remote_input_rate_allowed", 1008))
	var bounded_network_input := float(sanitized_network_packet.get("axis", 0.0)) == 1.0 and float((sanitized_network_packet.get("loadout", {}) as Dictionary).get("stats", {}).get("arm_power", 0.0)) == 3.0
	var hostile_loadout := valid_network_packet.duplicate(true)
	hostile_loadout["loadout"] = {"moves":["UNAPPROVED MOVE"],"pogo":[true],"elements":["UNAPPROVED ELEMENT"],"stats":{"speed":999.0,"arm_reach":99.0,"arm_width":"oversized","leg_stride":-99.0,"leg_stance":99.0}}
	var sanitized_hostile_packet: Dictionary = arena_validator.call("_validate_remote_input_packet", hostile_loadout)
	var safe_hostile_loadout: Dictionary = sanitized_hostile_packet.get("loadout", {})
	var safe_hostile_moves: Array = safe_hostile_loadout.get("moves", [])
	var safe_hostile_pogo: Array = safe_hostile_loadout.get("pogo", [])
	var safe_hostile_elements: Array = safe_hostile_loadout.get("elements", [])
	var hostile_loadout_rejected: bool = safe_hostile_moves.size() == GameState.MOVE_SLOT_NAMES.size() and safe_hostile_moves[0] != "UNAPPROVED MOVE" and not bool(safe_hostile_pogo[0]) and not safe_hostile_elements.has("UNAPPROVED ELEMENT") and float((safe_hostile_loadout.get("stats", {}) as Dictionary).get("speed", 0.0)) == 3.0 and is_equal_approx(float((safe_hostile_loadout.get("stats", {}) as Dictionary).get("arm_reach", 0.0)), 1.16) and is_equal_approx(float((safe_hostile_loadout.get("stats", {}) as Dictionary).get("arm_width", 0.0)), 1.0) and is_equal_approx(float((safe_hostile_loadout.get("stats", {}) as Dictionary).get("leg_stride", 0.0)), 0.85) and is_equal_approx(float((safe_hostile_loadout.get("stats", {}) as Dictionary).get("leg_stance", 0.0)), 1.3)
	var remote_loadout_locked := bool(arena_validator.call("_accept_remote_loadout", sanitized_network_packet))
	var remote_loadout_change_rejected := not bool(arena_validator.call("_accept_remote_loadout", sanitized_hostile_packet))
	var locked_remote_loadout: Dictionary = arena_validator.get("remote_loadout")
	var locked_remote_stats: Dictionary = locked_remote_loadout.get("stats", {})
	var locked_remote_fighters: Array = arena_validator.get("fighters")
	var locked_remote_fighter: Dictionary = locked_remote_fighters[1]
	var remote_loadout_immutable := is_equal_approx(float(locked_remote_stats.get("speed", 0.0)), 1.2) and is_equal_approx(float(locked_remote_fighter.get("arm_power", 0.0)), 2.5) and is_equal_approx(float(locked_remote_fighter.get("arm_reach", 0.0)), 1.14) and is_equal_approx(float(locked_remote_fighter.get("arm_width", 0.0)), 1.15) and is_equal_approx(float(locked_remote_fighter.get("leg_stride", 0.0)), 1.1) and is_equal_approx(float(locked_remote_fighter.get("leg_stance", 0.0)), 0.95) and is_equal_approx(float(locked_remote_fighter.get("speed_mult", 0.0)), 1.2) and is_equal_approx(float(locked_remote_fighter.get("jump_mult", 0.0)), 0.9) and is_equal_approx(float(locked_remote_fighter.get("weight_mult", 0.0)), 1.0)
	arena_validator.free()
	if sanitized_network_packet.is_empty() or not timestamp_packet_valid or not stale_timestamp_rejected or not future_timestamp_rejected or not ping_challenge_valid or not ping_challenge_forgery_rejected or not bounded_lag_compensation_valid or not invalid_sequence_rejected or not invalid_axis_rejected or not invalid_move_rejected or not invalid_move_type_rejected or not invalid_boolean_type_rejected or not remote_rate_first or not remote_rate_burst_rejected or not remote_rate_recovered or not bounded_network_input or not equipment_geometry_scales_combat or not boarding_full_footprint_valid or not hostile_loadout_rejected or not remote_loadout_locked or not remote_loadout_change_rejected or not remote_loadout_immutable:
		push_error("LOGIC_SMOKE_FAIL // Network validation packet=%s timestamp=%s stale=%s future=%s challenge=%s forged_challenge=%s history=%s hist_count=%s hist_time=%s hist_data=%s seq=%s axis=%s move=%s move_type=%s bool=%s rate=%s/%s/%s bounds=%s equipment_geometry=%s boarding_footprint=%s hostile=%s locked=%s change=%s immutable=%s" % [str(not sanitized_network_packet.is_empty()), str(timestamp_packet_valid), str(stale_timestamp_rejected), str(future_timestamp_rejected), str(ping_challenge_valid), str(ping_challenge_forgery_rejected), str(bounded_lag_compensation_valid), str(recorded_target_history.size()), str(history_clock_now), str(rewound_target), str(invalid_sequence_rejected), str(invalid_axis_rejected), str(invalid_move_rejected), str(invalid_move_type_rejected), str(invalid_boolean_type_rejected), str(remote_rate_first), str(remote_rate_burst_rejected), str(remote_rate_recovered), str(bounded_network_input), str(equipment_geometry_scales_combat), str(boarding_full_footprint_valid), str(hostile_loadout_rejected), str(remote_loadout_locked), str(remote_loadout_change_rejected), str(remote_loadout_immutable)])
		quit(1)
		return
	var morrow_arc_thresholds_valid := int(state.call("morrow_development_stage_for_rapport", 54)) == 0 and int(state.call("morrow_development_stage_for_rapport", 55)) == 1 and int(state.call("morrow_development_stage_for_rapport", 70)) == 2 and int(state.call("morrow_development_stage_for_rapport", 85)) == 3
	if not morrow_arc_thresholds_valid:
		push_error("LOGIC_SMOKE_FAIL // Morrow character-development thresholds")
		quit(1)
		return
	var original_pending_content: Array = state.get("pending_generated_content").duplicate(true)
	var original_approved_content: Array = state.get("approved_generated_content").duplicate(true)
	var pending_payload: Dictionary = accepted_payload["candidate"].duplicate(true)
	var unknown_direct_queue_payload: Dictionary = pending_payload.duplicate(true)
	unknown_direct_queue_payload["new_player_ability"] = "Teleport"
	var protected_direct_queue_payload: Dictionary = pending_payload.duplicate(true)
	protected_direct_queue_payload["organization"] = "Ashfall Freehold"
	var forged_stats_queue_payload: Dictionary = pending_payload.duplicate(true)
	forged_stats_queue_payload["new_stats"] = ["Speed"]
	var forged_movement_queue_payload: Dictionary = pending_payload.duplicate(true)
	forged_movement_queue_payload["new_movement_verbs"] = ["Wall Jump"]
	var forged_review_status_payload: Dictionary = pending_payload.duplicate(true)
	forged_review_status_payload["review_status"] = "OWNER APPROVED"
	var unknown_direct_queue_rejected := not bool(state.call("queue_generated_content", unknown_direct_queue_payload))
	var protected_direct_queue_rejected := not bool(state.call("queue_generated_content", protected_direct_queue_payload))
	var forged_review_status_rejected := not bool(state.call("queue_generated_content", forged_review_status_payload))
	var forged_stats_queue_rejected := not bool(state.call("queue_generated_content", forged_stats_queue_payload))
	var forged_movement_queue_rejected := not bool(state.call("queue_generated_content", forged_movement_queue_payload))
	var pending_queue_ok := unknown_direct_queue_rejected and protected_direct_queue_rejected and forged_review_status_rejected and forged_stats_queue_rejected and forged_movement_queue_rejected and bool(state.call("queue_generated_content", pending_payload)) and int(state.get("pending_generated_content").size()) == original_pending_content.size() + 1
	var duplicate_queue_rejected := not bool(state.call("queue_generated_content", pending_payload))
	var approval_ok := bool(state.call("approve_generated_content", str(pending_payload.get("id", ""))))
	var approved_after_review: Array = state.get("approved_generated_content")
	var approved_archive_valid := approval_ok and approved_after_review.size() == original_approved_content.size() + 1 and str(approved_after_review[approved_after_review.size() - 1].get("review_status", "")) == "OWNER APPROVED"
	var duplicate_approval_rejected := not bool(state.call("approve_generated_content", str(pending_payload.get("id", ""))))
	var approved_content_requeue_rejected := not bool(state.call("queue_generated_content", pending_payload))
	var approved_missions: Array = state.call("approved_generated_missions")
	var approved_mission_found := false
	for approved_mission in approved_missions:
		if str(approved_mission.get("id", "")) == str(pending_payload.get("id", "")):
			approved_mission_found = true
	var generated_reward_profile: Dictionary = state.call("mission_reward_profile", str(pending_payload.get("id", "")))
	var generated_reward_product: Dictionary = state.call("manufacturer_product_spec", str(generated_reward_profile.get("high_risk_product", "")))
	var generated_reward_grounded: bool = str(generated_reward_profile.get("organization_id", "")) == "kestrel_relay_authority" and str(generated_reward_profile.get("high_risk_product", "")) == str(pending_payload.get("reward_product", "")) and not generated_reward_product.is_empty()
	var mission_board_probe: Node = load("res://mission_board.gd").new()
	var dynamic_contracts: Array = mission_board_probe.call("_all_contracts")
	var approved_contract_found := false
	for dynamic_contract in dynamic_contracts:
		if str(dynamic_contract.get("id", "")) == str(pending_payload.get("id", "")):
			approved_contract_found = true
	mission_board_probe.free()
	var review_original_save_path := str(state.get("profile_save_path"))
	var review_failure_path := "user://mj_missing_review_directory_%d/profile.cfg" % Time.get_ticks_usec()
	state.set("profile_save_path", review_failure_path)
	(state.get("pending_generated_content") as Array).clear()
	(state.get("approved_generated_content") as Array).clear()
	var failed_review_queue_rejected := not bool(state.call("queue_generated_content", pending_payload))
	var failed_review_queue_rolled_back := (state.get("pending_generated_content") as Array).is_empty()
	var review_rollback_pending: Dictionary = pending_payload.duplicate(true)
	review_rollback_pending["review_status"] = "PENDING OWNER REVIEW"
	(state.get("pending_generated_content") as Array).append(review_rollback_pending)
	var failed_review_approval_rejected := not bool(state.call("approve_generated_content", str(pending_payload.get("id", ""))))
	var failed_review_approval_rolled_back := (state.get("pending_generated_content") as Array).size() == 1 and (state.get("approved_generated_content") as Array).is_empty() and str((state.get("pending_generated_content") as Array)[0].get("review_status", "")) == "PENDING OWNER REVIEW"
	var failed_review_rejection_rejected := not bool(state.call("reject_generated_content", str(pending_payload.get("id", ""))))
	var failed_review_rejection_rolled_back := (state.get("pending_generated_content") as Array).size() == 1
	state.set("profile_save_path", review_original_save_path)
	state.set("pending_generated_content", original_pending_content.duplicate(true))
	state.set("approved_generated_content", original_approved_content.duplicate(true))
	var review_transition_rollback_valid := failed_review_queue_rejected and failed_review_queue_rolled_back and failed_review_approval_rejected and failed_review_approval_rolled_back and failed_review_rejection_rejected and failed_review_rejection_rolled_back
	var rejection_seed: Dictionary = world_framework.generate_seed("kestrel_reach", "MISSION", 2)
	var rejection_validation: Dictionary = world_framework.validate_generated_payload(rejection_seed, {"summary":"A separate relay recovery contract reserved for the rejection-path test."})
	var rejected_candidate: Dictionary = (rejection_validation.get("candidate", {}) as Dictionary).duplicate(true)
	var rejection_queue_ok := bool(state.call("queue_generated_content", rejected_candidate))
	var rejection_ok := bool(state.call("reject_generated_content", str(rejected_candidate.get("id", ""))))
	var rejection_removed := true
	for pending_item in state.get("pending_generated_content"):
		if str(pending_item.get("id", "")) == str(rejected_candidate.get("id", "")):
			rejection_removed = false
	var restored_pending_content: Array = state.get("pending_generated_content")
	restored_pending_content.clear()
	for pending_item in original_pending_content:
		restored_pending_content.append((pending_item as Dictionary).duplicate(true))
	var restored_approved_content: Array = state.get("approved_generated_content")
	restored_approved_content.clear()
	for approved_item in original_approved_content:
		restored_approved_content.append((approved_item as Dictionary).duplicate(true))
	state.call("save_profile")
	if not pending_queue_ok or not duplicate_queue_rejected or not approved_archive_valid or not review_transition_rollback_valid or not duplicate_approval_rejected or not approved_content_requeue_rejected or not rejection_queue_ok or not rejection_ok or not rejection_removed or not approved_mission_found or not generated_reward_grounded or not approved_contract_found or not approved_boss_ok or not approved_boss_found or not approved_boss_reward_valid or not generated_boss_spawned or not approved_pattern_cycle_valid or not final_patterns_valid or not final_phase_nova_valid or not approved_npc_ok or not approved_npc_found or not approved_manufacturer_ok or not approved_manufacturer_found or not commissioned_manufacturer_valid or not approved_stage_ok or not approved_stage_found or not approved_stage_reward_valid:
		push_error("LOGIC_SMOKE_FAIL // Foundry pending=%s duplicate=%s archive=%s duplicate_approval=%s requeue=%s reject_queue=%s reject=%s removed=%s mission=%s reward=%s contract=%s boss_ok=%s boss_found=%s boss_reward=%s boss_spawn=%s" % [str(pending_queue_ok),str(duplicate_queue_rejected),str(approved_archive_valid),str(duplicate_approval_rejected),str(approved_content_requeue_rejected),str(rejection_queue_ok),str(rejection_ok),str(rejection_removed),str(approved_mission_found),str(generated_reward_grounded),str(approved_contract_found),str(approved_boss_ok),str(approved_boss_found),str(approved_boss_reward_valid),str(generated_boss_spawned)] + " boss_flag=" + str(generated_boss_flag) + " boss_found=" + str(generated_boss_found) + " stage_spawn_flag=" + str(generated_stage_boss_flag) + " training_choice=" + str(training_choice_valid) + " commissioned_manufacturer=" + str(commissioned_manufacturer_valid) + " boss_patterns=" + str(approved_pattern_cycle_valid) + " final_counts=" + str(final_pattern_counts) + " final_valid=" + str(final_patterns_valid) + " nova3=" + str(final_phase_nova_valid))
		quit(1)
		return
	var malformed_profile_defaults := {"level":2,"label":"Warden","flags":["A"]}
	var malformed_profile_result: Dictionary = state.call("_sanitize_profile_dictionary", {"level":"999","label":Vector2.ONE,"flags":"BROKEN","injected":true}, malformed_profile_defaults)
	var malformed_profile_arrays: Array[String] = state.call("_sanitize_profile_string_array", ["Kestrel Reach", 7, "", "Vanta Reach", "Kestrel Reach"], 3)
	var profile_sanitization_valid := int(malformed_profile_result.get("level", 0)) == 2 and str(malformed_profile_result.get("label", "")) == "Warden" and (malformed_profile_result.get("flags", []) as Array).size() == 1 and not malformed_profile_result.has("injected") and malformed_profile_arrays == ["Kestrel Reach", "Vanta Reach"]
	if not profile_sanitization_valid:
		push_error("LOGIC_SMOKE_FAIL // Profile type/schema sanitization")
		quit(1)
		return
	var baseline_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "STANDARD", "MK-1", "MK-1")
	var final_stage_xp_0: Dictionary = state.call("final_campaign_stage_experience", 0)
	var final_stage_xp_1: Dictionary = state.call("final_campaign_stage_experience", 1)
	var final_stage_xp_2: Dictionary = state.call("final_campaign_stage_experience", 2)
	var final_stage_xp_invalid: Dictionary = state.call("final_campaign_stage_experience", 3)
	var final_stage_progression_valid := final_stage_xp_0 == {"perception":45,"mind":20} and final_stage_xp_1 == {"body":45,"perception":20} and final_stage_xp_2 == {"body":35,"mind":35} and final_stage_xp_invalid.is_empty()
	if not final_stage_progression_valid:
		push_error("LOGIC_SMOKE_FAIL // Stage-specific final campaign Jockey progression")
		quit(1)
		return
	var expanded_furnishing_catalog: Dictionary = state.call("goliath_interior_object_catalog")
	var new_furnishing_specs := ["Holo-Tactical Projection Table", "Signal Trace Antenna Rack", "Recovered Drone Service Cradle", "Reinforced Breach Kit Cabinet"]
	var expanded_furnishing_catalog_valid := expanded_furnishing_catalog.size() == 29 and expanded_furnishing_catalog.has("Atmospheric Sampling Station") and expanded_furnishing_catalog.has("Drone Parts Sorting Bench") and expanded_furnishing_catalog.has("Portable Shield Service Rack") and str(expanded_furnishing_catalog["Atmospheric Sampling Station"].get("category", "")) == "ENVIRONMENT" and str(expanded_furnishing_catalog["Drone Parts Sorting Bench"].get("manufacturer", "")) == "Vanta Salvage Cooperative" and str(expanded_furnishing_catalog["Portable Shield Service Rack"].get("occupancy", "")) == "BLOCKING"
	for furnishing_name in new_furnishing_specs:
		var furnishing_spec: Dictionary = expanded_furnishing_catalog.get(furnishing_name, {})
		if furnishing_spec.is_empty() or str(furnishing_spec.get("manufacturer", "")).is_empty() or str(furnishing_spec.get("material", "")).is_empty() or not (furnishing_spec.get("size", null) is Vector2) or not ["FLOOR", "WALL"].has(str(furnishing_spec.get("mounting", ""))) or not ["BLOCKING", "PASSABLE"].has(str(furnishing_spec.get("occupancy", ""))):
			expanded_furnishing_catalog_valid = false
	if not expanded_furnishing_catalog_valid:
		push_error("LOGIC_SMOKE_FAIL // Manufacturer-grounded physical Goliath furnishing catalog")
		quit(1)
		return
	var original_skill_unlocks: Array = state.get("jockey_skill_unlocks").duplicate()
	var original_skill_rapport := int(state.get("morrow_rapport"))
	var original_skill_history: Array = state.get("morrow_history").duplicate()
	var skill_nodes: Array = state.call("jockey_skill_node_data")
	var skill_unlock_ok := bool(state.call("unlock_jockey_skill", "signal_cartography"))
	var skill_sensor_bonus := absf(float(state.call("jockey_sensor_multiplier")) - 1.12) < 0.001
	var skill_node_count_ok := skill_nodes.size() == 15
	var original_jockey_for_skill_test: Dictionary = state.get("jockey").duplicate(true)
	var experience_unlocks: Array = state.get("jockey_skill_unlocks")
	experience_unlocks.clear()
	var experience_test_jockey: Dictionary = original_jockey_for_skill_test.duplicate(true)
	for stat_name in ["body", "mind", "perception"]:
		experience_test_jockey[stat_name] = 1
		experience_test_jockey[stat_name + "_xp"] = 0
	state.set("jockey", experience_test_jockey)
	state.call("award_jockey_experience", "body", 1000)
	state.call("award_jockey_experience", "mind", 1000)
	state.call("award_jockey_experience", "perception", 1000)
	var experience_effects_valid := absf(float(state.call("jockey_repair_multiplier")) - 1.265) < 0.001 and absf(float(state.call("jockey_command_regen_multiplier")) - 1.3552) < 0.001 and absf(float(state.call("jockey_sensor_multiplier")) - 1.3915) < 0.001
	var capstones_locked_before_regional := not bool(state.call("jockey_skill_node_unlocked", "titan_protocol")) and not bool(state.call("jockey_skill_node_unlocked", "command_overdrive")) and not bool(state.call("jockey_skill_node_unlocked", "predictive_combat_matrix")) and not bool(state.call("unlock_jockey_skill", "titan_protocol"))
	state.call("unlock_jockey_skill", "breach_conditioning")
	state.call("unlock_jockey_skill", "salvage_logistics")
	state.call("unlock_jockey_skill", "signal_cartography")
	var capstone_nodes_unlocked := bool(state.call("jockey_skill_node_unlocked", "titan_protocol")) and bool(state.call("jockey_skill_node_unlocked", "command_overdrive")) and bool(state.call("jockey_skill_node_unlocked", "predictive_combat_matrix"))
	var capstone_effects_valid := absf(float(state.call("jockey_damage_multiplier")) - (0.92 * 0.92 * 0.95 * 0.92)) < 0.001 and absf(float(state.call("jockey_command_regen_multiplier")) - 1.3552 * 1.15) < 0.001 and absf(float(state.call("jockey_sensor_multiplier")) - 1.3915 * 1.12 * 1.15) < 0.001
	var experience_nodes_unlocked := bool(state.call("jockey_skill_node_unlocked", "field_repair_protocol")) and bool(state.call("jockey_skill_node_unlocked", "command_cycle_optimization")) and bool(state.call("jockey_skill_node_unlocked", "threat_signature_analysis")) and bool(state.call("jockey_skill_node_unlocked", "adaptive_repair_technique")) and bool(state.call("jockey_skill_node_unlocked", "rapid_command_cycling")) and bool(state.call("jockey_skill_node_unlocked", "multi_spectrum_tracking")) and bool(state.call("jockey_skill_node_unlocked", "breach_endurance")) and bool(state.call("jockey_skill_node_unlocked", "operational_reserve")) and bool(state.call("jockey_skill_node_unlocked", "predictive_target_reading"))
	state.set("jockey", original_jockey_for_skill_test)
	var restored_experience_unlocks: Array = state.get("jockey_skill_unlocks")
	restored_experience_unlocks.clear()
	for skill_id in original_skill_unlocks:
		restored_experience_unlocks.append(str(skill_id))
	var restored_skill_unlocks: Array = state.get("jockey_skill_unlocks")
	restored_skill_unlocks.clear()
	for skill_id in original_skill_unlocks:
		restored_skill_unlocks.append(str(skill_id))
	state.set("morrow_rapport", original_skill_rapport)
	var restored_skill_history: Array = state.get("morrow_history")
	restored_skill_history.clear()
	for event in original_skill_history:
		restored_skill_history.append(str(event))
	if not skill_unlock_ok or not skill_sensor_bonus or not skill_node_count_ok or not experience_nodes_unlocked or not experience_effects_valid or not capstones_locked_before_regional or not capstone_nodes_unlocked or not capstone_effects_valid:
		push_error("LOGIC_SMOKE_FAIL // Stage-linked Jockey skill tree unlock and effect // skill=%s sensor=%s nodes=%s experience=%s effects=%s capstone_gate=%s capstones=%s capstone_effects=%s" % [str(skill_unlock_ok), str(skill_sensor_bonus), str(skill_node_count_ok), str(experience_nodes_unlocked), str(experience_effects_valid), str(capstones_locked_before_regional), str(capstone_nodes_unlocked), str(capstone_effects_valid)])
		quit(1)
		return
	var advanced_stats: Dictionary = state.call("calculate_mech_stats", "RANGER", "CRAWLER", "MK-4", "MK-4", "PRISM")
	var default_sensor_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "STANDARD", "MK-1", "MK-1", "VISOR")
	var expanded_products: Array = state.call("manufacturer_products")
	var seen_manufacturers: Dictionary = {}
	var last_manufacturer := ""
	var manufacturer_sections_contiguous := true
	for product in expanded_products:
		var product_manufacturer := str(product.get("manufacturer", ""))
		if product_manufacturer != last_manufacturer:
			if seen_manufacturers.has(product_manufacturer):
				manufacturer_sections_contiguous = false
			seen_manufacturers[product_manufacturer] = true
			last_manufacturer = product_manufacturer
	var prism_unlocked_before := bool(state.call("is_mech_part_unlocked", "head", "PRISM"))
	var ranger_unlocked_before := bool(state.call("is_mech_part_unlocked", "frame", "RANGER"))
	if prism_unlocked_before or ranger_unlocked_before:
		push_error("LOGIC_SMOKE_FAIL // Manufacturer part unlock gating")
		quit(1)
		return
	var original_part_credits := int(state.get("credits"))
	var original_owned_parts: Array = state.get("owned_products").duplicate()
	var original_part_mastery: Dictionary = state.get("manufacturer_part_mastery").duplicate(true)
	var original_mech_loadout: Dictionary = state.get("mech").duplicate(true)
	state.set("credits", 1000)
	var prism_purchase_ok := bool(state.call("purchase_manufacturer_product", "kestrel_prism_optic"))
	var prism_unlocked_after := bool(state.call("is_mech_part_unlocked", "head", "PRISM"))
	var prism_sensor_equipped := absf(float(state.get("mech").get("sensor_range", 0.0)) - 1.32) < 0.001
	state.set("credits", original_part_credits)
	state.set("owned_products", original_owned_parts)
	state.set("manufacturer_part_mastery", original_part_mastery)
	state.set("mech", original_mech_loadout)
	state.call("recalculate_mech_stats")
	if not prism_purchase_ok or not prism_unlocked_after or not prism_sensor_equipped:
		push_error("LOGIC_SMOKE_FAIL // Manufacturer purchase, head unlock and sensor stat equip")
		quit(1)
		return
	var purchase_failure_fixture_products: Array = state.call("manufacturer_products")
	var purchase_failure_product_id := ""
	for candidate_product in purchase_failure_fixture_products:
		var candidate_id := str(candidate_product.get("id", ""))
		if not candidate_id.is_empty() and not original_owned_parts.has(candidate_id):
			purchase_failure_product_id = candidate_id
			break
	var original_purchase_failure_path := str(state.get("profile_save_path"))
	var purchase_failure_credits := 10000
	state.set("credits", purchase_failure_credits)
	state.set("profile_save_path", "user://mj_missing_purchase_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var purchase_failure_owned_before: Array = state.get("owned_products").duplicate()
	var purchase_failure_mech_before: Dictionary = state.get("mech").duplicate(true)
	var failed_purchase_rejected := not purchase_failure_product_id.is_empty() and not bool(state.call("purchase_manufacturer_product", purchase_failure_product_id))
	var failed_purchase_rolled_back := int(state.get("credits")) == purchase_failure_credits and (state.get("owned_products") as Array) == purchase_failure_owned_before and (state.get("mech") as Dictionary) == purchase_failure_mech_before
	var equip_failure_owned := purchase_failure_owned_before.duplicate()
	if not purchase_failure_product_id.is_empty() and not equip_failure_owned.has(purchase_failure_product_id):
		equip_failure_owned.append(purchase_failure_product_id)
	state.set("owned_products", equip_failure_owned)
	var equip_failure_mech_before: Dictionary = state.get("mech").duplicate(true)
	var failed_equip_rejected := not purchase_failure_product_id.is_empty() and not bool(state.call("equip_manufacturer_product", purchase_failure_product_id))
	var failed_equip_rolled_back := (state.get("mech") as Dictionary) == equip_failure_mech_before
	var loadout_failure_mech_before: Dictionary = state.get("mech").duplicate(true)
	state.call("set_mech_loadout", {"frame":"RANGER","legs":"AERO","core":"MK-1","arms":"MK-1","head":"VISOR"})
	var failed_loadout_rolled_back := (state.get("mech") as Dictionary) == loadout_failure_mech_before
	state.set("profile_save_path", original_purchase_failure_path)
	state.set("credits", original_part_credits)
	state.set("owned_products", original_owned_parts)
	state.set("manufacturer_part_mastery", original_part_mastery)
	state.set("mech", original_mech_loadout)
	state.call("recalculate_mech_stats")
	if not failed_purchase_rejected or not failed_purchase_rolled_back or not failed_equip_rejected or not failed_equip_rolled_back or not failed_loadout_rolled_back:
		push_error("LOGIC_SMOKE_FAIL // Manufacturer purchase/equip/loadout persistence rollback // product=%s purchase=%s/%s equip=%s/%s loadout=%s" % [purchase_failure_product_id, str(failed_purchase_rejected), str(failed_purchase_rolled_back), str(failed_equip_rejected), str(failed_equip_rolled_back), str(failed_loadout_rolled_back)])
		quit(1)
		return
	var advanced_product_ids: Array[String] = ["kestrel_skyweave_frame","vanta_patchwork_frame","ashfall_breachbreaker_frame","kestrel_vectorlight_core","vanta_fieldweave_arms","ashfall_rampart_legs","kestrel_strider_frame","kestrel_aero_legs","vanta_mosaic_optic","vanta_reclaimer_core","ashfall_siege_frame","ashfall_mk5_arms","kestrel_echo_optic","vanta_mag_anchor_legs","ashfall_mk6_core","ashfall_mk6_arms"]
	state.set("credits", 7000)
	var all_advanced_parts_purchased := true
	for product_id in advanced_product_ids:
		if not bool(state.call("purchase_manufacturer_product", product_id)):
			all_advanced_parts_purchased = false
	state.call("award_equipped_manufacturer_mastery", 100)
	state.call("load_profile")
	var equipped_mastery_ids := ["ashfall_siege_frame","vanta_mag_anchor_legs","kestrel_echo_optic","ashfall_mk6_core","ashfall_mk6_arms"]
	var equipped_mastery_valid := true
	for mastery_id in equipped_mastery_ids:
		if int(state.call("manufacturer_part_mastery_xp", mastery_id)) != 100 or int(state.call("manufacturer_part_mastery_level", mastery_id)) != 2:
			equipped_mastery_valid = false
	var advanced_parts_unlocked := bool(state.call("is_mech_part_unlocked", "core", "MK-7")) and bool(state.call("is_mech_part_unlocked", "arms", "MK-7")) and bool(state.call("is_mech_part_unlocked", "legs", "RAMPART")) and bool(state.call("is_mech_part_unlocked", "frame", "SKYWEAVE")) and bool(state.call("is_mech_part_unlocked", "frame", "PATCHWORK")) and bool(state.call("is_mech_part_unlocked", "frame", "BREACHBREAKER")) and bool(state.call("is_mech_part_unlocked", "frame", "STRIDER")) and bool(state.call("is_mech_part_unlocked", "legs", "AERO")) and bool(state.call("is_mech_part_unlocked", "head", "MOSAIC")) and bool(state.call("is_mech_part_unlocked", "core", "MK-5")) and bool(state.call("is_mech_part_unlocked", "frame", "SIEGE")) and bool(state.call("is_mech_part_unlocked", "arms", "MK-5")) and bool(state.call("is_mech_part_unlocked", "head", "ECHO")) and bool(state.call("is_mech_part_unlocked", "legs", "MAG-LOCK")) and bool(state.call("is_mech_part_unlocked", "core", "MK-6")) and bool(state.call("is_mech_part_unlocked", "arms", "MK-6"))
	var avatar_preview: Node2D = load("res://robot_customizer.gd").new()
	get_root().add_child(avatar_preview)
	await process_frame
	var avatar_exposes_all_purchased_parts: bool = avatar_preview.available_body_names.has("STRIDER") and avatar_preview.available_body_names.has("SIEGE") and avatar_preview.available_body_names.has("SKYWEAVE") and avatar_preview.available_body_names.has("PATCHWORK") and avatar_preview.available_body_names.has("BREACHBREAKER") and avatar_preview.available_leg_names.has("AERO") and avatar_preview.available_leg_names.has("MAG-LOCK") and avatar_preview.available_leg_names.has("RAMPART") and avatar_preview.available_core_names.has("MK-6") and avatar_preview.available_core_names.has("MK-7") and avatar_preview.available_head_names.has("MOSAIC") and avatar_preview.available_head_names.has("ECHO") and avatar_preview.available_arm_levels.has(4) and avatar_preview.available_arm_levels.has(5) and avatar_preview.available_arm_levels.has(6)
	var avatar_preview_animates := avatar_preview.has_method("_process")
	var avatar_has_articulated_assembly := avatar_preview.has_method("_draw_mech_limb") and avatar_preview.has_method("_draw_mech_leg") and avatar_preview.has_method("_draw_mech_joint")
	avatar_preview.call("_process", 0.25)
	avatar_preview_animates = avatar_preview_animates and float(avatar_preview.get("preview_time")) > 0.0
	avatar_preview.queue_free()
	await process_frame
	var mastery_fixture: Dictionary = state.get("manufacturer_part_mastery").duplicate(true)
	mastery_fixture.erase("kestrel_skyweave_frame")
	mastery_fixture.erase("kestrel_aero_legs")
	state.set("manufacturer_part_mastery", mastery_fixture)
	var advanced_parts_stats: Dictionary = state.call("calculate_mech_stats", "SIEGE", "MAG-LOCK", "MK-6", "MK-6", "ECHO")
	var new_frame_stats: Dictionary = state.call("calculate_mech_stats", "SKYWEAVE", "AERO", "MK-1", "MK-1", "VISOR")
	var new_frame_stats_valid := absf(float(new_frame_stats.get("speed", 0.0)) - 1.2992) < 0.001 and absf(float(new_frame_stats.get("jump", 0.0)) - 1.464) < 0.001
	var cross_category_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "RAMPART", "MK-7", "MK-7", "VISOR")
	var cross_category_stats_valid := absf(float(cross_category_stats.get("speed", 0.0)) - 0.9) < 0.001 and absf(float(cross_category_stats.get("jump", 0.0)) - 0.987) < 0.001 and absf(float(cross_category_stats.get("arm_power", 0.0)) - 2.1016) < 0.001
	var advanced_stats_valid := float(advanced_parts_stats.get("speed", 0.0)) < 0.8 and float(advanced_parts_stats.get("weight", 0.0)) > 2.8 and float(advanced_parts_stats.get("sensor_range", 0.0)) > 1.5 and float(advanced_parts_stats.get("arm_power", 0.0)) > 2.6
	var articulated_part_stats: Dictionary = state.call("calculate_mech_stats", "NOVA", "AERO", "MK-1", "MK-6", "VISOR")
	var articulated_part_stats_valid := absf(float(articulated_part_stats.get("arm_reach", 0.0)) - 1.14) < 0.001 and absf(float(articulated_part_stats.get("arm_width", 0.0)) - 1.18) < 0.001 and absf(float(articulated_part_stats.get("leg_stride", 0.0)) - 1.14) < 0.001 and absf(float(articulated_part_stats.get("leg_stance", 0.0)) - 0.9) < 0.001
	state.set("credits", original_part_credits)
	state.set("owned_products", original_owned_parts)
	state.set("manufacturer_part_mastery", original_part_mastery)
	state.set("mech", original_mech_loadout)
	state.call("recalculate_mech_stats")
	state.call("save_profile")
	if expanded_products.size() < 32 or not manufacturer_sections_contiguous or not all_advanced_parts_purchased or not advanced_parts_unlocked or not advanced_stats_valid or not articulated_part_stats_valid or not new_frame_stats_valid or not cross_category_stats_valid or not equipped_mastery_valid or not avatar_exposes_all_purchased_parts or not avatar_preview_animates or not avatar_has_articulated_assembly:
		push_error("LOGIC_SMOKE_FAIL // Expanded manufacturer catalog products=%d purchased=%s unlocked=%s stats=%s new_frames=%s cross=%s mastery=%s avatar=%s animated=%s articulated=%s speed=%.4f jump=%.4f" % [expanded_products.size(), str(all_advanced_parts_purchased), str(advanced_parts_unlocked), str(advanced_stats_valid), str(new_frame_stats_valid), str(cross_category_stats_valid), str(equipped_mastery_valid), str(avatar_exposes_all_purchased_parts), str(avatar_preview_animates), str(avatar_has_articulated_assembly), float(new_frame_stats.get("speed", 0.0)), float(new_frame_stats.get("jump", 0.0))])
		quit(1)
		return
	if float(advanced_stats["sensor_range"]) <= float(default_sensor_stats["sensor_range"]) or float(advanced_stats["arm_power"]) <= float(baseline_stats["arm_power"]) or float(advanced_stats["weight"]) <= float(baseline_stats["weight"]) or expanded_products.size() < 16:
		push_error("LOGIC_SMOKE_FAIL // Expanded manufacturer parts and sensor/weight/power stat mapping")
		quit(1)
		return
	var original_jockey: Dictionary = state.get("jockey").duplicate(true)
	var test_jockey: Dictionary = original_jockey.duplicate(true)
	test_jockey["body"] = 5
	state.set("jockey", test_jockey)
	var body_multiplier := float(state.call("jockey_damage_multiplier"))
	state.set("jockey", original_jockey)
	if absf(body_multiplier - 0.92) > 0.001:
		push_error("LOGIC_SMOKE_FAIL // Jockey Body damage resistance")
		quit(1)
		return
	var full_moves: Array = state.call("get_full_mech_moves")
	var elements: Array = state.call("get_mech_move_elements")
	var pogo: Array = state.call("get_mech_pogo_moves")
	if full_moves.size() != 19 or elements.size() != 19 or pogo.size() != 19:
		push_error("LOGIC_SMOKE_FAIL // Expected 19 configured combat inputs")
		quit(1)
		return
	var quick_profile: Dictionary = state.call("move_data", "Arc Jab")
	var heavy_profile: Dictionary = state.call("move_data", "Iron Verdict")
	if int(quick_profile["startup_frames"]) >= int(heavy_profile["startup_frames"]) or float(quick_profile["hitbox"]["height"]) >= float(heavy_profile["hitbox"]["height"]) or float(quick_profile["hitbox"]["width"]) <= 0.0 or int(heavy_profile["recovery_frames"]) <= int(quick_profile["recovery_frames"]):
		push_error("LOGIC_SMOKE_FAIL // Per-move authored startup, hitbox and recovery profiles")
		quit(1)
		return
	var move_profiles_valid := true
	var move_names: Array = state.call("move_catalog_names")
	for move_name in move_names:
		var authored_move: Dictionary = state.call("move_data", str(move_name))
		var authored_hitbox: Dictionary = authored_move["hitbox"]
		if int(authored_move["startup_frames"]) < 1 or int(authored_move["active_frames"]) < 1 or int(authored_move["recovery_frames"]) < 0 or float(authored_hitbox["width"]) <= 0.0 or float(authored_hitbox["height"]) <= 0.0:
			move_profiles_valid = false
			break
	if move_names.size() != 40 or not move_profiles_valid:
		push_error("LOGIC_SMOKE_FAIL // Complete authored profile coverage for all 40 moves")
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
	var storage_spec: Dictionary = state.call("goliath_interior_object_spec", "Modular Storage Locker")
	var workstation_spec: Dictionary = state.call("goliath_interior_object_spec", "Telemetry Workstation")
	if int(storage_spec.get("cost", 0)) != 60 or int(workstation_spec.get("size", Vector2.ZERO).x) != 132 or str(storage_spec.get("manufacturer", "")) != "Kestrel Dynamics":
		push_error("LOGIC_SMOKE_FAIL // Physical Goliath interior object specifications")
		quit(1)
		return
	var original_object_goliath: Dictionary = state.get("goliath").duplicate(true)
	var original_object_credits := int(state.get("credits"))
	state.set("credits", 200)
	var object_built := bool(state.call("build_goliath_interior_object", "Modular Storage Locker", 60))
	var object_owned: Array = state.get("goliath").get("interior_objects", [])
	var object_rejected_duplicate := not bool(state.call("build_goliath_interior_object", "Modular Storage Locker", 60))
	state.set("goliath", original_object_goliath)
	state.set("credits", original_object_credits)
	if not object_built or not object_owned.has("Modular Storage Locker") or not object_rejected_duplicate:
		push_error("LOGIC_SMOKE_FAIL // Interior object purchase, ownership and duplicate protection")
		quit(1)
		return
	var interior_rollback_path := str(state.get("profile_save_path"))
	var interior_failed_build_goliath: Dictionary = (state.get("goliath") as Dictionary).duplicate(true)
	var interior_failed_build_credits := 500
	state.set("credits", interior_failed_build_credits)
	state.set("profile_save_path", "user://mj_missing_interior_build_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var interior_build_failure_rejected := not bool(state.call("build_goliath_interior_object", "Emergency Supply Locker", 95))
	var interior_build_failure_rolled_back := (state.get("goliath") as Dictionary) == interior_failed_build_goliath and int(state.get("credits")) == interior_failed_build_credits
	var interior_remove_fixture: Dictionary = interior_failed_build_goliath.duplicate(true)
	var interior_remove_objects: Array = (interior_remove_fixture.get("interior_objects", []) as Array).duplicate()
	if not interior_remove_objects.has("Telemetry Workstation"):
		interior_remove_objects.append("Telemetry Workstation")
	interior_remove_fixture["interior_objects"] = interior_remove_objects
	interior_remove_fixture["placements_2d"] = {"Telemetry Workstation":Vector2(500.0, 420.0)}
	interior_remove_fixture["rotations_90"] = {"Telemetry Workstation":true}
	var expected_interior_remove_fixture: Dictionary = interior_remove_fixture.duplicate(true)
	state.set("goliath", interior_remove_fixture)
	var interior_remove_credits := int(state.get("credits"))
	state.set("profile_save_path", "user://mj_missing_interior_remove_directory_%d/profile.cfg" % Time.get_ticks_usec())
	var interior_remove_failure_rejected := not bool(state.call("remove_goliath_interior_object", "Telemetry Workstation"))
	var interior_remove_failure_rolled_back := (state.get("goliath") as Dictionary) == expected_interior_remove_fixture and int(state.get("credits")) == interior_remove_credits
	state.set("profile_save_path", interior_rollback_path)
	state.set("goliath", interior_failed_build_goliath)
	state.set("credits", original_object_credits)
	var interior_transaction_valid := interior_build_failure_rejected and interior_build_failure_rolled_back and interior_remove_failure_rejected and interior_remove_failure_rolled_back
	if not interior_transaction_valid:
		push_error("LOGIC_SMOKE_FAIL // Interior object save rollback build=%s build_rollback=%s remove=%s remove_rollback=%s" % [str(interior_build_failure_rejected), str(interior_build_failure_rolled_back), str(interior_remove_failure_rejected), str(interior_remove_failure_rolled_back)])
		quit(1)
		return
	var sensor_spine_spec: Dictionary = state.call("goliath_module_spec", "Sensor Spine")
	var armored_bastion_spec: Dictionary = state.call("goliath_module_spec", "Armored Bastion")
	if str(sensor_spine_spec.get("manufacturer", "")) != "Kestrel Dynamics" or not sensor_spine_spec.get("install_tags", []).has("SENSOR") or int(sensor_spine_spec.get("length", 0)) != 320 or int(armored_bastion_spec.get("slots", 0)) != 2 or not armored_bastion_spec.get("install_tags", []).has("DEFENSE"):
		push_error("LOGIC_SMOKE_FAIL // Expanded manufacturer hull-section specifications")
		quit(1)
		return
	var original_goliath: Dictionary = state.get("goliath").duplicate(true)
	var room_contents_probe: Dictionary = original_goliath.duplicate(true)
	room_contents_probe["interior_objects"] = ["Modular Storage Locker"]
	room_contents_probe["placements_2d"] = {"Modular Storage Locker":Vector2(200.0, 450.0)}
	state.set("goliath", room_contents_probe)
	var command_bay_contents: Dictionary = state.call("goliath_compartment_contents", "Command Spine", 0, 0)
	var room_object_assignment_valid := (command_bay_contents.get("furnishings", []) as Array).has("Modular Storage Locker")
	var room_footprint_validation_valid := bool(state.call("goliath_compartment_contains_footprint", 0, 200.0, 82.0)) and not bool(state.call("goliath_compartment_contains_footprint", 0, 460.0, 82.0))
	state.set("goliath", original_goliath)
	var original_goliath_credits := int(state.get("credits"))
	var persistence_probe: Dictionary = original_goliath.duplicate(true)
	persistence_probe["modules"] = (persistence_probe.get("modules", []) as Array).duplicate()
	persistence_probe["modules"].append("Persistence Probe")
	persistence_probe["module_specs"] = {"Persistence Probe":{"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","length":420.0,"deck_clearance":2.8,"slots":1,"hardpoints":1,"profile":"SENSOR","install_tags":["SENSOR"]}}
	persistence_probe["interior_objects"] = ["Modular Storage Locker"]
	persistence_probe["placements_2d"] = {"Modular Storage Locker":Vector2(740.0, 410.0)}
	persistence_probe["rotations_90"] = {"Modular Storage Locker":true}
	persistence_probe["installation_integrity"] = {"Deployment Console":73}
	persistence_probe["compartment_roles"] = {"Command Spine::DECK_1::BAY_1":"COMMAND"}
	persistence_probe["compartment_partition_positions"] = {"Command Spine::D1":[480.0]}
	persistence_probe["compartment_doors"] = {"Command Spine::D1::B1->B2":false}
	state.set("goliath", persistence_probe)
	state.call("save_profile")
	state.call("load_profile")
	var restored_goliath: Dictionary = state.get("goliath")
	var goliath_persistence_valid: bool = restored_goliath.get("modules", []).has("Persistence Probe") and restored_goliath.get("module_specs", {}).has("Persistence Probe") and restored_goliath.get("interior_objects", []).has("Modular Storage Locker") and restored_goliath.get("placements_2d", {}).get("Modular Storage Locker", Vector2.ZERO) == Vector2(740.0, 410.0) and bool(restored_goliath.get("rotations_90", {}).get("Modular Storage Locker", false)) and int(restored_goliath.get("installation_integrity", {}).get("Deployment Console", 0)) == 73 and str(restored_goliath.get("compartment_roles", {}).get("Command Spine::DECK_1::BAY_1", "")) == "COMMAND" and restored_goliath.get("compartment_partition_positions", {}).has("Command Spine::D1") and not bool(restored_goliath.get("compartment_doors", {}).get("Command Spine::D1::B1->B2", true))
	state.set("goliath", original_goliath)
	state.set("credits", original_goliath_credits)
	state.call("save_profile")
	if not goliath_persistence_valid or not room_object_assignment_valid or not room_footprint_validation_valid:
		push_error("LOGIC_SMOKE_FAIL // Goliath module specs, furnishing placements, rotations, integrity, compartment plans and room contents survive profile reload")
		quit(1)
		return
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
	var removal_probe: Dictionary = original_goliath.duplicate(true)
	removal_probe["modules"] = ["Command Spine", "Fabrication Bay", "Sensor Mast", "Auxiliary Deck", "Industrial Wing"]
	removal_probe["interior_objects"] = ["Modular Storage Locker"]
	removal_probe["placements_2d"] = {"Modular Storage Locker":Vector2(3050.0, 400.0)}
	state.set("goliath", removal_probe)
	var occupied_section_removal_blocked := not bool(state.call("remove_goliath_module", "Auxiliary Deck"))
	var movable_object_placements: Dictionary = removal_probe.get("placements_2d", {}).duplicate(true)
	movable_object_placements["Modular Storage Locker"] = Vector2(3500.0, 400.0)
	removal_probe["placements_2d"] = movable_object_placements
	state.set("goliath", removal_probe)
	var later_section_removal_succeeded := bool(state.call("remove_goliath_module", "Auxiliary Deck"))
	var shifted_object_position: Vector2 = state.get("goliath").get("placements_2d", {}).get("Modular Storage Locker", Vector2.ZERO)
	var clearance_removal_probe: Dictionary = original_goliath.duplicate(true)
	clearance_removal_probe["modules"] = ["Command Spine", "Fabrication Bay", "Sensor Mast", "Auxiliary Deck", "Clearance Probe"]
	clearance_removal_probe["module_specs"] = {"Clearance Probe":{"length":420.0,"deck_clearance":2.0,"slots":1,"hardpoints":1,"install_tags":["GENERAL"]}}
	clearance_removal_probe["interior_objects"] = ["Modular Storage Locker"]
	clearance_removal_probe["placements_2d"] = {"Modular Storage Locker":Vector2(3500.0, 400.0)}
	state.set("goliath", clearance_removal_probe)
	var unsafe_hull_removal_blocked := not bool(state.call("remove_goliath_module", "Auxiliary Deck"))
	var installed_removal_probe: Dictionary = original_goliath.duplicate(true)
	installed_removal_probe["modules"] = ["Command Spine", "Fabrication Bay", "Sensor Mast", "Auxiliary Deck", "Industrial Wing"]
	installed_removal_probe["placements_2d"] = {"DEPLOYMENT CONSOLE":Vector2(3050.0, 400.0)}
	state.set("goliath", installed_removal_probe)
	var installed_section_removal_blocked := not bool(state.call("remove_goliath_module", "Auxiliary Deck"))
	var hull_removal_placement_valid := occupied_section_removal_blocked and later_section_removal_succeeded and is_equal_approx(shifted_object_position.x, 3080.0) and unsafe_hull_removal_blocked and installed_section_removal_blocked
	state.set("goliath", original_goliath)
	if not hull_removal_placement_valid:
		push_error("LOGIC_SMOKE_FAIL // Hull removal preserves and translates interior object footprints")
		quit(1)
		return
	var original_module_order: Dictionary = state.get("goliath").duplicate(true)
	var reorder_goliath: Dictionary = original_module_order.duplicate(true)
	var reorder_modules: Array = reorder_goliath.get("modules", []).duplicate()
	reorder_modules.append("Industrial Wing")
	reorder_modules.append("Command Annex")
	reorder_goliath["modules"] = reorder_modules
	state.set("goliath", reorder_goliath)
	var reordered := bool(state.call("reorder_goliath_module", "Command Annex", -1))
	var reordered_modules: Array = state.get("goliath").get("modules", [])
	var reorder_ok := reordered and str(reordered_modules[3]) == "Command Annex" and str(reordered_modules[4]) == "Industrial Wing" and not bool(state.call("reorder_goliath_module", "Command Annex", -1))
	var clearance_reorder_probe: Dictionary = original_module_order.duplicate(true)
	clearance_reorder_probe["modules"] = ["Command Spine", "Fabrication Bay", "Sensor Mast", "Industrial Wing", "Clearance Probe"]
	clearance_reorder_probe["module_specs"] = {"Clearance Probe":{"length":420.0,"deck_clearance":2.0,"slots":1,"hardpoints":1,"install_tags":["GENERAL"]}}
	clearance_reorder_probe["interior_objects"] = ["Modular Storage Locker"]
	clearance_reorder_probe["placements_2d"] = {"Modular Storage Locker":Vector2(3020.0, 400.0)}
	state.set("goliath", clearance_reorder_probe)
	var unsafe_hull_reorder_blocked := not bool(state.call("reorder_goliath_module", "Clearance Probe", -1))
	state.set("goliath", original_goliath)
	var custom_hull_original: Dictionary = state.get("goliath").duplicate(true)
	var original_custom_hull_credits := int(state.get("credits"))
	state.set("credits", 5000)
	var custom_hull_credits := int(state.get("credits"))
	var dense_sixty_four_contour: Array[float] = []
	for contour_index in range(64):
		dense_sixty_four_contour.append(sin(float(contour_index) * PI / 63.0) * 35.0 - 20.0)
	var dense_sixty_four_created := bool(state.call("commission_custom_goliath_section", "Dense Contour Survey", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dense_sixty_four_contour))
	var dense_sixty_four_spec: Dictionary = state.call("goliath_module_spec", "Dense Contour Survey")
	var dense_sixty_four_removed := bool(state.call("remove_goliath_module", "Dense Contour Survey"))
	var dual_upper_contour: Array[float] = [80.0, 80.0, 80.0, 80.0, 80.0, 80.0, 80.0]
	var dual_contour_x: Array[float] = [0.0, 12.0, 28.0, 50.0, 72.0, 88.0, 100.0]
	var dual_lower_contour: Array[float] = [120.0, 120.0, 0.0, 120.0, 120.0, 120.0, 120.0]
	var dual_lower_contour_x: Array[float] = [0.0, 10.0, 20.0, 30.0, 50.0, 80.0, 100.0]
	var dual_contour_created := bool(state.call("commission_custom_goliath_section", "Dual Contour Survey", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dual_upper_contour, dual_contour_x, dual_lower_contour, 2, dual_lower_contour_x))
	var dual_contour_spec: Dictionary = state.call("goliath_module_spec", "Dual Contour Survey")
	var dual_lower_interpolation := is_equal_approx(float(state.call("_goliath_contour_offset_at", dual_contour_spec, "geometry_lower_contour", 92.0)), 0.0)
	var lower_vertex_footprint_clearance := is_zero_approx(float(state.call("goliath_module_clearance_for_footprint", "Dual Contour Survey", 80.0, 20.0)))
	var dual_contour_removed := bool(state.call("remove_goliath_module", "Dual Contour Survey"))
	var mismatched_lower_contour_rejected := not bool(state.call("commission_custom_goliath_section", "Mismatched Lower", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dual_upper_contour, dual_contour_x, [0.0, 10.0, 20.0]))
	var invalid_lower_contour_rejected := not bool(state.call("commission_custom_goliath_section", "Invalid Lower", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dual_upper_contour, dual_contour_x, [0.0, 10.0, 20.0, 130.0, 20.0, 10.0, 0.0]))
	var mismatched_lower_x_rejected := not bool(state.call("commission_custom_goliath_section", "Mismatched Lower X", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dual_upper_contour, dual_contour_x, dual_lower_contour, 2, [0.0, 50.0]))
	var crossed_lower_x_rejected := not bool(state.call("commission_custom_goliath_section", "Crossed Lower X", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, dual_upper_contour, dual_contour_x, dual_lower_contour, 2, [0.0, 20.0, 15.0, 30.0, 50.0, 80.0, 100.0]))
	var custom_hull_created := bool(state.call("commission_custom_goliath_section", "Aster Survey Wing", "Kestrel Dynamics", "Sensor Composite", 560.0, 340.0, 3.1, 2, "SENSOR", "UNIVERSAL", "SENSOR"))
	var custom_hull_mismatch_rejected := not bool(state.call("commission_custom_goliath_section", "Mismatch Adapter", "Vanta Salvage Cooperative", "Recovered Rail Alloy", 420.0, 300.0, 2.8, 1, "CARGO", "INDUSTRIAL", "UNIVERSAL"))
	var custom_hull_joint_offset_rejected := not bool(state.call("commission_custom_goliath_section", "Offset Coupler", "Vanta Salvage Cooperative", "Recovered Rail Alloy", 420.0, 300.0, 2.8, 1, "CARGO", "SENSOR", "INDUSTRIAL", [], {"front_offset":0.8}))
	var custom_hull_match_accepted := bool(state.call("commission_custom_goliath_section", "Sensor Coupler", "Vanta Salvage Cooperative", "Recovered Rail Alloy", 420.0, 300.0, 2.8, 1, "CARGO", "SENSOR", "INDUSTRIAL", [], {"front_offset":0.2,"front_angle":5.0,"passage_width":2.6}))
	var custom_hull_spec: Dictionary = state.call("goliath_module_spec", "Aster Survey Wing")
	var custom_hull_coupler_spec: Dictionary = state.call("goliath_module_spec", "Sensor Coupler")
	var custom_geometry_parts: Array = ["SIDE POD", "REINFORCED SPINE", "SENSOR MAST", "CARGO RAIL", "DOCKING GANTRY", "DEFENSE BULKHEAD"]
	var custom_geometry_created := bool(state.call("commission_custom_goliath_section", "Composite Survey Module", "Kestrel Dynamics", "Sensor Composite", 420.0, 300.0, 2.8, 1, "SENSOR", "INDUSTRIAL", "UNIVERSAL", custom_geometry_parts, {}, [-30.0, -22.0, -10.0, 10.0, 4.0, -15.0, -20.0], [], [], 5))
	var custom_geometry_spec: Dictionary = state.call("goliath_module_spec", "Composite Survey Module")
	var invalid_geometry_layer_count_rejected := not bool(state.call("commission_custom_goliath_section", "Excessive Reinforcement", "Kestrel Dynamics", "Sensor Composite", 420.0, 300.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, [], [], [], 9))
	var nine_vertex_contour: Array[float] = [-40.0, -25.0, -5.0, 12.0, 28.0, 18.0, 4.0, -12.0, -30.0]
	var nine_vertex_hull_created := bool(state.call("commission_custom_goliath_section", "Nine Vertex Survey", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, nine_vertex_contour))
	var nine_vertex_hull_spec: Dictionary = state.call("goliath_module_spec", "Nine Vertex Survey")
	var sixteen_vertex_contour: Array[float] = []
	for contour_index in range(65):
		sixteen_vertex_contour.append(0.0)
	var oversized_contour_rejected := not bool(state.call("commission_custom_goliath_section", "Oversized Contour", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, sixteen_vertex_contour))
	var sixty_five_vertex_rejected := not bool(state.call("commission_custom_goliath_section", "Sixty Five Vertex", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, sixteen_vertex_contour))
	var nonnumeric_contour_rejected := not bool(state.call("commission_custom_goliath_section", "Nonnumeric Contour", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, ["0", 0.0, 0.0]))
	var oversized_component_list_rejected := not bool(state.call("commission_custom_goliath_section", "Oversized Components", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", ["SIDE POD", "REINFORCED SPINE", "SENSOR MAST", "CARGO RAIL", "DOCKING GANTRY", "DEFENSE BULKHEAD", "SIDE POD"]))
	var nine_vertex_hull_removed := bool(state.call("remove_goliath_module", "Nine Vertex Survey"))
	var freeform_contour_x: Array[float] = [0.0, 8.0, 27.0, 46.0, 58.0, 82.0, 100.0]
	var freeform_hull_created := bool(state.call("commission_custom_goliath_section", "Freeform Survey Wing", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, [-30.0, -22.0, -10.0, 10.0, 4.0, -15.0, -20.0], freeform_contour_x))
	var freeform_hull_spec: Dictionary = state.call("goliath_module_spec", "Freeform Survey Wing")
	var invalid_freeform_order_rejected := not bool(state.call("commission_custom_goliath_section", "Crossed Freeform Wing", "Kestrel Dynamics", "Sensor Composite", 460.0, 320.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", [], {}, [-30.0, -22.0, -10.0, 10.0, 4.0, -15.0, -20.0], [0.0, 20.0, 15.0, 46.0, 58.0, 82.0, 100.0]))
	var freeform_hull_removed := bool(state.call("remove_goliath_module", "Freeform Survey Wing"))
	var duplicate_geometry_rejected := not bool(state.call("commission_custom_goliath_section", "Duplicate Geometry", "Kestrel Dynamics", "Sensor Composite", 420.0, 300.0, 2.8, 1, "SENSOR", "UNIVERSAL", "UNIVERSAL", ["SIDE POD", "SIDE POD"]))
	var custom_hull_tail_accepted := bool(state.call("commission_custom_goliath_section", "Industrial Tail", "Ashfall Forgeworks", "Reinforced Foundry Steel", 420.0, 300.0, 2.8, 1, "INDUSTRIAL", "INDUSTRIAL", "UNIVERSAL"))
	var incompatible_joint_removal_blocked := not bool(state.call("remove_goliath_module", "Sensor Coupler"))
	var custom_hull_sequence: Array = state.get("goliath").get("modules", [])
	var custom_hull_valid: bool = custom_hull_created and custom_hull_match_accepted and custom_hull_joint_offset_rejected and custom_hull_mismatch_rejected and custom_hull_tail_accepted and incompatible_joint_removal_blocked and custom_hull_sequence.has("Aster Survey Wing") and custom_hull_sequence.has("Sensor Coupler") and custom_hull_sequence.has("Industrial Tail") and custom_geometry_created and int(custom_geometry_spec.get("geometry_layers", 0)) == 5 and invalid_geometry_layer_count_rejected and custom_geometry_spec.get("geometry_parts", []).size() == 6 and custom_geometry_spec.get("geometry_parts", []).has("SENSOR MAST") and custom_geometry_spec.get("geometry_parts", []).has("DOCKING GANTRY") and custom_geometry_spec.get("geometry_parts", []).has("DEFENSE BULKHEAD") and custom_geometry_spec.get("geometry_contour", []).size() == 7 and is_equal_approx(float(custom_geometry_spec.get("geometry_contour", [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])[3]), 10.0) and nine_vertex_hull_created and nine_vertex_hull_removed and nine_vertex_hull_spec.get("geometry_contour", []).size() == 9 and is_equal_approx(float(nine_vertex_hull_spec.get("geometry_contour", [0.0])[4]), 28.0) and freeform_hull_created and freeform_hull_removed and invalid_freeform_order_rejected and freeform_hull_spec.get("geometry_contour_x", []).size() == 7 and is_equal_approx(float(freeform_hull_spec.get("geometry_contour_x", [0.0])[2]), 27.0) and oversized_contour_rejected and dense_sixty_four_created and dense_sixty_four_removed and dense_sixty_four_spec.get("geometry_contour", []).size() == 64 and dual_contour_created and dual_contour_removed and dual_contour_spec.get("geometry_lower_contour", []).size() == 7 and dual_contour_spec.get("geometry_contour_x", []).size() == 7 and dual_contour_spec.get("geometry_lower_contour_x", []).size() == 7 and is_equal_approx(float(dual_contour_spec.get("geometry_lower_contour_x", [0.0, 0.0, 0.0])[2]), 20.0) and dual_lower_interpolation and lower_vertex_footprint_clearance and mismatched_lower_contour_rejected and invalid_lower_contour_rejected and mismatched_lower_x_rejected and crossed_lower_x_rejected and sixty_five_vertex_rejected and nonnumeric_contour_rejected and oversized_component_list_rejected and duplicate_geometry_rejected and float(custom_hull_spec.get("length", 0.0)) == 560.0 and str(custom_hull_spec.get("profile", "")) == "SENSOR" and str(custom_hull_spec.get("rear_connector", "")) == "SENSOR" and is_equal_approx(float(custom_hull_coupler_spec.get("front_port_offset", -1.0)), 0.2) and is_equal_approx(float(custom_hull_coupler_spec.get("front_port_angle", -1.0)), 5.0) and is_equal_approx(float(custom_hull_coupler_spec.get("front_port_width", -1.0)), 2.6) and custom_hull_spec.get("install_tags", []).has("SENSOR") and int(state.get("credits")) < custom_hull_credits
	var invalid_custom_hull := not bool(state.call("commission_custom_goliath_section", "Bad Section", "Unknown Manufacturer", "Unknown Alloy", 120.0, 90.0, 1.0, 0, "INVALID"))
	var reserved_custom_hull_rejected := not bool(state.call("commission_custom_goliath_section", "Auxiliary Deck", "Kestrel Dynamics", "Lattice Alloy", 420.0, 300.0, 2.8, 1, "LATTICE"))
	var custom_hull_ship_length := float(state.call("goliath_ship_length"))
	var custom_hull_removed := bool(state.call("remove_goliath_module", "Aster Survey Wing"))
	var custom_hull_removal_valid: bool = custom_hull_removed and not state.get("goliath").get("modules", []).has("Aster Survey Wing") and not state.get("goliath").get("module_specs", {}).has("Aster Survey Wing") and custom_hull_ship_length > 3000.0
	state.set("goliath", custom_hull_original)
	state.set("credits", original_custom_hull_credits)
	state.set("goliath", original_module_order)
	if not reorder_ok or not unsafe_hull_reorder_blocked:
		push_error("LOGIC_SMOKE_FAIL // Modular Goliath hull section ordering and furnishing clearance protection")
		quit(1)
		return
	var saved_credits: int = int(state.get("credits"))
	var saved_goliath: Dictionary = state.get("goliath").duplicate(true)
	var saved_jockey: Dictionary = state.get("jockey").duplicate(true)
	state.set("credits", 1000)
	if not custom_hull_valid or not invalid_custom_hull or not reserved_custom_hull_rejected or not custom_hull_removal_valid:
		push_error("CUSTOM_HULL_DIAGNOSTIC // valid=%s invalid=%s reserved=%s removal=%s created=%s mismatch=%s offset=%s match=%s geometry=%s duplicate=%s tail=%s blocked=%s sequence=%s credits=%d/%d" % [str(custom_hull_valid), str(invalid_custom_hull), str(reserved_custom_hull_rejected), str(custom_hull_removal_valid), str(custom_hull_created), str(custom_hull_mismatch_rejected), str(custom_hull_joint_offset_rejected), str(custom_hull_match_accepted), str(custom_geometry_created), str(duplicate_geometry_rejected), str(custom_hull_tail_accepted), str(incompatible_joint_removal_blocked), str(custom_hull_sequence) + " dense=%s/%s/%d oversized=%s sixtyfive=%s" % [str(dense_sixty_four_created), str(dense_sixty_four_removed), dense_sixty_four_spec.get("geometry_contour", []).size(), str(oversized_contour_rejected), str(sixty_five_vertex_rejected)], int(state.get("credits")), custom_hull_credits])
		push_error("LOGIC_SMOKE_FAIL // Custom hull fabrication dimensions, manufacturer, profile, capacity and persistence")
		quit(1)
		return
	if not bool(state.call("install_goliath_module", "Armored Bastion", 700)):
		push_error("LOGIC_SMOKE_FAIL // Manufacturer hull module purchase")
		quit(1)
		return
	var bastion_spec: Dictionary = state.call("goliath_module_spec", "Armored Bastion")
	if int(state.call("goliath_installation_capacity")) != 8 or absf(float(state.call("goliath_ship_length")) - 3360.0) > 0.001 or str(bastion_spec.get("manufacturer", "")) != "Ashfall Forgeworks":
		push_error("LOGIC_SMOKE_FAIL // Hull module slots, geometry or manufacturer metadata")
		quit(1)
		return
	if not bool(state.call("build_goliath_installation", "Shield Projector", 180)) or bool(state.call("remove_goliath_module", "Armored Bastion")):
		push_error("LOGIC_SMOKE_FAIL // Hull removal must preserve installed system compatibility")
		quit(1)
		return
	if not bool(state.call("dismantle_goliath_installation", "Shield Projector")) or not bool(state.call("remove_goliath_module", "Armored Bastion")):
		push_error("LOGIC_SMOKE_FAIL // Safe hull module removal and refund")
		quit(1)
		return
	if int(state.call("goliath_installation_capacity")) != 6 or absf(float(state.call("goliath_ship_length")) - 3000.0) > 0.001:
		push_error("LOGIC_SMOKE_FAIL // Hull module removal geometry and hardpoint recalculation")
		quit(1)
		return
	state.set("credits", saved_credits)
	state.set("goliath", saved_goliath)
	state.set("jockey", saved_jockey)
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
	var goliath_touch_focus_release := false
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
		if scene_path == "res://network_lobby.tscn":
			var local_host_button_valid := instance.find_child("HostAddressInput", true, false) is LineEdit and instance.find_child("NetworkPortInput", true, false) is SpinBox and instance.find_child("LanDiscoverButton", true, false) is Button and instance.find_child("LanHostList", true, false) is OptionButton
			var local_join_button_valid := false
			for child in instance.find_children("*", "Button", true, false):
				if child is Button and child.text == "JOIN BOUNTY MATCH":
					local_join_button_valid = true
					break
			var public_matchmaking_deferred := instance.find_child("MatchmakingServiceEndpoint", true, false) == null and instance.find_child("QuickMatchButton", true, false) == null and instance.find_child("CancelMatchmakingButton", true, false) == null
			if not local_host_button_valid or not local_join_button_valid or not public_matchmaking_deferred:
				push_error("SCENE_SMOKE_FAIL // Offline/local Bounty lobby host=%s join=%s public_service_deferred=%s" % [str(local_host_button_valid), str(local_join_button_valid), str(public_matchmaking_deferred)])
				quit(1)
				return
		if scene_path == "res://robot_customizer.tscn":
			var original_preview_mech: Dictionary = state.mech.duplicate(true)
			state.mech["arm_reach"] = 1.14
			state.mech["arm_width"] = 1.15
			state.mech["leg_stride"] = 1.1
			state.mech["leg_stance"] = 0.95
			var preview_geometry: Dictionary = instance.call("_preview_geometry_scales")
			var preview_geometry_valid := absf(float(preview_geometry.get("arm_reach", 0.0)) - 1.14) < 0.001 and absf(float(preview_geometry.get("arm_width", 0.0)) - 1.15) < 0.001 and absf(float(preview_geometry.get("leg_stride", 0.0)) - 1.1) < 0.001 and absf(float(preview_geometry.get("leg_stance", 0.0)) - 0.95) < 0.001
			state.set("mech", original_preview_mech)
			if not preview_geometry_valid:
				push_error("SCENE_SMOKE_FAIL // Avatar lab preview does not reflect equipped arm and leg geometry")
				quit(1)
				return
		if scene_path == "res://campaign.tscn":
			var campaign_touch_press := InputEventScreenTouch.new()
			campaign_touch_press.index = 11
			campaign_touch_press.position = Vector2(160, 530)
			campaign_touch_press.pressed = true
			instance.call("_input", campaign_touch_press)
			var campaign_touch_drag := InputEventScreenDrag.new()
			campaign_touch_drag.index = 11
			campaign_touch_drag.position = Vector2(248, 618)
			instance.call("_input", campaign_touch_drag)
			var campaign_joystick_valid := float(instance.get("touch_axis")) > 0.95 and float(instance.get("touch_vertical")) > 0.95
			var campaign_touch_release := InputEventScreenTouch.new()
			campaign_touch_release.index = 11
			campaign_touch_release.position = Vector2(248, 618)
			campaign_touch_release.pressed = false
			instance.call("_input", campaign_touch_release)
			var campaign_action_buttons := 0
			for child in instance.get_children():
				if child is CanvasLayer:
					for control in child.get_children():
						if control is Button and ["A", "B"].has(str(control.text)):
							campaign_action_buttons += 1
			var campaign_moves: Array = state.call("get_full_mech_moves")
			instance.set("mission_mode", false)
			instance.set("strike_cooldown_timer", 0.0)
			instance.call("_strike", 4)
			var campaign_b_slot := str(instance.get("pending_move_name")) == str(campaign_moves[4])
			var campaign_b_move: Dictionary = state.call("move_data", str(campaign_moves[4]))
			var campaign_startup_synced := bool(instance.get("pending_strike")) and absf(float(instance.get("pending_strike_timer")) - float(campaign_b_move.get("startup_frames", 1)) / 60.0) < 0.001
			instance.set("pending_strike", false)
			instance.set("strike_cooldown_timer", 0.0)
			instance.call("_strike", 8)
			var campaign_crouch_slot := str(instance.get("pending_move_name")) == str(campaign_moves[8])
			instance.set("pending_strike", false)
			instance.set("strike_cooldown_timer", 0.0)
			instance.call("_strike", 10)
			var campaign_air_slot := str(instance.get("pending_move_name")) == str(campaign_moves[10])
			var campaign_saved_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var campaign_touch_enemies: Array[Dictionary] = [{"x":float(instance.get("player").x) + 38.0,"y":float(instance.get("player").y),"hp":120.0,"name":"SMOKE PATROL","boss":false}]
			instance.set("enemies", campaign_touch_enemies)
			instance.call("_begin_touch_action", 0)
			instance.call("_update_touch_action_context", 0.3)
			var campaign_grab_valid: bool = bool(instance.get("touch_grab"))
			instance.call("_release_touch_action", 0)
			instance.call("_begin_touch_action", 1)
			instance.set("touch_axis", 1.0)
			instance.call("_update_touch_action_context", 0.3)
			var campaign_guard_valid := bool(instance.get("touch_guarding"))
			instance.call("_release_touch_action", 1)
			instance.set("enemies", campaign_saved_enemies)
			if not campaign_joystick_valid or campaign_action_buttons != 2 or not campaign_b_slot or not campaign_crouch_slot or not campaign_air_slot or not campaign_grab_valid or not campaign_guard_valid:
				push_error("LOGIC_SMOKE_FAIL // Campaign joystick=%s buttons=%d Bslot=%s crouch=%s air=%s grab=%s guard=%s" % [str(campaign_joystick_valid), campaign_action_buttons, str(campaign_b_slot), str(campaign_crouch_slot), str(campaign_air_slot), str(campaign_grab_valid), str(campaign_guard_valid)])
				quit(1)
				return
			instance.call("_resolve_campaign_strike", "Charged Nova", false)
			var charged_move: Dictionary = state.call("move_data", "Charged Nova")
			var charged_mech_profile: Dictionary = state.get("mech")
			var charged_hitbox_profile := CombatHitbox.profile(charged_move, charged_mech_profile)
			var campaign_active_synced := absf(float(instance.get("strike_flash_timer")) - float(charged_move.get("active_frames", 4)) / 60.0) < 0.001 and absf(float(instance.get("strike_flash_width")) - float(charged_hitbox_profile.get("width", 0.0))) < 0.001 and absf(float(instance.get("strike_flash_height")) - float(charged_hitbox_profile.get("height", 0.0))) < 0.001 and Vector2(instance.get("strike_flash_offset")).distance_to(Vector2(charged_hitbox_profile.get("offset", Vector2.ZERO))) <= 0.001
			instance.call("_resolve_campaign_strike", "Starfall Barrage", false)
			instance.call("_resolve_campaign_strike", "Static Snare", false)
			var campaign_shots: Array = instance.get("projectiles")
			var campaign_player_shots := 0
			for shot in campaign_shots:
				if str(shot.get("owner", "ENEMY")) == "PLAYER":
					campaign_player_shots += 1
			var campaign_traps: Array = instance.get("player_traps")
			var campaign_pre_telegraph_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var campaign_player_position: Vector2 = instance.get("player")
			var campaign_boss_test_enemies: Array[Dictionary] = [{"x":campaign_player_position.x + 160.0,"y":campaign_player_position.y,"hp":220.0,"max_hp":220.0,"boss":true,"name":"SMOKE WARDEN","attack_timer":0.5}]
			instance.set("enemies", campaign_boss_test_enemies)
			instance.call("_update_enemies", 0.1)
			var campaign_telegraph_enemies: Array = instance.get("enemies")
			var campaign_boss_telegraph := not campaign_telegraph_enemies.is_empty() and bool(campaign_telegraph_enemies[0].get("attack_telegraph", false))
			var campaign_pre_boss_projectiles: Array = instance.get("projectiles").duplicate(true)
			var campaign_pre_morrow_history: Array = state.get("morrow_history").duplicate(true)
			var campaign_pre_morrow_rapport: int = int(state.get("morrow_rapport"))
			var campaign_phase_two_bosses: Array[Dictionary] = [{"x":campaign_player_position.x + 160.0,"y":campaign_player_position.y,"hp":90.0,"max_hp":220.0,"boss":true,"name":"WARDEN PRIME","attack_timer":1.5,"boss_phase":1,"phase_count":3}]
			instance.set("projectiles", [])
			instance.set("enemies", campaign_phase_two_bosses)
			instance.call("_update_enemies", 0.1)
			var campaign_phase_transition_enemies: Array = instance.get("enemies")
			var campaign_phase_transition_valid := not campaign_phase_transition_enemies.is_empty() and int(campaign_phase_transition_enemies[0].get("boss_phase", 0)) == 2 and str(instance.get("notice")).contains("PHASE TWO")
			var campaign_morrow_event_valid := str(state.call("morrow_recent_event")).contains("Boss phase escalation observed")
			instance.call("_update_enemies", 1.0)
			var campaign_phase_two_shots: Array = instance.get("projectiles")
			var campaign_phase_two_enemy_shots: Array = []
			for phase_shot in campaign_phase_two_shots:
				if str(phase_shot.get("owner", "ENEMY")) == "ENEMY":
					campaign_phase_two_enemy_shots.append(phase_shot)
			var campaign_phase_two_attack_valid := campaign_phase_two_enemy_shots.size() == 4 and float(campaign_phase_two_enemy_shots[0].get("damage", 0.0)) >= 19.0
			var phase_three_fixture: Array[Dictionary] = campaign_phase_transition_enemies.duplicate(true)
			phase_three_fixture[0]["hp"] = 50.0
			phase_three_fixture[0]["attack_timer"] = 1.5
			instance.set("enemies", phase_three_fixture)
			var campaign_phase_three_projectiles: Array = instance.get("projectiles")
			campaign_phase_three_projectiles.clear()
			instance.call("_update_enemies", 0.1)
			var campaign_phase_three_enemies: Array = instance.get("enemies")
			var campaign_phase_three_transition_valid := not campaign_phase_three_enemies.is_empty() and int(campaign_phase_three_enemies[0].get("boss_phase", 0)) == 3 and str(instance.get("notice")).contains("PHASE THREE")
			instance.call("_update_enemies", 1.0)
			var campaign_phase_three_shots: Array = instance.get("projectiles")
			var campaign_phase_three_enemy_shots: Array = []
			for phase_three_shot in campaign_phase_three_shots:
				if str(phase_three_shot.get("owner", "ENEMY")) == "ENEMY":
					campaign_phase_three_enemy_shots.append(phase_three_shot)
			var campaign_phase_three_attack_valid := campaign_phase_three_enemy_shots.size() == 6 and float(campaign_phase_three_enemy_shots[0].get("damage", 0.0)) >= 24.0
			var phase_three_archetypes := [{"name":"SALVAGE HARVESTER","shots":7},{"name":"FOUNDRY COLOSSUS","shots":5},{"name":"MERIDIAN GATEKEEPER","shots":7},{"name":"MERIDIAN CORE AVATAR","shots":7},{"name":"UNKNOWN BOSS","shots":5}]
			var phase_three_archetypes_valid := true
			for archetype_case in phase_three_archetypes:
				var archetype_bosses: Array[Dictionary] = [{"x":campaign_player_position.x + 160.0,"y":campaign_player_position.y,"hp":50.0,"max_hp":220.0,"boss":true,"name":str(archetype_case["name"]),"attack_timer":1.5,"boss_phase":2,"phase_count":3}]
				instance.set("enemies", archetype_bosses)
				var archetype_projectiles: Array = instance.get("projectiles")
				archetype_projectiles.clear()
				instance.call("_update_enemies", 0.1)
				instance.call("_update_enemies", 1.0)
				var archetype_enemy_shots := 0
				for archetype_shot in instance.get("projectiles"):
					if str(archetype_shot.get("owner", "ENEMY")) == "ENEMY":
						archetype_enemy_shots += 1
				if archetype_enemy_shots != int(archetype_case["shots"]):
					phase_three_archetypes_valid = false
			instance.set("projectiles", campaign_pre_boss_projectiles)
			instance.set("enemies", campaign_pre_telegraph_enemies)
			var campaign_morrow_history: Array = state.get("morrow_history")
			campaign_morrow_history.clear()
			campaign_morrow_history.append_array(campaign_pre_morrow_history)
			state.set("morrow_rapport", campaign_pre_morrow_rapport)
			state.call("save_profile")
			if campaign_player_shots != 4 or campaign_traps.size() != 1 or not campaign_startup_synced or not campaign_active_synced or not campaign_boss_telegraph or not campaign_phase_transition_valid or not campaign_phase_two_attack_valid or not campaign_phase_three_transition_valid or not campaign_phase_three_attack_valid or not phase_three_archetypes_valid or not campaign_morrow_event_valid:
				push_error("CAMPAIGN_DIAGNOSTIC // shots=%d traps=%d startup=%s active=%s telegraph=%s phase_transition=%s phase_attack=%s phase3_transition=%s phase3_attack=%s phase3_archetypes=%s transition_enemies=%s phase_shots=%s phase3_shots=%s notice=%s" % [campaign_player_shots, campaign_traps.size(), str(campaign_startup_synced), str(campaign_active_synced), str(campaign_boss_telegraph), str(campaign_phase_transition_valid), str(campaign_phase_two_attack_valid), str(campaign_phase_three_transition_valid), str(campaign_phase_three_attack_valid), str(phase_three_archetypes_valid), str(campaign_phase_transition_enemies), str(campaign_phase_two_shots), str(campaign_phase_three_shots), str(instance.get("notice"))])
				push_error("SCENE_SMOKE_FAIL // Campaign projectile, barrage, trap, synchronized hitboxes and boss telegraph")
				quit(1)
				return
		if scene_path == "res://lane_battler.tscn":
			var authored_column_library: Array = instance.call("battlefield_column_presets")
			var authored_column_names: Dictionary = {}
			var authored_column_shapes_valid := true
			var regional_column_names := ["KESTREL RELAY CROWN", "KESTREL SIGNAL CAUSEWAY", "VANTA SCRAP TRENCH", "VANTA TETHER YARD", "ASHFALL SLAG APPROACH", "ASHFALL MAG-LOCK SPAN", "NULL MERIDIAN SHARDWAY", "NULL MERIDIAN BLACK VEIL"]
			var regional_columns_valid := true
			var gravity_column_count := 0
			var ion_column_count := 0
			var radiation_column_count := 0
			var overcharge_column_count := 0
			var emp_column_count := 0
			var repair_column_count := 0
			for preset in authored_column_library:
				var preset_name := str(preset.get("name", ""))
				var preset_lanes: Array = preset.get("lanes", [])
				if preset_name.is_empty() or authored_column_names.has(preset_name) or preset_lanes.size() != 4:
					authored_column_shapes_valid = false
				for lane_type in preset_lanes:
					if not ["OPEN", "COVER", "HAZARD", "BOOST", "GRAVITY", "ION", "RADIATION", "OVERCHARGE", "EMP", "REPAIR"].has(str(lane_type)):
						authored_column_shapes_valid = false
				if preset_lanes.has("GRAVITY"):
					gravity_column_count += 1
				if preset_lanes.has("ION"):
					ion_column_count += 1
				if preset_lanes.has("RADIATION"):
					radiation_column_count += 1
				if preset_lanes.has("OVERCHARGE"):
					overcharge_column_count += 1
				if preset_lanes.has("EMP"):
					emp_column_count += 1
				if preset_lanes.has("REPAIR"):
					repair_column_count += 1
				authored_column_names[preset_name] = true
			for regional_column_name in regional_column_names:
				if not authored_column_names.has(regional_column_name):
					regional_columns_valid = false
			var gravity_speed_multiplier := float(instance.call("_terrain_speed_multiplier", "GRAVITY"))
			var boost_speed_multiplier := float(instance.call("_terrain_speed_multiplier", "BOOST"))
			var ion_energy_multiplier := float(instance.call("_terrain_energy_multiplier", "ION"))
			var radiation_damage := int(instance.call("_terrain_pilot_damage", "RADIATION"))
			var overcharge_energy_multiplier := float(instance.call("_terrain_energy_multiplier", "OVERCHARGE"))
			var emp_energy_multiplier := float(instance.call("_terrain_energy_multiplier", "EMP"))
			var emp_speed_multiplier := float(instance.call("_terrain_speed_multiplier", "EMP"))
			var repair_amount := int(instance.call("_terrain_pilot_repair", "REPAIR"))
			var radiation_terrain_valid := radiation_column_count == 11 and radiation_damage == 4 and int(instance.call("_terrain_pilot_damage", "OPEN")) == 0
			var advanced_terrain_valid := overcharge_column_count == 6 and emp_column_count == 7 and repair_column_count == 4 and repair_amount == 5 and absf(overcharge_energy_multiplier - 1.45) < 0.001 and absf(emp_energy_multiplier - 0.65) < 0.001 and absf(emp_speed_multiplier - 0.78) < 0.001
			var gravity_terrain_valid := gravity_column_count == 15 and ion_column_count == 13 and absf(gravity_speed_multiplier - 0.65) < 0.001 and absf(boost_speed_multiplier - 1.35) < 0.001 and absf(ion_energy_multiplier - 0.5) < 0.001 and radiation_terrain_valid and advanced_terrain_valid
			var selected_columns: Array = instance.get("battlefield_columns")
			var unique_columns: Dictionary = {}
			for column_name in selected_columns:
				unique_columns[str(column_name)] = true
			var connector_positions: Array = instance.call("battlefield_connector_positions")
			var connector_layout_valid := connector_positions.size() == 2 and float(connector_positions[0]) != float(connector_positions[1]) and float(connector_positions[0]) >= 380.0 and float(connector_positions[1]) <= 910.0
			instance.set("pilot_position", Vector2(float(connector_positions[0]), 445.0))
			var connector_lane_access_valid := bool(instance.call("_pilot_near_lane_connector"))
			instance.set("pilot_position", Vector2(650.0, 445.0))
			var open_road_lane_change_blocked := not bool(instance.call("_pilot_near_lane_connector"))
			instance.set("pilot_position", Vector2(430.0, 445.0))
			if authored_column_library.size() != 40 or authored_column_names.size() != 40 or not regional_columns_valid or not authored_column_shapes_valid or not gravity_terrain_valid or selected_columns.size() != 4 or unique_columns.size() != 4 or not connector_layout_valid or not connector_lane_access_valid or not open_road_lane_change_blocked:
				push_error("LOGIC_SMOKE_FAIL // columns=%d names=%d regional=%s shapes=%s gravity=%d ion=%d radiation=%d damage=%d overcharge=%d emp=%d repair=%d repair_amount=%d advanced=%s terrain=%s selected=%d unique=%d connector=%s access=%s blocked=%s" % [authored_column_library.size(),authored_column_names.size(),str(regional_columns_valid),str(authored_column_shapes_valid),gravity_column_count,ion_column_count,radiation_column_count,radiation_damage,overcharge_column_count,emp_column_count,repair_column_count,repair_amount,str(advanced_terrain_valid),str(gravity_terrain_valid),selected_columns.size(),unique_columns.size(),str(connector_layout_valid),str(connector_lane_access_valid),str(open_road_lane_change_blocked)])
				quit(1)
				return
			var lane_touch_press := InputEventScreenTouch.new()
			lane_touch_press.index = 9
			lane_touch_press.position = Vector2(160, 530)
			lane_touch_press.pressed = true
			instance.call("_input", lane_touch_press)
			var lane_touch_drag := InputEventScreenDrag.new()
			lane_touch_drag.index = 9
			lane_touch_drag.position = Vector2(248, 618)
			instance.call("_input", lane_touch_drag)
			var lane_joystick_valid := float(instance.get("touch_axis")) > 0.95 and float(instance.get("touch_vertical")) > 0.95
			var lane_touch_release := InputEventScreenTouch.new()
			lane_touch_release.index = 9
			lane_touch_release.position = Vector2(248, 618)
			lane_touch_release.pressed = false
			instance.call("_input", lane_touch_release)
			var lane_action_buttons := 0
			for child in instance.get_children():
				if child is CanvasLayer:
					for control in child.get_children():
						if control is Button and ["A", "B"].has(str(control.text)):
							lane_action_buttons += 1
			var configured_moves: Array = state.call("get_full_mech_moves")
			instance.set("pilot_attack_cooldown", 0.0)
			instance.call("_pilot_strike", 4)
			var b_slot_selected := str(instance.get("pilot_move_name")) == str(configured_moves[4])
			var saved_units: Array = instance.get("units").duplicate(true)
			instance.set("pilot_position", Vector2(800, 445))
			instance.set("pilot_integrity", 100)
			instance.set("pilot_destroyed", false)
			instance.set("units", [{"team":1,"lane":2,"x":850.0,"hp":100.0,"max_hp":100.0,"speed":54.0,"range":82.0,"damage":12.0,"cooldown":0.0,"card":2,"enemy_pilot":true,"name":"COUNTER TEST"}])
			instance.set("pilot_attack_cooldown", 0.0)
			instance.call("_resolve_pilot_strike", "Counter Bloom", false)
			var counter_armed := float(instance.get("pilot_counter_timer")) > 0.0
			var counter_result: Dictionary = instance.call("_apply_pilot_counter", {"team":1,"x":850.0,"hp":100.0,"lane":2})
			var counter_unit_after: Dictionary = counter_result.get("unit", {})
			var counter_intercepts := counter_armed and bool(counter_result.get("intercepted", false)) and float(counter_unit_after.get("hp", 100.0)) < 100.0 and float(instance.get("pilot_counter_timer")) == 0.0
			instance.set("units", saved_units)
			if not lane_joystick_valid or lane_action_buttons != 2 or not b_slot_selected or not counter_intercepts:
				push_error("LOGIC_SMOKE_FAIL // joystick=%s buttons=%d Bslot=%s counter=%s armed=%s hp=%s timer=%s" % [str(lane_joystick_valid), lane_action_buttons, str(b_slot_selected), str(counter_intercepts), str(counter_armed), str(counter_unit_after.get("hp", -1)), str(instance.get("pilot_counter_timer"))])
				quit(1)
				return
			instance.call("_resolve_pilot_strike", "Charged Nova", false)
			instance.call("_resolve_pilot_strike", "Starfall Barrage", false)
			instance.call("_resolve_pilot_strike", "Static Snare", false)
			var lane_shots: Array = instance.get("pilot_projectiles")
			var lane_traps: Array = instance.get("pilot_traps")
			if lane_shots.size() != 4 or lane_traps.size() != 1:
				push_error("SCENE_SMOKE_FAIL // Goliath warfare projectile, barrage and trap moves")
				quit(1)
				return
			instance.call("_damage_player_pilot", 100)
			if not bool(instance.get("pilot_destroyed")):
				push_error("SCENE_SMOKE_FAIL // Pilot Mech destruction state")
				quit(1)
				return
			instance.call("_update_pilot_respawn", 3.1)
			if bool(instance.get("pilot_destroyed")) or int(instance.get("pilot_integrity")) != 100:
				push_error("SCENE_SMOKE_FAIL // Goliath core replacement Pilot Mech")
				quit(1)
				return
			var defense_towers: Array = instance.get("towers")
			var player_core: Dictionary = defense_towers[0]
			player_core["hp"] = 0.0
			defense_towers[0] = player_core
			instance.set("towers", defense_towers)
			instance.call("_damage_player_pilot", 100)
			instance.call("_update_pilot_respawn", 3.1)
			if not bool(instance.get("pilot_destroyed")):
				push_error("SCENE_SMOKE_FAIL // No replacement after Goliath core destruction")
				quit(1)
				return
			state.call("set_pilot_integrity", 100)
		if scene_path == "res://goliath.tscn":
			var saved_pending_probe_interactables: Array = (instance.get("interactables") as Array).duplicate(true)
			var saved_pending_probe_camera := float(instance.get("camera_x"))
			var pending_probe_size := Vector2(40.0, 40.0)
			var pending_probe_position: Vector2 = instance.call("_find_default_object_position", pending_probe_size, "FLOOR", 2.1)
			var pending_probe_item := {"rect":Rect2(Vector2.ZERO, pending_probe_size),"name":"Pending Placement Probe","detail":"Smoke test staging item","interior_object":true,"mounting":"FLOOR","blocks_floor":true}
			instance.call("_append_pending_interior_object", pending_probe_item, pending_probe_size)
			var pending_probe_items: Array = instance.get("interactables")
			var pending_probe_index := pending_probe_items.size() - 1
			var pending_probe_before: Dictionary = pending_probe_items[pending_probe_index]
			instance.set("camera_x", 420.0)
			instance.call("_refresh_pending_interior_shelf")
			pending_probe_items = instance.get("interactables")
			var pending_probe_after: Dictionary = pending_probe_items[pending_probe_index]
			var pending_probe_after_rect: Rect2 = pending_probe_after.get("rect", Rect2())
			var pending_probe_staged := bool(pending_probe_before.get("placement_pending", false)) and not bool(pending_probe_before.get("blocks_floor", true)) and bool(pending_probe_after.get("placement_pending", false)) and is_equal_approx(pending_probe_after_rect.position.x, 455.0)
			var pending_probe_clearance_valid := pending_probe_position.x >= 220.0 and bool(instance.call("_is_interactable_placement_valid", pending_probe_index, Rect2(pending_probe_position, pending_probe_size)))
			instance.set("interactables", saved_pending_probe_interactables)
			instance.set("camera_x", saved_pending_probe_camera)
			if not pending_probe_staged or not pending_probe_clearance_valid:
				push_error("LOGIC_SMOKE_FAIL // Goliath pending furnishing staging=%s clearance=%s position=%s" % [str(pending_probe_staged), str(pending_probe_clearance_valid), str(pending_probe_position)])
				quit(1)
				return
			var original_touch_axis := float(instance.get("touch_axis"))
			var original_touch_velocity: Vector2 = instance.get("velocity")
			instance.set("touch_axis", 1.0)
			instance.set("velocity", Vector2(120.0, 0.0))
			instance.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			goliath_touch_focus_release = is_zero_approx(float(instance.get("touch_axis"))) and is_zero_approx((instance.get("velocity") as Vector2).x)
			instance.set("touch_axis", original_touch_axis)
			instance.set("velocity", original_touch_velocity)
			var morrow_ambient_label := instance.find_child("MorrowAmbientGuidance", true, false) as Label
			var morrow_ambient_speak := instance.find_child("MorrowAmbientSpeakButton", true, false) as Button
			var cutaway_toggle := instance.find_child("GoliathCutawayToggle", true, false) as Button
			var cutaway_default_off := not bool(instance.get("cutaway_enabled")) and cutaway_toggle != null and cutaway_toggle.text == "CUTAWAY // OFF"
			var cutaway_layout: Array = instance.call("_cutaway_compartment_layout")
			var cutaway_upper_count := 0
			var cutaway_lower_count := 0
			var cutaway_upper_width := 0.0
			var cutaway_lower_width := 0.0
			for compartment in cutaway_layout:
				if int(compartment.get("deck", -1)) == 1:
					cutaway_upper_count += 1
					cutaway_upper_width += float(compartment.get("width", 0.0))
				elif int(compartment.get("deck", -1)) == 0:
					cutaway_lower_count += 1
					cutaway_lower_width += float(compartment.get("width", 0.0))
			instance.call("_toggle_cutaway")
			var cutaway_toggle_on := bool(instance.get("cutaway_enabled")) and cutaway_toggle != null and cutaway_toggle.text == "CUTAWAY // ON"
			instance.call("_toggle_cutaway")
			var cutaway_toggle_restored := not bool(instance.get("cutaway_enabled")) and cutaway_toggle != null and cutaway_toggle.text == "CUTAWAY // OFF"
			var cutaway_layout_valid := cutaway_upper_count > 0 and cutaway_lower_count == cutaway_upper_count and absf(cutaway_upper_width - float(state.call("goliath_ship_length"))) < 0.1 and absf(cutaway_lower_width - float(state.call("goliath_ship_length"))) < 0.1
			var ambient_voice_action_valid := morrow_ambient_speak != null and instance.has_method("_speak_morrow_ambient_guidance")
			var ambient_default_context := str(instance.call("_morrow_contextual_line"))
			var original_ambient_hull_integrity := int(state.get("goliath_integrity"))
			state.set("goliath_integrity", 20)
			var ambient_critical_context := str(instance.call("_morrow_contextual_line"))
			state.set("goliath_integrity", original_ambient_hull_integrity)
			if morrow_ambient_label == null or not ambient_voice_action_valid or not ambient_default_context.begins_with("MORROW //") or not ambient_critical_context.contains("HULL INTEGRITY CRITICAL") or not cutaway_default_off or not cutaway_toggle_on or not cutaway_toggle_restored or not cutaway_layout_valid:
				push_error("LOGIC_SMOKE_FAIL // Morrow ambient guidance and Goliath cutaway compartment planner")
				quit(1)
				return
			var original_hull_state: Dictionary = state.get("goliath").duplicate(true)
			var contour_clearance_state: Dictionary = original_hull_state.duplicate(true)
			contour_clearance_state["modules"] = ["Clearance Probe"]
			contour_clearance_state["module_specs"] = {"Clearance Probe":{"length":460.0,"deck_clearance":3.0,"geometry_contour":[0.0,80.0,0.0],"geometry_contour_x":[0.0,50.0,100.0],"geometry_lower_contour":[0.0,0.0,0.0]}}
			state.set("goliath", contour_clearance_state)
			var contour_edge_clearance := float(state.call("goliath_module_clearance_at_local_x", "Clearance Probe", 0.0))
			var contour_center_clearance := float(state.call("goliath_module_clearance_at_local_x", "Clearance Probe", 230.0))
			var contour_footprint_clearance := float(state.call("goliath_module_clearance_for_footprint", "Clearance Probe", 110.0, 240.0))
			var narrow_peak_state: Dictionary = contour_clearance_state.duplicate(true)
			narrow_peak_state["module_specs"] = {"Clearance Probe":{"length":460.0,"deck_clearance":3.0,"geometry_contour":[0.0,0.0,80.0,0.0,0.0],"geometry_contour_x":[0.0,49.0,49.2,49.4,100.0],"geometry_lower_contour":[0.0,0.0,0.0,0.0,0.0]}}
			state.set("goliath", narrow_peak_state)
			var narrow_peak_footprint_clearance := float(state.call("goliath_module_clearance_for_footprint", "Clearance Probe", 225.0, 2.0))
			var invalid_footprint_clearance := float(state.call("goliath_module_clearance_for_footprint", "Clearance Probe", 459.0, 2.0))
			var hull_contour_clearance_valid := contour_edge_clearance > 2.9 and contour_center_clearance < 0.01 and contour_footprint_clearance < 0.01 and narrow_peak_footprint_clearance < 0.01 and invalid_footprint_clearance < 0.01
			var collision_probe_state: Dictionary = original_hull_state.duplicate(true)
			var collision_probe_modules: Array = ["Command Spine", "Fabrication Wing", "Operations Annex", "Clearance Probe"]
			collision_probe_state["modules"] = collision_probe_modules
			collision_probe_state["module_specs"] = {"Clearance Probe":{"length":460.0,"deck_clearance":2.4,"geometry_contour":[0.0,80.0,0.0],"geometry_contour_x":[0.0,50.0,100.0],"geometry_lower_contour":[0.0,0.0,0.0]}}
			state.set("goliath", collision_probe_state)
			var hull_collision_probe: Node2D = load("res://goliath.tscn").instantiate() as Node2D
			get_root().add_child(hull_collision_probe)
			await process_frame
			var hull_walk_start := float(hull_collision_probe.call("_clamp_player_to_hull_clearance", 3005.0, 3005.0, 0))
			var hull_walk_blocked := float(hull_collision_probe.call("_clamp_player_to_hull_clearance", 3005.0, 3455.0, 0))
			var upper_deck_walk_blocked := float(hull_collision_probe.call("_clamp_player_to_hull_clearance", 3005.0, 3455.0, 1))
			var hull_walk_exit := float(hull_collision_probe.call("_clamp_player_to_hull_clearance", 3230.0, 2980.0, 0))
			var contour_body_edge_blocked := not bool(hull_collision_probe.call("_goliath_player_can_occupy_x", 3020.0, 0))
			var upper_deck_contour_blocked := not bool(hull_collision_probe.call("_goliath_player_can_occupy_x", 3230.0, 1))
			var narrow_body_state: Dictionary = collision_probe_state.duplicate(true)
			var narrow_body_spec: Dictionary = (narrow_body_state.get("module_specs", {}) as Dictionary).duplicate(true)
			narrow_body_spec["Clearance Probe"] = {"length":460.0,"deck_clearance":2.4,"geometry_contour":[0.0,0.0,80.0,0.0,0.0],"geometry_contour_x":[0.0,49.0,49.2,49.4,100.0],"geometry_lower_contour":[0.0,0.0,0.0,0.0,0.0]}
			narrow_body_state["module_specs"] = narrow_body_spec
			state.set("goliath", narrow_body_state)
			var narrow_contour_body_blocked := not bool(hull_collision_probe.call("_goliath_player_can_occupy_x", 3224.32, 0))
			state.set("goliath", collision_probe_state)
			var contour_body_center_clearance := float(state.call("goliath_module_clearance_at_local_x", "Clearance Probe", 20.0))
			var contour_body_center_is_clear := contour_body_center_clearance >= 2.1
			var contour_body_minimum_y := float(hull_collision_probe.call("_goliath_player_minimum_y", 3020.0, 0))
			var contour_body_ceiling_valid := contour_body_minimum_y > float(hull_collision_probe.call("_goliath_ceiling_y_at", 3020.0, 0)) + 69.9
			var upper_deck_minimum_y := float(hull_collision_probe.call("_goliath_player_minimum_y", 3020.0, 1))
			var upper_deck_ceiling_valid := upper_deck_minimum_y > float(hull_collision_probe.call("_goliath_ceiling_y_at", 3020.0, 1)) + 69.9
			var furnishing_footprint_blocked := not bool(hull_collision_probe.call("_goliath_footprint_fits_hull", Rect2(Vector2(3020.0, 450.0), Vector2(60.0, 40.0)), 0, 2.1))
			var furnishing_footprint_upper_deck_valid := bool(hull_collision_probe.call("_goliath_footprint_fits_hull", Rect2(Vector2(1020.0, 260.0), Vector2(60.0, 40.0)), 1, 2.1))
			var furnishing_footprint_upper_deck_blocked := not bool(hull_collision_probe.call("_goliath_footprint_fits_hull", Rect2(Vector2(3230.0, 260.0), Vector2(60.0, 40.0)), 1, 2.1))
			var safe_connector_landing := float(hull_collision_probe.call("_safe_connector_landing_x", 500.0, 1, "DECK ELEVATOR"))
			var unsafe_connector_landing := float(hull_collision_probe.call("_safe_connector_landing_x", 3230.0, 1, "Clearance Probe"))
			var connector_landing_clearance_valid := is_equal_approx(safe_connector_landing, 500.0) and unsafe_connector_landing < 0.0
			var contour_body_ceiling_y := float(hull_collision_probe.call("_goliath_ceiling_y_at", 3020.0, 0))
			var saved_interactables: Array = (hull_collision_probe.get("interactables") as Array).duplicate(true)
			hull_collision_probe.set("interactables", [{"rect":Rect2(Vector2(800.0, 430.0), Vector2(80.0, 70.0)),"interior_object":true,"blocks_floor":true}])
			hull_collision_probe.set("player", Vector2(700.0, 500.0))
			var floor_furnishing_blocked := float(hull_collision_probe.call("_clamp_player_to_furnishing_clearance", 700.0, 900.0, 0)) <= 782.01
			hull_collision_probe.set("player", Vector2(840.0, 450.0))
			hull_collision_probe.set("velocity", Vector2(0.0, 100.0))
			hull_collision_probe.call("_resolve_furnishing_vertical_collision", 400.0)
			var floor_furnishing_landing := is_equal_approx(float((hull_collision_probe.get("player") as Vector2).y), 430.0) and is_equal_approx(float((hull_collision_probe.get("velocity") as Vector2).y), 0.0)
			hull_collision_probe.set("interactables", [{"rect":Rect2(Vector2(800.0, 430.0), Vector2(80.0, 70.0)),"interior_object":true,"blocks_floor":false}])
			hull_collision_probe.set("player", Vector2(840.0, 450.0))
			hull_collision_probe.set("velocity", Vector2(0.0, 100.0))
			hull_collision_probe.call("_resolve_furnishing_vertical_collision", 400.0)
			var passable_furnishing_ignored := is_equal_approx(float(hull_collision_probe.call("_clamp_player_to_furnishing_clearance", 700.0, 900.0, 0)), 900.0)
			hull_collision_probe.set("interactables", [{"rect":Rect2(Vector2(800.0, 430.0), Vector2(80.0, 70.0)),"interior_object":true,"blocks_floor":true}])
			var other_deck_furnishing_ignored := is_equal_approx(float(hull_collision_probe.call("_clamp_player_to_furnishing_clearance", 700.0, 900.0, 1)), 900.0)
			hull_collision_probe.set("player", Vector2(700.0, 400.0))
			var airborne_furnishing_ignored := is_equal_approx(float(hull_collision_probe.call("_clamp_player_to_furnishing_clearance", 700.0, 900.0, 0)), 900.0)
			var furnishing_collision_valid := floor_furnishing_blocked and floor_furnishing_landing and passable_furnishing_ignored and other_deck_furnishing_ignored and airborne_furnishing_ignored
			hull_collision_probe.set("interactables", saved_interactables)
			var room_targeted_position: Vector2 = hull_collision_probe.call("_find_default_object_position", Vector2(82.0, 104.0), "FLOOR", 2.2, {"module":"Operations Annex","deck":0,"bay":0})
			var room_targeted_position_valid := room_targeted_position.x >= 2000.0 and room_targeted_position.x + 82.0 <= 2500.0 and room_targeted_position.y > 0.0
			var room_build_credits_before := int(state.get("credits"))
			var room_build_objects_before: Array = state.get("goliath").get("interior_objects", []).duplicate()
			hull_collision_probe.set("preferred_build_compartment", {"module":"Missing Compartment","deck":0,"bay":0})
			var rejected_room_spec: Dictionary = state.call("goliath_interior_object_spec", "Status Whiteboard")
			hull_collision_probe.call("_build_interior_object", "Status Whiteboard", int(rejected_room_spec.get("cost", 0)))
			var invalid_room_build_rejected_without_purchase: bool = int(state.get("credits")) == room_build_credits_before and state.get("goliath").get("interior_objects", []) == room_build_objects_before
			hull_collision_probe.set("preferred_build_compartment", {})
			var hull_body_clearance_valid: bool = is_equal_approx(hull_walk_start, 3005.0) and is_equal_approx(hull_walk_blocked, 3005.0) and is_equal_approx(upper_deck_walk_blocked, 3005.0) and is_equal_approx(hull_walk_exit, 3230.0) and contour_body_edge_blocked and upper_deck_contour_blocked and narrow_contour_body_blocked and contour_body_center_is_clear and contour_body_ceiling_valid and upper_deck_ceiling_valid and furnishing_footprint_blocked and furnishing_footprint_upper_deck_valid and furnishing_footprint_upper_deck_blocked and connector_landing_clearance_valid and furnishing_collision_valid and room_targeted_position_valid and invalid_room_build_rejected_without_purchase
			hull_collision_probe.queue_free()
			await process_frame
			state.set("goliath", original_hull_state)
			var base_clearance := float(state.call("goliath_module_clearance"))
			var signal_blocked_by_clearance := not bool(state.call("can_install_goliath_system", "Signal Scrambler"))
			var expanded_hull_state: Dictionary = original_hull_state.duplicate(true)
			var expanded_modules: Array = expanded_hull_state.get("modules", []).duplicate()
			expanded_modules.append("Sensor Spine")
			expanded_hull_state["modules"] = expanded_modules
			state.set("goliath", expanded_hull_state)
			var expanded_clearance := float(state.call("goliath_module_clearance"))
			var signal_enabled_by_clearance := bool(state.call("can_install_goliath_system", "Signal Scrambler"))
			var protected_hull_state: Dictionary = original_hull_state.duplicate(true)
			var protected_modules: Array = protected_hull_state.get("modules", []).duplicate()
			protected_modules.append("Sensor Spine")
			protected_hull_state["modules"] = protected_modules
			var protected_installations: Array = protected_hull_state.get("installed", []).duplicate()
			protected_installations.append("Signal Scrambler")
			protected_hull_state["installed"] = protected_installations
			protected_hull_state["placements"] = {"SIGNAL SCRAMBLER":2000.0}
			state.set("goliath", protected_hull_state)
			var clearance_removal_blocked := not bool(state.call("remove_goliath_module", "Sensor Spine"))
			state.set("goliath", original_hull_state)
			if not signal_blocked_by_clearance or not signal_enabled_by_clearance or not clearance_removal_blocked or base_clearance >= 3.25 or expanded_clearance < 3.25 or not hull_contour_clearance_valid or not hull_body_clearance_valid:
				push_error("LOGIC_SMOKE_FAIL // Hull clearance start=%s blocked=%s exit=%s edge=%s upper_blocked=%s narrow_body=%s center=%s min_y=%s ceiling=%s upper_ceiling=%s furnishing=%s upper_furnishing=%s footprint=%s" % [str(hull_walk_start), str(hull_walk_blocked), str(hull_walk_exit), str(contour_body_edge_blocked), str(upper_deck_contour_blocked), str(narrow_contour_body_blocked), str(contour_body_center_is_clear), str(contour_body_minimum_y), str(contour_body_ceiling_y), str(upper_deck_ceiling_valid), str(furnishing_footprint_blocked), str(furnishing_footprint_upper_deck_valid), str(state.call("goliath_module_clearance_for_footprint", "Clearance Probe", 20.0, 60.0))])
				quit(1)
				return
			var interior_catalog: Dictionary = state.call("goliath_interior_object_catalog")
			var interior_catalog_valid := interior_catalog.size() >= 22
			var default_object_footprint := 180.0
			for object_name in interior_catalog.keys():
				var object_spec: Dictionary = state.call("goliath_interior_object_spec", str(object_name))
				for required_field in ["manufacturer", "material", "size", "function", "color", "model", "category", "mounting", "occupancy", "clearance"]:
					if not object_spec.has(required_field):
						interior_catalog_valid = false
				default_object_footprint += float(object_spec.get("size", Vector2(100, 90)).x) + 32.0
			if default_object_footprint > 2.0 * (float(state.call("goliath_ship_length")) - 280.0):
				interior_catalog_valid = false
			if not interior_catalog_valid:
				push_error("LOGIC_SMOKE_FAIL // Operational Goliath interior catalog requires complete physical and manufacturer metadata")
				quit(1)
				return
			var wall_objects_passable := not bool(state.call("goliath_interior_object_blocks_floor", "Wall-Mounted Comms Panel")) and bool(state.call("goliath_interior_object_blocks_floor", "Mission Briefing Table"))
			var upper_wall_y := float(instance.call("_clamp_wall_object_y", 230.0, 58.0))
			var lower_wall_y := float(instance.call("_clamp_wall_object_y", 420.0, 58.0))
			if not wall_objects_passable or absf(upper_wall_y - 230.0) > 0.001 or absf(lower_wall_y - 420.0) > 0.001:
				push_error("LOGIC_SMOKE_FAIL // Wall-mounted Goliath equipment remains passable and supports both decks")
				quit(1)
				return
			var upper_object_y := float(instance.call("_clamp_interior_object_y", 205.0, true, 110.0))
			var lower_object_y := float(instance.call("_clamp_interior_object_y", 360.0, true, 110.0))
			var tall_upper_floor_y := float(instance.call("_clamp_interior_object_y", 205.0, true, 164.0))
			var tall_lower_floor_y := float(instance.call("_clamp_interior_object_y", 360.0, true, 164.0))
			var fixed_installation_y := float(instance.call("_clamp_interior_object_y", 205.0, false, 110.0))
			if absf(upper_object_y - 205.0) > 0.001 or absf(lower_object_y - 360.0) > 0.001 or absf(tall_upper_floor_y - 156.0) > 0.001 or absf(tall_lower_floor_y - 341.0) > 0.001 or absf(fixed_installation_y - 300.0) > 0.001:
				push_error("LOGIC_SMOKE_FAIL // Interior equipment can be placed on either deck while fixed stations retain their deck band")
				quit(1)
				return
			var default_object_position: Vector2 = instance.call("_find_default_object_position", Vector2(150.0, 110.0))
			var default_object_rect := Rect2(default_object_position, Vector2(150.0, 110.0))
			var default_object_clear := default_object_position.x >= 180.0 and default_object_rect.end.x <= float(state.call("goliath_ship_length")) - 100.0
			for interactable in instance.get("interactables"):
				if default_object_rect.intersects(interactable["rect"].grow(18.0)):
					default_object_clear = false
			if not default_object_clear:
				push_error("LOGIC_SMOKE_FAIL // New Goliath furnishings receive a clear in-bounds deck footprint")
				quit(1)
				return
			var hull_modules: Array = state.get("goliath").get("modules", [])
			var hull_geometry_valid := true
			for hull_module in hull_modules:
				var hull_spec: Dictionary = state.call("goliath_module_spec", str(hull_module))
				for required_field in ["manufacturer", "material", "length", "width", "height", "deck_clearance", "slots", "hardpoints", "structural_class", "model", "geometry", "profile"]:
					if not hull_spec.has(required_field):
						hull_geometry_valid = false
			if not hull_geometry_valid:
				push_error("LOGIC_SMOKE_FAIL // Goliath hull sections require physical geometry, model and compatibility metadata")
				quit(1)
				return
			var original_hardpoint_goliath: Dictionary = state.get("goliath").duplicate(true)
			var hardpoint_goliath: Dictionary = original_hardpoint_goliath.duplicate(true)
			hardpoint_goliath["modules"] = ["Command Spine", "Fabrication Bay", "Sensor Mast", "Industrial Wing", "Armored Bastion"]
			hardpoint_goliath["installed"] = ["Shield Projector"]
			hardpoint_goliath["placements_2d"] = {"Shield Projector":Vector2(3150.0, 400.0)}
			state.set("goliath", hardpoint_goliath)
			var shield_on_industrial_hardpoint := bool(state.call("can_place_goliath_installation", "Shield Projector", Vector2(3150.0, 400.0)))
			var shield_wrong_section_rejected := not bool(state.call("can_place_goliath_installation", "Shield Projector", Vector2(1100.0, 400.0)))
			var footprint_crossing_section_rejected := not bool(state.call("can_place_goliath_installation", "Shield Projector", Vector2(3310.0, 400.0)))
			var overfilled_industrial_rejected := not bool(state.call("can_place_goliath_installation", "Bulkhead Grid", Vector2(3150.0, 400.0)))
			var bulkhead_on_bastion := bool(state.call("can_place_goliath_installation", "Bulkhead Grid", Vector2(3600.0, 400.0)))
			var compatible_bulkhead_position: Vector2 = state.call("goliath_compatible_module_position", "Bulkhead Grid")
			var occupied_module_protected := not bool(state.call("remove_goliath_module", "Industrial Wing"))
			state.set("goliath", original_hardpoint_goliath)
			if not shield_on_industrial_hardpoint or not shield_wrong_section_rejected or not footprint_crossing_section_rejected or not overfilled_industrial_rejected or not bulkhead_on_bastion or compatible_bulkhead_position.x < 3420.0 or not occupied_module_protected:
				push_error("LOGIC_SMOKE_FAIL // Goliath installations require compatible module-local hardpoints and protect occupied modules")
				quit(1)
				return
			var original_morrow_rapport := int(state.get("morrow_rapport"))
			var original_morrow_arc_stage := int(state.get("morrow_arc_stage"))
			var original_morrow_history: Array = state.get("morrow_history").duplicate()
			state.set("morrow_rapport", mini(original_morrow_rapport, 97))
			state.set("morrow_arc_stage", 3)
			var morrow_rapport_before_event := int(state.get("morrow_rapport"))
			state.call("record_morrow_event", "Smoke test event", 3)
			var morrow_memory_recorded := int(state.get("morrow_rapport")) == morrow_rapport_before_event + 3 and str(state.call("morrow_recent_event")) == "Smoke test event"
			state.set("morrow_rapport", original_morrow_rapport)
			state.set("morrow_arc_stage", original_morrow_arc_stage)
			var restored_morrow_history: Array = state.get("morrow_history")
			restored_morrow_history.clear()
			for event in original_morrow_history:
				restored_morrow_history.append(str(event))
			instance.call("_open_morrow_dialogue")
			var morrow_speak_button := instance.find_child("MorrowSpeakButton", true, false) as Button
			var morrow_stop_button := instance.find_child("MorrowStopVoiceButton", true, false) as Button
			var morrow_call_button := instance.find_child("MorrowShipwideCallButton", true, false) as Button
			var morrow_auto_voice_button := instance.find_child("MorrowAutoVoiceToggle", true, false) as Button
			var interior_construction_response := str(instance.call("_morrow_response", "INTERIOR CONSTRUCTION"))
			var live_modules: Array = state.get("goliath").get("modules", [])
			var live_compartments: Array = state.call("goliath_compartment_layout")
			var live_furnishings: Array = state.get("goliath").get("interior_objects", [])
			var live_installations: Array = state.get("goliath").get("installed", [])
			var morrow_construction_context_valid := interior_construction_response.contains("%d hull modules" % live_modules.size()) and interior_construction_response.contains("%d physical compartments" % live_compartments.size()) and interior_construction_response.contains("%d furnishings" % live_furnishings.size()) and interior_construction_response.contains("%d installations" % live_installations.size())
			if not morrow_construction_context_valid:
				push_error("LOGIC_SMOKE_FAIL // Morrow interior construction context modules=%d compartments=%d furnishings=%d installations=%d" % [live_modules.size(), live_compartments.size(), live_furnishings.size(), live_installations.size()])
				quit(1)
				return
			if morrow_speak_button == null or morrow_stop_button == null or morrow_call_button == null or morrow_auto_voice_button == null or not instance.has_method("_speak_morrow_response") or not instance.has_method("_morrow_event_state"):
				push_error("SCENE_SMOKE_FAIL // Morrow shipwide call and native voice controls")
				quit(1)
				return
			var original_breach_state := bool(state.get("breach_active"))
			var morrow_event_original_hull_integrity := int(state.get("goliath_integrity"))
			var morrow_event_original_pilot_integrity := int(state.get("pilot_integrity"))
			state.set("breach_active", true)
			var morrow_event_breach: Dictionary = instance.call("_morrow_event_state")
			state.set("breach_active", false)
			state.set("goliath_integrity", 20)
			var morrow_event_hull: Dictionary = instance.call("_morrow_event_state")
			state.set("goliath_integrity", morrow_event_original_hull_integrity)
			state.set("pilot_integrity", 20)
			var morrow_event_pilot: Dictionary = instance.call("_morrow_event_state")
			state.set("pilot_integrity", morrow_event_original_pilot_integrity)
			state.set("breach_active", original_breach_state)
			if str(morrow_event_breach.get("key", "")) != "BOARDING_BREACH" or str(morrow_event_hull.get("key", "")) != "HULL_CRITICAL" or str(morrow_event_pilot.get("key", "")) != "PILOT_CRITICAL":
				push_error("LOGIC_SMOKE_FAIL // Morrow event-triggered priority voice states")
				quit(1)
				return
			state.set("breach_active", true)
			var morrow_breach_priority := str(state.call("morrow_shipwide_status")).contains("INTERNAL BREACH")
			state.set("breach_active", false)
			state.set("goliath_integrity", 20)
			var morrow_hull_priority := str(state.call("morrow_shipwide_status")).contains("HULL INTEGRITY CRITICAL")
			state.set("goliath_integrity", morrow_event_original_hull_integrity)
			state.set("breach_active", original_breach_state)
			if not morrow_breach_priority or not morrow_hull_priority:
				push_error("LOGIC_SMOKE_FAIL // Morrow contextual shipwide priority assessment")
				quit(1)
				return
			var ship_report := str(instance.call("_morrow_response", "SHIP STATUS"))
			var pilot_report := str(instance.call("_morrow_response", "PILOT STATUS"))
			var deployment_report := str(instance.call("_morrow_response", "DEPLOYMENT ASSESSMENT"))
			var priority_report := str(instance.call("_morrow_response", "SYSTEM PRIORITY"))
			var case_intelligence_report := str(instance.call("_morrow_response", "VERIFIED CASE INTELLIGENCE"))
			var hull_joint_report := str(instance.call("_morrow_response", "HULL JOINT DIAGNOSTICS"))
			var morrow_original_goliath: Dictionary = state.get("goliath").duplicate(true)
			var morrow_geometry_fixture: Dictionary = morrow_original_goliath.duplicate(true)
			var morrow_geometry_modules: Array = morrow_geometry_fixture.get("modules", []).duplicate()
			morrow_geometry_modules.append("Morrow Geometry Test")
			morrow_geometry_fixture["modules"] = morrow_geometry_modules
			var morrow_geometry_specs: Dictionary = morrow_geometry_fixture.get("module_specs", {}).duplicate(true)
			morrow_geometry_specs["Morrow Geometry Test"] = {"geometry_contour":[-20.0,-10.0,0.0,15.0,20.0,5.0,-15.0, -25.0, -30.0],"geometry_parts":["SIDE POD","SENSOR MAST","DEFENSE BULKHEAD"]}
			morrow_geometry_fixture["module_specs"] = morrow_geometry_specs
			state.set("goliath", morrow_geometry_fixture)
			var morrow_geometry_report := str(instance.call("_morrow_response", "HULL JOINT DIAGNOSTICS"))
			state.set("goliath", morrow_original_goliath)
			var approved_archive_report := str(instance.call("_morrow_response", "APPROVED CONTENT ARCHIVE"))
			var jockey_development_report := str(instance.call("_morrow_response", "JOCKEY DEVELOPMENT"))
			var manufacturer_network_report := str(instance.call("_morrow_response", "MANUFACTURER NETWORK"))
			var field_contract_report := str(instance.call("_morrow_response", "FIELD CONTRACT"))
			var boarding_doctrine_report := str(instance.call("_morrow_response", "BOARDING DOCTRINE"))
			var morrow_phase_assessment := str(instance.call("_morrow_event_assessment", "Boss phase escalation observed: WARDEN PRIME"))
			var morrow_victory_assessment := str(instance.call("_morrow_event_assessment", "Boss defeated: WARDEN PRIME"))
			var morrow_bounty_assessment := str(instance.call("_morrow_event_assessment", "Bounty set win recorded"))
			var morrow_region_assessment := str(instance.call("_morrow_event_assessment", "Regional operation completed: KESTREL REACH"))
			var morrow_skill_assessment := str(instance.call("_morrow_event_assessment", "Jockey skill unlock: TITAN PROTOCOL"))
			var morrow_foundry_assessment := str(instance.call("_morrow_event_assessment", "World Foundry approved content entry"))
			var morrow_joint_assessment := str(instance.call("_morrow_event_assessment", "Hull joint connector validated"))
			var morrow_event_analysis_valid := morrow_phase_assessment.contains("new telegraph cadence") and morrow_victory_assessment.contains("command threat is neutralized") and morrow_bounty_assessment.contains("matchup performance") and morrow_region_assessment.contains("location-bound") and morrow_skill_assessment.contains("Jockey's own capabilities") and morrow_foundry_assessment.contains("owner review") and morrow_joint_assessment.contains("connector family")
			var new_morrow_topics_valid := jockey_development_report.contains("Jockey development") and manufacturer_network_report.contains("standard products") and field_contract_report.contains("completed") and boarding_doctrine_report.contains("physical transfer points") and boarding_doctrine_report.contains("sealed internal doors") and (boarding_doctrine_report.contains("dedicated security role") or boarding_doctrine_report.contains("security-assigned compartments")) and boarding_doctrine_report.contains("compartment plan")
			if not morrow_memory_recorded or ship_report.is_empty() or pilot_report.is_empty() or deployment_report.is_empty() or priority_report.is_empty() or case_intelligence_report.is_empty() or not case_intelligence_report.contains("persistent evidence notes") or not case_intelligence_report.contains("Funded reconnaissance") or not case_intelligence_report.contains("regional operations and field contracts") or hull_joint_report.is_empty() or not hull_joint_report.contains("physical sections") or not morrow_geometry_report.contains("9 contour vertices / 3 composed components") or not approved_archive_report.contains("owner-approved entries") or not approved_archive_report.contains("mission contracts") or not approved_archive_report.contains("NPC contacts") or not new_morrow_topics_valid or not morrow_event_analysis_valid or not ship_report.contains("Operational rapport") or not deployment_report.contains("Most recent event"):
				push_error("SCENE_SMOKE_FAIL // Morrow status dialogue ship=%s pilot=%s deployment=%s priority=%s case=%s hull=%s geometry=%s archive=%s topics=%s events=%s rapport=%s recent=%s" % [str(not ship_report.is_empty()), str(not pilot_report.is_empty()), str(not deployment_report.is_empty()), str(not priority_report.is_empty()), str(case_intelligence_report.contains("persistent evidence notes") and case_intelligence_report.contains("Funded reconnaissance") and case_intelligence_report.contains("regional operations and field contracts")), str(hull_joint_report.contains("physical sections")), str(morrow_geometry_report), str(approved_archive_report), str(new_morrow_topics_valid), str(morrow_event_analysis_valid), str(ship_report.contains("Operational rapport")), str(deployment_report.contains("Most recent event"))])
				quit(1)
				return
		if scene_path == "res://arena.tscn":
			var offline_fighters: Array = instance.get("fighters")
			var offline_npc_initial := offline_fighters.size() == 2 and str(offline_fighters[1].get("label", "")) == "P2" and not bool(instance.get("network_client_mode")) and not bool(network_session.get("is_online"))
			var npc_cooldown_before := float(offline_fighters[1].get("cpu_cooldown", 0.0)) if offline_fighters.size() > 1 else 0.0
			instance.call("_physics_process", 0.016)
			var offline_fighters_after: Array = instance.get("fighters")
			var offline_npc_active := offline_fighters_after.size() == 2 and float(offline_fighters_after[1].get("cpu_cooldown", 0.0)) < npc_cooldown_before
			if not offline_npc_initial or not offline_npc_active:
				push_error("SCENE_SMOKE_FAIL // Offline NPC Bounty initialization/AI initial=%s active=%s" % [str(offline_npc_initial), str(offline_npc_active)])
				quit(1)
				return
			var saved_projectile_fighters: Array[Dictionary] = []
			for saved_fighter in instance.get("fighters") as Array:
				saved_projectile_fighters.append((saved_fighter as Dictionary).duplicate(true))
			var projectile_fighters: Array[Dictionary] = saved_projectile_fighters.duplicate(true)
			var projectile_owner: Dictionary = projectile_fighters[0]
			var projectile_target: Dictionary = projectile_fighters[1]
			projectile_owner["pos"] = Vector2(450.0, 390.0)
			projectile_owner["invuln"] = 0.0
			projectile_target["pos"] = Vector2(600.0, 390.0)
			projectile_target["health"] = 100.0
			projectile_target["invuln"] = 0.0
			projectile_fighters[0] = projectile_owner
			projectile_fighters[1] = projectile_target
			instance.set("fighters", projectile_fighters)
			var projectile_test_shot: Dictionary = {"owner":0,"x":450.0,"y":390.0,"vx":2000.0,"vy":0.0,"radius":8.0,"damage":15.0,"knockback":220.0,"life":1.0,"color":Color.WHITE}
			var projectile_test_shots: Array[Dictionary] = [projectile_test_shot]
			instance.set("arena_projectiles", projectile_test_shots)
			instance.call("_update_arena_projectiles", 0.1)
			var swept_projectile_fighters: Array = instance.get("fighters")
			var swept_projectile_health := float(swept_projectile_fighters[1].get("health", 100.0))
			var swept_projectile_remaining := (instance.get("arena_projectiles") as Array).size()
			var swept_projectile_invulnerability := float(swept_projectile_fighters[1].get("invuln", -1.0))
			var swept_projectile_position: Vector2 = swept_projectile_fighters[1].get("pos", Vector2.ZERO)
			var swept_projectile_hit := absf(swept_projectile_health - 85.0) < 0.001 and swept_projectile_remaining == 0
			var swept_geometry_valid := bool(instance.call("_segment_hits_circle", Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(50.0, 15.0), 16.0)) and not bool(instance.call("_segment_hits_circle", Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(50.0, 20.0), 16.0))
			instance.set("fighters", saved_projectile_fighters)
			if not swept_projectile_hit or not swept_geometry_valid:
				push_error("LOGIC_SMOKE_FAIL // Swept projectile collision hit=%s geometry=%s health=%.1f remaining=%d invuln=%.1f target=%s" % [str(swept_projectile_hit), str(swept_geometry_valid), swept_projectile_health, swept_projectile_remaining, swept_projectile_invulnerability, str(swept_projectile_position)])
				quit(1)
				return
			var joystick_press := InputEventScreenTouch.new()
			joystick_press.index = 7
			joystick_press.position = Vector2(180, 610)
			joystick_press.pressed = true
			instance.call("_input", joystick_press)
			var joystick_drag := InputEventScreenDrag.new()
			joystick_drag.index = 7
			joystick_drag.position = Vector2(260, 690)
			instance.call("_input", joystick_drag)
			var joystick_axis := float(instance.get("touch_axis"))
			var joystick_vertical := float(instance.get("touch_vertical"))
			var crouch_active := bool(instance.get("touch_crouch"))
			var joystick_release := InputEventScreenTouch.new()
			joystick_release.index = 7
			joystick_release.position = Vector2(260, 690)
			joystick_release.pressed = false
			instance.call("_input", joystick_release)
			if absf(joystick_axis - 0.9756) > 0.01 or absf(joystick_vertical - 0.9756) > 0.01 or not crouch_active or int(instance.get("touch_move_index")) != -1 or float(instance.get("touch_axis")) != 0.0:
				push_error("LOGIC_SMOKE_FAIL // Virtual joystick direction, crouch and release")
				quit(1)
				return
			instance.call("_set_touch_attack_button", 0)
			instance.call("_update_touch_action_context", 0.30)
			var hold_a_grabs := bool(instance.get("touch_grab")) and not bool(instance.get("touch_shield"))
			instance.call("_clear_touch_attack_button")
			instance.call("_set_touch_attack_button", 1)
			instance.call("_update_touch_action_context", 0.30)
			var hold_b_guards := bool(instance.get("touch_shield")) and not bool(instance.get("touch_grab"))
			instance.call("_clear_touch_attack_button")
			var action_buttons := 0
			for child in instance.get_node("GameSwitchUI").get_children():
				if child is Button and ["A", "B"].has(str(child.text)):
					action_buttons += 1
			if not hold_a_grabs or not hold_b_guards or action_buttons != 2:
				push_error("LOGIC_SMOKE_FAIL // Two-button contextual grab/throw and guard/dodge controls")
				quit(1)
				return
		if scene_path == "res://lane_battler.tscn":
			var lane_original_pilot_integrity := int(state.get("pilot_integrity"))
			var pilot_test_towers: Array = instance.get("towers").duplicate(true)
			var pilot_test_core: Dictionary = pilot_test_towers[0]
			pilot_test_core["hp"] = 100.0
			pilot_test_towers[0] = pilot_test_core
			instance.set("towers", pilot_test_towers)
			state.set("pilot_integrity", 100)
			instance.set("pilot_integrity", 100)
			instance.set("pilot_destroyed", false)
			var starting_pilot_hp := int(instance.get("pilot_integrity"))
			instance.call("_damage_player_pilot", 20)
			var pilot_damage_applied := int(instance.get("pilot_integrity")) < starting_pilot_hp
			var respawns_before := int(instance.get("pilot_respawns"))
			instance.set("pilot_integrity", 0)
			instance.set("pilot_destroyed", true)
			instance.set("pilot_respawn_timer", 0.1)
			instance.call("_update_pilot_respawn", 0.2)
			var pilot_replaced := not bool(instance.get("pilot_destroyed")) and int(instance.get("pilot_integrity")) == 100 and int(instance.get("pilot_respawns")) == respawns_before + 1
			var defense_towers: Array = instance.get("towers").duplicate(true)
			var player_core: Dictionary = defense_towers[0]
			player_core["hp"] = 0.0
			defense_towers[0] = player_core
			instance.set("towers", defense_towers)
			instance.set("pilot_integrity", 0)
			instance.set("pilot_destroyed", true)
			instance.set("pilot_respawn_timer", 0.1)
			instance.call("_update_pilot_respawn", 5.0)
			var core_prevents_replacement := bool(instance.get("pilot_destroyed")) and int(instance.get("pilot_integrity")) == 0
			state.set("pilot_integrity", lane_original_pilot_integrity)
			if not pilot_damage_applied or not pilot_replaced or not core_prevents_replacement:
				push_error("LOGIC_SMOKE_FAIL // damage=%s start_hp=%d after_damage=%d replaced=%s respawns_before=%d respawns_after=%d corelock=%s destroyed=%s hp=%d" % [str(pilot_damage_applied), starting_pilot_hp, int(instance.get("pilot_integrity")), str(pilot_replaced), respawns_before, int(instance.get("pilot_respawns")), str(core_prevents_replacement), str(instance.get("pilot_destroyed")), int(instance.get("pilot_integrity"))])
				quit(1)
				return
		if scene_path == "res://lane_battler.tscn":
			var smoke_lane_connectors: Array[float] = [445.0, 835.0]
			instance.set("lane_connectors", smoke_lane_connectors)
			instance.set("pilot_position", Vector2(445, 445))
			instance.set("pilot_lane", 2)
			instance.set("pilot_lane_target", -1)
			instance.set("pilot_lane_input_latched", false)
			var connector_access := bool(instance.call("_pilot_near_lane_connector"))
			instance.call("_update_pilot_lane", -1.0, 0.1)
			instance.call("_update_pilot_lane", -1.0, 1.0)
			var connector_switch := int(instance.get("pilot_lane")) == 1 and absf(float(instance.get("pilot_position").y) - 345.0) < 1.0
			instance.call("_update_pilot_lane", 0.0, 0.1)
			instance.set("pilot_position", Vector2(600, 345))
			instance.set("pilot_lane_input_latched", false)
			instance.call("_update_pilot_lane", 1.0, 1.0)
			var road_change_restricted := int(instance.get("pilot_lane")) == 1 and absf(float(instance.get("pilot_position").y) - 345.0) < 1.0
			if not connector_access or not connector_switch or not road_change_restricted:
				push_error("LOGIC_SMOKE_FAIL // Four-road switching is restricted to connecting alleys")
				quit(1)
				return
			var deployment_lane_valid := int(instance.call("deployment_lane_at", Vector2(500.0, 445.0))) == 2 and int(instance.call("deployment_lane_at", Vector2(100.0, 100.0))) == -1 and int(instance.call("deployment_lane_at", Vector2(500.0, 600.0))) == -1
			if not deployment_lane_valid:
				push_error("LOGIC_SMOKE_FAIL // Clash Royale-style card drag target must resolve only inside a valid road")
				quit(1)
				return
			var original_supports: Array = state.get("location_support").duplicate()
			var active_supports: Array = state.get("location_support")
			active_supports.clear()
			active_supports.append("kestrel_relay_authority")
			instance.call("_trigger_support_disruption", 1)
			var player_support_jammed := bool(instance.call("_player_support_disrupted", "kestrel_relay_authority"))
			instance.call("_trigger_support_disruption", 0)
			var enemy_support_jammed := float(instance.get("enemy_support_disruption_timer")) > 0.0 and ["FABRICATION", "RECON", "RESOURCE"].has(str(instance.get("enemy_support_disruption_type")))
			instance.call("_spawn", 0, 0, 3)
			var sabotage_units: Array = instance.get("units")
			var saboteur_spawned := not sabotage_units.is_empty() and bool(sabotage_units[sabotage_units.size() - 1].get("disrupts_support", false)) and absf(float(sabotage_units[sabotage_units.size() - 1].get("speed", 0.0)) - 112.0) < 0.001
			active_supports.clear()
			for support_id in original_supports:
				active_supports.append(str(support_id))
			if not player_support_jammed or not enemy_support_jammed or not saboteur_spawned:
				push_error("LOGIC_SMOKE_FAIL // Signal Saboteur deployment and external support disruption")
				quit(1)
				return
			var initial_enemy_pilot_found := false
			for unit in instance.get("units"):
				if bool(unit.get("enemy_pilot", false)):
					initial_enemy_pilot_found = true
					break
			instance.set("units", [])
			instance.set("enemy_pilot_respawn_pending", false)
			instance.set("enemy_pilot_respawn_timer", 0.0)
			instance.set("enemy_core_destroyed", false)
			var enemy_test_towers: Array = instance.get("towers").duplicate(true)
			var enemy_test_core: Dictionary = enemy_test_towers[1]
			enemy_test_core["hp"] = 320.0
			enemy_test_towers[1] = enemy_test_core
			instance.set("towers", enemy_test_towers)
			instance.call("_update_enemy_pilot_respawn", 0.1)
			instance.call("_update_enemy_pilot_respawn", 3.1)
			var replacement_pilot_count := 0
			for unit in instance.get("units"):
				if bool(unit.get("enemy_pilot", false)):
					replacement_pilot_count += 1
			var enemy_core_state: Array = instance.get("towers").duplicate(true)
			var enemy_core_record: Dictionary = enemy_core_state[1]
			enemy_core_record["hp"] = 0.0
			enemy_core_state[1] = enemy_core_record
			instance.set("towers", enemy_core_state)
			instance.set("enemy_core_destroyed", true)
			var final_phase_units: Array = instance.get("units").duplicate(true)
			for unit_index in range(final_phase_units.size() - 1, -1, -1):
				if bool(final_phase_units[unit_index].get("enemy_pilot", false)):
					final_phase_units.remove_at(unit_index)
			instance.set("units", final_phase_units)
			instance.call("_update_enemy_pilot_respawn", 5.0)
			var enemy_pilots_after_core_loss := 0
			for unit in instance.get("units"):
				if bool(unit.get("enemy_pilot", false)):
					enemy_pilots_after_core_loss += 1
			var replacement_blocked: bool = enemy_pilots_after_core_loss == 0
			if not initial_enemy_pilot_found or replacement_pilot_count != 1 or not replacement_blocked:
				push_error("LOGIC_SMOKE_FAIL // initial=%s replacement_count=%d blocked=%s core_destroyed=%s pending=%s timer=%.2f enemy_core=%.1f" % [str(initial_enemy_pilot_found), replacement_pilot_count, str(replacement_blocked), str(instance.get("enemy_core_destroyed")), str(instance.get("enemy_pilot_respawn_pending")), float(instance.get("enemy_pilot_respawn_timer")), float(instance.get("towers")[1]["hp"])])
				quit(1)
				return
		if scene_path == "res://network_lobby.tscn":
			if bool(network_session.get("is_online")) or bool(network_session.get("is_host")) or int(network_session.get("DEFAULT_PORT")) <= 0:
				push_error("LOGIC_SMOKE_FAIL // Network lobby starts safely offline with a valid port")
				quit(1)
				return
			var host_started := bool(network_session.call("host", int(network_session.get("DEFAULT_PORT"))))
			var host_active := bool(network_session.get("is_online")) and bool(network_session.get("is_host"))
			network_session.call("close_session")
			if not host_started or not host_active or bool(network_session.get("is_online")):
				push_error("LOGIC_SMOKE_FAIL // ENet host startup and clean session shutdown")
				quit(1)
				return
			var loopback_host_root := Node.new()
			loopback_host_root.name = "LoopbackHostRoot"
			get_root().add_child(loopback_host_root)
			var loopback_client_root := Node.new()
			loopback_client_root.name = "LoopbackClientRoot"
			get_root().add_child(loopback_client_root)
			var loopback_host_api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
			var loopback_client_api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
			set_multiplayer(loopback_host_api, loopback_host_root.get_path())
			set_multiplayer(loopback_client_api, loopback_client_root.get_path())
			var loopback_host := Node.new()
			loopback_host.set_script(load("res://network_session.gd"))
			loopback_host_root.add_child(loopback_host)
			var loopback_client := Node.new()
			loopback_client.set_script(load("res://network_session.gd"))
			loopback_client_root.add_child(loopback_client)
			await process_frame
			var loopback_port := 24600
			var loopback_host_started := false
			while loopback_port < 24610 and not loopback_host_started:
				loopback_host_started = bool(loopback_host.call("host", loopback_port))
				if not loopback_host_started:
					loopback_port += 1
			var loopback_client_started := loopback_host_started and bool(loopback_client.call("join", "127.0.0.1", loopback_port))
			for connection_attempt in range(120):
				if loopback_client_started and bool(loopback_client.call("client_connected")) and bool(loopback_host.call("has_remote_peer")):
					break
				await create_timer(0.025).timeout
			var loopback_client_connected := bool(loopback_client.call("client_connected"))
			var loopback_host_peer := bool(loopback_host.call("has_remote_peer"))
			var loopback_connection_valid := loopback_host_started and loopback_client_started and loopback_client_connected and loopback_host_peer
			loopback_client.call("close_session")
			loopback_host.call("close_session")
			loopback_host_root.queue_free()
			loopback_client_root.queue_free()
			if not loopback_connection_valid:
				push_error("LOGIC_SMOKE_FAIL // ENet loopback host/client handshake host=%s client=%s connected=%s host_peer=%s" % [str(loopback_host_started), str(loopback_client_started), str(loopback_client_connected), str(loopback_host_peer)])
				quit(1)
				return
		if scene_path == "res://mission_board.tscn":
			var contracts: Array = instance.call("contract_catalog")
			var saved_daily_mission_flag := bool(state.get("mission_used_today"))
			var saved_mission_day := str(state.get("mission_day"))
			var saved_active_mission := str(state.get("active_mission"))
			var saved_active_variant := str(state.get("active_mission_variant"))
			var saved_location := str(state.get("current_location"))
			var saved_morrow_rapport := int(state.get("morrow_rapport"))
			var saved_morrow_arc_stage := int(state.get("morrow_arc_stage"))
			var saved_morrow_history: Array[String] = []
			for prior_morrow_event in state.get("morrow_history"):
				saved_morrow_history.append(str(prior_morrow_event))
			var acceptance_profile_path := str(state.get("profile_save_path"))
			state.set("mission_day", Time.get_date_string_from_system())
			state.set("mission_used_today", false)
			state.set("active_mission", "")
			state.set("active_mission_variant", "")
			state.set("profile_save_path", "user://mj_missing_mission_accept_directory_%d/profile.cfg" % Time.get_ticks_usec())
			var failed_acceptance_rejected := not bool(state.call("accept_mission", "kestrel_signal_intercept", "Kestrel Reach", "CONTROLLED"))
			var failed_acceptance_rolled_back := str(state.get("active_mission")).is_empty() and str(state.get("active_mission_variant")).is_empty() and not bool(state.get("mission_used_today"))
			state.set("profile_save_path", acceptance_profile_path)
			var acceptance_transaction_valid := failed_acceptance_rejected and failed_acceptance_rolled_back
			state.set("mission_day", Time.get_date_string_from_system())
			state.set("mission_used_today", true)
			state.set("active_mission", "")
			var wrong_contract_region_rejected := not bool(state.call("accept_mission", "kestrel_signal_intercept", "Vanta Reach", "CONTROLLED"))
			var invalid_contract_approach_rejected := not bool(state.call("accept_mission", "kestrel_signal_intercept", "Kestrel Reach", "UNBOUNDED"))
			var daily_contract_restriction_removed := bool(state.call("accept_mission", "kestrel_signal_intercept", "Kestrel Reach", "CONTROLLED"))
			state.set("mission_used_today", saved_daily_mission_flag)
			state.set("mission_day", saved_mission_day)
			state.set("active_mission", saved_active_mission)
			state.set("active_mission_variant", saved_active_variant)
			state.set("current_location", saved_location)
			state.set("morrow_rapport", saved_morrow_rapport)
			state.set("morrow_arc_stage", saved_morrow_arc_stage)
			state.set("morrow_history", saved_morrow_history)
			state.call("save_profile")
			var contract_catalog_valid := contracts.size() == 12 and daily_contract_restriction_removed and wrong_contract_region_rejected and invalid_contract_approach_rejected and acceptance_transaction_valid
			var contract_ids: Dictionary = {}
			var mission_test_failures: Array[String] = []
			if contracts.size() != 12:
				mission_test_failures.append("catalog size %d" % contracts.size())
			for contract in contracts:
				var mission_id := str(contract.get("id", ""))
				var briefing: Dictionary = instance.call("_contact_briefing", mission_id)
				var reward_profile: Dictionary = state.call("mission_reward_profile", mission_id)
				var high_risk_product: Dictionary = state.call("manufacturer_product_spec", str(reward_profile.get("high_risk_product", "")))
				var standing_product: Dictionary = state.call("manufacturer_product_spec", str(reward_profile.get("standing_product", "")))
				if mission_id.is_empty() or contract_ids.has(mission_id) or briefing.is_empty() or str(briefing.get("name", "")).is_empty() or str(briefing.get("text", "")).is_empty() or str(reward_profile.get("organization_id", "")) != str(contract.get("org_id", "")) or high_risk_product.is_empty() or standing_product.is_empty() or str(high_risk_product.get("manufacturer", "")) != str(standing_product.get("manufacturer", "")):
					contract_catalog_valid = false
					mission_test_failures.append("contract/reward " + mission_id)
				contract_ids[mission_id] = true
			var kestrel_contact: Dictionary = instance.call("_contact_briefing", "kestrel_signal_intercept")
			instance.call("_show_contact", "kestrel_signal_intercept")
			var investigation_choice_count := (instance.get("contact_choices") as HBoxContainer).get_child_count()
			var original_investigation_notes: Array = state.get("investigation_notes").duplicate(true)
			var original_organization_standing: Dictionary = state.get("organization_standing").duplicate(true)
			var original_morrow_rapport := int(state.get("morrow_rapport"))
			var original_morrow_arc_stage := int(state.get("morrow_arc_stage"))
			var original_morrow_history: Array = state.get("morrow_history").duplicate(true)
			var original_case_resolutions: Array = state.get("resolved_investigation_cases").duplicate()
			var original_case_credits := int(state.get("credits"))
			instance.call("_choose_investigation", "kestrel_signal_intercept", "trace_timing")
			var investigation_saved := bool(state.call("has_investigation_note", "kestrel_signal_intercept", "trace_timing"))
			var investigation_profile_path := str(state.get("profile_save_path"))
			var evidence_failure_notes: Array = (state.get("investigation_notes") as Array).duplicate(true)
			var evidence_failure_standing: Dictionary = (state.get("organization_standing") as Dictionary).duplicate(true)
			var evidence_failure_history: Array = (state.get("morrow_history") as Array).duplicate(true)
			var evidence_failure_rapport := int(state.get("morrow_rapport"))
			var evidence_failure_arc := int(state.get("morrow_arc_stage"))
			state.set("profile_save_path", "user://mj_missing_evidence_directory_%d/profile.cfg" % Time.get_ticks_usec())
			var evidence_failure_rejected := not bool(state.call("record_investigation_note", "kestrel_signal_intercept", "challenge_source", "kestrel_relay_authority", "This clue must roll back if storage is unavailable."))
			var evidence_failure_rolled_back := (state.get("investigation_notes") as Array) == evidence_failure_notes and (state.get("organization_standing") as Dictionary) == evidence_failure_standing and (state.get("morrow_history") as Array) == evidence_failure_history and int(state.get("morrow_rapport")) == evidence_failure_rapport and int(state.get("morrow_arc_stage")) == evidence_failure_arc
			state.set("profile_save_path", investigation_profile_path)
			var evidence_transaction_valid := evidence_failure_rejected and evidence_failure_rolled_back
			var investigation_duplicate_rejected := not bool(state.call("record_investigation_note", "kestrel_signal_intercept", "trace_timing", "kestrel_relay_authority", "Duplicate clue."))
			var investigation_foreign_choice_rejected := not bool(state.call("record_investigation_note", "kestrel_signal_intercept", "reconcile_manifest", "kestrel_relay_authority", "Foreign regional clue."))
			var investigation_standing_valid := int(state.call("organization_reputation", "kestrel_relay_authority")) == mini(20, int(original_organization_standing.get("kestrel_relay_authority", 0)) + 1)
			var investigation_notes_found: Array = state.call("investigation_notes_for_mission", "kestrel_signal_intercept")
			instance.call("_show_contact", "kestrel_signal_intercept")
			var investigation_dialogue_label := instance.get("contact_dialogue") as Label
			var recorded_choice_button := (instance.get("contact_choices") as HBoxContainer).get_child(0) as Button
			var investigation_note_visible := investigation_dialogue_label != null and investigation_dialogue_label.text.contains("dropout begins before the external jammer burst")
			var recorded_choice_disabled := recorded_choice_button != null and recorded_choice_button.disabled
			var case_locked_before_all_evidence := not bool(state.call("investigation_case_ready", "kestrel_signal_intercept"))
			var second_evidence_saved := bool(state.call("record_investigation_note", "kestrel_signal_intercept", "challenge_source", "kestrel_relay_authority", "Synthetic second evidence."))
			var third_evidence_saved := bool(state.call("record_investigation_note", "kestrel_signal_intercept", "request_archive", "kestrel_relay_authority", "Synthetic third evidence."))
			var case_ready_after_three := bool(state.call("investigation_case_ready", "kestrel_signal_intercept"))
			var case_failure_resolved: Array = (state.get("resolved_investigation_cases") as Array).duplicate(true)
			var case_failure_credits := int(state.get("credits"))
			var case_failure_standing: Dictionary = (state.get("organization_standing") as Dictionary).duplicate(true)
			var case_failure_history: Array = (state.get("morrow_history") as Array).duplicate(true)
			var case_failure_rapport := int(state.get("morrow_rapport"))
			var case_failure_arc := int(state.get("morrow_arc_stage"))
			state.set("profile_save_path", "user://mj_missing_case_synthesis_directory_%d/profile.cfg" % Time.get_ticks_usec())
			var case_failure_rejected := not bool(state.call("resolve_investigation_case", "kestrel_signal_intercept"))
			var case_failure_rolled_back := (state.get("resolved_investigation_cases") as Array) == case_failure_resolved and int(state.get("credits")) == case_failure_credits and (state.get("organization_standing") as Dictionary) == case_failure_standing and (state.get("morrow_history") as Array) == case_failure_history and int(state.get("morrow_rapport")) == case_failure_rapport and int(state.get("morrow_arc_stage")) == case_failure_arc
			state.set("profile_save_path", investigation_profile_path)
			var case_transaction_valid := case_failure_rejected and case_failure_rolled_back
			instance.call("_show_contact", "kestrel_signal_intercept")
			var synthesis_button := (instance.get("contact_choices") as HBoxContainer).get_child(3) as Button
			var synthesis_button_ready := synthesis_button != null and not synthesis_button.disabled and synthesis_button.text.contains("SYNTHESIZE CASE")
			if synthesis_button_ready:
				synthesis_button.pressed.emit()
			var case_resolved_once := bool(state.call("investigation_case_resolved", "kestrel_signal_intercept"))
			var case_reward_valid := int(state.get("credits")) == original_case_credits + 25 and bool(state.call("investigation_case_resolved", "kestrel_signal_intercept"))
			var duplicate_case_rejected := not bool(state.call("resolve_investigation_case", "kestrel_signal_intercept"))
			var case_standing_valid := int(state.call("organization_reputation", "kestrel_relay_authority")) == mini(20, int(original_organization_standing.get("kestrel_relay_authority", 0)) + 4)
			var investigation_notes_restore: Array = state.get("investigation_notes")
			investigation_notes_restore.clear()
			for saved_note in original_investigation_notes:
				investigation_notes_restore.append((saved_note as Dictionary).duplicate(true))
			state.set("organization_standing", original_organization_standing)
			state.set("credits", original_case_credits)
			var case_resolution_restore: Array = state.get("resolved_investigation_cases")
			case_resolution_restore.clear()
			for resolved_case in original_case_resolutions:
				case_resolution_restore.append(str(resolved_case))
			state.set("morrow_rapport", original_morrow_rapport)
			state.set("morrow_arc_stage", original_morrow_arc_stage)
			var morrow_history_restore: Array = state.get("morrow_history")
			morrow_history_restore.clear()
			for saved_event in original_morrow_history:
				morrow_history_restore.append(str(saved_event))
			state.call("save_profile")
			var vanta_contact: Dictionary = instance.call("_contact_briefing", "vanta_wreck_recovery")
			var ashfall_contact: Dictionary = instance.call("_contact_briefing", "ashfall_foundry_sabotage")
			var original_active_mission := str(state.get("active_mission"))
			var original_active_variant := str(state.get("active_mission_variant"))
			var original_location := str(state.get("current_location"))
			var all_contracts_playable := true
			var expected_mission_layouts := {"kestrel_deadband_mapping":"kestrel_deadband_cartography","kestrel_civic_relay_escort":"kestrel_civic_relay","vanta_drone_recovery":"vanta_drone_blackbox_recovery","vanta_towline_breaker":"vanta_towline_breaker","ashfall_shift_evacuation":"ashfall_shift_evacuation","ashfall_forge_audit":"ashfall_forge_material_audit","kestrel_warden_hunt":"kestrel_warden_hunt","vanta_harvester_hunt":"vanta_harvester_hunt","ashfall_colossus_hunt":"ashfall_colossus_hunt"}
			for contract in contracts:
				state.set("active_mission", str(contract["id"]))
				state.set("current_location", str(contract["location"]))
				for variant in ["CONTROLLED", "HIGH-RISK"]:
					state.set("active_mission_variant", str(variant))
					var mission_scene := load("res://campaign.tscn") as PackedScene
					var mission_instance := mission_scene.instantiate()
					mission_instance.call("_build_stage")
					var objectives: Array = mission_instance.get("mission_objectives")
					var layout_id := str(mission_instance.get("stage_layout_id"))
					var stage_platforms: Array = mission_instance.get("platforms")
					var requires_boss := ["kestrel_warden_hunt", "vanta_harvester_hunt", "ashfall_colossus_hunt"].has(str(contract["id"]))
					var boss_requirement_valid := bool(mission_instance.get("mission_boss_required")) == requires_boss and (not requires_boss or bool(mission_instance.call("_boss_is_alive")))
					var regional_dynamic_hazards: Array = mission_instance.get("dynamic_hazards")
					var dynamic_hazard_kind := "ARC" if str(contract["location"]) == "Kestrel Reach" else ("MAGNETIC" if str(contract["location"]) == "Vanta Reach" else "VENT")
					var dynamic_hazard_valid := regional_dynamic_hazards.size() == 3
					for dynamic_hazard in regional_dynamic_hazards:
						if str(dynamic_hazard.get("kind", "")) != dynamic_hazard_kind or str(dynamic_hazard.get("phase", "")) != "COOLDOWN":
							dynamic_hazard_valid = false
					if objectives.size() != 3 or not bool(mission_instance.get("mission_mode")) or layout_id.is_empty() or stage_platforms.size() < 7 or not boss_requirement_valid or not dynamic_hazard_valid:
						all_contracts_playable = false
						mission_test_failures.append("%s/%s objectives=%d mission=%s layout=%s platforms=%d" % [str(contract["id"]), str(variant), objectives.size(), str(mission_instance.get("mission_mode")), layout_id, stage_platforms.size()])
					if expected_mission_layouts.has(str(contract["id"])) and layout_id != str(expected_mission_layouts[str(contract["id"])]):
						all_contracts_playable = false
						mission_test_failures.append("%s/%s layout expected %s got %s" % [str(contract["id"]), str(variant), str(expected_mission_layouts[str(contract["id"])]), layout_id])
					for objective in objectives:
						var objective_x := float(objective.get("x", -1.0))
						var objective_on_platform := false
						for platform in stage_platforms:
							if objective_x >= platform.position.x and objective_x <= platform.end.x:
								objective_on_platform = true
								break
						if not objective_on_platform:
							all_contracts_playable = false
							mission_test_failures.append("%s/%s objective %.0f has no platform" % [str(contract["id"]), str(variant), objective_x])
					mission_instance.free()
			var intel_cases: Array = state.get("resolved_investigation_cases")
			var intel_case_backup: Array = intel_cases.duplicate()
			intel_cases.clear()
			intel_cases.append("kestrel_signal_intercept")
			state.set("active_mission", "kestrel_signal_intercept")
			state.set("active_mission_variant", "CONTROLLED")
			state.set("current_location", "Kestrel Reach")
			var intel_scene := (load("res://campaign.tscn") as PackedScene).instantiate()
			get_root().add_child(intel_scene)
			await process_frame
			var case_intel_active := bool(intel_scene.get("investigation_intel_active"))
			var case_intel_briefing := str(intel_scene.get("operation_brief")).contains("VERIFIED CASE INTEL")
			var case_intel_reward := str(intel_scene.get("operation_brief")).contains("Intel completion bonus +35 credits")
			intel_scene.queue_free()
			await process_frame
			state.set("active_mission", "kestrel_deadband_mapping")
			var regional_intel_scene := (load("res://campaign.tscn") as PackedScene).instantiate()
			get_root().add_child(regional_intel_scene)
			await process_frame
			var regional_case_intel_active := bool(regional_intel_scene.get("investigation_intel_active"))
			var regional_case_intel_briefing := str(regional_intel_scene.get("operation_brief")).contains("REGIONAL CASE INTEL")
			var regional_case_no_duplicate_reward := not str(regional_intel_scene.get("operation_brief")).contains("Intel completion bonus +35 credits")
			regional_intel_scene.queue_free()
			await process_frame
			var regional_intel_scope_valid := bool(state.call("regional_investigation_intel_active", "Kestrel Reach")) and not bool(state.call("regional_investigation_intel_active", "Vanta Reach"))
			var mission_completion_path := str(state.get("profile_save_path"))
			var mission_completion_credits := int(state.get("credits"))
			var mission_completion_count := int(state.get("mission_count"))
			var mission_completion_list: Array = (state.get("completed_missions") as Array).duplicate(true)
			var mission_completion_standing: Dictionary = (state.get("organization_standing") as Dictionary).duplicate(true)
			var mission_completion_owned: Array = (state.get("owned_products") as Array).duplicate(true)
			var mission_completion_support: Array = (state.get("location_support") as Array).duplicate(true)
			var mission_completion_mastery: Dictionary = (state.get("manufacturer_part_mastery") as Dictionary).duplicate(true)
			var mission_completion_jockey: Dictionary = (state.get("jockey") as Dictionary).duplicate(true)
			var mission_completion_unlocks: Array = (state.get("jockey_skill_unlocks") as Array).duplicate(true)
			var mission_completion_history: Array = (state.get("morrow_history") as Array).duplicate(true)
			var mission_completion_rapport := int(state.get("morrow_rapport"))
			var mission_completion_arc := int(state.get("morrow_arc_stage"))
			state.set("active_mission", "kestrel_signal_intercept")
			state.set("active_mission_variant", "CONTROLLED")
			state.set("current_location", "Kestrel Reach")
			state.set("profile_save_path", "user://mj_missing_mission_completion_directory_%d/profile.cfg" % Time.get_ticks_usec())
			state.call("complete_mission", "kestrel_signal_intercept", 145)
			var mission_completion_rollback_valid := int(state.get("credits")) == mission_completion_credits and int(state.get("mission_count")) == mission_completion_count and (state.get("completed_missions") as Array) == mission_completion_list and str(state.get("active_mission")) == "kestrel_signal_intercept" and str(state.get("active_mission_variant")) == "CONTROLLED" and (state.get("organization_standing") as Dictionary) == mission_completion_standing and (state.get("owned_products") as Array) == mission_completion_owned and (state.get("location_support") as Array) == mission_completion_support and (state.get("manufacturer_part_mastery") as Dictionary) == mission_completion_mastery and (state.get("jockey") as Dictionary) == mission_completion_jockey and (state.get("jockey_skill_unlocks") as Array) == mission_completion_unlocks and (state.get("morrow_history") as Array) == mission_completion_history and int(state.get("morrow_rapport")) == mission_completion_rapport and int(state.get("morrow_arc_stage")) == mission_completion_arc
			state.set("profile_save_path", mission_completion_path)
			state.set("credits", mission_completion_credits)
			state.set("mission_count", mission_completion_count)
			state.set("completed_missions", mission_completion_list)
			state.set("organization_standing", mission_completion_standing)
			state.set("owned_products", mission_completion_owned)
			state.set("location_support", mission_completion_support)
			state.set("manufacturer_part_mastery", mission_completion_mastery)
			state.set("jockey", mission_completion_jockey)
			state.set("jockey_skill_unlocks", mission_completion_unlocks)
			state.set("morrow_history", mission_completion_history)
			state.set("morrow_rapport", mission_completion_rapport)
			state.set("morrow_arc_stage", mission_completion_arc)
			intel_cases.clear()
			for old_case in intel_case_backup:
				intel_cases.append(str(old_case))
			state.set("active_mission", original_active_mission)
			state.set("active_mission_variant", original_active_variant)
			state.set("current_location", original_location)
			var legacy_contacts_valid := str(kestrel_contact.get("name", "")) == "Mara Venn" and str(vanta_contact.get("name", "")) == "Juno Rake" and str(ashfall_contact.get("name", "")) == "Dax Orin"
			if not legacy_contacts_valid:
				mission_test_failures.append("legacy contacts %s / %s / %s" % [str(kestrel_contact.get("name", "")), str(vanta_contact.get("name", "")), str(ashfall_contact.get("name", ""))])
			if not acceptance_transaction_valid:
				mission_test_failures.append("mission acceptance persistence rollback")
			if not evidence_transaction_valid:
				mission_test_failures.append("investigation evidence persistence rollback")
			if not case_transaction_valid:
				mission_test_failures.append("investigation synthesis persistence rollback")
			if not mission_completion_rollback_valid:
				mission_test_failures.append("mission completion persistence rollback")
			if not contract_catalog_valid or not all_contracts_playable or not legacy_contacts_valid or investigation_choice_count != 4 or not investigation_saved or not investigation_duplicate_rejected or not evidence_transaction_valid or not case_transaction_valid or not investigation_foreign_choice_rejected or not investigation_standing_valid or investigation_notes_found.size() != 1 or not investigation_note_visible or not recorded_choice_disabled or not case_locked_before_all_evidence or not second_evidence_saved or not third_evidence_saved or not case_ready_after_three or not synthesis_button_ready or not case_resolved_once or not case_reward_valid or not duplicate_case_rejected or not case_standing_valid or not case_intel_active or not case_intel_briefing or not case_intel_reward or not regional_case_intel_active or not regional_case_intel_briefing or not regional_case_no_duplicate_reward or not regional_intel_scope_valid or not mission_completion_rollback_valid:
				push_error("LOGIC_SMOKE_FAIL // Twelve regional contracts, boss hunts, evidence synthesis and campaign objective wiring // " + str(mission_test_failures))
				quit(1)
				return
		if scene_path == "res://hull_assembler.tscn":
			var front_offset_control := instance.find_child("CustomHullFrontPortOffset", true, false) as SpinBox
			var rear_offset_control := instance.find_child("CustomHullRearPortOffset", true, false) as SpinBox
			var front_angle_control := instance.find_child("CustomHullFrontPortAngle", true, false) as SpinBox
			var rear_angle_control := instance.find_child("CustomHullRearPortAngle", true, false) as SpinBox
			var passage_width_control := instance.find_child("CustomHullPassageWidth", true, false) as SpinBox
			var geometry_layer_control := instance.find_child("CustomHullInternalLayers", true, false) as SpinBox
			var fabrication_quote := instance.find_child("CustomHullFabricationQuote", true, false) as Label
			var contour_front_control := instance.find_child("CustomHullContourFront", true, false) as SpinBox
			var contour_front_sixth_control := instance.find_child("CustomHullContourFrontSixth", true, false) as SpinBox
			var contour_rear_sixth_control := instance.find_child("CustomHullContourRearSixth", true, false) as SpinBox
			var contour_front_quarter_control := instance.find_child("CustomHullContourFrontQuarter", true, false) as SpinBox
			var contour_center_control := instance.find_child("CustomHullContourCenter", true, false) as SpinBox
			var contour_rear_quarter_control := instance.find_child("CustomHullContourRearQuarter", true, false) as SpinBox
			var contour_rear_control := instance.find_child("CustomHullContourRear", true, false) as SpinBox
			var add_contour_vertex := instance.find_child("CustomHullAddContourVertex", true, false) as Button
			var remove_contour_vertex := instance.find_child("CustomHullRemoveContourVertex", true, false) as Button
			var contour_count_label := instance.find_child("CustomHullContourVertexCount", true, false) as Label
			var extra_contour_control := instance.find_child("CustomHullContourExtra08", true, false) as SpinBox
			var contour_x_control := instance.find_child("CustomHullContourX08", true, false) as SpinBox
			var last_contour_control := instance.find_child("CustomHullContourExtra64", true, false) as SpinBox
			var lower_contour_control := instance.find_child("CustomHullLowerContour08", true, false) as SpinBox
			var last_lower_contour_control := instance.find_child("CustomHullLowerContour64", true, false) as SpinBox
			var lower_contour_x_control := instance.find_child("CustomHullLowerContourX08", true, false) as SpinBox
			var last_lower_contour_x_control := instance.find_child("CustomHullLowerContourX64", true, false) as SpinBox
			var geometry_picker_f := instance.find_child("CustomHullGeometryPartF", true, false) as OptionButton
			var geometry_picker_count := 0
			for component_letter in ["A", "B", "C", "D", "E", "F"]:
				if instance.find_child("CustomHullGeometryPart" + component_letter, true, false) is OptionButton:
					geometry_picker_count += 1
			var connector_controls_valid := front_offset_control != null and rear_offset_control != null and front_angle_control != null and rear_angle_control != null and passage_width_control != null and geometry_layer_control != null and fabrication_quote != null and geometry_layer_control.min_value == 0.0 and geometry_layer_control.max_value == 8.0 and contour_front_control != null and contour_front_quarter_control != null and contour_center_control != null and contour_rear_quarter_control != null and contour_front_sixth_control != null and contour_rear_sixth_control != null and contour_rear_control != null and add_contour_vertex != null and remove_contour_vertex != null and contour_count_label != null and extra_contour_control != null and contour_x_control != null and last_contour_control != null and lower_contour_control != null and last_lower_contour_control != null and lower_contour_x_control != null and last_lower_contour_x_control != null and geometry_picker_f != null and geometry_picker_count == 6
			if connector_controls_valid:
				geometry_layer_control.value = 4.0
				var reinforcement_quote_valid := fabrication_quote.text.contains("4 REINFORCEMENT LAYERS")
				geometry_layer_control.value = 2.0
				connector_controls_valid = connector_controls_valid and reinforcement_quote_valid
				add_contour_vertex.emit_signal("pressed")
				var extra_field := extra_contour_control.get_parent() as Control
				var expanded_contour_ui := extra_field != null and extra_field.visible and contour_count_label.text == "8 / 64 PAIRED TOP / LOWER VERTICES"
				var expanded_horizontal_vertex_ui := (contour_x_control.get_parent() as Control).visible
				var expanded_lower_vertex_ui := (lower_contour_control.get_parent() as Control).visible
				var expanded_lower_horizontal_ui := (lower_contour_x_control.get_parent() as Control).visible
				remove_contour_vertex.emit_signal("pressed")
				connector_controls_valid = expanded_contour_ui and expanded_horizontal_vertex_ui and expanded_lower_vertex_ui and expanded_lower_horizontal_ui and extra_field != null and not extra_field.visible and not (lower_contour_x_control.get_parent() as Control).visible and contour_count_label.text == "7 / 64 PAIRED TOP / LOWER VERTICES"
			if not connector_controls_valid:
				push_error("SCENE_SMOKE_FAIL // Hull Assembly Bay dimensional connector joint editor")
				quit(1)
				return
		if scene_path == "res://boarding_defense.tscn":
			var saboteur_profile: Dictionary = instance.call("_boarder_profile", 3, false)
			var demolitionist_profile: Dictionary = instance.call("_boarder_profile", 4, false)
			var coordinator_profile: Dictionary = instance.call("_boarder_profile", 0, true)
			var specialist_roles_valid := str(saboteur_profile.get("role", "")) == "SABOTEUR" and int(saboteur_profile.get("damage", 0)) == 8 and str(demolitionist_profile.get("role", "")) == "DEMOLITIONIST" and int(demolitionist_profile.get("damage", 0)) == 12 and str(coordinator_profile.get("role", "")) == "COORDINATOR"
			var medic_profile: Dictionary = instance.call("_boarder_profile", 5, false)
			var jammer_profile: Dictionary = instance.call("_boarder_profile", 6, false)
			var marksman_profile: Dictionary = instance.call("_boarder_profile", 7, false)
			var shield_bearer_profile: Dictionary = instance.call("_boarder_profile", 8, false)
			var saved_shield_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var shield_test_enemies: Array[Dictionary] = [
				{"role":"SHIELD_BEARER","x":600.0,"deck":0,"squad_id":4},
				{"role":"RAIDER","x":740.0,"deck":0,"squad_id":4},
				{"role":"RAIDER","x":650.0,"deck":1,"squad_id":4},
				{"role":"RAIDER","x":620.0,"deck":0,"squad_id":5}
			]
			instance.set("enemies", shield_test_enemies)
			var shield_same_squad_cover := bool(instance.call("_shield_bearer_is_covering", shield_test_enemies[1]))
			var shield_cross_deck_blocked := not bool(instance.call("_shield_bearer_is_covering", shield_test_enemies[2]))
			var shield_cross_squad_blocked := not bool(instance.call("_shield_bearer_is_covering", shield_test_enemies[3]))
			instance.set("enemies", saved_shield_enemies)
			var shield_coverage_valid := shield_same_squad_cover and shield_cross_deck_blocked and shield_cross_squad_blocked and str(shield_bearer_profile.get("role", "")) == "SHIELD_BEARER"
			var independent_squads_valid := int(instance.call("_boarder_squad_id", 0, 2)) == 20 and int(instance.call("_boarder_squad_id", 4, 2)) == 21 and bool(instance.call("_boarder_is_coordinator", 0)) and bool(instance.call("_boarder_is_coordinator", 4)) and not bool(instance.call("_boarder_is_coordinator", 3))
			var first_squad_lift := float(instance.call("_elevator_x_for_squad", 500.0, 500.0, 0, [400.0, 600.0]))
			var second_squad_lift := float(instance.call("_elevator_x_for_squad", 500.0, 500.0, 1, [400.0, 600.0]))
			var single_lift_fallback := float(instance.call("_elevator_x_for_squad", 500.0, 500.0, 1, [450.0]))
			var squad_lift_spread_valid := not is_equal_approx(first_squad_lift, second_squad_lift) and is_equal_approx(single_lift_fallback, 450.0)
			var saved_projectiles: Array[Dictionary] = instance.get("boarding_projectiles").duplicate(true)
			var saved_marksman_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var saved_marksman_player_x := float(instance.get("player_x"))
			var saved_marksman_player_deck := int(instance.get("player_deck"))
			var saved_marksman_integrity := int(instance.get("player_integrity"))
			var saved_marksman_hit_timer := float(instance.get("player_hit_timer"))
			var empty_boarding_projectiles: Array[Dictionary] = []
			instance.set("boarding_projectiles", empty_boarding_projectiles)
			instance.set("player_x", 500.0)
			instance.set("player_deck", 0)
			var marksman_fired := bool(instance.call("_fire_marksman_shot", {"role":"MARKSMAN","x":760.0,"deck":0,"damage":9})) and not (instance.get("boarding_projectiles") as Array).is_empty() and bool((instance.get("boarding_projectiles") as Array)[0].get("hostile", false))
			var swept_boarding_test_enemies: Array[Dictionary] = [{"role":"RAIDER","x":600.0,"deck":0,"hp":50.0,"max_hp":50.0,"squad_id":1}]
			instance.set("enemies", swept_boarding_test_enemies)
			var friendly_boarding_test_shots: Array[Dictionary] = [{"x":450.0,"y":float(instance.call("_floor_y", 0)) - 42.0,"vx":2000.0,"vy":0.0,"radius":8.0,"damage":15.0,"life":1.0,"deck":0,"hostile":false}]
			instance.set("boarding_projectiles", friendly_boarding_test_shots)
			instance.call("_update_boarding_projectiles", 0.1)
			var swept_boarding_enemies: Array = instance.get("enemies")
			var swept_boarding_projectile_hit := swept_boarding_enemies.size() == 1 and absf(float(swept_boarding_enemies[0].get("hp", 50.0)) - 35.0) < 0.001 and (instance.get("boarding_projectiles") as Array).is_empty()
			instance.set("enemies", empty_boarding_projectiles)
			instance.set("player_x", 600.0)
			instance.set("player_deck", 0)
			instance.set("player_integrity", 100)
			instance.set("player_hit_timer", 0.0)
			var saved_guard_active := bool(instance.get("guard_active"))
			instance.set("guard_active", false)
			var hostile_boarding_test_shots: Array[Dictionary] = [{"x":450.0,"y":float(instance.call("_floor_y", 0)) - 42.0,"vx":2000.0,"vy":0.0,"radius":8.0,"damage":10.0,"life":1.0,"deck":0,"hostile":true}]
			instance.set("boarding_projectiles", hostile_boarding_test_shots)
			instance.call("_update_boarding_projectiles", 0.1)
			var swept_hostile_projectile_hit := int(instance.get("player_integrity")) == 90 and (instance.get("boarding_projectiles") as Array).is_empty()
			instance.set("boarding_projectiles", saved_projectiles)
			instance.set("enemies", saved_marksman_enemies)
			instance.set("player_x", saved_marksman_player_x)
			instance.set("player_deck", saved_marksman_player_deck)
			instance.set("player_integrity", saved_marksman_integrity)
			instance.set("player_hit_timer", saved_marksman_hit_timer)
			instance.set("guard_active", saved_guard_active)
			state.call("set_pilot_integrity", saved_marksman_integrity)
			var saved_jammer_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var saved_jammer_player_x := float(instance.get("player_x"))
			var saved_jammer_player_deck := int(instance.get("player_deck"))
			var jammer_test_enemies: Array[Dictionary] = [{"role":"JAMMER","x":650.0,"deck":0,"hp":54.0,"max_hp":54.0,"squad_id":1}]
			instance.set("enemies", jammer_test_enemies)
			instance.set("player_x", 500.0)
			instance.set("player_deck", 0)
			var jammer_pressure_active := bool(instance.call("_jammer_is_nearby"))
			instance.set("player_deck", 1)
			var jammer_pressure_deck_local := not bool(instance.call("_jammer_is_nearby"))
			instance.set("enemies", saved_jammer_enemies)
			instance.set("player_x", saved_jammer_player_x)
			instance.set("player_deck", saved_jammer_player_deck)
			var original_medic_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var medic_test_enemies: Array[Dictionary] = [
				{"role":"MEDIC","x":500.0,"deck":0,"hp":42.0,"max_hp":42.0,"squad_id":1,"medic_cooldown":0.0},
				{"role":"RAIDER","x":560.0,"deck":0,"hp":12.0,"max_hp":34.0,"squad_id":1},
				{"role":"HEAVY","x":590.0,"deck":0,"hp":30.0,"max_hp":92.0,"squad_id":1},
				{"role":"RAIDER","x":520.0,"deck":1,"hp":10.0,"max_hp":34.0,"squad_id":1},
				{"role":"RAIDER","x":550.0,"deck":0,"hp":10.0,"max_hp":34.0,"squad_id":2}
			]
			instance.set("enemies", medic_test_enemies)
			var medic_heal_triggered := bool(instance.call("_medic_support_step", 0, 0.1))
			var healed_boarders: Array = instance.get("enemies")
			var medic_healing_valid := medic_heal_triggered and absf(float(healed_boarders[1].get("hp", 0.0)) - 21.0) < 0.001 and absf(float(healed_boarders[2].get("hp", 0.0)) - 39.0) < 0.001 and absf(float(healed_boarders[3].get("hp", 0.0)) - 10.0) < 0.001 and absf(float(healed_boarders[4].get("hp", 0.0)) - 10.0) < 0.001
			instance.set("enemies", original_medic_enemies)
			var new_specialist_roles_valid := str(medic_profile.get("role", "")) == "MEDIC" and str(jammer_profile.get("role", "")) == "JAMMER" and str(marksman_profile.get("role", "")) == "MARKSMAN" and marksman_fired and swept_boarding_projectile_hit and swept_hostile_projectile_hit and shield_coverage_valid and independent_squads_valid and medic_healing_valid and jammer_pressure_active and jammer_pressure_deck_local and squad_lift_spread_valid
			var saboteur_tint: Color = instance.call("_boarder_tint", "SABOTEUR")
			var demolitionist_tint: Color = instance.call("_boarder_tint", "DEMOLITIONIST")
			var marksman_tint: Color = instance.call("_boarder_tint", "MARKSMAN")
			var jammer_tint: Color = instance.call("_boarder_tint", "JAMMER")
			var specialist_visuals_valid: bool = not saboteur_tint.is_equal_approx(demolitionist_tint) and not demolitionist_tint.is_equal_approx(instance.call("_boarder_tint", "HEAVY")) and not marksman_tint.is_equal_approx(jammer_tint) and not instance.call("_boarder_tint", "SHIELD_BEARER").is_equal_approx(marksman_tint)
			if not specialist_roles_valid or not new_specialist_roles_valid or not specialist_visuals_valid:
				push_error("LOGIC_SMOKE_FAIL // Boarding roles base=%s new=%s visuals=%s marksman=%s swept=%s hostile_swept=%s medic=%s jammer=%s" % [str(specialist_roles_valid), str(new_specialist_roles_valid), str(specialist_visuals_valid), str(marksman_fired), str(swept_boarding_projectile_hit), str(swept_hostile_projectile_hit), str(medic_healing_valid), str(jammer_pressure_active and jammer_pressure_deck_local)] + " notice=" + str(instance.get("notice")) + " proj=" + str((instance.get("boarding_projectiles") as Array).size()))
				quit(1)
				return
			var boarding_touch := InputEventScreenTouch.new()
			boarding_touch.index = 3
			boarding_touch.position = Vector2(120, 520)
			boarding_touch.pressed = true
			instance.call("_input", boarding_touch)
			var boarding_drag := InputEventScreenDrag.new()
			boarding_drag.index = 3
			boarding_drag.position = Vector2(205, 520)
			instance.call("_input", boarding_drag)
			var boarding_joystick_valid := float(instance.get("move_axis")) > 0.9
			var boarding_release := InputEventScreenTouch.new()
			boarding_release.index = 3
			boarding_release.position = Vector2(205, 520)
			boarding_release.pressed = false
			instance.call("_input", boarding_release)
			var boarding_buttons := 0
			for child in instance.get_children():
				if child is CanvasLayer:
					for control in child.get_children():
						if control is Button and ["A", "B"].has(str(control.text)):
							boarding_buttons += 1
			instance.call("_begin_action", 1)
			instance.set("move_axis", 1.0)
			instance.call("_update_action_context", 0.3)
			var boarding_guard_valid := bool(instance.get("guard_active"))
			instance.call("_release_action", 1)
			if not boarding_joystick_valid or boarding_buttons != 2 or not boarding_guard_valid:
				push_error("LOGIC_SMOKE_FAIL // Boarding joystick=%s A/B=%d guard=%s" % [str(boarding_joystick_valid), boarding_buttons, str(boarding_guard_valid)])
				quit(1)
				return
			var saved_bulkheads: Array[Dictionary] = instance.get("bulkheads").duplicate(true)
			var bulkhead_test_state: Array[Dictionary] = [{"x":760.0,"deck":0,"hp":120.0,"max_hp":120.0,"open":false}]
			var bulkhead_test_enemies: Array[Dictionary] = [{"x":780.0,"deck":0,"hp":40.0,"max_hp":40.0,"speed":0.0,"damage":7,"name":"BULKHEAD TEST BREACHER","attack":0.0,"target_x":500.0,"target_deck":0,"target_installation":""}]
			instance.set("bulkheads", bulkhead_test_state)
			instance.set("enemies", bulkhead_test_enemies)
			instance.call("_update_boarders", 0.1)
			var boarder_bulkhead_damage := float(instance.get("bulkheads")[0].get("hp", 120.0)) < 120.0
			var boarder_held_at_bulkhead := absf(float(instance.get("enemies")[0].get("x", 0.0)) - 780.0) < 0.1
			var no_bulkhead_test_enemies: Array[Dictionary] = []
			instance.set("enemies", no_bulkhead_test_enemies)
			instance.set("player_x", 700.0)
			instance.set("player_deck", 0)
			instance.set("player_facing", 1.0)
			var hp_before_player_breach := float(instance.get("bulkheads")[0].get("hp", 120.0))
			instance.call("_resolve_boarding_strike", "Driving Palm", false)
			var player_bulkhead_damage := float(instance.get("bulkheads")[0].get("hp", 120.0)) < hp_before_player_breach
			instance.set("bulkheads", saved_bulkheads)
			if not boarder_bulkhead_damage or not boarder_held_at_bulkhead or not player_bulkhead_damage:
				push_error("LOGIC_SMOKE_FAIL // Destructible bulkhead blocks boarders and can be breached by Pilot Mech")
				quit(1)
				return
			var original_spawned_count := int(instance.get("spawned"))
			var no_coordinator_test_enemies: Array[Dictionary] = []
			instance.set("enemies", no_coordinator_test_enemies)
			instance.set("spawned", 0)
			for spawn_index in range(5):
				instance.call("_spawn_boarder")
			var coordinated_boarders: Array = instance.get("enemies")
			var coordinator_found := false
			for boarder in coordinated_boarders:
				if bool(boarder.get("coordinator", false)) and str(boarder.get("name", "")) == "BREACH COORDINATOR":
					coordinator_found = true
			var squad_orders_consistent := true
			for boarder in coordinated_boarders:
				if bool(boarder.get("coordinator", false)) or str(boarder.get("role", "")) == "MEDIC":
					continue
				var coordinator_order: Dictionary = instance.call("_squad_coordinator_target", int(boarder.get("squad_id", -1)))
				if not coordinator_order.is_empty():
					var expected_flank_target := clampf(float(coordinator_order.get("target_x", 0.0)) + float(instance.call("_squad_formation_offset", int(boarder.get("squad_id", -1)), int(boarder.get("squad_slot", 0)))), 250.0, 1030.0)
					squad_orders_consistent = squad_orders_consistent and str(boarder.get("target_installation", "")) == str(coordinator_order.get("target_installation", "")) and int(boarder.get("target_deck", 0)) == int(coordinator_order.get("target_deck", 0)) and is_equal_approx(float(boarder.get("target_x", 0.0)), expected_flank_target)
			var coordinator_target_valid := coordinator_found and coordinated_boarders.size() == 5 and squad_orders_consistent
			var no_saved_boarding_enemies: Array[Dictionary] = []
			instance.set("enemies", no_saved_boarding_enemies)
			instance.set("spawned", original_spawned_count)
			var saved_boarding_enemies: Array[Dictionary] = instance.get("enemies").duplicate(true)
			var saved_squad_player_x := float(instance.get("player_x"))
			var saved_squad_player_deck := int(instance.get("player_deck"))
			instance.set("player_x", 300.0)
			instance.set("player_deck", 1)
			var squad_test_enemies: Array[Dictionary] = [
				{"x":500.0,"deck":0,"hp":34.0,"max_hp":34.0,"speed":100.0,"damage":7,"name":"RAIDER","attack":0.0,"target_x":1100.0,"target_deck":0,"target_installation":"","coordinator":false,"squad_id":1},
				{"x":650.0,"deck":0,"hp":86.0,"max_hp":86.0,"speed":46.0,"damage":10,"name":"BREACH COORDINATOR","attack":0.0,"target_x":1100.0,"target_deck":0,"target_installation":"","coordinator":true,"squad_id":1}
			]
			instance.set("enemies", squad_test_enemies)
			instance.call("_update_boarders", 0.1)
			var squad_speed_enemies: Array = instance.get("enemies")
			var squad_speed_valid := squad_speed_enemies.size() == 2 and is_equal_approx(float(squad_speed_enemies[0].get("x", 0.0)), 511.8)
			instance.set("enemies", saved_boarding_enemies)
			instance.set("player_x", saved_squad_player_x)
			instance.set("player_deck", saved_squad_player_deck)
			var saved_boarding_x := float(instance.get("player_x"))
			instance.set("player_x", 400.0)
			instance.set("player_deck", 0)
			var boarding_smoke_enemies: Array[Dictionary] = [{"x":520.0,"deck":0,"hp":120.0,"max_hp":120.0,"name":"SMOKE RAIDER","speed":0.0,"damage":1,"attack":2.0,"target_x":118.0,"target_deck":0,"target_installation":""}]
			instance.set("enemies", boarding_smoke_enemies)
			instance.call("_strike", 4)
			var boarding_move: Dictionary = state.call("move_data", str(state.call("get_full_mech_moves")[4]))
			var boarding_startup_synced := bool(instance.get("player_pending_strike")) and absf(float(instance.get("pending_strike_timer")) - float(boarding_move.get("startup_frames", 1)) / 60.0) < 0.001
			instance.set("player_pending_strike", false)
			instance.call("_resolve_boarding_strike", "Driving Palm", false)
			var boarding_active_synced := absf(float(instance.get("player_active_hitbox_timer")) - float(state.call("move_data", "Driving Palm").get("active_frames", 4)) / 60.0) < 0.001
			instance.call("_resolve_boarding_strike", "Charged Nova", false)
			var boarding_projectile_valid: bool = not instance.get("boarding_projectiles").is_empty()
			instance.call("_resolve_boarding_strike", "Static Snare", false)
			var boarding_trap_valid: bool = not instance.get("boarding_traps").is_empty()
			instance.call("_resolve_boarding_strike", "Counter Bloom", false)
			var boarding_counter_valid: bool = float(instance.get("player_counter_timer")) > 0.0
			instance.call("_resolve_boarding_strike", "Rift Step", false)
			var boarding_dash_valid: bool = float(instance.get("player_x")) > 400.0
			instance.set("player_x", 400.0)
			instance.call("_resolve_boarding_strike", "Gravity Well", false)
			var pulled_boarders: Array = instance.get("enemies")
			var boarding_pull_valid: bool = pulled_boarders.is_empty() or float(pulled_boarders[0].get("x", 520.0)) < 520.0
			instance.set("enemies", saved_boarding_enemies)
			instance.set("player_x", saved_boarding_x)
			if not boarding_projectile_valid or not boarding_trap_valid or not boarding_counter_valid or not boarding_dash_valid or not boarding_pull_valid or not boarding_startup_synced or not boarding_active_synced or not coordinator_target_valid or not squad_speed_valid:
				push_error("LOGIC_SMOKE_FAIL // Boarding projectile=%s trap=%s counter=%s dash=%s pull=%s startup=%s active=%s coordinator=%s squad_speed=%s" % [boarding_projectile_valid, boarding_trap_valid, boarding_counter_valid, boarding_dash_valid, boarding_pull_valid, boarding_startup_synced, boarding_active_synced, coordinator_target_valid, squad_speed_valid])
				quit(1)
				return
			var original_connector_goliath: Dictionary = state.get("goliath").duplicate(true)
			var connector_goliath: Dictionary = original_connector_goliath.duplicate(true)
			var connector_objects: Array = connector_goliath.get("interior_objects", []).duplicate()
			connector_objects.append("Stairwell Connector")
			connector_goliath["interior_objects"] = connector_objects
			connector_goliath["placements_2d"] = {"Stairwell Connector":Vector2(900.0, 164.0)}
			state.set("goliath", connector_goliath)
			var connector_positions: Array = state.call("goliath_deck_connector_positions")
			var connector_screen_positions: Array = instance.call("_deck_connector_screen_positions")
			var nearest_connector := float(instance.call("_elevator_x", 435.0))
			var extra_connector_valid := connector_positions.size() == 2 and connector_screen_positions.size() == 2 and absf(nearest_connector - 435.0) < 1.0
			var stairwell_access: Dictionary = state.call("goliath_deck_connector_access", 900.0, 48.0)
			var stairwell_access_valid := bool(stairwell_access.get("available", false)) and str(stairwell_access.get("lower_compartment", "")).begins_with("Command Spine") and str(stairwell_access.get("upper_compartment", "")).begins_with("Command Spine")
			var stairwell_link_sealed := bool(state.call("set_goliath_deck_connector_open", "Stairwell Connector", false))
			var sealed_stairwell_positions: Array = state.call("goliath_deck_connector_positions")
			var sealed_stairwell_access: Dictionary = state.call("goliath_deck_connector_access", 900.0, 48.0, "Stairwell Connector")
			var sealed_link_blocks_transfer := sealed_stairwell_positions.size() == 1 and sealed_stairwell_access.is_empty()
			var unknown_vertical_link_rejected := not bool(state.call("set_goliath_deck_connector_open", "Unbuilt Lift", false))
			var elevator_link_sealed := bool(state.call("set_goliath_deck_connector_open", "DECK ELEVATOR", false))
			var all_vertical_links_sealed_disconnected := elevator_link_sealed and not bool(state.call("goliath_compartment_plan_connected"))
			var elevator_link_reopened := bool(state.call("set_goliath_deck_connector_open", "DECK ELEVATOR", true))
			var elevator_reopen_restores_connectivity := elevator_link_reopened and bool(state.call("goliath_compartment_plan_connected"))
			var stairwell_link_reopened := bool(state.call("set_goliath_deck_connector_open", "Stairwell Connector", true))
			var reopened_stairwell_access: Dictionary = state.call("goliath_deck_connector_access", 900.0, 48.0, "Stairwell Connector")
			var reopened_link_restores_transfer := stairwell_link_reopened and bool(reopened_stairwell_access.get("available", false))
			var remote_connector_rejected: Dictionary = state.call("goliath_deck_connector_access", 700.0, 32.0)
			var remote_connector_blocked := remote_connector_rejected.is_empty()
			var connector_landing_test: Node2D = load("res://goliath.tscn").instantiate() as Node2D
			connector_landing_test.set("player", Vector2(900.0, 500.0))
			var occupied_vertical_link_blocks_closure := bool(connector_landing_test.call("_player_blocks_vertical_connector_closure", "Stairwell Connector"))
			connector_landing_test.set("player", Vector2(980.0, 500.0))
			var clear_vertical_link_allows_closure := not bool(connector_landing_test.call("_player_blocks_vertical_connector_closure", "Stairwell Connector"))
			var safe_connector_landing := float(connector_landing_test.call("_safe_connector_landing_x", 435.0, 1, "DECK ELEVATOR"))
			connector_landing_test.free()
			var safe_connector_landing_valid := safe_connector_landing >= 100.0 and safe_connector_landing <= float(state.call("goliath_ship_length")) - 100.0
			state.set("goliath", original_connector_goliath)
			var original_compartment_door_state: Dictionary = state.get("goliath").duplicate(true)
			var door_closed_for_boarding := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false))
			var first_compartment: Dictionary = state.call("goliath_compartment_layout")[0]
			var door_world_x := float(first_compartment["x"]) + float(first_compartment["width"])
			var door_screen_x := 180.0 + door_world_x / float(state.call("goliath_ship_length")) * 850.0
			var closed_door_route: Dictionary = instance.call("_blocking_compartment_door", 0, door_screen_x + 80.0, door_screen_x - 80.0)
			var closed_door_detected := not closed_door_route.is_empty() and str(closed_door_route.get("left_module", "")) == "Command Spine" and int(closed_door_route.get("left_bay", -1)) == 0
			instance.set("player_x", 1100.0)
			instance.set("player_deck", 1)
			instance.set("player_integrity", 100)
			instance.set("result", "")
			instance.set("bulkheads", [])
			instance.set("compartment_door_breach_progress", {})
			var compartment_door_test_enemies: Array[Dictionary] = [{"name":"BREACHER","role":"BREACHER","x":door_screen_x + 20.0,"deck":0,"target_deck":0,"target_x":door_screen_x - 100.0,"speed":90.0,"attack":0.0,"damage":12,"hp":100.0,"max_hp":100.0,"squad_id":9}]
			instance.set("enemies", compartment_door_test_enemies)
			instance.call("_update_boarders", 1.1)
			instance.call("_update_boarders", 1.1)
			instance.call("_update_boarders", 1.1)
			var compartment_door_breached := bool(state.call("goliath_compartment_door_open", "Command Spine", 0, 0, "Command Spine", 1))
			state.set("goliath", original_compartment_door_state)
			instance.set("enemies", [])
			var compartment_door_boarding_valid := door_closed_for_boarding and closed_door_detected and compartment_door_breached and stairwell_access_valid and sealed_link_blocks_transfer and unknown_vertical_link_rejected and all_vertical_links_sealed_disconnected and elevator_reopen_restores_connectivity and reopened_link_restores_transfer and occupied_vertical_link_blocks_closure and clear_vertical_link_allows_closure and remote_connector_blocked and safe_connector_landing_valid
			var path_enemy := {"deck":0,"target_deck":1,"target_x":900.0}
			var lower_waypoint: Vector2 = instance.call("_boarder_waypoint", path_enemy)
			path_enemy["deck"] = 1
			var upper_waypoint: Vector2 = instance.call("_boarder_waypoint", path_enemy)
			var deck_path_valid := absf(lower_waypoint.x - float(instance.call("_elevator_x"))) < 1.0 and absf(upper_waypoint.x - 900.0) < 1.0 and absf(lower_waypoint.y - 535.0) < 1.0 and absf(upper_waypoint.y - 320.0) < 1.0
			var cross_deck_door_closed := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false))
			var cross_deck_door_route: Dictionary = instance.call("_blocking_compartment_door", 0, lower_waypoint.x + 80.0, lower_waypoint.x - 80.0)
			var cross_deck_door_blocks_transfer := cross_deck_door_closed and not cross_deck_door_route.is_empty()
			state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, true)
			instance.set("player_x", float(instance.call("_elevator_x")))
			instance.set("player_deck", 0)
			instance.call("_switch_player_deck")
			var player_lift_valid := int(instance.get("player_deck")) == 1
			instance.set("player_deck", 0)
			var arrange_test_instance: Node2D = load("res://goliath.tscn").instantiate() as Node2D
			get_root().add_child(arrange_test_instance)
			await process_frame
			var original_arrange_items: Array = arrange_test_instance.get("interactables").duplicate(true)
			arrange_test_instance.set("interactables", [{"name":"ARRANGE CANCEL TEST","rect":Rect2(600.0, 360.0, 80.0, 70.0)}])
			arrange_test_instance.set("dragging_index", 0)
			arrange_test_instance.set("drag_start_position", Vector2(300.0, 340.0))
			arrange_test_instance.call("_cancel_drag")
			var cancelled_arrange_items: Array = arrange_test_instance.get("interactables")
			var cancelled_arrange_rect: Rect2 = cancelled_arrange_items[0]["rect"]
			var arrange_cancel_valid := int(arrange_test_instance.get("dragging_index")) == -1 and cancelled_arrange_rect.position.is_equal_approx(Vector2(300.0, 340.0))
			arrange_test_instance.set("interactables", [])
			arrange_test_instance.set("player", Vector2(180.0, 500.0))
			var default_furnishing_position: Vector2 = arrange_test_instance.call("_find_default_object_position", Vector2(132.0, 96.0), "FLOOR")
			var default_furnishing_valid := default_furnishing_position.x >= 220.0 and absf(default_furnishing_position.x + 66.0 - 180.0) >= 110.0 and default_furnishing_position.x + 132.0 <= float(state.call("goliath_ship_length")) - 220.0
			var rotation_original_goliath: Dictionary = state.get("goliath").duplicate(true)
			arrange_test_instance.set("interactables", [{"name":"ROTATION TEST","rect":Rect2(600.0, 340.0, 80.0, 120.0),"interior_object":true,"mounting":"FLOOR"}])
			arrange_test_instance.set("selected_index", 0)
			arrange_test_instance.set("player", Vector2(300.0, 500.0))
			arrange_test_instance.call("_rotate_selected_interactable")
			var rotated_items: Array = arrange_test_instance.get("interactables")
			var rotated_rect: Rect2 = rotated_items[0]["rect"]
			var rotation_state: Dictionary = state.get("goliath").get("rotations_90", {})
			var furnishing_rotation_valid := int(rotated_rect.size.x) == 120 and int(rotated_rect.size.y) == 80 and bool(rotation_state.get("ROTATION TEST", false))
			state.set("goliath", rotation_original_goliath.duplicate(true))
			var rotation_failure_path := str(state.get("profile_save_path"))
			state.set("profile_save_path", "user://mj_missing_rotation_directory_%d/profile.cfg" % Time.get_ticks_usec())
			arrange_test_instance.set("interactables", [{"name":"ROTATION TEST","rect":Rect2(600.0, 340.0, 80.0, 120.0),"interior_object":true,"mounting":"FLOOR"}])
			arrange_test_instance.set("selected_index", 0)
			arrange_test_instance.call("_rotate_selected_interactable")
			var failed_rotation_items: Array = arrange_test_instance.get("interactables")
			var failed_rotation_rect: Rect2 = failed_rotation_items[0]["rect"]
			var failed_rotation_state: Dictionary = state.get("goliath").get("rotations_90", {})
			var rotation_failure_rolled_back: bool = int(failed_rotation_rect.size.x) == 80 and int(failed_rotation_rect.size.y) == 120 and failed_rotation_state == rotation_original_goliath.get("rotations_90", {}) and state.get("goliath").get("placements_2d", {}) == rotation_original_goliath.get("placements_2d", {})
			state.set("profile_save_path", rotation_failure_path)
			state.set("goliath", rotation_original_goliath.duplicate(true))
			state.set("profile_save_path", "user://mj_missing_placement_directory_%d/profile.cfg" % Time.get_ticks_usec())
			arrange_test_instance.set("interactables", [{"name":"PLACEMENT TEST","rect":Rect2(720.0, 340.0, 80.0, 120.0),"interior_object":true,"mounting":"FLOOR"}])
			arrange_test_instance.set("drag_start_position", Vector2(600.0, 340.0))
			arrange_test_instance.call("_commit_installation_position", 0)
			var failed_placement_items: Array = arrange_test_instance.get("interactables")
			var failed_placement_rect: Rect2 = failed_placement_items[0]["rect"]
			var placement_failure_rolled_back: bool = failed_placement_rect.position.is_equal_approx(Vector2(600.0, 340.0)) and (state.get("goliath").get("placements_2d", {}) as Dictionary) == (rotation_original_goliath.get("placements_2d", {}) as Dictionary)
			state.set("profile_save_path", rotation_failure_path)
			state.set("goliath", rotation_original_goliath.duplicate(true))
			arrange_test_instance.set("interactables", [{"name":"ROTATION TEST","rect":Rect2(600.0, 340.0, 80.0, 120.0),"interior_object":true,"mounting":"FLOOR"},{"name":"BLOCKING TEST","rect":Rect2(610.0, 350.0, 40.0, 40.0),"interior_object":true,"mounting":"FLOOR"}])
			arrange_test_instance.set("selected_index", 0)
			arrange_test_instance.call("_rotate_selected_interactable")
			var blocked_rotation_items: Array = arrange_test_instance.get("interactables")
			var blocked_rotation_rect: Rect2 = blocked_rotation_items[0]["rect"]
			var blocked_rotation_valid := int(blocked_rotation_rect.size.x) == 80 and int(blocked_rotation_rect.size.y) == 120
			state.set("goliath", rotation_original_goliath)
			var placement_position := Vector2(780.0, 180.0)
			state.call("set_goliath_placement_2d", "Telemetry Workstation", placement_position)
			var placement_profile := ConfigFile.new()
			var placement_profile_loaded := placement_profile.load("user://mech_jockeys_profile.cfg") == OK
			var placement_saved_goliath: Dictionary = placement_profile.get_value("profile", "goliath", {}) if placement_profile_loaded else {}
			var placement_saved_positions: Dictionary = placement_saved_goliath.get("placements_2d", {})
			var interior_position_persistence_valid := placement_profile_loaded and Vector2(placement_saved_positions.get("Telemetry Workstation", Vector2.ZERO)).is_equal_approx(placement_position)
			state.set("goliath", rotation_original_goliath)
			state.call("save_profile")
			var persisted_rotation_goliath: Dictionary = rotation_original_goliath.duplicate(true)
			persisted_rotation_goliath["interior_objects"] = ["Telemetry Workstation"]
			persisted_rotation_goliath["rotations_90"] = {"Telemetry Workstation":true}
			persisted_rotation_goliath["placements_2d"] = {"Telemetry Workstation":Vector2(600.0, 180.0)}
			state.set("goliath", persisted_rotation_goliath)
			var rotation_reload_instance: Node2D = load("res://goliath.tscn").instantiate() as Node2D
			get_root().add_child(rotation_reload_instance)
			await process_frame
			var reloaded_items: Array = rotation_reload_instance.get("interactables")
			var reloaded_rotation_valid := false
			for reloaded_item in reloaded_items:
				if str(reloaded_item.get("name", "")) == "Telemetry Workstation":
					var reloaded_rect: Rect2 = reloaded_item["rect"]
					reloaded_rotation_valid = int(reloaded_rect.size.x) == 96 and int(reloaded_rect.size.y) == 132
					break
			state.set("goliath", rotation_original_goliath)
			var removal_original_credits := int(state.get("credits"))
			var removal_fixture: Dictionary = rotation_original_goliath.duplicate(true)
			var removal_objects: Array = removal_fixture.get("interior_objects", []).duplicate()
			if not removal_objects.has("Telemetry Workstation"):
				removal_objects.append("Telemetry Workstation")
			removal_fixture["interior_objects"] = removal_objects
			var removal_placements: Dictionary = removal_fixture.get("placements_2d", {}).duplicate(true)
			removal_placements["Telemetry Workstation"] = Vector2(780.0, 180.0)
			removal_fixture["placements_2d"] = removal_placements
			var removal_rotations: Dictionary = removal_fixture.get("rotations_90", {}).duplicate(true)
			removal_rotations["Telemetry Workstation"] = true
			removal_fixture["rotations_90"] = removal_rotations
			state.set("goliath", removal_fixture)
			var interior_object_removed := bool(state.call("remove_goliath_interior_object", "Telemetry Workstation"))
			var removal_result_goliath: Dictionary = state.get("goliath")
			var interior_removal_valid := interior_object_removed and int(state.get("credits")) == removal_original_credits + 55 and not (removal_result_goliath.get("interior_objects", []) as Array).has("Telemetry Workstation") and not (removal_result_goliath.get("placements_2d", {}) as Dictionary).has("Telemetry Workstation") and not (removal_result_goliath.get("rotations_90", {}) as Dictionary).has("Telemetry Workstation")
			var connector_fixture: Dictionary = rotation_original_goliath.duplicate(true)
			connector_fixture["interior_objects"] = ["Stairwell Connector"]
			connector_fixture["placements_2d"] = {"Stairwell Connector":Vector2(500.0, 390.0)}
			connector_fixture["compartment_vertical_links"] = {"DECK ELEVATOR":false,"Stairwell Connector":true}
			state.set("goliath", connector_fixture)
			var connector_removal_blocked := not bool(state.call("remove_goliath_interior_object", "Stairwell Connector")) and (state.get("goliath").get("interior_objects", []) as Array).has("Stairwell Connector")
			state.set("goliath", rotation_original_goliath)
			state.set("credits", removal_original_credits)
			state.call("save_profile")
			rotation_reload_instance.queue_free()
			arrange_test_instance.set("interactables", original_arrange_items)
			arrange_test_instance.queue_free()
			await process_frame
			if not goliath_touch_focus_release or not extra_connector_valid or not compartment_door_boarding_valid or not deck_path_valid or not cross_deck_door_blocks_transfer or not player_lift_valid or not arrange_cancel_valid or not furnishing_rotation_valid or not rotation_failure_rolled_back or not placement_failure_rolled_back or not blocked_rotation_valid or not reloaded_rotation_valid or not interior_position_persistence_valid or not interior_removal_valid or not connector_removal_blocked or not default_furnishing_valid:
				push_error("LOGIC_SMOKE_FAIL // Two-deck=%s lift=%s cancel=%s rotate=%s overlap_reject=%s reload=%s interior_position_save=%s interior_remove=%s connector_remove_block=%s default_place=%s door_set=%s door_route=%s door_breached=%s cross_deck_door=%s place_rollback=%s door_x=%.1f" % [str(extra_connector_valid and deck_path_valid), str(player_lift_valid), str(arrange_cancel_valid), str(furnishing_rotation_valid), str(blocked_rotation_valid), str(reloaded_rotation_valid), str(interior_position_persistence_valid), str(interior_removal_valid), str(connector_removal_blocked), str(default_furnishing_valid), str(door_closed_for_boarding), str(closed_door_detected), str(compartment_door_breached), str(cross_deck_door_blocks_transfer), str(placement_failure_rolled_back), door_screen_x])
				quit(1)
				return
			var original_compartment_goliath: Dictionary = state.get("goliath").duplicate(true)
			var compartment_assignment_valid := bool(state.call("set_goliath_compartment_role", "Command Spine", 0, 0, "COMMAND")) and str(state.call("goliath_compartment_role", "Command Spine", 0, 0)) == "COMMAND"
			var invalid_compartment_rejected := not bool(state.call("set_goliath_compartment_role", "Command Spine", 2, 0, "COMMAND")) and not bool(state.call("set_goliath_compartment_role", "Command Spine", 0, 0, "AIRLOCK")) and not bool(state.call("set_goliath_compartment_role", "UNKNOWN MODULE", 0, 0, "CREW"))
			state.set("goliath", original_compartment_goliath)
			var role_bonus_original_goliath: Dictionary = original_compartment_goliath.duplicate(true)
			var base_command_multiplier := float(state.call("jockey_command_regen_multiplier"))
			var base_resource_multiplier := float(state.call("jockey_resource_multiplier"))
			var base_sensor_multiplier := float(state.call("jockey_sensor_multiplier"))
			var base_repair_multiplier := float(state.call("jockey_repair_multiplier"))
			var role_layout_for_bonus: Array = state.call("goliath_compartment_layout")
			var all_command_assignments: Dictionary = {}
			for compartment in role_layout_for_bonus:
				all_command_assignments[state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "COMMAND"
			var command_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			command_bonus_fixture["compartment_roles"] = all_command_assignments
			state.set("goliath", command_bonus_fixture)
			var command_role_bonus_valid := int(state.call("goliath_compartment_role_count", "COMMAND")) == role_layout_for_bonus.size() and absf(float(state.call("goliath_compartment_role_bonus", "COMMAND")) - 0.10) < 0.001 and absf(float(state.call("jockey_command_regen_multiplier")) - base_command_multiplier * 1.10) < 0.001
			var fabrication_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			fabrication_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				fabrication_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "FABRICATION"
			state.set("goliath", fabrication_bonus_fixture)
			var fabrication_discount_valid := int(state.call("goliath_fabrication_cost", 1000)) == 900
			var cargo_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			cargo_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				cargo_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "CARGO"
			state.set("goliath", cargo_bonus_fixture)
			var cargo_resource_bonus_valid := absf(float(state.call("jockey_resource_multiplier")) - base_resource_multiplier * 1.10) < 0.001
			var sensor_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			sensor_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				sensor_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "SENSOR"
			state.set("goliath", sensor_bonus_fixture)
			var sensor_bonus_valid := absf(float(state.call("jockey_sensor_multiplier")) - base_sensor_multiplier * 1.10) < 0.001
			var repair_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			repair_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				repair_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "REPAIR"
			state.set("goliath", repair_bonus_fixture)
			var repair_bonus_valid := absf(float(state.call("jockey_repair_multiplier")) - base_repair_multiplier * 1.10) < 0.001
			var crew_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			crew_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				crew_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "CREW"
			state.set("goliath", crew_bonus_fixture)
			var original_crew_jockey: Dictionary = state.get("jockey").duplicate(true)
			var crew_test_jockey: Dictionary = original_crew_jockey.duplicate(true)
			crew_test_jockey["body"] = 1
			crew_test_jockey["body_xp"] = 0
			state.set("jockey", crew_test_jockey)
			state.call("award_jockey_experience", "body", 50)
			var crew_xp_bonus_valid := int(state.call("jockey_experience", "body")) == 55
			state.set("jockey", original_crew_jockey)
			var security_bonus_fixture: Dictionary = role_bonus_original_goliath.duplicate(true)
			security_bonus_fixture["compartment_roles"] = {}
			for compartment in role_layout_for_bonus:
				security_bonus_fixture["compartment_roles"][state.call("goliath_compartment_key", str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))] = "SECURITY"
			state.set("goliath", security_bonus_fixture)
			var security_bonus_valid := absf(float(state.call("goliath_compartment_role_bonus", "SECURITY")) - 0.10) < 0.001
			state.set("goliath", role_bonus_original_goliath)
			state.call("save_profile")
			state.set("goliath", original_compartment_goliath)
			if not compartment_assignment_valid or not invalid_compartment_rejected or not command_role_bonus_valid or not fabrication_discount_valid or not cargo_resource_bonus_valid or not sensor_bonus_valid or not repair_bonus_valid or not crew_xp_bonus_valid or not security_bonus_valid:
				push_error("LOGIC_SMOKE_FAIL // Compartment role persistence or invalid bay/role rejection")
				quit(1)
				return
			var planner_test_instance: Node2D = load("res://goliath.tscn").instantiate() as Node2D
			get_root().add_child(planner_test_instance)
			await process_frame
			planner_test_instance.call("_open_compartment_planner")
			var planner_layer := planner_test_instance.get_node_or_null("CompartmentPlannerLayer")
			var planner_layout: Array = planner_test_instance.call("_cutaway_compartment_layout")
			var role_guide_label := planner_layer.find_child("CompartmentRoleGuide", true, false) as Label if planner_layer != null else null
			var add_room_control := planner_layer.find_child("CompartmentAddRoom_D1_CommandSpine", true, false) as Button if planner_layer != null else null
			var merge_room_control := planner_layer.find_child("CompartmentMerge_D1_CommandSpine_01", true, false) as Button if planner_layer != null else null
			var room_editor_controls_valid := add_room_control != null and merge_room_control != null and add_room_control.text == "ADD ROOM" and merge_room_control.text == "MERGE NEXT ROOM"
			var planner_ui_valid := planner_layer != null and planner_layout.size() > 0 and role_guide_label != null and role_guide_label.text.contains("FABRICATION") and role_guide_label.text.contains("SECURITY") and room_editor_controls_valid
			var planner_door_ui_valid := planner_ui_valid
			var elevator_link_button := planner_layer.find_child("VerticalLink_DECKELEVATOR", true, false) as Button if planner_layer != null else null
			var vertical_link_ui_valid := elevator_link_button != null and elevator_link_button.text == "LINK // OPEN"
			var connectivity_label := planner_test_instance.get("compartment_connectivity_label") as Label
			var original_planner_goliath: Dictionary = state.get("goliath").duplicate(true)
			var partition_control := planner_layer.find_child("CompartmentPartition_D1_CommandSpine_01", true, false) as SpinBox if planner_layer != null else null
			var original_partition_positions: Array[float] = state.call("goliath_compartment_partition_positions", "Command Spine", 0)
			var original_partition_value := float(original_partition_positions[0]) if not original_partition_positions.is_empty() else -1.0
			if partition_control != null:
				partition_control.value = original_partition_value + 20.0
			var edited_partition_positions: Array[float] = state.call("goliath_compartment_partition_positions", "Command Spine", 0)
			var editable_partition_ui_valid := partition_control != null and not edited_partition_positions.is_empty() and is_equal_approx(edited_partition_positions[0], original_partition_value + 20.0)
			var partition_restored := bool(state.call("set_goliath_compartment_partition", "Command Spine", 0, 0, original_partition_value))
			var initial_connectivity_ui_valid := connectivity_label != null and connectivity_label.text.contains("ALL COMPARTMENTS REACHABLE")
			var planner_door_close_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false))
			planner_test_instance.call("_refresh_compartment_connectivity_label")
			var closed_connectivity_ui_valid := connectivity_label != null and connectivity_label.text.contains("ISOLATED COMPARTMENT")
			var planner_door_reopen_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, true))
			planner_test_instance.call("_refresh_compartment_connectivity_label")
			var reopened_connectivity_ui_valid := connectivity_label != null and connectivity_label.text.contains("ALL COMPARTMENTS REACHABLE")
			var morrow_compartment_report := str(planner_test_instance.call("_morrow_response", "COMPARTMENT PLAN"))
			var morrow_compartment_valid := morrow_compartment_report.contains("authored bays") and morrow_compartment_report.contains("installed vertical connectors") and morrow_compartment_report.contains("open or seal installed vertical links") and morrow_compartment_report.contains("connected")
			var command_spine_layout: Array = state.call("goliath_compartment_layout")
			var command_boundary_x := -1.0
			for layout_entry in command_spine_layout:
				if str(layout_entry.get("module", "")) == "Command Spine" and int(layout_entry.get("deck", -1)) == 0 and int(layout_entry.get("bay", -1)) == 1:
					command_boundary_x = float(layout_entry.get("x", -1.0))
					break
			var planner_door_close_for_walk := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false))
			var blocked_crossing_x := float(planner_test_instance.call("_clamp_player_to_compartment_doors", command_boundary_x - 80.0, command_boundary_x + 80.0, 0))
			var closed_door_blocks_pilot := command_boundary_x > 0.0 and is_equal_approx(blocked_crossing_x, command_boundary_x - 24.0)
			var planner_door_reopen_for_walk := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, true))
			var open_door_allows_pilot := is_equal_approx(float(planner_test_instance.call("_clamp_player_to_compartment_doors", command_boundary_x - 80.0, command_boundary_x + 80.0, 0)), command_boundary_x + 80.0)
			var reverse_closed_door_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false)) and is_equal_approx(float(planner_test_instance.call("_clamp_player_to_compartment_doors", command_boundary_x + 80.0, command_boundary_x - 80.0, 0)), command_boundary_x + 24.0)
			var upper_deck_door_independent := is_equal_approx(float(planner_test_instance.call("_clamp_player_to_compartment_doors", command_boundary_x - 80.0, command_boundary_x + 80.0, 1)), command_boundary_x + 80.0)
			var closed_wall_records: Array = planner_test_instance.call("_compartment_wall_render_records")
			var closed_wall_record: Dictionary = {}
			for wall_record in closed_wall_records:
				if int(wall_record.get("deck", -1)) == 0 and str(wall_record.get("left_module", "")) == "Command Spine" and int(wall_record.get("left_bay", -1)) == 0 and int(wall_record.get("right_bay", -1)) == 1:
					closed_wall_record = wall_record
					break
			var closed_wall_render_valid := not closed_wall_record.is_empty() and not bool(closed_wall_record.get("open", true)) and float(closed_wall_record.get("ceiling_y", 999.0)) < float(closed_wall_record.get("opening_top", -1.0)) and float(closed_wall_record.get("opening_top", -1.0)) < float(closed_wall_record.get("floor_y", -1.0)) and absf(float(closed_wall_record.get("boundary_x", -1000.0)) - command_boundary_x) < 0.001
			var planner_wall_reopen_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, true))
			var open_wall_records: Array = planner_test_instance.call("_compartment_wall_render_records")
			var open_wall_render_valid := false
			for wall_record in open_wall_records:
				if int(wall_record.get("deck", -1)) == 0 and str(wall_record.get("left_module", "")) == "Command Spine" and int(wall_record.get("left_bay", -1)) == 0 and int(wall_record.get("right_bay", -1)) == 1:
					open_wall_render_valid = bool(wall_record.get("open", false)) and float(wall_record.get("opening_top", -1.0)) < float(wall_record.get("floor_y", -1.0))
					break
			planner_test_instance.set("player_deck", 0)
			planner_test_instance.set("player", Vector2(command_boundary_x, 500.0))
			var occupied_threshold_blocks_closure := bool(planner_test_instance.call("_player_blocks_door_closure", 0, "Command Spine", 1))
			planner_test_instance.set("player", Vector2(command_boundary_x + 80.0, 500.0))
			var clear_threshold_allows_closure := not bool(planner_test_instance.call("_player_blocks_door_closure", 0, "Command Spine", 1))
			planner_test_instance.set("player_deck", 1)
			planner_test_instance.set("player", Vector2(command_boundary_x, 320.0))
			var other_deck_does_not_block_closure := not bool(planner_test_instance.call("_player_blocks_door_closure", 0, "Command Spine", 1))
			var room_probe_module_start := float(state.call("goliath_ship_length"))
			var room_probe_goliath: Dictionary = original_planner_goliath.duplicate(true)
			var room_probe_modules: Array = room_probe_goliath.get("modules", []).duplicate()
			room_probe_modules.append("Room Split Probe")
			room_probe_goliath["modules"] = room_probe_modules
			var room_probe_specs: Dictionary = room_probe_goliath.get("module_specs", {}).duplicate(true)
			room_probe_specs["Room Split Probe"] = {"length":1000.0,"width":1000.0,"height":300.0,"deck_clearance":2.8,"hardpoints":2,"install_tags":["GENERAL"]}
			room_probe_goliath["module_specs"] = room_probe_specs
			state.set("goliath", room_probe_goliath)
			var room_probe_save_path := str(state.get("profile_save_path"))
			state.set("profile_save_path", "user://mj_room_split_probe_%d.cfg" % Time.get_ticks_usec())
			var room_probe_role_set := bool(state.call("set_goliath_compartment_role", "Room Split Probe", 0, 1, "CARGO"))
			var room_probe_initial_count := int(state.call("goliath_module_bay_count", "Room Split Probe", 0))
			var room_probe_added := bool(state.call("add_goliath_compartment_partition", "Room Split Probe", 0, 250.0))
			var room_probe_after_add := int(state.call("goliath_module_bay_count", "Room Split Probe", 0))
			var room_probe_role_shifted := str(state.call("goliath_compartment_role", "Room Split Probe", 0, 2)) == "CARGO" and str(state.call("goliath_compartment_role", "Room Split Probe", 0, 1)) == "UNASSIGNED"
			var room_probe_objects: Array = (state.get("goliath") as Dictionary).get("interior_objects", []).duplicate()
			room_probe_objects.append("Modular Storage Locker")
			(state.get("goliath") as Dictionary)["interior_objects"] = room_probe_objects
			var room_probe_placements: Dictionary = (state.get("goliath") as Dictionary).get("placements_2d", {}).duplicate(true)
			room_probe_placements["Modular Storage Locker"] = Vector2(room_probe_module_start + 270.0, 500.0)
			(state.get("goliath") as Dictionary)["placements_2d"] = room_probe_placements
			var room_probe_wall_move_blocked := not bool(state.call("set_goliath_compartment_partition", "Room Split Probe", 0, 0, 300.0))
			var room_probe_removed := bool(state.call("remove_goliath_compartment_partition", "Room Split Probe", 0, 0))
			var room_probe_after_remove := int(state.call("goliath_module_bay_count", "Room Split Probe", 0))
			var room_editor_lifecycle_valid := room_probe_role_set and room_probe_initial_count == 2 and room_probe_added and room_probe_after_add == 3 and room_probe_role_shifted and room_probe_wall_move_blocked and room_probe_removed and room_probe_after_remove == 2
			state.set("profile_save_path", room_probe_save_path)
			state.set("goliath", original_planner_goliath)
			planner_test_instance.queue_free()
			await process_frame
			if not planner_ui_valid or not room_editor_lifecycle_valid or not planner_door_ui_valid or not vertical_link_ui_valid or not editable_partition_ui_valid or not partition_restored or not initial_connectivity_ui_valid or not planner_door_close_valid or not closed_connectivity_ui_valid or not planner_door_reopen_valid or not reopened_connectivity_ui_valid or not morrow_compartment_valid or not planner_door_close_for_walk or not closed_door_blocks_pilot or not planner_door_reopen_for_walk or not open_door_allows_pilot or not reverse_closed_door_valid or not upper_deck_door_independent or not closed_wall_render_valid or not planner_wall_reopen_valid or not open_wall_render_valid or not occupied_threshold_blocks_closure or not clear_threshold_allows_closure or not other_deck_does_not_block_closure:
				push_error("LOGIC_SMOKE_FAIL // planner=%s room_editor=%s doorui=%s initial=%s close=%s closed=%s reopen=%s reopened=%s morrow=%s walk_block=%s walk_open=%s reverse=%s upper=%s walls=%s label=%s report=%s" % [str(planner_ui_valid), str(room_editor_lifecycle_valid), str(planner_door_ui_valid), str(initial_connectivity_ui_valid), str(planner_door_close_valid), str(closed_connectivity_ui_valid), str(planner_door_reopen_valid), str(reopened_connectivity_ui_valid), str(morrow_compartment_valid), str(planner_door_close_for_walk and closed_door_blocks_pilot), str(open_door_allows_pilot), str(reverse_closed_door_valid), str(upper_deck_door_independent), str(closed_wall_render_valid and planner_wall_reopen_valid and open_wall_render_valid), str(connectivity_label.text if connectivity_label != null else "MISSING"), morrow_compartment_report])
				quit(1)
				return
			var original_door_goliath: Dictionary = state.get("goliath").duplicate(true)
			var default_plan_connected := bool(state.call("goliath_compartment_plan_connected"))
			var door_close_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, false))
			var closed_plan_disconnected := not bool(state.call("goliath_compartment_plan_connected"))
			var door_reopen_valid := bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Command Spine", 1, true))
			var reopened_plan_connected := bool(state.call("goliath_compartment_plan_connected"))
			var invalid_door_rejected := not bool(state.call("set_goliath_compartment_door", "Command Spine", 0, 0, "Sensor Mast", 0, false))
			state.set("goliath", original_door_goliath)
			if not default_plan_connected or not door_close_valid or not closed_plan_disconnected or not door_reopen_valid or not reopened_plan_connected or not invalid_door_rejected:
				push_error("LOGIC_SMOKE_FAIL // Compartment door graph default connectivity, isolation, reopen or invalid adjacency")
				quit(1)
				return
			var original_defense_goliath: Dictionary = state.get("goliath").duplicate(true)
			var defense_goliath: Dictionary = original_defense_goliath.duplicate(true)
			var defense_installations: Array = defense_goliath.get("installed", []).duplicate()
			for installation in ["Bulkhead Grid", "Shield Projector", "Command Uplink", "Signal Scrambler", "Automated Sentry", "Salvage Processor"]:
				if not defense_installations.has(installation):
					defense_installations.append(installation)
			defense_goliath["installed"] = defense_installations
			defense_goliath["fabrication"] = 3
			defense_goliath["installation_integrity"] = {"Bulkhead Grid":100,"Shield Projector":100,"Command Uplink":100,"Signal Scrambler":100,"Automated Sentry":100,"Salvage Processor":100}
			state.set("goliath", defense_goliath)
			var raider_target := str(instance.call("_preferred_installation_target", "RAIDER"))
			var breacher_target := str(instance.call("_preferred_installation_target", "BREACHER"))
			var demolitionist_target := str(instance.call("_preferred_installation_target", "DEMOLITIONIST"))
			var reinforcement_interval := float(instance.call("_reinforcement_interval"))
			var defense_damage := float(instance.call("_defense_strike_damage"))
			var core_damage_multiplier := float(instance.call("_core_damage_multiplier"))
			var test_boarders: Array[Dictionary] = [{"x":500.0,"hp":50.0,"max_hp":50.0,"speed":50.0,"damage":11,"name":"BREACHER","attack":0.0,"target_installation":"Bulkhead Grid","target_x":500.0}]
			instance.set("player_x", 300.0)
			instance.set("enemies", test_boarders)
			instance.call("_update_boarders", 0.1)
			var damaged_bulkhead := int(state.call("goliath_installation_integrity", "Bulkhead Grid"))
			var disabled_bulkhead := int(state.call("damage_goliath_installation", "Bulkhead Grid", 100))
			var saved_role_bulkheads: Array[Dictionary] = instance.get("bulkheads").duplicate(true)
			var demolitionist_test_bulkheads: Array[Dictionary] = [{"x":760.0,"deck":0,"hp":120.0,"max_hp":120.0,"open":false}]
			instance.set("bulkheads", demolitionist_test_bulkheads)
			var demolitionist_test_enemy: Array[Dictionary] = [{"x":780.0,"deck":0,"hp":72.0,"max_hp":72.0,"speed":0.0,"damage":12,"name":"DEMOLITIONIST","role":"DEMOLITIONIST","attack":0.0,"target_x":500.0,"target_deck":0,"target_installation":""}]
			instance.set("enemies", demolitionist_test_enemy)
			instance.call("_update_boarders", 0.1)
			var demolitionist_bulkhead_integrity := float(instance.get("bulkheads")[0].get("hp", 0.0))
			var saboteur_test_enemy: Array[Dictionary] = [{"x":500.0,"deck":0,"hp":46.0,"max_hp":46.0,"speed":68.0,"damage":8,"name":"SABOTEUR","role":"SABOTEUR","attack":0.0,"target_x":500.0,"target_deck":0,"target_installation":"Command Uplink"}]
			instance.set("enemies", saboteur_test_enemy)
			instance.call("_update_boarders", 0.1)
			var saboteur_installation_integrity := int(state.call("goliath_installation_integrity", "Command Uplink"))
			instance.set("bulkheads", saved_role_bulkheads)
			var specialist_damage_valid := is_equal_approx(demolitionist_bulkhead_integrity, 84.0) and saboteur_installation_integrity == 78
			var fallback_target := str(instance.call("_preferred_installation_target", "BREACHER"))
			var squad_retarget_probe: Array[Dictionary] = [
				{"x":520.0,"deck":0,"hp":34.0,"max_hp":34.0,"speed":80.0,"damage":7,"name":"RAIDER","role":"RAIDER","attack":0.0,"target_x":500.0,"target_deck":0,"target_installation":"Bulkhead Grid","coordinator":false,"squad_id":44,"squad_slot":1},
				{"x":650.0,"deck":0,"hp":86.0,"max_hp":86.0,"speed":46.0,"damage":10,"name":"BREACH COORDINATOR","role":"COORDINATOR","attack":0.0,"target_x":500.0,"target_deck":0,"target_installation":"Bulkhead Grid","coordinator":true,"squad_id":44,"squad_slot":0}
			]
			instance.set("enemies", squad_retarget_probe)
			instance.call("_update_boarders", 0.1)
			var retargeted_squad: Array = instance.get("enemies")
			var expected_retarget_offset := float(instance.call("_squad_formation_offset", 44, 1))
			var squad_retarget_valid := retargeted_squad.size() == 2 and str(retargeted_squad[0].get("target_installation", "")) == "Command Uplink" and str(retargeted_squad[1].get("target_installation", "")) == "Command Uplink" and is_equal_approx(float(retargeted_squad[0].get("target_x", 0.0)) - float(retargeted_squad[1].get("target_x", 0.0)), expected_retarget_offset) and int(retargeted_squad[0].get("target_deck", -1)) == int(retargeted_squad[1].get("target_deck", -2))
			instance.set("enemies", [])
			state.set("goliath", original_defense_goliath)
			if raider_target != "Recon Array" or breacher_target != "Bulkhead Grid" or demolitionist_target != "Bulkhead Grid" or reinforcement_interval <= 1.23 or absf(defense_damage - 1.488) > 0.001 or absf(core_damage_multiplier - 0.525) > 0.001 or damaged_bulkhead != 78 or disabled_bulkhead != 0 or fallback_target != "Shield Projector" or not specialist_damage_valid or not squad_retarget_valid:
				push_error("LOGIC_SMOKE_FAIL // Boarding targets: %s / %s / %s; interval %.3f; strike %.3f; core multiplier %.3f; bulkhead %d; disabled %d; fallback %s; specialist damage valid=%s" % [raider_target, breacher_target, demolitionist_target, reinforcement_interval, defense_damage, core_damage_multiplier, damaged_bulkhead, disabled_bulkhead, fallback_target, str(specialist_damage_valid)])
				quit(1)
				return
		instance.queue_free()
		await process_frame
		print("SCENE_SMOKE_PASS // " + scene_path)
	print("MECH_JOCKEYS_SCENE_SMOKE_PASS")
	quit(0)
