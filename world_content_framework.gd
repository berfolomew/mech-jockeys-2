class_name WorldContentFramework
extends RefCounted

const ALLOWED_STATS := ["Body", "Mind", "Perception", "Vision", "Fabrication", "Resource Intake", "Speed", "Weight", "Jump"]
const ALLOWED_MOVEMENT := ["run", "jump", "crouch", "air steer", "grab", "throw", "block", "dodge dash"]
const CONTENT_CONSTRAINTS := {
	"authored_map_policy":"FIXED_AUTHORED_LAYOUT_ONLY",
	"object_policy":"REARRANGE_OR_TRANSFORM_EXISTING_AUTHORED_OBJECTS_ONLY",
	"random_object_spawn":false,
	"procedural_room_generation":false,
	"stat_systems":ALLOWED_STATS,
	"movement_verbs":ALLOWED_MOVEMENT,
	"elemental_variants_cosmetic_only":true,
	"pogo_startup_delay_frames":10,
	"pogo_damage_multiplier":1.5,
	"throw_distance_hp_scaling":false,
	"reward_origin":"LOCAL_ORGANIZATION_MANUFACTURER_OR_RESOURCE"
}

const LOCATION_FRAMEWORKS := {
	"kestrel_reach":{
		"name":"Kestrel Reach","organization":"Kestrel Relay Authority","manufacturer":"Kestrel Dynamics","resource":"Lattice Signal Ceramic",
		"conflict":"Relay interference threatens navigation and communications across the Reach.",
		"campaign_stage":"Relay Restoration","boss":"Relay Warden","progression_node":"signal_cartography","reward_products":["kestrel_lattice_optic","kestrel_wisp_frame"],
		"hazards":["relay discharge arcs","maintenance gaps","unstable signal platforms"],
		"boss_patterns":["SIGNAL SWEEP","RELAY PULSE","ARC DISCHARGE"],
		"missions":[
			{"title":"Recover Relay Telemetry","objective":"collect","target":"relay archive","reward_product":"kestrel_lattice_optic"},
			{"title":"Stabilize the Lattice","objective":"interact","target":"relay control node","reward_product":"kestrel_wisp_frame"},
			{"title":"Intercept Hostile Signal","objective":"defeat","target":"signal jammer","reward_product":"kestrel_lattice_optic"},
			{"title":"Restore Emergency Beacon","objective":"interact","target":"emergency relay beacon","reward_product":"kestrel_wisp_frame"},
			{"title":"Recover Civic Signal Cache","objective":"collect","target":"civic signal cache","reward_product":"kestrel_lattice_optic"}
		],
		"npc_roles":["Relay Engineer","Signal Auditor","Patrol Coordinator","Civic Relay Steward","Signal Forensics Analyst"],
		"manufacturer_families":["sensor composite hulls","signal optics","command relay systems","low-profile relay masts","phase-stable ceramic armor"],
		"playstyle":"information advantage, precision and coordinated command"
	},
	"vanta_reach":{
		"name":"Vanta Reach","organization":"Vanta Salvage Cooperative","manufacturer":"Vanta Salvage Cooperative","resource":"Recovered Carbon Frame",
		"conflict":"Competing recovery crews and an unstable wreck field make salvage operations hazardous.",
		"campaign_stage":"Salvage Extraction","boss":"Salvage Harvester","progression_node":"salvage_logistics","reward_products":["vanta_surveyor_head","vanta_flux_arms"],
		"hazards":["drifting wreckage","magnetic recovery fields","collapsing cargo platforms"],
		"boss_patterns":["MAGNETIC PULL","DEBRIS FAN","CARGO DROP"],
		"missions":[
			{"title":"Recover Salvage Cores","objective":"collect","target":"wreck core cache","reward_product":"vanta_surveyor_head"},
			{"title":"Disable Rogue Harvester","objective":"sabotage","target":"harvester control unit","reward_product":"vanta_flux_arms"},
			{"title":"Secure the Wreck Tug","objective":"defeat","target":"hostile recovery escort","reward_product":"vanta_surveyor_head"},
			{"title":"Map the Drift Corridor","objective":"collect","target":"drift navigation beacon","reward_product":"vanta_surveyor_head"},
			{"title":"Disable the Tether Control","objective":"sabotage","target":"towline control console","reward_product":"vanta_flux_arms"}
		],
		"npc_roles":["Salvage Broker","Wreck Pilot","Recovery Specialist","Tether Cartographer","Salvage Rig Mechanic"],
		"manufacturer_families":["recovered frame assemblies","recovery cradles","flux actuator arms","magnetic traction anchors","modular cargo stabilizers"],
		"playstyle":"resource efficiency, adaptable construction and recovery"
	},
	"ashfall":{
		"name":"Ashfall","organization":"Ashfall Freehold","manufacturer":"Ashfall Forgeworks","resource":"Reinforced Foundry Steel",
		"conflict":"Foundry control is contested; industrial security systems protect critical production infrastructure.",
		"campaign_stage":"Foundry Sabotage","boss":"Foundry Colossus","progression_node":"breach_conditioning","reward_products":["ashfall_hammer_arms","ashfall_bastion_frame"],
		"hazards":["furnace vents","conveyor gaps","pressure piston fields"],
		"boss_patterns":["PISTON SLAM","FURNACE VENT","ARMOR LOCK"],
		"missions":[
			{"title":"Sabotage Furnace Regulators","objective":"sabotage","target":"furnace regulator array","reward_product":"ashfall_hammer_arms"},
			{"title":"Recover the Foundry Ledger","objective":"collect","target":"production ledger","reward_product":"ashfall_bastion_frame"},
			{"title":"Clear the Security Response","objective":"defeat","target":"foundry security unit","reward_product":"ashfall_hammer_arms"},
			{"title":"Reopen the Pressure Bypass","objective":"interact","target":"furnace bypass relay","reward_product":"ashfall_bastion_frame"},
			{"title":"Recover the Shift Muster","objective":"collect","target":"worker muster archive","reward_product":"ashfall_hammer_arms"}
		],
		"npc_roles":["Foundry Quartermaster","Furnace Technician","Freehold Liaison","Shift Safety Marshal","Alloy Inspector"],
		"manufacturer_families":["reinforced hull plate","heavy actuator arms","fabrication systems","thermal shielding assemblies","industrial recoil dampers"],
		"playstyle":"durability, heavy impact and industrial resilience"
	}
}

func location_ids() -> Array[String]:
	return ["kestrel_reach", "vanta_reach", "ashfall"]

func content_categories() -> Array[String]:
	return ["MISSION", "NPC", "MANUFACTURER", "STAGE", "BOSS"]

func location_framework(location_id: String) -> Dictionary:
	return LOCATION_FRAMEWORKS.get(location_id, {}).duplicate(true)

func generate_seed(location_id: String, category: String, ordinal: int = 0) -> Dictionary:
	if not LOCATION_FRAMEWORKS.has(location_id):
		return {"valid":false,"error":"Unknown or non-regular location: " + location_id}
	var normalized_category := category.to_upper()
	if not content_categories().has(normalized_category):
		return {"valid":false,"error":"Unsupported content category: " + category}
	var framework: Dictionary = LOCATION_FRAMEWORKS[location_id]
	var seed := {
		"id":"%s_%s_%03d" % [location_id, normalized_category.to_lower(), maxi(0, ordinal)],
		"location_id":location_id,
		"location_name":framework["name"],
		"category":normalized_category,
		"organization":framework["organization"],
		"manufacturer":framework["manufacturer"],
		"local_resource":framework["resource"],
		"conflict":framework["conflict"],
		"playstyle_philosophy":framework["playstyle"],
		"constraints":CONTENT_CONSTRAINTS.duplicate(true),
		"authored_map_policy":"FIXED_AUTHORED_LAYOUT_ONLY",
		"object_policy":"REARRANGE_OR_TRANSFORM_EXISTING_AUTHORED_OBJECTS_ONLY",
		"procedural_map_generation":false,
		"random_object_spawn":false,
		"allowed_stats":ALLOWED_STATS.duplicate(),
		"allowed_movement":ALLOWED_MOVEMENT.duplicate()
	}
	match normalized_category:
		"MISSION":
			var missions: Array = framework["missions"]
			var mission: Dictionary = missions[posmod(ordinal, missions.size())].duplicate(true)
			seed.merge(mission, true)
			seed["approaches"] = ["CONTROLLED", "HIGH-RISK"]
			seed["reward_source"] = framework["manufacturer"]
			seed["stage_basis"] = framework["campaign_stage"]
		"NPC":
			var roles: Array = framework["npc_roles"]
			seed["role"] = roles[posmod(ordinal, roles.size())]
			seed["motivation"] = framework["conflict"]
			seed["relationship_anchor"] = framework["organization"]
			seed["reward_source"] = framework["organization"]
			seed["opportunity"] = "Offer a deployment, resource lead or relationship decision grounded in local circumstances."
		"MANUFACTURER":
			var families: Array = framework["manufacturer_families"]
			seed["product_family"] = families[posmod(ordinal, families.size())]
			seed["design_philosophy"] = framework["playstyle"]
			seed["market_constraint"] = "Products must fit the manufacturer's material, engineering and location-resource identity."
			seed["reward_source"] = framework["manufacturer"]
		"STAGE":
			seed["stage_name"] = framework["campaign_stage"]
			seed["boss"] = framework["boss"]
			seed["hazard_motifs"] = framework["hazards"].duplicate()
			seed["progression_node"] = framework["progression_node"]
			seed["authored_layout_reference"] = framework["campaign_stage"]
			seed["stage_rule"] = "Build one authored, fixed layout that demonstrates the progression node through play."
			seed["reward_source"] = framework["organization"]
		"BOSS":
			seed["boss_name"] = framework["boss"]
			seed["attack_patterns"] = framework["boss_patterns"].duplicate()
			seed["allowed_boss_patterns"] = framework["boss_patterns"].duplicate()
			seed["phase_count"] = 2
			seed["arena_hazards"] = framework["hazards"].duplicate()
			seed["reward_product"] = framework["reward_products"][posmod(ordinal, framework["reward_products"].size())]
			seed["encounter_rule"] = "Use existing movement, hitbox, projectile, trap and hazard systems; telegraph every attack and preserve the authored arena layout."
			seed["reward_source"] = framework["manufacturer"]
	var validation := validate_seed(seed)
	seed["valid"] = bool(validation["valid"])
	seed["validation_violations"] = validation["violations"]
	return seed

func generate_batch(location_id: String, category: String, count: int = 3) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for index in range(clampi(count, 0, 24)):
		output.append(generate_seed(location_id, category, index))
	return output

func validate_seed(seed: Dictionary) -> Dictionary:
	var violations: Array[String] = []
	var location_id := str(seed.get("location_id", ""))
	if not LOCATION_FRAMEWORKS.has(location_id):
		violations.append("Location is not a supported regular location.")
	else:
		var framework: Dictionary = LOCATION_FRAMEWORKS[location_id]
		if str(seed.get("organization", "")) != str(framework["organization"]):
			violations.append("Organization does not match the location framework.")
		if str(seed.get("manufacturer", "")) != str(framework["manufacturer"]):
			violations.append("Manufacturer does not match the location framework.")
		if str(seed.get("reward_source", "")) not in [str(framework["manufacturer"]), str(framework["organization"])]:
			violations.append("Reward source must be local to the location.")
		var reward_product := str(seed.get("reward_product", ""))
		if reward_product != "" and not framework["reward_products"].has(reward_product):
			violations.append("Reward product does not belong to the local manufacturer ecosystem.")
		match str(seed.get("category", "")):
			"MISSION":
				if not ["interact", "collect", "defeat", "sabotage"].has(str(seed.get("objective", ""))):
					violations.append("Mission objective must use a supported runtime objective type: interact, collect, defeat or sabotage.")
				var approaches_value: Variant = seed.get("approaches", ["CONTROLLED", "HIGH-RISK"])
				if typeof(approaches_value) != TYPE_ARRAY or approaches_value.is_empty() or approaches_value.size() > 2:
					violations.append("Mission approaches must be a one- or two-item array.")
				else:
					for approach in approaches_value:
						if not ["CONTROLLED", "HIGH-RISK"].has(str(approach)):
							violations.append("Mission approach is not supported: " + str(approach))
			"NPC":
				if not framework["npc_roles"].has(str(seed.get("role", ""))):
					violations.append("NPC role is not grounded in the location framework.")
			"MANUFACTURER":
				if not framework["manufacturer_families"].has(str(seed.get("product_family", ""))):
					violations.append("Manufacturer product family is not part of the local ecosystem.")
			"STAGE":
				if str(seed.get("stage_name", "")) != str(framework["campaign_stage"]) or str(seed.get("boss", "")) != str(framework["boss"]) or str(seed.get("progression_node", "")) != str(framework["progression_node"]) or str(seed.get("authored_layout_reference", "")) != str(framework["campaign_stage"]):
					violations.append("Stage identity, boss, progression node or authored layout reference conflicts with the location framework.")
				var stage_hazards_value: Variant = seed.get("hazard_motifs", [])
				if typeof(stage_hazards_value) != TYPE_ARRAY or stage_hazards_value.is_empty() or stage_hazards_value.size() > 8:
					violations.append("Stage hazard motifs must be a one- to eight-item array.")
				else:
					for hazard in stage_hazards_value:
						if not framework["hazards"].has(str(hazard)):
							violations.append("Stage hazard motif is not approved for this location: " + str(hazard))
			"BOSS":
				if str(seed.get("boss_name", "")) != str(framework["boss"]):
					violations.append("Boss identity conflicts with the location framework.")
				var boss_patterns_value: Variant = seed.get("attack_patterns", [])
				if typeof(boss_patterns_value) != TYPE_ARRAY or boss_patterns_value.is_empty() or boss_patterns_value.size() > 6:
					violations.append("Boss encounter must define at least one authored attack pattern.")
				else:
					for pattern in boss_patterns_value:
						if not framework["boss_patterns"].has(str(pattern)):
							violations.append("Boss attack pattern is not approved for this location: " + str(pattern))
				var phase_count_value: Variant = seed.get("phase_count", 0)
				if typeof(phase_count_value) != TYPE_INT:
					violations.append("Boss phase count must be an integer.")
				var phase_count := int(phase_count_value)
				if phase_count < 1 or phase_count > 3:
					violations.append("Boss phase count must remain between one and three.")
				var boss_hazards_value: Variant = seed.get("arena_hazards", framework["hazards"])
				if typeof(boss_hazards_value) != TYPE_ARRAY or boss_hazards_value.is_empty() or boss_hazards_value.size() > 8:
					violations.append("Boss arena hazards must be a one- to eight-item array.")
				else:
					for hazard in boss_hazards_value:
						if not framework["hazards"].has(str(hazard)):
							violations.append("Boss arena hazard is not approved for this location: " + str(hazard))
	if not content_categories().has(str(seed.get("category", ""))):
		violations.append("Content category is unsupported.")
	if str(seed.get("authored_map_policy", "")) != "FIXED_AUTHORED_LAYOUT_ONLY" or bool(seed.get("procedural_map_generation", true)):
		violations.append("Stage/map generation must use fixed authored layouts.")
	if str(seed.get("object_policy", "")) != "REARRANGE_OR_TRANSFORM_EXISTING_AUTHORED_OBJECTS_ONLY" or bool(seed.get("random_object_spawn", true)):
		violations.append("Objects may only be rearranged or transformed from authored instances.")
	var new_stats_value: Variant = seed.get("new_stats", [])
	var allowed_stats_value: Variant = seed.get("allowed_stats", [])
	var new_movement_value: Variant = seed.get("new_movement_verbs", [])
	var allowed_movement_value: Variant = seed.get("allowed_movement", [])
	for field_check in [{"name":"new_stats","value":new_stats_value},{"name":"allowed_stats","value":allowed_stats_value},{"name":"new_movement_verbs","value":new_movement_value},{"name":"allowed_movement","value":allowed_movement_value}]:
		if typeof(field_check.value) != TYPE_ARRAY:
			violations.append("Framework list must be an array: " + str(field_check.name))
	var new_stats_array: Array = new_stats_value if typeof(new_stats_value) == TYPE_ARRAY else []
	if new_stats_array.size() > 16:
		violations.append("Generated stat list exceeds the 16-item limit.")
	var allowed_stats_array: Array = allowed_stats_value if typeof(allowed_stats_value) == TYPE_ARRAY else []
	var new_movement_array: Array = new_movement_value if typeof(new_movement_value) == TYPE_ARRAY else []
	if new_movement_array.size() > 16:
		violations.append("Generated movement list exceeds the 16-item limit.")
	var allowed_movement_array: Array = allowed_movement_value if typeof(allowed_movement_value) == TYPE_ARRAY else []
	for stat_name in new_stats_array:
		if not ALLOWED_STATS.has(str(stat_name)):
			violations.append("Unapproved stat introduced: " + str(stat_name))
	for stat_name in allowed_stats_array:
		if not ALLOWED_STATS.has(str(stat_name)):
			violations.append("Unsupported stat in framework allowance: " + str(stat_name))
	for movement_name in new_movement_array:
		if not ALLOWED_MOVEMENT.has(str(movement_name)):
			violations.append("Unapproved movement verb introduced: " + str(movement_name))
	for movement_name in allowed_movement_array:
		if not ALLOWED_MOVEMENT.has(str(movement_name)):
			violations.append("Unsupported movement verb in framework allowance: " + str(movement_name))
	return {"valid":violations.is_empty(),"violations":violations}

func validate_complete_candidate(candidate: Dictionary) -> Dictionary:
	var violations: Array[String] = []
	var location_id := str(candidate.get("location_id", ""))
	var category := str(candidate.get("category", ""))
	var candidate_id := str(candidate.get("id", ""))
	var id_prefix := location_id + "_" + category.to_lower() + "_"
	if not LOCATION_FRAMEWORKS.has(location_id) or not content_categories().has(category) or not candidate_id.begins_with(id_prefix):
		return {"valid":false,"violations":["Candidate identity does not match a supported location and category."]}
	var ordinal_text := candidate_id.substr(id_prefix.length())
	if not ordinal_text.is_valid_int() or int(ordinal_text) < 0:
		return {"valid":false,"violations":["Candidate identifier has an invalid ordinal."]}
	var seed := generate_seed(location_id, category, int(ordinal_text))
	if not bool(seed.get("valid", false)):
		return {"valid":false,"violations":["Candidate does not have a valid deterministic framework seed."]}
	var mutable_fields := ["title", "summary"]
	match category:
		"MISSION":
			mutable_fields.append_array(["objective", "target", "reward_product", "reward_source", "approaches"])
		"NPC":
			mutable_fields.append_array(["name", "role", "motivation", "opportunity", "relationship_anchor", "reward_source"])
		"MANUFACTURER":
			mutable_fields.append_array(["product_family", "design_philosophy", "market_constraint", "reward_source"])
		"STAGE":
			mutable_fields.append_array(["stage_name", "boss", "hazard_motifs", "progression_node", "authored_layout_reference", "stage_rule", "reward_source"])
		"BOSS":
			mutable_fields.append_array(["boss_name", "attack_patterns", "phase_count", "arena_hazards", "reward_product", "reward_source", "encounter_rule"])
	var allowed_fields: Array = seed.keys()
	for field_name in mutable_fields:
		if not allowed_fields.has(field_name):
			allowed_fields.append(field_name)
	if category == "NPC":
		allowed_fields.append("name")
	allowed_fields.append("review_status")
	for field_name in candidate.keys():
		if not allowed_fields.has(str(field_name)):
			violations.append("Candidate contains an unsupported field: " + str(field_name))
	for field_name in seed.keys():
		if mutable_fields.has(str(field_name)):
			continue
		if not candidate.has(field_name) or candidate[field_name] != seed[field_name]:
			violations.append("Candidate changed protected framework field: " + str(field_name))
	var validation := validate_seed(candidate)
	violations.append_array(validation["violations"])
	for required_field in ["title", "summary"]:
		var value: Variant = candidate.get(required_field, "")
		if typeof(value) != TYPE_STRING or str(value).strip_edges().is_empty():
			violations.append("Candidate is missing required text field: " + required_field)
		elif str(value).length() > (72 if required_field == "title" else 480):
			violations.append("Candidate exceeds the length limit for: " + required_field)
	var required_fields: Array = []
	match category:
		"MISSION":
			required_fields = ["objective", "target", "reward_product"]
			if str(candidate.get("target", "")).length() > 120:
				violations.append("Mission target exceeds the 120-character limit.")
		"NPC":
			required_fields = ["name", "role", "motivation", "opportunity"]
			if str(candidate.get("name", "")).length() > 48 or str(candidate.get("motivation", "")).length() > 320 or str(candidate.get("opportunity", "")).length() > 320:
				violations.append("NPC identity or dialogue exceeds its length limit.")
		"MANUFACTURER":
			required_fields = ["product_family", "design_philosophy"]
			if str(candidate.get("design_philosophy", "")).length() > 320 or str(candidate.get("market_constraint", "")).length() > 320:
				violations.append("Manufacturer design text exceeds its length limit.")
		"STAGE":
			required_fields = ["stage_name", "boss", "progression_node", "authored_layout_reference"]
		"BOSS":
			required_fields = ["boss_name", "reward_product"]
	for required_field in required_fields:
		var value: Variant = candidate.get(required_field, "")
		if typeof(value) != TYPE_STRING or str(value).strip_edges().is_empty():
			violations.append("Candidate is missing required field: " + str(required_field))
	if candidate.has("review_status") and not ["PENDING OWNER REVIEW", "OWNER APPROVED"].has(str(candidate["review_status"])):
		violations.append("Candidate review status is not recognized.")
	return {"valid":violations.is_empty(),"violations":violations}

func validate_generated_payload(seed: Dictionary, generated_payload: Dictionary) -> Dictionary:
	var candidate: Dictionary = seed.duplicate(true)
	var category := str(seed.get("category", ""))
	var allowed_payload_fields := ["title", "summary"]
	match category:
		"MISSION":
			# Objective type is fixed by the deterministic seed so generated content
			# cannot silently switch to a behavior the selected seed did not request.
			allowed_payload_fields.append_array(["target", "reward_product", "reward_source", "approaches"])
		"NPC":
			allowed_payload_fields.append_array(["name", "role", "motivation", "opportunity", "relationship_anchor", "reward_source"])
		"MANUFACTURER":
			allowed_payload_fields.append_array(["product_family", "design_philosophy", "market_constraint", "reward_source"])
		"STAGE":
			allowed_payload_fields.append_array(["stage_name", "boss", "hazard_motifs", "progression_node", "authored_layout_reference", "stage_rule", "reward_source"])
		"BOSS":
			allowed_payload_fields.append_array(["boss_name", "attack_patterns", "phase_count", "arena_hazards", "reward_product", "reward_source", "encounter_rule"])
		_:
			return {"accepted":false,"violations":["Unsupported generated content category."],"candidate":candidate}
	var violations: Array[String] = []
	for key in generated_payload.keys():
		if not allowed_payload_fields.has(str(key)):
			violations.append("Generated payload contains an unsupported field: " + str(key))
	candidate.merge(generated_payload, true)
	var validation := validate_seed(candidate)
	violations.append_array(validation["violations"])
	for required_field in ["title", "summary"]:
		var required_value: Variant = candidate.get(required_field, "")
		if typeof(required_value) != TYPE_STRING or str(required_value).strip_edges().is_empty():
			violations.append("Generated content is missing required text field: " + required_field)
		elif str(required_value).length() > (72 if required_field == "title" else 480):
			violations.append("Generated content exceeds the length limit for: " + required_field)
	match category:
		"MISSION":
			for required_field in ["objective", "target", "reward_product"]:
				if str(candidate.get(required_field, "")).strip_edges().is_empty():
					violations.append("Mission payload is missing required field: " + required_field)
			if str(candidate.get("target", "")).length() > 120:
				violations.append("Mission target exceeds the 120-character limit.")
			var approaches_value: Variant = candidate.get("approaches", [])
			if typeof(approaches_value) != TYPE_ARRAY or approaches_value.is_empty() or approaches_value.size() > 2:
				violations.append("Mission must retain one or two authored approaches.")
		"NPC":
			for required_field in ["name", "role", "motivation", "opportunity"]:
				if str(candidate.get(required_field, "")).strip_edges().is_empty():
					violations.append("NPC payload is missing required field: " + required_field)
			if str(candidate.get("name", "")).length() > 48 or str(candidate.get("motivation", "")).length() > 320 or str(candidate.get("opportunity", "")).length() > 320:
				violations.append("NPC identity or dialogue exceeds its length limit.")
		"MANUFACTURER":
			for required_field in ["product_family", "design_philosophy"]:
				if str(candidate.get(required_field, "")).strip_edges().is_empty():
					violations.append("Manufacturer payload is missing required field: " + required_field)
			if str(candidate.get("design_philosophy", "")).length() > 320 or str(candidate.get("market_constraint", "")).length() > 320:
				violations.append("Manufacturer design text exceeds its length limit.")
		"STAGE":
			for required_field in ["stage_name", "boss", "progression_node", "authored_layout_reference"]:
				if str(candidate.get(required_field, "")).strip_edges().is_empty():
					violations.append("Stage payload is missing required field: " + required_field)
			var hazard_motifs_value: Variant = candidate.get("hazard_motifs", [])
			if typeof(hazard_motifs_value) != TYPE_ARRAY or hazard_motifs_value.is_empty() or hazard_motifs_value.size() > 8:
				violations.append("Stage payload must retain one to eight authored location hazard motifs.")
		"BOSS":
			for required_field in ["boss_name", "reward_product"]:
				if str(candidate.get(required_field, "")).strip_edges().is_empty():
					violations.append("Boss payload is missing required field: " + required_field)
			var attack_patterns_value: Variant = candidate.get("attack_patterns", [])
			if typeof(attack_patterns_value) != TYPE_ARRAY or attack_patterns_value.is_empty() or attack_patterns_value.size() > 6:
				violations.append("Boss payload must include one to six approved attack patterns.")
			var phase_count := int(candidate.get("phase_count", 0))
			if phase_count < 1 or phase_count > 3:
				violations.append("Boss payload phase count must be between one and three.")
	return {"accepted":violations.is_empty(),"violations":violations,"candidate":candidate}

func generate_agent_brief(seed: Dictionary) -> String:
	var validation := validate_seed(seed)
	if not bool(validation["valid"]):
		return "CONTENT SEED REJECTED\n" + "\n".join(validation["violations"])
	var brief := "MECH JOCKEYS // WORLD CONTENT AGENT BRIEF\n" + JSON.stringify(seed) + "\n\nGenerate coherent content only inside this framework. Preserve established lore, organizations, manufacturers and resource relationships. Do not invent new player stats or movement verbs. Use fixed authored map layouts; never procedurally create rooms or spawn new furnishing objects. New rewards must originate from the local organization, manufacturer or resource ecosystem. Keep the creative direction and final approval with the project owner."
	if str(seed.get("category", "")) == "MISSION":
		brief += "\n\nRUNTIME OBJECTIVE CONTRACT: objective must be exactly one of interact, collect, defeat or sabotage. Collect objectives use contextual recovery, sabotage objectives use a three-stage contextual sequence, and defeat objectives use a target hostile on the existing authored layout. Do not require unimplemented objective systems."
	return brief
