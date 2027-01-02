extends Node2D
class_name JockeyCampaignStage

const CombatHitbox = preload("res://combat_hitbox.gd")

const GRAVITY := 1450.0
const RUN_SPEED := 300.0
const JUMP_SPEED := -590.0
const STAGE_LENGTH := 3300.0
var player := Vector2(110, 480)
var velocity := Vector2.ZERO
var camera_x := 0.0
var health := 100
var mission_time := 0.0
var finished := false
var failed := false
var damage_cooldown := 0.0
var touch_axis := 0.0
var touch_vertical := 0.0
var touch_move_index := -1
var touch_origin := Vector2.ZERO
var touch_attack_button := -1
var touch_attack_latched := false
var touch_jump_latched := false
var touch_action_hold_time := 0.0
var touch_action_context_triggered := false
var touch_grab := false
var touch_guarding := false
var player_grounded := false
const TOUCH_CONTEXT_HOLD_SECONDS := 0.28
var jump_requested := false
var jump_key_latched := false
var air_jumps_remaining := 1
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var player_traps: Array[Dictionary] = []
var player_facing := 1.0
var player_counter_timer := 0.0
var player_counter_multiplier := 1.0
var platforms: Array[Rect2] = []
var hazards: Array[Rect2] = []
var dynamic_hazards: Array[Dictionary] = []
var notice := "KESTREL REACH // Relay Station 01"
var operation_name := "RELAY RESTORATION"
var operation_brief := "Restore the relay network. Traverse the industrial approach and clear hostile patrols."
var operation_reward := 150
var stage_accent := Color("#54d9d1")
var boss_defeated := false
var boss_notice_shown := false
var mission_objectives: Array[Dictionary] = []
var mission_mode := false
var mission_boss_required := false
var investigation_intel_active := false
var stage_layout_id := ""
var pending_strike := false
var pending_strike_timer := 0.0
var strike_cooldown_timer := 0.0
var pending_move_name := "Driving Palm"
var pending_move_slot := 0
var pending_pogo := false
var facing := 1.0
var strike_flash_timer := 0.0
var strike_flash_color := Color("#fff1a6")
var strike_flash_reach := 82.0
var strike_flash_pogo := false
var strike_flash_width := 84.0
var strike_flash_height := 72.0
var strike_flash_offset := Vector2(38.0, -8.0)
var pending_strike_duration := 0.1

func _ready() -> void:
	health = GameState.pilot_integrity
	if health <= 0:
		failed = true
		notice = "PILOT MECH CRITICAL // RETURN TO THE GOLIATH REPAIR GANTRY"
	_build_stage()
	_add_controls()
	queue_redraw()

func _apply_regional_patrol_intelligence() -> void:
	if GameState.current_location == "Null Meridian" or not GameState.regional_investigation_intel_active(GameState.current_location):
		return
	investigation_intel_active = true
	var region_id := GameState.current_location.to_lower().replace(" ", "_")
	var funded_recon := GameState.generated_npc_recon_regions.has(region_id)
	var originating_case := mission_mode and GameState.investigation_case_resolved(GameState.active_mission)
	if originating_case:
		operation_reward += 35
		operation_brief += " VERIFIED CASE INTEL: patrol routes and attack windows supplied by the regional contact. Hostile units are less prepared. Intel completion bonus +35 credits."
	elif funded_recon:
		operation_brief += " FUNDED REGIONAL RECON: patrol lanes and hostile firing patterns are mapped. Regional forces are less prepared."
	else:
		operation_brief += " REGIONAL CASE INTEL: evidence from a related local contract has exposed hostile patrol habits. Hostile units are less prepared across this regional operation."
	for enemy_index in range(enemies.size()):
		var intel_enemy: Dictionary = enemies[enemy_index]
		intel_enemy["hp"] = maxf(1.0, float(intel_enemy.get("hp", 50.0)) * 0.88)
		intel_enemy["damage"] = maxf(1.0, float(intel_enemy.get("damage", 10.0)) * 0.9)
		enemies[enemy_index] = intel_enemy

func _spawn_approved_boss(approved_boss: Dictionary, high_risk: bool) -> bool:
	if not ["BOSS", "STAGE"].has(str(approved_boss.get("category", ""))):
		return false
	mission_boss_required = true
	var approved_boss_name := str(approved_boss.get("boss_name", approved_boss.get("boss", "APPROVED REGIONAL BOSS")))
	var approved_boss_phases := clampi(int(approved_boss.get("phase_count", 2)), 1, 3)
	var approved_boss_hp := 240.0 + float(approved_boss_phases - 1) * 65.0 + (45.0 if high_risk else 0.0)
	enemies.append({"x":3070.0,"y":478.0,"hp":approved_boss_hp,"max_hp":approved_boss_hp,"dir":-1.0,"boss":true,"owner_approved":true,"name":approved_boss_name,"damage":(24 if not high_risk else 28),"approved_patterns":(approved_boss.get("attack_patterns", []) as Array).duplicate(true),"phase_count":approved_boss_phases,"pattern_cycle":0})
	return true

func _spawn_approved_boss_pattern(enemy: Dictionary, phase: int, direction: float, boss_y: float) -> void:
	var patterns: Array = enemy.get("approved_patterns", [])
	if patterns.is_empty():
		return
	var pattern_index := int(enemy.get("pattern_cycle", 0)) % patterns.size()
	var pattern := str(patterns[pattern_index])
	enemy["pattern_cycle"] = pattern_index + 1
	var empowered := phase >= 2
	var spread_values: Array = [-1.0, 0.0, 1.0] if not empowered else ([-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0] if phase >= 3 else [-2.0, -1.0, 0.0, 1.0, 2.0])
	match pattern:
		"SIGNAL SWEEP":
			for spread in spread_values:
				_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 20.0, direction * (300.0 if not empowered else (405.0 if phase >= 3 else 360.0)), float(spread) * 42.0, 13 if not empowered else (22 if phase >= 3 else 17), 10.0, Color("#63d9f2"), "BEAM")
		"RELAY PULSE":
			for spread in spread_values:
				_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (270.0 if not empowered else (350.0 if phase >= 3 else 315.0)), float(spread) * 72.0, 14 if not empowered else (23 if phase >= 3 else 18), 11.0, Color("#b58cff"), "PULSE")
		"ARC DISCHARGE":
			for spread in spread_values:
				_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 12.0, direction * 245.0, float(spread) * (135.0 if phase >= 3 else (120.0 if empowered else 95.0)), 12 if not empowered else (21 if phase >= 3 else 16), 9.0, Color("#8be7f2"), "ARC")
		"MAGNETIC PULL":
			_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (190.0 if not empowered else (270.0 if phase >= 3 else 235.0)), 0.0, 18 if not empowered else (29 if phase >= 3 else 22), 16.0, Color("#b58cff"), "MAGNETIC")
		"DEBRIS FAN":
			for spread in spread_values:
				_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (235.0 if not empowered else (315.0 if phase >= 3 else 275.0)), float(spread) * (135.0 if not empowered else (175.0 if phase >= 3 else 150.0)), 12 if not empowered else (22 if phase >= 3 else 16), 10.0, Color("#c59cff"), "SHARD")
		"CARGO DROP":
			var drop_offsets: Array = [-38.0, 0.0, 38.0] if not empowered else ([-72.0, -48.0, -24.0, 0.0, 24.0, 48.0, 72.0] if phase >= 3 else [-58.0, -29.0, 0.0, 29.0, 58.0])
			for offset in drop_offsets:
				_spawn_enemy_projectile(float(enemy["x"]) + float(offset), 145.0, direction * 35.0, 285.0 if not empowered else (390.0 if phase >= 3 else 335.0), 14 if not empowered else (24 if phase >= 3 else 18), 12.0, Color("#e2c18c"), "DROP")
		"PISTON SLAM":
			_spawn_enemy_projectile(float(enemy["x"]), 500.0, direction * (360.0 if not empowered else (500.0 if phase >= 3 else 430.0)), 0.0, 20 if not empowered else (32 if phase >= 3 else 25), 16.0, Color("#ff805f"), "SHOCKWAVE")
		"FURNACE VENT":
			var vent_offsets: Array = [-28.0, 28.0] if not empowered else ([-64.0, -32.0, 0.0, 32.0, 64.0] if phase >= 3 else [-48.0, 0.0, 48.0])
			for offset in vent_offsets:
				_spawn_enemy_projectile(float(enemy["x"]) + float(offset), 160.0, 0.0, 330.0 if not empowered else (455.0 if phase >= 3 else 390.0), 16 if not empowered else (28 if phase >= 3 else 21), 13.0, Color("#ff805f"), "VENT")
		"ARMOR LOCK":
			for spread in ([-1.0, 1.0] if not empowered else ([-3.0, -1.0, 1.0, 3.0] if phase >= 3 else [-2.0, 0.0, 2.0])):
				_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 16.0, direction * (185.0 if not empowered else (260.0 if phase >= 3 else 220.0)), float(spread) * 36.0, 18 if not empowered else (30 if phase >= 3 else 23), 14.0, Color("#d6a85c"), "LOCK")
		"MERIDIAN LATTICE":
			var lattice_rows: Array = [-2.0, -1.0, 0.0, 1.0, 2.0] if not empowered else ([-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0] if phase >= 3 else [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5])
			for spread in lattice_rows:
				_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 24.0, direction * (300.0 if not empowered else (430.0 if phase >= 3 else 365.0)), float(spread) * 48.0, 14 if not empowered else (25 if phase >= 3 else 19), 10.0, Color("#63d9f2"), "LATTICE")
			if empowered:
				_spawn_enemy_projectile(float(enemy["x"]), 500.0, direction * 440.0, 0.0, 24 if phase >= 3 else 18, 16.0, Color("#b58cff"), "SHOCKWAVE")
		"VAULT SEAL":
			var seal_offsets: Array = [-52.0, 52.0] if not empowered else ([-84.0, -56.0, -28.0, 0.0, 28.0, 56.0, 84.0] if phase >= 3 else [-70.0, -35.0, 0.0, 35.0, 70.0])
			for offset in seal_offsets:
				_spawn_enemy_projectile(float(enemy["x"]) + float(offset), 145.0, direction * 28.0, 320.0 if not empowered else (455.0 if phase >= 3 else 385.0), 15 if not empowered else (26 if phase >= 3 else 20), 12.0, Color("#b58cff"), "SEAL")
			_spawn_enemy_projectile(float(enemy["x"]), 500.0, direction * (330.0 if not empowered else (470.0 if phase >= 3 else 400.0)), 0.0, 19 if not empowered else (30 if phase >= 3 else 23), 15.0, Color("#63d9f2"), "SHOCKWAVE")
		"HEART NOVA":
			var nova_count := 8 if not empowered else (14 if phase >= 3 else 11)
			for shot in range(nova_count):
				var angle := TAU * float(shot) / float(nova_count)
				var speed := 245.0 if not empowered else (345.0 if phase >= 3 else 295.0)
				_spawn_enemy_projectile(float(enemy["x"]), boss_y, cos(angle) * speed, sin(angle) * speed, 15 if not empowered else (27 if phase >= 3 else 21), 11.0, Color("#ff6fbd"), "NOVA")

func _build_stage() -> void:
	mission_boss_required = false
	dynamic_hazards.clear()
	match GameState.current_location:
		"Null Meridian":
			stage_layout_id = "null_meridian_%d" % GameState.final_campaign_stage
			stage_accent = Color("#63d9f2")
			match GameState.final_campaign_stage:
				0:
					operation_name = "OUTER ARRAY // PERIMETER BREACH"
					operation_brief = "Break the outer defense lattice and disable the gatekeeper controlling the Meridian approach."
					operation_reward = 250
					platforms = [Rect2(0, 520, 420, 50), Rect2(500, 450, 250, 32), Rect2(840, 365, 230, 32), Rect2(1160, 500, 340, 45), Rect2(1580, 420, 260, 32), Rect2(1920, 345, 250, 32), Rect2(2250, 500, 1050, 50)]
					hazards = [Rect2(420, 520, 80, 50), Rect2(750, 520, 90, 50), Rect2(1070, 500, 90, 50), Rect2(1500, 520, 80, 50), Rect2(1840, 520, 80, 50), Rect2(2170, 520, 80, 50)]
					enemies = [{"x":350.0,"y":478.0,"hp":65.0,"dir":-1.0},{"x":620.0,"y":418.0,"hp":70.0,"dir":1.0},{"x":960.0,"y":318.0,"hp":75.0,"dir":-1.0},{"x":1340.0,"y":458.0,"hp":80.0,"dir":1.0},{"x":1710.0,"y":378.0,"hp":85.0,"dir":-1.0},{"x":2050.0,"y":303.0,"hp":90.0,"dir":1.0},{"x":2700.0,"y":478.0,"hp":100.0,"dir":-1.0},{"x":3070.0,"y":478.0,"hp":220.0,"dir":-1.0,"boss":true,"name":"MERIDIAN GATEKEEPER","damage":24,"max_hp":220,"phase_count":3,"approved_patterns":["MERIDIAN LATTICE","SIGNAL SWEEP","ARC DISCHARGE"],"pattern_cycle":0}]
				1:
					operation_name = "CONTROL VAULT // WARDEN PRIME"
					operation_brief = "Cross the control vault, sever the command uplink and defeat its autonomous guardian."
					operation_reward = 300
					platforms = [Rect2(0, 500, 360, 45), Rect2(430, 410, 240, 32), Rect2(760, 330, 220, 32), Rect2(1070, 470, 330, 45), Rect2(1450, 380, 250, 32), Rect2(1800, 300, 250, 32), Rect2(2150, 470, 1150, 50)]
					hazards = [Rect2(360, 500, 70, 45), Rect2(670, 500, 90, 45), Rect2(980, 500, 90, 45), Rect2(1400, 500, 50, 45), Rect2(1700, 500, 100, 45), Rect2(2050, 500, 100, 45)]
					enemies = [{"x":290.0,"y":458.0,"hp":75.0,"dir":1.0},{"x":550.0,"y":378.0,"hp":85.0,"dir":-1.0},{"x":880.0,"y":298.0,"hp":90.0,"dir":1.0},{"x":1230.0,"y":428.0,"hp":95.0,"dir":-1.0},{"x":1580.0,"y":338.0,"hp":100.0,"dir":1.0},{"x":1930.0,"y":258.0,"hp":105.0,"dir":-1.0},{"x":2700.0,"y":448.0,"hp":120.0,"dir":1.0},{"x":3070.0,"y":448.0,"hp":260.0,"dir":1.0,"boss":true,"name":"WARDEN PRIME","damage":28,"max_hp":260,"phase_count":3,"approved_patterns":["VAULT SEAL","ARMOR LOCK","RELAY PULSE"],"pattern_cycle":0}]
				_:
					operation_name = "CENTRAL HEART // MERIDIAN CORE"
					operation_brief = "Reach the central heart and end the command intelligence directing the sleeper-army conflict."
					operation_reward = 400
					platforms = [Rect2(0, 520, 380, 50), Rect2(450, 440, 240, 32), Rect2(760, 350, 230, 32), Rect2(1070, 450, 250, 32), Rect2(1400, 340, 240, 32), Rect2(1730, 430, 250, 32), Rect2(2070, 330, 250, 32), Rect2(2400, 520, 900, 50)]
					hazards = [Rect2(380, 520, 70, 50), Rect2(690, 520, 70, 50), Rect2(990, 520, 80, 50), Rect2(1320, 520, 80, 50), Rect2(1640, 520, 90, 50), Rect2(1980, 520, 90, 50), Rect2(2320, 520, 80, 50)]
					enemies = [{"x":300.0,"y":478.0,"hp":85.0,"dir":1.0},{"x":570.0,"y":408.0,"hp":95.0,"dir":-1.0},{"x":880.0,"y":308.0,"hp":100.0,"dir":1.0},{"x":1190.0,"y":418.0,"hp":110.0,"dir":-1.0},{"x":1510.0,"y":298.0,"hp":115.0,"dir":1.0},{"x":1850.0,"y":398.0,"hp":120.0,"dir":-1.0},{"x":2700.0,"y":478.0,"hp":140.0,"dir":1.0},{"x":3070.0,"y":478.0,"hp":320.0,"dir":-1.0,"boss":true,"name":"MERIDIAN CORE AVATAR","damage":30,"max_hp":320,"phase_count":3,"approved_patterns":["HEART NOVA","MERIDIAN LATTICE","VAULT SEAL"],"pattern_cycle":0}]
		"Vanta Reach":
			stage_layout_id = "vanta_salvage_extraction"
			operation_name = "SALVAGE EXTRACTION"
			operation_brief = "Recover a sealed navigation core from the orbital salvage field."
			operation_reward = 190
			stage_accent = Color("#b58cff")
			platforms = [Rect2(0, 500, 390, 45), Rect2(470, 420, 250, 32), Rect2(820, 500, 270, 45), Rect2(1190, 385, 260, 32), Rect2(1550, 470, 300, 42), Rect2(1950, 365, 260, 32), Rect2(2310, 500, 990, 45)]
			hazards = [Rect2(390, 500, 80, 45), Rect2(720, 500, 100, 45), Rect2(1090, 500, 100, 45), Rect2(1450, 500, 100, 45), Rect2(1850, 500, 100, 45), Rect2(2210, 500, 100, 45)]
			enemies = [{"x":330.0,"y":458.0,"hp":40.0,"dir":-1.0},{"x":620.0,"y":378.0,"hp":50.0,"dir":1.0},{"x":970.0,"y":458.0,"hp":45.0,"dir":-1.0},{"x":1370.0,"y":343.0,"hp":55.0,"dir":-1.0},{"x":1710.0,"y":428.0,"hp":55.0,"dir":1.0},{"x":2070.0,"y":323.0,"hp":65.0,"dir":-1.0},{"x":2750.0,"y":458.0,"hp":70.0,"dir":1.0},{"x":3040.0,"y":458.0,"hp":160.0,"dir":-1.0,"boss":true,"name":"SALVAGE HARVESTER","damage":20,"max_hp":160}]
		"Ashfall":
			stage_layout_id = "ashfall_foundry_sabotage"
			operation_name = "FOUNDRY SABOTAGE"
			operation_brief = "Cross the contested foundry and disable the hostile production line."
			operation_reward = 220
			stage_accent = Color("#ff8069")
			platforms = [Rect2(0, 520, 380, 50), Rect2(450, 455, 280, 35), Rect2(810, 370, 260, 35), Rect2(1150, 520, 370, 50), Rect2(1590, 440, 290, 35), Rect2(1960, 350, 280, 35), Rect2(2340, 520, 960, 50)]
			hazards = [Rect2(380, 520, 70, 50), Rect2(730, 520, 80, 50), Rect2(1070, 520, 80, 50), Rect2(1520, 520, 70, 50), Rect2(1880, 520, 80, 50), Rect2(2240, 520, 100, 50)]
			enemies = [{"x":300.0,"y":478.0,"hp":50.0,"dir":1.0},{"x":620.0,"y":413.0,"hp":55.0,"dir":-1.0},{"x":950.0,"y":328.0,"hp":65.0,"dir":1.0},{"x":1350.0,"y":478.0,"hp":65.0,"dir":-1.0},{"x":1740.0,"y":403.0,"hp":70.0,"dir":1.0},{"x":2100.0,"y":328.0,"hp":75.0,"dir":-1.0},{"x":2700.0,"y":478.0,"hp":85.0,"dir":-1.0},{"x":3040.0,"y":478.0,"hp":190.0,"dir":1.0,"boss":true,"name":"FOUNDRY COLOSSUS","damage":24,"max_hp":190}]
		_:
			stage_layout_id = "kestrel_relay_restoration"
			operation_name = "RELAY RESTORATION"
			operation_brief = "Restore the relay network. Traverse the industrial approach and clear hostile patrols."
			operation_reward = 150
			stage_accent = Color("#54d9d1")
			platforms = [Rect2(0, 520, 520, 50), Rect2(600, 465, 260, 35), Rect2(960, 390, 240, 35), Rect2(1300, 520, 420, 50), Rect2(1810, 455, 250, 35), Rect2(2180, 380, 240, 35), Rect2(2540, 520, 760, 50)]
			hazards = [Rect2(520, 520, 80, 50), Rect2(860, 520, 100, 50), Rect2(1200, 520, 100, 50), Rect2(1720, 520, 90, 50), Rect2(2060, 520, 120, 50), Rect2(2420, 520, 120, 50)]
			enemies = [{"x":420.0,"y":478.0,"hp":35.0,"dir":-1.0},{"x":1090.0,"y":348.0,"hp":45.0,"dir":1.0},{"x":1510.0,"y":478.0,"hp":35.0,"dir":-1.0},{"x":2290.0,"y":338.0,"hp":45.0,"dir":-1.0},{"x":2780.0,"y":478.0,"hp":60.0,"dir":1.0},{"x":3040.0,"y":478.0,"hp":130.0,"dir":-1.0,"boss":true,"name":"RELAY WARDEN","damage":18,"max_hp":130}]

	if GameState.active_mission != "":
		mission_mode = true
		var high_risk := GameState.active_mission_variant == "HIGH-RISK"
		match GameState.active_mission:
			"kestrel_signal_intercept":
				operation_name = "SIGNAL INTERCEPT"
				operation_brief = "Recalibrate three relay nodes while hostile patrols contest the network."
				operation_reward = 95
				mission_objectives = [{"x":(650.0 if high_risk else 300.0),"name":("PATROL LOG" if high_risk else "NORTH RELAY"),"done":false},{"x":(1900.0 if high_risk else 1500.0),"name":("COMMAND RELAY" if high_risk else "CROSSROADS RELAY"),"done":false},{"x":(2620.0 if high_risk else 2800.0),"name":("BLACK BOX" if high_risk else "BEACON RELAY"),"done":false}]
			"vanta_wreck_recovery":
				operation_name = "WRECK RECOVERY"
				operation_brief = "Recover three navigation-core fragments from the salvage field."
				operation_reward = 125
				mission_objectives = [{"x":(550.0 if high_risk else 250.0),"name":("SALVAGE MANIFEST" if high_risk else "FRAGMENT ALPHA"),"done":false},{"x":(1820.0 if high_risk else 1680.0),"name":("CORE SHARD" if high_risk else "FRAGMENT BETA"),"done":false},{"x":(2600.0 if high_risk else 2780.0),"name":("DRIVE RECORD" if high_risk else "FRAGMENT GAMMA"),"done":false}]
			"ashfall_foundry_sabotage":
				operation_name = "FOUNDRY SABOTAGE"
				operation_brief = "Disable three production relays before the foundry can reinforce its perimeter."
				operation_reward = 145
				mission_objectives = [{"x":(520.0 if high_risk else 250.0),"name":("FORGE BLUEPRINT" if high_risk else "FEED LINE"),"done":false},{"x":(1850.0 if high_risk else 1740.0),"name":("CONTROL SCHEMA" if high_risk else "ASSEMBLY RELAY"),"done":false},{"x":(2600.0 if high_risk else 2750.0),"name":("PRODUCTION LEDGER" if high_risk else "CORE REGULATOR"),"done":false}]
			"kestrel_deadband_mapping":
				operation_name = "DEADBAND CARTOGRAPHY"
				operation_brief = "Map three unstable signal pockets before the next relay cycle shifts the interference."
				operation_reward = 110
				mission_objectives = [{"x":(600.0 if high_risk else 700.0),"name":("PATROL TRACE" if high_risk else "FRINGE BEACON"),"done":false},{"x":(1900.0 if high_risk else 1500.0),"name":("RELAY BLACK BOX" if high_risk else "PHASE MARKER"),"done":false},{"x":(2850.0 if high_risk else 2750.0),"name":("INTERFERENCE RECORD" if high_risk else "DEADBAND TRACE"),"done":false}]
			"kestrel_civic_relay_escort":
				operation_name = "CIVIC RELAY RESTORATION"
				operation_brief = "Restore three civic relay checkpoints so local infrastructure can reconnect to the Authority."
				operation_reward = 120
				mission_objectives = [{"x":(600.0 if high_risk else 350.0),"name":("DISTRICT LOG" if high_risk else "CIVIC NODE A"),"done":false},{"x":(1750.0 if high_risk else 1300.0),"name":("SECURITY KEY" if high_risk else "CIVIC NODE B"),"done":false},{"x":(2800.0 if high_risk else 2550.0),"name":("CIVIC LEDGER" if high_risk else "CIVIC NODE C"),"done":false}]
			"vanta_drone_recovery":
				operation_name = "RECOVERY DRONE BLACKBOXES"
				operation_brief = "Recover three drone blackboxes before their stored flight data degrades."
				operation_reward = 135
				mission_objectives = [{"x":(650.0 if high_risk else 400.0),"name":("SALVAGE MANIFEST" if high_risk else "DRONE CORE ALPHA"),"done":false},{"x":(1850.0 if high_risk else 1600.0),"name":("NAV DATA" if high_risk else "DRONE CORE BETA"),"done":false},{"x":(2850.0 if high_risk else 2700.0),"name":("FLIGHT RECORDER" if high_risk else "DRONE CORE GAMMA"),"done":false}]
			"vanta_towline_breaker":
				operation_name = "TOWLINE BREAKER"
				operation_brief = "Disable three seized towline anchors and reopen the cooperative salvage corridor."
				operation_reward = 145
				mission_objectives = [{"x":(550.0 if high_risk else 300.0),"name":("TETHER LOG" if high_risk else "TOW CLAMP A"),"done":false},{"x":(1700.0 if high_risk else 1400.0),"name":("WINCH CORE" if high_risk else "TOW CLAMP B"),"done":false},{"x":(2850.0 if high_risk else 2600.0),"name":("TOW RECORD" if high_risk else "TOW CLAMP C"),"done":false}]
			"ashfall_shift_evacuation":
				operation_name = "SHIFT EVACUATION"
				operation_brief = "Recover three worker transponder records to coordinate a safe foundry evacuation."
				operation_reward = 155
				mission_objectives = [{"x":(600.0 if high_risk else 350.0),"name":("SHIFT ROSTER" if high_risk else "WORKER TRANSPONDER A"),"done":false},{"x":(1800.0 if high_risk else 1550.0),"name":("EVAC ROUTE" if high_risk else "WORKER TRANSPONDER B"),"done":false},{"x":(2850.0 if high_risk else 2650.0),"name":("FOREMAN RECORD" if high_risk else "WORKER TRANSPONDER C"),"done":false}]
			"ashfall_forge_audit":
				operation_name = "FORGE MATERIAL AUDIT"
				operation_brief = "Secure three production records to trace missing alloy stock and expose the source of the foundry shortage."
				operation_reward = 165
				mission_objectives = [{"x":(600.0 if high_risk else 300.0),"name":("FORGE LEDGER" if high_risk else "MATERIAL SAMPLE A"),"done":false},{"x":(1800.0 if high_risk else 1450.0),"name":("ALLOY SCHEMA" if high_risk else "MATERIAL SAMPLE B"),"done":false},{"x":(2850.0 if high_risk else 2650.0),"name":("CONTROL REGISTER" if high_risk else "MATERIAL SAMPLE C"),"done":false}]
			"kestrel_warden_hunt":
				operation_name = "WARDEN HUNT // DEADBand ASSAULT"
				operation_brief = "Re-enter the unstable relay deadband, recalibrate three anchors and destroy the upgraded Relay Warden."
				operation_reward = 185
				mission_objectives = [{"x":(700.0 if high_risk else 650.0),"name":("OUTER SIGNAL KEY" if high_risk else "RELAY ANCHOR A"),"done":false},{"x":1650.0,"name":("PHASE LOCK RECORD" if high_risk else "RELAY ANCHOR B"),"done":false},{"x":(2750.0 if high_risk else 2600.0),"name":("WARDEN ACCESS CODE" if high_risk else "RELAY ANCHOR C"),"done":false}]
			"vanta_harvester_hunt":
				operation_name = "HARVESTER HUNT // WRECK FIELD"
				operation_brief = "Secure three salvage tethers and defeat the upgraded autonomous Harvester before it strips the wreck corridor."
				operation_reward = 210
				mission_objectives = [{"x":(650.0 if high_risk else 520.0),"name":("TOW DATA ALPHA" if high_risk else "SALVAGE TETHER A"),"done":false},{"x":(1650.0 if high_risk else 1500.0),"name":("WINCH DATA BETA" if high_risk else "SALVAGE TETHER B"),"done":false},{"x":(2750.0 if high_risk else 2600.0),"name":("HARVESTER BLACKBOX" if high_risk else "SALVAGE TETHER C"),"done":false}]
			"ashfall_colossus_hunt":
				operation_name = "COLOSSUS HUNT // FOUNDRY CORE"
				operation_brief = "Stabilize three furnace regulators and destroy the overdriven Foundry Colossus guarding the production core."
				operation_reward = 240
				mission_objectives = [{"x":(650.0 if high_risk else 520.0),"name":("PRESSURE SCHEMA" if high_risk else "FURNACE REGULATOR A"),"done":false},{"x":(1650.0 if high_risk else 1500.0),"name":("COOLANT RECORD" if high_risk else "FURNACE REGULATOR B"),"done":false},{"x":(2850.0 if high_risk else 2600.0),"name":("CORE SHUTDOWN KEY" if high_risk else "FURNACE REGULATOR C"),"done":false}]
		if mission_objectives.is_empty():
			var approved_mission := GameState.approved_generated_deployment(GameState.active_mission)
			if not approved_mission.is_empty():
				operation_name = str(approved_mission.get("title", "APPROVED FIELD OPERATION")).to_upper()
				operation_brief = str(approved_mission.get("summary", "Complete the approved local deployment.")) + " OWNER-APPROVED WORLD FOUNDRY CONTRACT."
				operation_reward = 100
				var objective_kind := str(approved_mission.get("objective", "interact")).to_lower()
				var target_name := str(approved_mission.get("target", approved_mission.get("boss_name", "LOCAL OBJECTIVE"))).to_upper()
				var objective_positions = [650.0, 1850.0, 2750.0] if high_risk else [350.0, 1500.0, 2700.0]
				for objective_index in range(objective_positions.size()):
					var objective := {"x":objective_positions[objective_index],"name":"%s // %s %02d" % [objective_kind.to_upper(), target_name, objective_index + 1],"done":false,"kind":objective_kind,"target":target_name,"progress":0}
					mission_objectives.append(objective)
					if objective_kind == "defeat":
						var target_hp := 155.0 if high_risk else 125.0
						enemies.append({"x":objective_positions[objective_index],"y":478.0,"hp":target_hp,"max_hp":target_hp,"dir":(-1.0 if posmod(objective_index, 2) == 0 else 1.0),"objective_target":true,"objective_index":objective_index,"name":target_name + " // OBJECTIVE %02d" % (objective_index + 1),"damage":(17 if high_risk else 14)})
				if ["BOSS", "STAGE"].has(str(approved_mission.get("category", ""))):
					_spawn_approved_boss(approved_mission, high_risk)
		_apply_mission_stage_layout(GameState.active_mission, high_risk)
		var organization_id := "kestrel_relay_authority"
		if GameState.current_location == "Vanta Reach":
			organization_id = "vanta_salvage_cooperative"
		elif GameState.current_location == "Ashfall":
			organization_id = "ashfall_freehold"
		var standing_bonus := GameState.organization_reputation(organization_id) * 5
		operation_reward += standing_bonus
		if standing_bonus > 0:
			operation_brief += " Organization standing bonus: +%d credits." % standing_bonus
		if high_risk:
			operation_reward += 50
			operation_brief += " High-risk route: additional hostile patrols guard the objectives."
			enemies.append({"x":2450.0,"y":478.0,"hp":95.0,"dir":-1.0})
			enemies.append({"x":2520.0,"y":478.0,"hp":105.0,"dir":1.0})
		else:
			operation_brief += " Controlled route: fewer patrols, lower exposure."
			if enemies.size() > 2:
				enemies.remove_at(1)
		_remove_default_stage_bosses()
		match GameState.active_mission:
			"kestrel_warden_hunt":
				mission_boss_required = true
				enemies.append({"x":3070.0,"y":478.0,"hp":(270.0 if high_risk else 225.0),"max_hp":(270.0 if high_risk else 225.0),"dir":-1.0,"boss":true,"name":"RELAY WARDEN PRIME","damage":(27 if high_risk else 23)})
			"vanta_harvester_hunt":
				mission_boss_required = true
				enemies.append({"x":3070.0,"y":478.0,"hp":(320.0 if high_risk else 265.0),"max_hp":(320.0 if high_risk else 265.0),"dir":1.0,"boss":true,"name":"SALVAGE HARVESTER MK-II","damage":(30 if high_risk else 26)})
			"ashfall_colossus_hunt":
				mission_boss_required = true
				enemies.append({"x":3070.0,"y":478.0,"hp":(365.0 if high_risk else 305.0),"max_hp":(365.0 if high_risk else 305.0),"dir":-1.0,"boss":true,"name":"FOUNDRY COLOSSUS OVERDRIVE","damage":(34 if high_risk else 30)})
	_apply_regional_patrol_intelligence()
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		enemy["origin_x"] = float(enemy["x"])
		enemy["attack_timer"] = randf_range(1.0, 2.4)
		if bool(enemy.get("boss", false)):
			enemy["type"] = "BOSS"
			enemy["attack_timer"] = 1.8
		else:
			enemy["type"] = ["SCOUT", "SENTINEL", "SKIRMISHER"][i % 3]
		enemies[i] = enemy
	_initialize_dynamic_hazards()

func _remove_default_stage_bosses() -> void:
	for index in range(enemies.size() - 1, -1, -1):
		if bool(enemies[index].get("boss", false)) and not bool(enemies[index].get("owner_approved", false)):
			enemies.remove_at(index)

func _initialize_dynamic_hazards() -> void:
	dynamic_hazards.clear()
	var kind := ""
	var positions: Array[float] = []
	match GameState.current_location:
		"Kestrel Reach":
			kind = "ARC"
			positions = [920.0, 1840.0, 2580.0]
		"Vanta Reach":
			kind = "MAGNETIC"
			positions = [850.0, 1660.0, 2380.0]
		"Ashfall":
			kind = "VENT"
			positions = [1040.0, 1900.0, 2640.0]
		_:
			return
	for index in range(positions.size()):
		dynamic_hazards.append({"x":positions[index],"kind":kind,"phase":"COOLDOWN","timer":0.8 + float(index) * 1.05,"active_duration":0.75,"damage":(22 if kind == "VENT" else 16),"hit":false})

func _update_dynamic_hazards(delta: float) -> void:
	for index in range(dynamic_hazards.size()):
		var hazard: Dictionary = dynamic_hazards[index]
		var phase := str(hazard.get("phase", "COOLDOWN"))
		var timer := float(hazard.get("timer", 0.0)) - delta
		if phase == "COOLDOWN":
			if timer <= 0.0:
				phase = "WARNING"
				timer = 0.9
				notice = "%s // ENVIRONMENTAL HAZARD TELEGRAPH" % str(hazard.get("kind", "FIELD")).replace("_", " ")
		elif phase == "WARNING":
			if timer <= 0.0:
				phase = "ACTIVE"
				timer = float(hazard.get("active_duration", 0.75))
				hazard["hit"] = false
		elif phase == "ACTIVE":
			var hazard_x := float(hazard.get("x", 0.0))
			if str(hazard.get("kind", "")) == "MAGNETIC":
				if absf(player.x - hazard_x) < 190.0 and absf(player.y - 480.0) < 125.0:
					velocity.x += signf(hazard_x - player.x) * 420.0 * delta
			elif not bool(hazard.get("hit", false)) and Rect2(hazard_x - 48.0, 420.0, 96.0, 120.0).has_point(player):
				if damage_cooldown <= 0.0:
					_take_damage(int(hazard.get("damage", 16)))
					damage_cooldown = 0.7
					velocity.x += signf(player.x - hazard_x) * 150.0
					velocity.y = -190.0
				hazard["hit"] = true
			if timer <= 0.0:
				phase = "COOLDOWN"
				timer = 2.4
		hazard["phase"] = phase
		hazard["timer"] = maxf(0.0, timer)
		dynamic_hazards[index] = hazard

func _spawn_enemy_projectile(x: float, y: float, vx: float, vy: float, damage: int, radius: float, color: Color, kind: String = "BOLT") -> void:
	projectiles.append({"x":x,"y":y,"vx":vx,"vy":vy,"damage":damage,"radius":radius,"color":color,"life":4.0,"kind":kind,"owner":"ENEMY"})

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		var dx := player.x - float(enemy["x"])
		var distance := absf(dx)
		enemy["attack_timer"] = float(enemy.get("attack_timer", 1.5)) - delta
		var boss_phase := 1
		if bool(enemy.get("boss", false)):
			var boss_max_hp := maxf(1.0, float(enemy.get("max_hp", enemy.get("hp", 1.0))))
			var current_phase := int(enemy.get("boss_phase", 1))
			var authored_phase_count := clampi(int(enemy.get("phase_count", 2)), 1, 3)
			var hp_ratio := float(enemy.get("hp", boss_max_hp)) / boss_max_hp
			if authored_phase_count >= 3 and hp_ratio <= 0.25 and current_phase < 3:
				boss_phase = 3
				enemy["boss_phase"] = 3
				enemy["attack_timer"] = minf(float(enemy.get("attack_timer", 0.75)), 0.75)
				notice = "%s // PHASE THREE: CRITICAL SYSTEMS UNBOUND" % str(enemy.get("name", "BOSS"))
				GameState.record_morrow_event("Boss phase three activated: " + str(enemy.get("name", "BOSS")), 2)
			elif hp_ratio <= 0.5 and current_phase < 2:
				boss_phase = 2
				enemy["boss_phase"] = 2
				enemy["attack_timer"] = minf(float(enemy.get("attack_timer", 0.9)), 0.9)
				notice = "%s // PHASE TWO: ATTACK PATTERN ESCALATING" % str(enemy.get("name", "BOSS"))
				GameState.record_morrow_event("Boss phase escalation observed: " + str(enemy.get("name", "BOSS")), 1)
			else:
				boss_phase = current_phase
		var telegraph_window := ((1.05 if boss_phase >= 3 else (0.9 if boss_phase >= 2 else 0.65)) + (0.15 if GameState.jockey_skill_node_unlocked("predictive_combat_matrix") else 0.0)) if bool(enemy.get("boss", false)) else 0.42
		enemy["attack_telegraph"] = float(enemy["attack_timer"]) > 0.0 and float(enemy["attack_timer"]) <= telegraph_window
		if bool(enemy.get("boss", false)):
			if distance < 720.0 and float(enemy["attack_timer"]) <= 0.0:
				var direction := signf(dx)
				var boss_name := str(enemy.get("name", "BOSS"))
				var boss_y := float(enemy["y"]) - 12.0
				var first_projectile_index := projectiles.size()
				if not (enemy.get("approved_patterns", []) as Array).is_empty():
					_spawn_approved_boss_pattern(enemy, boss_phase, direction, boss_y)
				elif boss_name.contains("HARVESTER"):
					var shard_spreads: Array = [-1.0, 0.0, 1.0] if boss_phase == 1 else ([-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0] if boss_phase >= 3 else [-2.0, -1.0, 0.0, 1.0, 2.0])
					for spread in shard_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (235.0 if boss_phase == 1 else (305.0 if boss_phase >= 3 else 270.0)), float(spread) * (135.0 if boss_phase == 1 else (100.0 if boss_phase >= 3 else 115.0)), 12 if boss_phase == 1 else (20 if boss_phase >= 3 else 15), 10.0, Color("#c59cff"), "SHARD")
				elif boss_name.contains("COLOSSUS"):
					var shockwave_spreads: Array = [0.0] if boss_phase == 1 else ([-2.0, -1.0, 0.0, 1.0, 2.0] if boss_phase >= 3 else [-1.0, 0.0, 1.0])
					for spread in shockwave_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), 500.0 + float(spread) * 18.0, direction * (360.0 if boss_phase == 1 else (480.0 if boss_phase >= 3 else 420.0)), float(spread) * 60.0, 19 if boss_phase == 1 else (28 if boss_phase >= 3 else 22), 15.0, Color("#ff805f"), "SHOCKWAVE")
				elif boss_name.contains("PRIME"):
					var prime_spreads: Array = [-1.0, 1.0] if boss_phase == 1 else ([-3.0, -2.0, -1.0, 1.0, 2.0, 3.0] if boss_phase >= 3 else [-2.0, -1.0, 1.0, 2.0])
					for spread in prime_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 20.0, direction * (285.0 if boss_phase == 1 else 320.0), float(spread) * 65.0, 15 if boss_phase == 1 else 18, 11.0, Color("#b58cff"), "HOMING")
				elif boss_name.contains("CORE AVATAR"):
					var core_spreads: Array = [-1.0, 0.0, 1.0] if boss_phase == 1 else ([-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0] if boss_phase >= 3 else [-2.0, -1.0, 0.0, 1.0, 2.0])
					for spread in core_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (270.0 if boss_phase == 1 else (350.0 if boss_phase >= 3 else 310.0)), float(spread) * (115.0 if boss_phase >= 3 else 105.0), 16 if boss_phase == 1 else (25 if boss_phase >= 3 else 20), 12.0, Color("#ff6fbd"), "PULSE")
				elif boss_name.contains("GATEKEEPER"):
					var gate_spreads: Array = [-1.0, 0.0, 1.0] if boss_phase == 1 else ([-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0] if boss_phase >= 3 else [-2.0, -1.0, 0.0, 1.0, 2.0])
					for spread in gate_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), boss_y + float(spread) * 28.0, direction * (330.0 if boss_phase == 1 else (430.0 if boss_phase >= 3 else 380.0)), float(spread) * 32.0, 14 if boss_phase == 1 else (24 if boss_phase >= 3 else 18), 9.0, Color("#63d9f2"), "BEAM")
				else:
					var default_spreads: Array = [0.0] if boss_phase == 1 else ([-2.0, -1.0, 0.0, 1.0, 2.0] if boss_phase >= 3 else [-1.0, 0.0, 1.0])
					for spread in default_spreads:
						_spawn_enemy_projectile(float(enemy["x"]), boss_y, direction * (300.0 if boss_phase == 1 else (370.0 if boss_phase >= 3 else 340.0)), float(spread) * 80.0, 14 if boss_phase == 1 else (22 if boss_phase >= 3 else 17), 11.0, stage_accent, "PULSE")
				if boss_phase >= 2:
					for shot_index in range(first_projectile_index, projectiles.size()):
						var boss_shot: Dictionary = projectiles[shot_index]
						boss_shot["damage"] = roundi(float(boss_shot.get("damage", 1)) * (1.35 if boss_phase >= 3 else 1.1))
						if boss_phase >= 3:
							boss_shot["vx"] = float(boss_shot.get("vx", 0.0)) * 1.12
							boss_shot["vy"] = float(boss_shot.get("vy", 0.0)) * 1.12
						projectiles[shot_index] = boss_shot
				enemy["attack_timer"] = (1.35 if boss_phase >= 3 else (1.65 if boss_phase >= 2 else (2.2 if boss_name.contains("CORE AVATAR") else 2.6)))
				enemy["attack_telegraph"] = false
		else:
			var origin := float(enemy.get("origin_x", enemy["x"]))
			var patrol_speed := 38.0 if str(enemy["type"]) == "SENTINEL" else (78.0 if str(enemy["type"]) == "SKIRMISHER" else 55.0)
			enemy["x"] = float(enemy["x"]) + float(enemy["dir"]) * patrol_speed * delta
			if absf(float(enemy["x"]) - origin) > 85.0:
				enemy["dir"] = -float(enemy["dir"])
			if distance < 520.0 and distance > 150.0 and float(enemy["attack_timer"]) <= 0.0:
				var direction := signf(dx)
				var enemy_color := Color("#e97878") if str(enemy["type"]) == "SKIRMISHER" else (Color("#d6a85c") if str(enemy["type"]) == "SENTINEL" else Color("#65c7ed"))
				var speed := 245.0 if str(enemy["type"]) == "SCOUT" else 185.0
				var aim_y := clampf((player.y - float(enemy["y"])) / maxf(1.0, distance), -0.5, 0.5)
				_spawn_enemy_projectile(float(enemy["x"]), float(enemy["y"]) - 8.0, direction * speed, aim_y * speed, 8 if str(enemy["type"]) == "SCOUT" else 11, 7.0 if str(enemy["type"]) == "SCOUT" else 9.0, enemy_color)
				enemy["attack_timer"] = 2.0 if str(enemy["type"]) == "SCOUT" else 2.7
				enemy["attack_telegraph"] = false
		enemies[i] = enemy

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[i]
		shot["x"] = float(shot["x"]) + float(shot["vx"]) * delta
		shot["y"] = float(shot["y"]) + float(shot["vy"]) * delta
		shot["life"] = float(shot["life"]) - delta
		if float(shot["life"]) <= 0.0 or float(shot["x"]) < camera_x - 100.0 or float(shot["x"]) > camera_x + 1400.0 or float(shot["y"]) < 100.0 or float(shot["y"]) > 650.0:
			projectiles.remove_at(i)
			continue
		if str(shot.get("owner", "ENEMY")) == "PLAYER":
			var hit_enemy := false
			for enemy_index in range(enemies.size() - 1, -1, -1):
				var enemy: Dictionary = enemies[enemy_index]
				if absf(float(shot["x"]) - float(enemy["x"])) < float(shot["radius"]) + 25.0 and absf(float(shot["y"]) - float(enemy["y"])) < float(shot["radius"]) + 35.0:
					enemy["hp"] = float(enemy["hp"]) - float(shot["damage"])
					if float(enemy["hp"]) <= 0.0:
						_complete_mission_objective_for_enemy(enemy)
						if bool(enemy.get("boss", false)):
							_record_boss_defeat(str(enemy.get("name", "BOSS")))
						elif not bool(enemy.get("objective_target", false)):
							notice = "HOSTILE PATROL DISABLED"
						enemies.remove_at(enemy_index)
					else:
						notice = "%s CONNECTED // %.0f DAMAGE" % [str(shot.get("move_name", "PROJECTILE")), float(shot["damage"])]
						enemies[enemy_index] = enemy
					hit_enemy = true
					break
			if hit_enemy:
				projectiles.remove_at(i)
			else:
				projectiles[i] = shot
			continue
		if player_counter_timer > 0.0 and absf(float(shot["x"]) - player.x) < float(shot["radius"]) + 40.0 and absf(float(shot["y"]) - player.y) < float(shot["radius"]) + 45.0:
			shot["owner"] = "PLAYER"
			shot["vx"] = -float(shot["vx"]) * 1.25
			shot["damage"] = float(shot["damage"]) * 1.5 * player_counter_multiplier
			player_counter_multiplier = 1.0
			shot["color"] = Color("#73e6de")
			player_counter_timer = 0.0
			projectiles[i] = shot
			continue
		if absf(float(shot["x"]) - player.x) < float(shot["radius"]) + 18.0 and absf(float(shot["y"]) - player.y) < float(shot["radius"]) + 24.0 and damage_cooldown <= 0.0:
			_take_damage(int(shot["damage"]))
			damage_cooldown = 0.55
			velocity.x = signf(float(shot["vx"])) * -180.0
			velocity.y = -180.0
			projectiles.remove_at(i)
			continue
		projectiles[i] = shot

func _update_player_traps(delta: float) -> void:
	for i in range(player_traps.size() - 1, -1, -1):
		var trap: Dictionary = player_traps[i]
		trap["life"] = float(trap["life"]) - delta
		var triggered := false
		for enemy_index in range(enemies.size() - 1, -1, -1):
			var enemy: Dictionary = enemies[enemy_index]
			if Vector2(float(trap["x"]), float(trap["y"])).distance_to(Vector2(float(enemy["x"]), float(enemy["y"]))) < float(trap["radius"]):
				enemy["hp"] = float(enemy["hp"]) - float(trap["damage"])
				if float(enemy["hp"]) <= 0.0:
					_complete_mission_objective_for_enemy(enemy)
					if bool(enemy.get("boss", false)):
						_record_boss_defeat(str(enemy.get("name", "BOSS")))
					elif not bool(enemy.get("objective_target", false)):
						notice = "HOSTILE PATROL DISABLED"
					enemies.remove_at(enemy_index)
				else:
					enemies[enemy_index] = enemy
					notice = "TRAP TRIGGERED // %.0f DAMAGE" % float(trap["damage"])
				triggered = true
				break
		if triggered or float(trap["life"]) <= 0.0:
			player_traps.remove_at(i)
		else:
			player_traps[i] = trap

func _apply_mission_stage_layout(mission_id: String, high_risk: bool) -> void:
	match mission_id:
		"kestrel_deadband_mapping":
			stage_layout_id = "kestrel_deadband_cartography"
			platforms = [Rect2(0, 520, 420, 50), Rect2(500, 455, 250, 35), Rect2(820, 380, 220, 35), Rect2(1120, 520, 320, 50), Rect2(1500, 430, 260, 35), Rect2(1830, 350, 230, 35), Rect2(2140, 520, 300, 50), Rect2(2500, 440, 250, 35), Rect2(2800, 520, 500, 50)]
			hazards = [Rect2(420, 520, 80, 50), Rect2(750, 520, 70, 50), Rect2(1040, 520, 80, 50), Rect2(1440, 520, 60, 50), Rect2(1760, 520, 70, 50), Rect2(2060, 520, 80, 50), Rect2(2440, 520, 60, 50), Rect2(2750, 520, 50, 50)]
			enemies = [{"x":330.0,"y":478.0,"hp":48.0,"dir":-1.0},{"x":620.0,"y":413.0,"hp":52.0,"dir":1.0},{"x":930.0,"y":338.0,"hp":58.0,"dir":-1.0},{"x":1270.0,"y":478.0,"hp":55.0,"dir":1.0},{"x":1620.0,"y":393.0,"hp":62.0,"dir":-1.0},{"x":1950.0,"y":313.0,"hp":66.0,"dir":1.0},{"x":2300.0,"y":478.0,"hp":68.0,"dir":-1.0},{"x":2920.0,"y":478.0,"hp":72.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1050, 465, 70, 55))
				hazards.append(Rect2(2070, 465, 70, 55))
		"kestrel_civic_relay_escort":
			stage_layout_id = "kestrel_civic_relay"
			platforms = [Rect2(0, 520, 520, 50), Rect2(600, 460, 260, 35), Rect2(940, 400, 260, 35), Rect2(1280, 520, 380, 50), Rect2(1740, 445, 260, 35), Rect2(2080, 380, 250, 35), Rect2(2400, 520, 900, 50)]
			hazards = [Rect2(520, 520, 80, 50), Rect2(860, 520, 80, 50), Rect2(1200, 520, 80, 50), Rect2(1660, 520, 80, 50), Rect2(2000, 520, 80, 50), Rect2(2330, 520, 70, 50)]
			enemies = [{"x":420.0,"y":478.0,"hp":50.0,"dir":1.0},{"x":730.0,"y":418.0,"hp":55.0,"dir":-1.0},{"x":1070.0,"y":358.0,"hp":58.0,"dir":1.0},{"x":1450.0,"y":478.0,"hp":60.0,"dir":-1.0},{"x":1850.0,"y":403.0,"hp":64.0,"dir":1.0},{"x":2200.0,"y":338.0,"hp":68.0,"dir":-1.0},{"x":2750.0,"y":478.0,"hp":72.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1660, 460, 70, 60))
				enemies.append({"x":2450.0,"y":478.0,"hp":78.0,"dir":-1.0})
		"vanta_drone_recovery":
			stage_layout_id = "vanta_drone_blackbox_recovery"
			platforms = [Rect2(0, 520, 480, 50), Rect2(560, 440, 220, 35), Rect2(850, 350, 220, 35), Rect2(1160, 480, 270, 40), Rect2(1510, 390, 230, 35), Rect2(1830, 320, 220, 35), Rect2(2150, 470, 280, 40), Rect2(2500, 520, 800, 50)]
			hazards = [Rect2(480, 520, 80, 50), Rect2(780, 520, 70, 50), Rect2(1070, 520, 90, 50), Rect2(1430, 520, 80, 50), Rect2(1740, 520, 90, 50), Rect2(2050, 520, 100, 50), Rect2(2430, 520, 70, 50)]
			enemies = [{"x":360.0,"y":478.0,"hp":52.0,"dir":-1.0},{"x":660.0,"y":398.0,"hp":56.0,"dir":1.0},{"x":950.0,"y":308.0,"hp":62.0,"dir":-1.0},{"x":1280.0,"y":438.0,"hp":60.0,"dir":1.0},{"x":1620.0,"y":348.0,"hp":66.0,"dir":-1.0},{"x":1940.0,"y":278.0,"hp":70.0,"dir":1.0},{"x":2280.0,"y":428.0,"hp":74.0,"dir":-1.0},{"x":2800.0,"y":478.0,"hp":78.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1070, 460, 80, 60))
				hazards.append(Rect2(2050, 460, 80, 60))
		"vanta_towline_breaker":
			stage_layout_id = "vanta_towline_breaker"
			platforms = [Rect2(0, 520, 380, 50), Rect2(460, 450, 210, 35), Rect2(750, 380, 190, 35), Rect2(1020, 520, 300, 50), Rect2(1400, 440, 210, 35), Rect2(1690, 365, 200, 35), Rect2(1980, 520, 300, 50), Rect2(2360, 445, 320, 35), Rect2(2660, 520, 640, 50)]
			hazards = [Rect2(380, 520, 80, 50), Rect2(670, 520, 80, 50), Rect2(940, 520, 80, 50), Rect2(1320, 520, 80, 50), Rect2(1610, 520, 80, 50), Rect2(1890, 520, 90, 50), Rect2(2280, 520, 80, 50), Rect2(2580, 520, 80, 50)]
			enemies = [{"x":300.0,"y":478.0,"hp":55.0,"dir":1.0},{"x":560.0,"y":408.0,"hp":58.0,"dir":-1.0},{"x":840.0,"y":338.0,"hp":62.0,"dir":1.0},{"x":1160.0,"y":478.0,"hp":65.0,"dir":-1.0},{"x":1500.0,"y":398.0,"hp":68.0,"dir":1.0},{"x":1790.0,"y":323.0,"hp":72.0,"dir":-1.0},{"x":2120.0,"y":478.0,"hp":75.0,"dir":1.0},{"x":2460.0,"y":403.0,"hp":80.0,"dir":-1.0},{"x":2900.0,"y":478.0,"hp":84.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1320, 465, 80, 55))
				hazards.append(Rect2(2280, 465, 80, 55))
		"ashfall_shift_evacuation":
			stage_layout_id = "ashfall_shift_evacuation"
			platforms = [Rect2(0, 520, 480, 50), Rect2(560, 460, 260, 35), Rect2(900, 380, 250, 35), Rect2(1230, 520, 360, 50), Rect2(1670, 440, 270, 35), Rect2(2020, 360, 250, 35), Rect2(2350, 520, 950, 50)]
			hazards = [Rect2(480, 520, 80, 50), Rect2(820, 520, 80, 50), Rect2(1150, 520, 80, 50), Rect2(1590, 520, 80, 50), Rect2(1940, 520, 80, 50), Rect2(2270, 520, 80, 50)]
			enemies = [{"x":360.0,"y":478.0,"hp":60.0,"dir":-1.0},{"x":680.0,"y":418.0,"hp":64.0,"dir":1.0},{"x":1010.0,"y":338.0,"hp":68.0,"dir":-1.0},{"x":1410.0,"y":478.0,"hp":72.0,"dir":1.0},{"x":1810.0,"y":398.0,"hp":76.0,"dir":-1.0},{"x":2150.0,"y":318.0,"hp":80.0,"dir":1.0},{"x":2740.0,"y":478.0,"hp":85.0,"dir":-1.0}]
			if high_risk:
				hazards.append(Rect2(1150, 470, 80, 50))
				enemies.append({"x":2450.0,"y":478.0,"hp":90.0,"dir":1.0})
		"ashfall_forge_audit":
			stage_layout_id = "ashfall_forge_material_audit"
			platforms = [Rect2(0, 520, 400, 50), Rect2(480, 445, 220, 35), Rect2(780, 360, 220, 35), Rect2(1080, 520, 320, 50), Rect2(1420, 430, 290, 35), Rect2(1790, 340, 230, 35), Rect2(2110, 520, 280, 50), Rect2(2470, 435, 230, 35), Rect2(2780, 520, 520, 50)]
			hazards = [Rect2(400, 520, 80, 50), Rect2(700, 520, 80, 50), Rect2(1000, 520, 80, 50), Rect2(1400, 520, 80, 50), Rect2(1710, 520, 80, 50), Rect2(2020, 520, 90, 50), Rect2(2390, 520, 80, 50), Rect2(2700, 520, 80, 50)]
			enemies = [{"x":320.0,"y":478.0,"hp":62.0,"dir":1.0},{"x":580.0,"y":403.0,"hp":66.0,"dir":-1.0},{"x":880.0,"y":318.0,"hp":72.0,"dir":1.0},{"x":1230.0,"y":478.0,"hp":75.0,"dir":-1.0},{"x":1600.0,"y":388.0,"hp":80.0,"dir":1.0},{"x":1900.0,"y":298.0,"hp":84.0,"dir":-1.0},{"x":2250.0,"y":478.0,"hp":88.0,"dir":1.0},{"x":2580.0,"y":393.0,"hp":92.0,"dir":-1.0},{"x":2920.0,"y":478.0,"hp":98.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1000, 465, 80, 55))
				hazards.append(Rect2(2390, 465, 80, 55))
		"kestrel_warden_hunt":
			stage_layout_id = "kestrel_warden_hunt"
			platforms = [Rect2(0, 520, 460, 50), Rect2(540, 450, 240, 35), Rect2(850, 360, 220, 35), Rect2(1150, 500, 320, 45), Rect2(1540, 420, 250, 35), Rect2(1860, 340, 230, 35), Rect2(2190, 480, 260, 40), Rect2(2520, 520, 780, 50)]
			hazards = [Rect2(460, 520, 80, 50), Rect2(780, 520, 70, 50), Rect2(1070, 520, 80, 50), Rect2(1470, 520, 70, 50), Rect2(1790, 520, 70, 50), Rect2(2090, 520, 100, 50), Rect2(2450, 520, 70, 50)]
			enemies = [{"x":350.0,"y":478.0,"hp":72.0,"dir":-1.0},{"x":650.0,"y":413.0,"hp":78.0,"dir":1.0},{"x":960.0,"y":318.0,"hp":82.0,"dir":-1.0},{"x":1300.0,"y":458.0,"hp":86.0,"dir":1.0},{"x":1660.0,"y":378.0,"hp":90.0,"dir":-1.0},{"x":1980.0,"y":298.0,"hp":96.0,"dir":1.0},{"x":2300.0,"y":438.0,"hp":100.0,"dir":-1.0}]
			if high_risk:
				hazards.append(Rect2(1070, 465, 80, 55))
				enemies.append({"x":2520.0,"y":478.0,"hp":115.0,"dir":1.0})
		"vanta_harvester_hunt":
			stage_layout_id = "vanta_harvester_hunt"
			platforms = [Rect2(0, 500, 420, 45), Rect2(500, 420, 240, 35), Rect2(820, 340, 220, 35), Rect2(1120, 470, 300, 40), Rect2(1490, 390, 240, 35), Rect2(1810, 310, 240, 35), Rect2(2140, 460, 280, 40), Rect2(2500, 520, 800, 50)]
			hazards = [Rect2(420, 500, 80, 45), Rect2(740, 500, 80, 45), Rect2(1040, 500, 80, 45), Rect2(1420, 500, 70, 45), Rect2(1730, 500, 80, 45), Rect2(2050, 500, 90, 45), Rect2(2420, 500, 80, 45)]
			enemies = [{"x":320.0,"y":458.0,"hp":78.0,"dir":1.0},{"x":620.0,"y":378.0,"hp":82.0,"dir":-1.0},{"x":930.0,"y":298.0,"hp":86.0,"dir":1.0},{"x":1280.0,"y":428.0,"hp":90.0,"dir":-1.0},{"x":1620.0,"y":348.0,"hp":94.0,"dir":1.0},{"x":1940.0,"y":268.0,"hp":100.0,"dir":-1.0},{"x":2250.0,"y":418.0,"hp":105.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1040, 455, 80, 55))
				enemies.append({"x":2450.0,"y":478.0,"hp":120.0,"dir":-1.0})
		"ashfall_colossus_hunt":
			stage_layout_id = "ashfall_colossus_hunt"
			platforms = [Rect2(0, 520, 400, 50), Rect2(480, 450, 220, 35), Rect2(780, 360, 220, 35), Rect2(1080, 500, 320, 50), Rect2(1420, 420, 280, 35), Rect2(1780, 340, 240, 35), Rect2(2100, 500, 300, 50), Rect2(2460, 420, 240, 35), Rect2(2760, 520, 540, 50)]
			hazards = [Rect2(400, 520, 80, 50), Rect2(700, 520, 80, 50), Rect2(1000, 520, 80, 50), Rect2(1400, 520, 80, 50), Rect2(1700, 520, 80, 50), Rect2(2020, 520, 80, 50), Rect2(2400, 520, 60, 50), Rect2(2700, 520, 60, 50)]
			enemies = [{"x":320.0,"y":478.0,"hp":84.0,"dir":-1.0},{"x":580.0,"y":413.0,"hp":90.0,"dir":1.0},{"x":880.0,"y":318.0,"hp":96.0,"dir":-1.0},{"x":1230.0,"y":458.0,"hp":100.0,"dir":1.0},{"x":1600.0,"y":378.0,"hp":105.0,"dir":-1.0},{"x":1900.0,"y":298.0,"hp":110.0,"dir":1.0},{"x":2250.0,"y":458.0,"hp":118.0,"dir":-1.0},{"x":2580.0,"y":398.0,"hp":122.0,"dir":1.0}]
			if high_risk:
				hazards.append(Rect2(1000, 465, 80, 55))
				hazards.append(Rect2(2400, 465, 80, 55))

func _add_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := Button.new()
	back.text = "← GOLIATH"
	back.position = Vector2(18, 15)
	back.size = Vector2(170, 46)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://hub.tscn"))
	layer.add_child(back)
	var joystick_hint := Label.new()
	joystick_hint.text = "PILOT JOYSTICK // UP TO JUMP"
	joystick_hint.position = Vector2(18, 585)
	joystick_hint.size = Vector2(260, 28)
	joystick_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_hint.add_theme_font_size_override("font_size", 12)
	joystick_hint.add_theme_color_override("font_color", Color("#9ec6d7"))
	layer.add_child(joystick_hint)
	var action_a := Button.new()
	action_a.text = "A"
	action_a.position = Vector2(1010, 610)
	action_a.size = Vector2(96, 76)
	action_a.add_theme_font_size_override("font_size", 24)
	action_a.button_down.connect(_begin_touch_action.bind(0))
	action_a.button_up.connect(_release_touch_action.bind(0))
	layer.add_child(action_a)
	var action_b := Button.new()
	action_b.text = "B"
	action_b.position = Vector2(1120, 610)
	action_b.size = Vector2(96, 76)
	action_b.add_theme_font_size_override("font_size", 24)
	action_b.button_down.connect(_begin_touch_action.bind(1))
	action_b.button_up.connect(_release_touch_action.bind(1))
	layer.add_child(action_b)

func _input(event: InputEvent) -> void:
	if finished or failed:
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < 285.0 and event.position.y > 430.0:
			touch_move_index = event.index
			touch_origin = event.position
			touch_axis = 0.0
			touch_vertical = 0.0
		elif not event.pressed and event.index == touch_move_index:
			touch_move_index = -1
			touch_axis = 0.0
			touch_vertical = 0.0
			touch_jump_latched = false
	elif event is InputEventScreenDrag and event.index == touch_move_index:
		var offset: Vector2 = event.position - touch_origin
		touch_axis = clampf(offset.x / 88.0, -1.0, 1.0)
		touch_vertical = clampf(offset.y / 88.0, -1.0, 1.0)
		if touch_vertical < -0.55 and not touch_jump_latched:
			jump_requested = true
			touch_jump_latched = true
		elif touch_vertical > -0.25:
			touch_jump_latched = false

func _begin_touch_action(slot: int) -> void:
	touch_attack_button = slot
	touch_attack_latched = false
	touch_action_hold_time = 0.0
	touch_action_context_triggered = false
	touch_grab = false
	touch_guarding = false

func _release_touch_action(slot: int) -> void:
	if touch_attack_button >= 0 and not touch_action_context_triggered:
		var move_slot := touch_attack_button * 4
		if not player_grounded and touch_attack_button == 0:
			move_slot = 10
			if touch_axis > 0.35: move_slot = 11
			elif touch_axis < -0.35: move_slot = 12
			elif touch_vertical < -0.35: move_slot = 13
			elif touch_vertical > 0.35: move_slot = 14
		elif player_grounded and touch_vertical > 0.35:
			move_slot = 8 if touch_attack_button == 0 else 9
		elif touch_vertical < -0.35:
			move_slot += 2
		elif absf(touch_axis) > 0.35:
			move_slot += 1
		_strike(move_slot)
	touch_attack_button = -1
	touch_attack_latched = false
	touch_action_hold_time = 0.0
	touch_action_context_triggered = false
	touch_grab = false
	touch_guarding = false

func _update_touch_action_context(delta: float) -> void:
	if touch_attack_button < 0 or touch_action_context_triggered:
		return
	touch_action_hold_time += delta
	if touch_action_hold_time < TOUCH_CONTEXT_HOLD_SECONDS:
		return
	touch_action_context_triggered = true
	if touch_attack_button == 0:
		touch_grab = true
		_campaign_grab_throw()
	else:
		touch_guarding = true
		if absf(touch_axis) > 0.25:
			_campaign_dodge()

func _campaign_grab_throw() -> void:
	var throw_slot := 15
	if touch_vertical < -0.35:
		throw_slot = 16
	elif touch_vertical > 0.35:
		throw_slot = 17
	elif absf(touch_axis) > 0.35:
		throw_slot = 18
	var moves := GameState.get_full_mech_moves()
	if throw_slot >= moves.size():
		return
	var throw_move := GameState.move_data(str(moves[throw_slot]))
	var nearest_index := -1
	var nearest_distance := INF
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		var distance := Vector2(float(enemy.get("x", 0.0)) - player.x, float(enemy.get("y", player.y))).length()
		if distance < 78.0 and distance < nearest_distance:
			nearest_index = i
			nearest_distance = distance
	if nearest_index < 0:
		notice = "GRAB MISSED // NO HOSTILE IN REACH"
		return
	var target: Dictionary = enemies[nearest_index]
	var throw_damage := float(throw_move.get("damage", 10.0)) * float(GameState.mech.get("arm_power", 1.0))
	target["hp"] = float(target.get("hp", 0.0)) - throw_damage
	var force := float(throw_move.get("knockback", 300.0))
	if throw_slot == 16:
		target["y"] = maxf(150.0, float(target.get("y", player.y)) - 85.0)
		target["x"] = player.x + facing * 42.0
	elif throw_slot == 17:
		target["y"] = minf(500.0, float(target.get("y", player.y)) + 35.0)
		target["x"] = player.x + facing * 70.0
	else:
		target["x"] = clampf(player.x + facing * force * 0.32, 60.0, STAGE_LENGTH - 60.0)
	if float(target["hp"]) <= 0.0:
		if bool(target.get("boss", false)):
			_record_boss_defeat(str(target.get("name", "BOSS")))
		else:
			notice = "HOSTILE DISABLED // THROW CONNECTED"
		enemies.remove_at(nearest_index)
	else:
		enemies[nearest_index] = target
		notice = "GRAB / THROW CONNECTED // %s" % str(moves[throw_slot]).to_upper()

func _campaign_dodge() -> void:
	if damage_cooldown > 0.0:
		return
	player.x = clampf(player.x + touch_axis * 118.0, 50.0, STAGE_LENGTH - 50.0)
	damage_cooldown = 0.24
	notice = "EVASIVE DASH // ATTACK AVOIDED"

func _physics_process(delta: float) -> void:
	_update_touch_action_context(delta)
	if finished or failed:
		if Input.is_key_pressed(KEY_ENTER):
			get_tree().change_scene_to_file("res://hub.tscn")
		return
	mission_time += delta
	strike_cooldown_timer = maxf(0.0, strike_cooldown_timer - delta)
	strike_flash_timer = maxf(0.0, strike_flash_timer - delta)
	if pending_strike:
		pending_strike_timer -= delta
		if pending_strike_timer <= 0.0:
			pending_strike = false
			_resolve_campaign_strike(pending_move_name, pending_pogo)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	player_counter_timer = maxf(0.0, player_counter_timer - delta)
	var axis := touch_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): axis = -1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): axis = 1.0
	if touch_vertical < -0.55 and not touch_jump_latched:
		jump_requested = true
		touch_jump_latched = true
	elif touch_vertical > -0.25:
		touch_jump_latched = false
	if axis != 0.0:
		facing = signf(axis)
	velocity.x = move_toward(velocity.x, axis * RUN_SPEED * float(GameState.mech.get("speed", 1.0)), 1800.0 * delta)
	velocity.y += GRAVITY * delta
	var old_y := player.y
	player += velocity * delta
	var grounded := false
	for platform in platforms:
		if player.x + 15 > platform.position.x and player.x - 15 < platform.end.x and old_y + 20 <= platform.position.y and player.y + 20 >= platform.position.y and velocity.y >= 0:
			player.y = platform.position.y - 20
			velocity.y = 0
			grounded = true
	var jump_key_down := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W)
	var jump_pressed := jump_requested or (jump_key_down and not jump_key_latched)
	jump_key_latched = jump_key_down
	if grounded:
		air_jumps_remaining = 1
	if jump_pressed:
		if grounded:
			velocity.y = JUMP_SPEED * float(GameState.mech.get("jump", 1.0))
			air_jumps_remaining = 1
		elif air_jumps_remaining > 0:
			velocity.y = JUMP_SPEED * 0.86 * float(GameState.mech.get("jump", 1.0))
			air_jumps_remaining = 0
	jump_requested = false
	player_grounded = grounded
	if Input.is_key_pressed(KEY_F) and strike_cooldown_timer <= 0.0:
		var key_slot := 0
		if not grounded:
			key_slot = 10
			if Input.is_key_pressed(KEY_D): key_slot = 11
			elif Input.is_key_pressed(KEY_A): key_slot = 12
			elif Input.is_key_pressed(KEY_W): key_slot = 13
			elif Input.is_key_pressed(KEY_S): key_slot = 14
		elif Input.is_key_pressed(KEY_S): key_slot = 8
		elif Input.is_key_pressed(KEY_W): key_slot = 2
		elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_A): key_slot = 1
		_strike(key_slot)
	elif Input.is_key_pressed(KEY_H) and strike_cooldown_timer <= 0.0:
		var key_slot := 4
		if grounded and Input.is_key_pressed(KEY_S): key_slot = 9
		elif Input.is_key_pressed(KEY_W): key_slot = 6
		elif Input.is_key_pressed(KEY_S): key_slot = 7
		elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_A): key_slot = 5
		_strike(key_slot)
	_update_enemies(delta)
	_update_projectiles(delta)
	_update_player_traps(delta)
	_update_dynamic_hazards(delta)
	for hazard in hazards:
		if hazard.has_point(player) and damage_cooldown <= 0.0:
			_take_damage(25)
			damage_cooldown = 0.8
			player.x = maxf(100.0, player.x - 150.0)
			velocity.y = -240.0
	for enemy in enemies:
		if absf(float(enemy["x"]) - player.x) < 35 and absf(float(enemy["y"]) - player.y) < 48 and damage_cooldown <= 0.0:
			_take_damage(int(enemy.get("damage", 10)))
			damage_cooldown = 0.8
	camera_x = clampf(player.x - 400.0, 0.0, STAGE_LENGTH - 1280.0)
	if player.x >= STAGE_LENGTH - 110.0:
		if mission_mode and (_mission_objectives_remaining() > 0 or (mission_boss_required and _boss_is_alive())):
			player.x = STAGE_LENGTH - 180.0
			velocity.x = 0.0
			if _mission_objectives_remaining() > 0:
				notice = "EXTRACTION LOCKED // %d OBJECTIVES REMAIN" % _mission_objectives_remaining()
			else:
				notice = "EXTRACTION LOCKED // DEFEAT THE CONTRACT BOSS"
		elif not mission_mode and _boss_is_alive():
			player.x = STAGE_LENGTH - 180.0
			velocity.x = 0.0
			if not boss_notice_shown:
				notice = "FINAL GATE SEALED // DEFEAT THE LOCATION BOSS"
				boss_notice_shown = true
		else:
			finished = true
			if mission_mode:
				GameState.complete_mission(GameState.active_mission, operation_reward)
			elif GameState.current_location == "Null Meridian":
				GameState.complete_final_campaign_stage(GameState.final_campaign_stage, operation_reward)
			else:
				GameState.complete_stage(GameState.current_location.to_lower().replace(" ", "_") + "_operation_01", operation_reward)
			var completion_notice := "%s COMPLETE // +%d CREDITS" % [operation_name, operation_reward]
			if not mission_mode and GameState.current_location != "Null Meridian":
				for node in GameState.jockey_skill_node_data():
					if str(node["location"]) == GameState.current_location and GameState.jockey_skill_node_unlocked(str(node["id"])):
						completion_notice += " // SKILL UNLOCKED: " + str(node["name"]).to_upper()
						break
			notice = completion_notice

func _mission_objectives_remaining() -> int:
	var remaining := 0
	for objective in mission_objectives:
		if not bool(objective["done"]):
			remaining += 1
	return remaining

func _complete_mission_objective_for_enemy(enemy: Dictionary) -> void:
	if not bool(enemy.get("objective_target", false)):
		return
	var objective_index := int(enemy.get("objective_index", -1))
	if objective_index < 0 or objective_index >= mission_objectives.size():
		return
	var objective: Dictionary = mission_objectives[objective_index]
	if bool(objective.get("done", false)):
		return
	objective["done"] = true
	mission_objectives[objective_index] = objective
	notice = "%s DEFEATED // %d OBJECTIVES REMAIN" % [str(enemy.get("name", "TARGET")), _mission_objectives_remaining()]
	queue_redraw()


func _interact_objective() -> void:
	if not mission_mode:
		notice = "NO ACTIVE MISSION OBJECTIVE"
		return
	for i in range(mission_objectives.size()):
		var objective: Dictionary = mission_objectives[i]
		if bool(objective.get("done", false)) or absf(float(objective.get("x", -10000.0)) - player.x) >= 105.0 or absf(470.0 - player.y) >= 110.0:
			continue
		var objective_kind := str(objective.get("kind", "interact"))
		if objective_kind == "defeat":
			notice = "OBJECTIVE TARGET ACTIVE // DEFEAT %s" % str(objective.get("target", "HOSTILE"))
			return
		if objective_kind == "sabotage":
			var progress := int(objective.get("progress", 0)) + 1
			objective["progress"] = progress
			if progress < 3:
				mission_objectives[i] = objective
				notice = "SABOTAGE IN PROGRESS // %d/3" % progress
				queue_redraw()
				return
			objective["done"] = true
			mission_objectives[i] = objective
			notice = "%s DISABLED // %d OBJECTIVES REMAIN" % [str(objective.get("name", "SYSTEM")), _mission_objectives_remaining()]
			queue_redraw()
			return
		if objective_kind == "collect":
			objective["done"] = true
			mission_objectives[i] = objective
			notice = "%s RECOVERED // %d OBJECTIVES REMAIN" % [str(objective.get("name", "DATA")), _mission_objectives_remaining()]
			queue_redraw()
			return
		objective["done"] = true
		mission_objectives[i] = objective
		notice = "%s SECURED // %d OBJECTIVES REMAIN" % [str(objective.get("name", "OBJECTIVE")), _mission_objectives_remaining()]
		queue_redraw()
		return
	notice = "MOVE CLOSER TO AN ACTIVE OBJECTIVE"

func _strike(move_slot: int = 0) -> void:
	if mission_mode:
		for objective in mission_objectives:
			if not bool(objective.get("done", false)) and absf(float(objective.get("x", -10000.0)) - player.x) < 105.0 and absf(470.0 - player.y) < 110.0:
				_interact_objective()
				return
	if strike_cooldown_timer > 0.0 or pending_strike:
		return
	var moves := GameState.get_full_mech_moves()
	var pogo_moves := GameState.get_mech_pogo_moves()
	pending_move_slot = clampi(move_slot, 0, moves.size() - 1)
	pending_move_name = str(moves[pending_move_slot])
	pending_pogo = pending_move_slot < pogo_moves.size() and bool(pogo_moves[pending_move_slot]) and GameState.move_is_pogo_eligible(pending_move_name)
	var move := GameState.move_data(pending_move_name)
	strike_cooldown_timer = float(move["cooldown"])
	pending_strike_duration = (float(move.get("startup_frames", 1)) + (10.0 if pending_pogo else 0.0)) / 60.0
	pending_strike_timer = pending_strike_duration
	pending_strike = true
	notice = "%s // %s" % [pending_move_name.to_upper(), "POGO ANTICIPATION" if pending_pogo else "STARTUP"]

func _campaign_move_hitbox(move: Dictionary) -> Dictionary:
	return CombatHitbox.profile(move, GameState.mech)

func _resolve_campaign_strike(move_name: String, pogo: bool) -> void:
	var move := GameState.move_data(move_name)
	var damage := float(move["damage"]) * float(GameState.mech.get("arm_power", 1.0)) * (1.5 if pogo else 1.0)
	var kind := str(move.get("kind", "MELEE"))
	strike_flash_timer = maxf(1.0 / 60.0, float(move.get("active_frames", 4)) / 60.0)
	var elements := GameState.get_mech_move_elements()
	strike_flash_color = GameState.move_element_color(str(elements[pending_move_slot])) if pending_move_slot < elements.size() else GameState.move_element_color("Neutral")
	var hitbox_profile := _campaign_move_hitbox(move)
	strike_flash_reach = float(hitbox_profile.get("reach", float(move["reach"])))
	strike_flash_width = float(hitbox_profile.get("width", float(move["reach"]) * 1.2))
	strike_flash_height = float(hitbox_profile.get("height", 72.0))
	strike_flash_offset = hitbox_profile.get("offset", Vector2(float(move["reach"]) * 0.55, -8.0))
	strike_flash_pogo = pogo
	if kind == "PROJECTILE" or kind == "BARRAGE":
		var speed := float(move.get("projectile_speed", 480.0))
		var radius := float(move.get("projectile_radius", 10.0))
		var spreads: Array = [-1.0, 0.0, 1.0] if kind == "BARRAGE" else [0.0]
		for spread in spreads:
			projectiles.append({"owner":"PLAYER","x":player.x + player_facing * 38.0,"y":player.y - 18.0 + spread * 14.0,"vx":player_facing * speed,"vy":spread * 120.0,"radius":radius,"damage":damage,"life":3.0,"color":strike_flash_color,"move_name":move_name})
		notice = "%s // PROJECTILE RELEASED" % move_name.to_upper()
		return
	if kind == "COUNTER":
		player_counter_timer = 0.42
		player_counter_multiplier = 1.5 if pogo else 1.0
		notice = "%s // COUNTER WINDOW ACTIVE" % move_name.to_upper()
		return
	if kind == "TRAP":
		player_traps.append({"x":player.x + player_facing * float(hitbox_profile.get("reach", move["reach"])) * 0.7,"y":player.y,"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8)),"damage":damage})
		notice = "%s // FIELD DEPLOYED" % move_name.to_upper()
		return
	if kind == "DASH":
		var movement: Vector2 = move.get("movement", Vector2(90.0, 0.0))
		player.x = clampf(player.x + player_facing * movement.x * float(hitbox_profile.get("reach_scale", 1.0)), 80.0, STAGE_LENGTH - 80.0)
		velocity.x = player_facing * 620.0
	if kind == "PULL":
		var pulled := false
		for i in range(enemies.size() - 1, -1, -1):
			var enemy: Dictionary = enemies[i]
			var delta_to_enemy := Vector2(float(enemy["x"]) - player.x, float(enemy["y"]) - player.y)
			if delta_to_enemy.length() < float(hitbox_profile.get("reach", move["reach"])) + 35.0 and absf(delta_to_enemy.y) < 110.0:
				enemy["hp"] = float(enemy["hp"]) - damage
				enemy["x"] = move_toward(float(enemy["x"]), player.x + player_facing * 45.0, 100.0)
				if float(enemy["hp"]) <= 0.0:
					if bool(enemy.get("boss", false)):
						boss_defeated = true
						notice = "%s DEFEATED // FINAL GATE OPEN" % str(enemy.get("name", "BOSS"))
					else:
						notice = "HOSTILE PATROL DISABLED"
					enemies.remove_at(i)
				else:
					enemies[i] = enemy
					notice = "%s // TARGET PULLED" % move_name.to_upper()
				pulled = true
		if pulled:
			return
	var hitbox_center := player + Vector2(float(facing) * strike_flash_offset.x, strike_flash_offset.y)
	for i in range(enemies.size() - 1, -1, -1):
		if absf(float(enemies[i]["x"]) - hitbox_center.x) <= strike_flash_width * 0.5 and absf(float(enemies[i]["y"]) - hitbox_center.y) <= strike_flash_height * 0.5:
			enemies[i]["hp"] = float(enemies[i]["hp"]) - damage
			if float(enemies[i]["hp"]) <= 0.0:
				if bool(enemies[i].get("boss", false)):
					_record_boss_defeat(str(enemies[i].get("name", "BOSS")))
				else:
					notice = "HOSTILE PATROL DISABLED"
				enemies.remove_at(i)
			else:
				notice = "%s CONNECTED // %.0f DAMAGE" % [move_name.to_upper(), damage]
			return
	notice = "STRIKE MISSED // %s" % move_name.to_upper()

func _record_boss_defeat(boss_name: String) -> void:
	boss_defeated = true
	notice = "%s DEFEATED // FINAL GATE OPEN" % boss_name
	GameState.record_morrow_event("Boss defeated: " + boss_name, 2)

func _boss_is_alive() -> bool:
	for enemy in enemies:
		if bool(enemy.get("boss", false)):
			return true
	return false

func _take_damage(amount: int) -> void:
	var guard_factor := 0.35 if touch_guarding else 1.0
	var adjusted_damage := maxi(1, roundi(float(amount) * GameState.jockey_damage_multiplier() * guard_factor))
	health -= adjusted_damage
	GameState.set_pilot_integrity(health)
	if health <= 0:
		health = 0
		GameState.set_pilot_integrity(health)
		failed = true
		notice = "MISSION FAILED // Return to Goliath and redeploy"

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#0c1829"))
	for x in range(0, 1280, 70):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.2, 0.38, 0.5, 0.16), 1)
	draw_rect(Rect2(0, 0, 1280, 115), Color("#142c43"))
	draw_string(ThemeDB.fallback_font, Vector2(220, 43), str(GameState.current_location.to_upper()) + "  /  " + operation_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#e9f5ff"))
	draw_string(ThemeDB.fallback_font, Vector2(220, 75), operation_brief, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9dbbd5"))
	for p in platforms:
		var r := Rect2(p.position.x - camera_x, p.position.y, p.size.x, p.size.y)
		draw_rect(r, Color("#36536a"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 7)), stage_accent)
	for h in hazards:
		var r := Rect2(h.position.x - camera_x, h.position.y, h.size.x, h.size.y)
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, r.size.y), r.position + Vector2(r.size.x * 0.5, 0), r.position + Vector2(r.size.x, r.size.y)]), Color("#ff657a"))
	for hazard in dynamic_hazards:
		var hazard_x := float(hazard.get("x", 0.0)) - camera_x
		var hazard_kind := str(hazard.get("kind", "FIELD"))
		var hazard_phase := str(hazard.get("phase", "COOLDOWN"))
		if hazard_phase == "WARNING":
			draw_rect(Rect2(hazard_x - 50.0, 430.0, 100.0, 90.0), Color("#ffc66d", 0.22))
			draw_rect(Rect2(hazard_x - 50.0, 430.0, 100.0, 90.0), Color("#ffc66d"), false, 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(hazard_x - 55.0, 420.0), "HAZARD // MOVE", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 10, Color("#ffe3a0"))
		elif hazard_phase == "ACTIVE":
			var active_color := Color("#6bd9ff") if hazard_kind == "ARC" else (Color("#b58cff") if hazard_kind == "MAGNETIC" else Color("#ff805f"))
			draw_rect(Rect2(hazard_x - 48.0, 430.0, 96.0, 90.0), Color(active_color.r, active_color.g, active_color.b, 0.25))
			draw_rect(Rect2(hazard_x - 48.0, 430.0, 96.0, 90.0), active_color, false, 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(hazard_x - 38.0, 420.0), hazard_kind, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, active_color)
	for objective in mission_objectives:
		var objective_pos := Vector2(float(objective["x"]) - camera_x, 455.0)
		var objective_color := Color("#65e6a4") if bool(objective["done"]) else Color("#f4cb70")
		draw_circle(objective_pos, 20.0, objective_color.darkened(0.25))
		draw_circle(objective_pos, 12.0, objective_color)
		var objective_label := str(objective.get("name", "OBJECTIVE"))
		if str(objective.get("kind", "")) == "sabotage" and not bool(objective.get("done", false)):
			objective_label += " // %d/3" % int(objective.get("progress", 0))
		draw_string(ThemeDB.fallback_font, objective_pos + Vector2(-48, -30), objective_label, HORIZONTAL_ALIGNMENT_LEFT, 160, 11, Color.WHITE)
	for shot in projectiles:
		var shot_pos := Vector2(float(shot["x"]) - camera_x, float(shot["y"]))
		draw_circle(shot_pos, float(shot["radius"]), shot["color"])
		draw_arc(shot_pos, float(shot["radius"]) + 4.0, 0.0, TAU, 16, Color(shot["color"]), 2.0)
	for trap in player_traps:
		var trap_pos := Vector2(float(trap["x"]) - camera_x, float(trap["y"]))
		draw_arc(trap_pos, float(trap["radius"]), 0.0, TAU, 28, Color("#75e6df"), 3.0)
		draw_circle(trap_pos, 6.0, Color("#75e6df"))
	for enemy in enemies:
		var p := Vector2(float(enemy["x"]) - camera_x, float(enemy["y"]))
		var is_boss := bool(enemy.get("boss", false))
		var boss_size := Vector2(76, 82) if is_boss else Vector2(36, 48)
		var boss_phase_for_visual := int(enemy.get("boss_phase", 1))
		var boss_color := Color("#c58cff") if is_boss and boss_phase_for_visual >= 3 else (Color("#ffb45e") if is_boss else (Color("#65c7ed") if str(enemy.get("type", "")) == "SCOUT" else (Color("#d6a85c") if str(enemy.get("type", "")) == "SENTINEL" else Color("#e97878"))))
		draw_rect(Rect2(p - Vector2(boss_size.x * 0.5, boss_size.y * 0.65), boss_size), boss_color.darkened(0.25))
		draw_rect(Rect2(p - Vector2(boss_size.x * 0.5 - 6, boss_size.y * 0.65 - 6), boss_size - Vector2(12, 12)), boss_color)
		if not is_boss:
			draw_string(ThemeDB.fallback_font, p + Vector2(-34, -34), str(enemy.get("type", "SCOUT")), HORIZONTAL_ALIGNMENT_LEFT, 70, 10, Color("#d7e9f8"))
		if is_boss:
			var boss_label := str(enemy.get("name", "BOSS"))
			if boss_phase_for_visual >= 3:
				boss_label += " // PHASE III"
			elif boss_phase_for_visual >= 2:
				boss_label += " // PHASE II"
			draw_string(ThemeDB.fallback_font, p + Vector2(-110, -62), boss_label, HORIZONTAL_ALIGNMENT_LEFT, 220, 14, Color("#ffe7a5"))
			draw_rect(Rect2(p.x - 45, p.y - 72, 90, 6), Color("#39252b"))
			draw_rect(Rect2(p.x - 45, p.y - 72, 90.0 * clampf(float(enemy["hp"]) / float(enemy.get("max_hp", 190.0)), 0.0, 1.0), 6), Color("#ff9c6e"))
		if bool(enemy.get("attack_telegraph", false)):
			var warning_color := (Color("#c58cff") if boss_phase_for_visual >= 3 else Color("#ffcf72")) if is_boss else Color("#f17b7b")
			draw_arc(p + Vector2(0, -34), 48.0 if is_boss else 28.0, -PI * 0.9, PI * 0.9, 22, warning_color, 4.0)
			draw_string(ThemeDB.fallback_font, p + Vector2(-58, -88), "ATTACK INCOMING", HORIZONTAL_ALIGNMENT_LEFT, 120, 10, warning_color)
	var pp := Vector2(player.x - camera_x, player.y)
	draw_rect(Rect2(pp - Vector2(15, 20), Vector2(30, 40)), Color("#36d9d1"))
	draw_circle(pp + Vector2(0, -27), 13, Color("#e9f4ff"))
	if pending_strike:
		var startup_progress := 1.0 - clampf(pending_strike_timer / maxf(0.01, pending_strike_duration), 0.0, 1.0)
		var startup_center := pp + Vector2(facing * strike_flash_reach * 0.45, -8)
		draw_arc(startup_center, 18.0 + startup_progress * 12.0, -1.2, 1.2, 20, Color(strike_flash_color, 0.35 + startup_progress * 0.45), 3.0)
		draw_arc(startup_center, 34.0 + startup_progress * 18.0, -1.1, 1.1, 20, Color(strike_flash_color, 0.18 + startup_progress * 0.28), 2.0)
	elif strike_flash_timer > 0.0:
		var active_center := pp + Vector2(facing * strike_flash_offset.x, strike_flash_offset.y)
		draw_rect(Rect2(active_center - Vector2(strike_flash_width * 0.5, strike_flash_height * 0.5), Vector2(strike_flash_width, strike_flash_height)), Color(strike_flash_color, 0.12), true)
		draw_rect(Rect2(active_center - Vector2(strike_flash_width * 0.5, strike_flash_height * 0.5), Vector2(strike_flash_width, strike_flash_height)), strike_flash_color, false, 2.0)
	if investigation_intel_active:
		draw_string(ThemeDB.fallback_font, Vector2(980, 138), "REGIONAL PATROL INTEL // ACTIVE", HORIZONTAL_ALIGNMENT_LEFT, 280, 12, Color("#75e6df"))
	draw_rect(Rect2(20, 125, 220, 13), Color("#263b4f"))
	draw_rect(Rect2(20, 125, 220.0 * float(health) / 100.0, 13), Color("#67e5a3"))
	draw_string(ThemeDB.fallback_font, Vector2(20, 115), "PILOT INTEGRITY  %d/100" % health, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	draw_rect(Rect2(330, 620, 500, 70), Color(0.02, 0.05, 0.1, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(350, 650), notice, HORIZONTAL_ALIGNMENT_LEFT, 460, 15, Color("#fff0b8"))
	draw_string(ThemeDB.fallback_font, Vector2(350, 676), "Move • jump • strike • use ACTION at mission objectives or reach the beacon", HORIZONTAL_ALIGNMENT_LEFT, 460, 13, Color("#a9c5df"))
	if finished or failed:
		draw_rect(Rect2(360, 240, 560, 150), Color(0.02, 0.05, 0.1, 0.95))
		draw_string(ThemeDB.fallback_font, Vector2(430, 305), "OPERATION COMPLETE" if finished else "OPERATION FAILED", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ffe0a1"))
		draw_string(ThemeDB.fallback_font, Vector2(430, 350), "Press Enter or return to the Goliath", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
