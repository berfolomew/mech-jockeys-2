extends Node
## Shared progression and loadout state for every Mech Jockeys mode.

const SAVE_PATH := "user://mech_jockeys_profile.cfg"
var credits: int = 250
var current_location: String = "Kestrel Reach"
var campaign_stage: int = 0
var completed_stages: Array[String] = []
var mech := {
	"name": "Warden",
	"frame": "SCOUT",
	"head": "VISOR",
	"arms": "MK-1",
	"primary": "#23d8cf",
	"accent": "#f3c956",
	"speed": 1.0,
	"weight": 1.0,
	"jump": 1.0,
	"moves": ["Driving Palm", "Reverse Heel", "Ground Pulse", "Charged Nova"]
}
var goliath := {
	"modules": ["Command Spine", "Fabrication Bay", "Sensor Mast"],
	"installed": ["Deployment Console", "Repair Gantry", "Recon Array"],
	"rooms_unlocked": 3,
	"vision": 1,
	"fabrication": 1,
	"resource_intake": 1
}
var mission_count: int = 0
var pilot_integrity: int = 100
var goliath_integrity: int = 100
var breach_active: bool = false
var breach_wave: int = 1

func _ready() -> void:
	load_profile()

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "credits", credits)
	cfg.set_value("profile", "current_location", current_location)
	cfg.set_value("profile", "campaign_stage", campaign_stage)
	cfg.set_value("profile", "completed_stages", completed_stages)
	cfg.set_value("profile", "mech", mech)
	cfg.set_value("profile", "goliath", goliath)
	cfg.set_value("profile", "mission_count", mission_count)
	cfg.set_value("profile", "pilot_integrity", pilot_integrity)
	cfg.set_value("profile", "goliath_integrity", goliath_integrity)
	cfg.set_value("profile", "breach_active", breach_active)
	cfg.set_value("profile", "breach_wave", breach_wave)
	cfg.save(SAVE_PATH)

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	credits = int(cfg.get_value("profile", "credits", credits))
	current_location = str(cfg.get_value("profile", "current_location", current_location))
	campaign_stage = int(cfg.get_value("profile", "campaign_stage", campaign_stage))
	completed_stages = cfg.get_value("profile", "completed_stages", completed_stages)
	mech = cfg.get_value("profile", "mech", mech)
	goliath = cfg.get_value("profile", "goliath", goliath)
	mission_count = int(cfg.get_value("profile", "mission_count", mission_count))
	pilot_integrity = clampi(int(cfg.get_value("profile", "pilot_integrity", pilot_integrity)), 0, 100)
	goliath_integrity = clampi(int(cfg.get_value("profile", "goliath_integrity", goliath_integrity)), 0, 100)
	breach_active = bool(cfg.get_value("profile", "breach_active", breach_active))
	breach_wave = clampi(int(cfg.get_value("profile", "breach_wave", breach_wave)), 1, 3)
	for stat in ["vision", "fabrication", "resource_intake"]:
		if not goliath.has(stat):
			goliath[stat] = 1

func set_mech_loadout(loadout: Dictionary) -> void:
	mech = loadout.duplicate(true)
	save_profile()

func complete_stage(stage_id: String, reward: int) -> void:
	if not completed_stages.has(stage_id):
		completed_stages.append(stage_id)
		credits += reward
		campaign_stage = mini(campaign_stage + 1, 3)
		save_profile()

func begin_goliath_breach() -> void:
	if not breach_active:
		breach_active = true
		breach_wave = 1
		goliath_integrity = maxi(goliath_integrity, 45)
		save_profile()

func damage_goliath_core(amount: int) -> void:
	goliath_integrity = maxi(0, goliath_integrity - amount)
	save_profile()

func repair_goliath_hull() -> int:
	var missing := 100 - goliath_integrity
	var restored := mini(missing, int(credits / 2))
	if restored <= 0:
		return 0
	credits -= restored * 2
	goliath_integrity += restored
	save_profile()
	return restored

func resolve_goliath_breach() -> void:
	breach_active = false
	breach_wave = 1
	goliath_integrity = maxi(goliath_integrity, 60)
	save_profile()

func set_pilot_integrity(value: int) -> void:
	pilot_integrity = clampi(value, 0, 100)
	save_profile()

func repair_pilot_mech() -> int:
	var missing := 100 - pilot_integrity
	if missing <= 0 or credits <= 0:
		return 0
	var restored := mini(missing, credits * 2)
	var cost := int(ceil(float(restored) / 2.0))
	credits -= cost
	pilot_integrity += restored
	save_profile()
	return restored

func goliath_level(stat: String) -> int:
	return clampi(int(goliath.get(stat, 1)), 1, 5)

func upgrade_goliath_stat(stat: String, cost: int) -> bool:
	if not ["vision", "fabrication", "resource_intake"].has(stat):
		return false
	if credits < cost or goliath_level(stat) >= 5:
		return false
	credits -= cost
	goliath[stat] = goliath_level(stat) + 1
	save_profile()
	return true

func award_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	save_profile()

func goliath_placement(installation: String, fallback_x: float) -> float:
	var placements: Dictionary = goliath.get("placements", {})
	return float(placements.get(installation, fallback_x))

func set_goliath_placement(installation: String, x_position: float) -> void:
	var allowed := ["FABRICATION BAY", "REPAIR GANTRY", "RECON ARRAY", "SECURITY CONSOLE", "RESOURCE RECLAIMER", "DEPLOYMENT CONSOLE", "COCKPIT", "CONSTRUCTION BAY", "SHIELD PROJECTOR", "COMMAND UPLINK", "SALVAGE PROCESSOR"]
	if not allowed.has(installation):
		return
	var placements: Dictionary = goliath.get("placements", {})
	placements[installation] = x_position
	goliath["placements"] = placements
	save_profile()

func goliath_installation_capacity() -> int:
	return mini(10, 3 + (goliath.get("modules", []) as Array).size())

func has_goliath_installation(installation: String) -> bool:
	return goliath.get("installed", []).has(installation)

func install_goliath_module(module_name: String, cost: int) -> bool:
	if module_name != "Auxiliary Deck" or goliath.get("modules", []).has(module_name):
		return false
	if credits < cost or goliath_installation_capacity() >= 10:
		return false
	var modules: Array = goliath.get("modules", [])
	modules.append(module_name)
	goliath["modules"] = modules
	credits -= cost
	save_profile()
	return true

func dismantle_goliath_installation(installation: String) -> bool:
	var protected := ["Deployment Console", "Repair Gantry", "Recon Array"]
	var installed: Array = goliath.get("installed", [])
	if protected.has(installation) or not installed.has(installation):
		return false
	var refunds := {"Shield Projector":90, "Command Uplink":110, "Salvage Processor":100}
	installed.erase(installation)
	goliath["installed"] = installed
	credits += int(refunds.get(installation, 0))
	save_profile()
	return true

func build_goliath_installation(installation: String, cost: int) -> bool:
	if not ["Shield Projector", "Command Uplink", "Salvage Processor"].has(installation):
		return false
	var installed: Array = goliath.get("installed", [])
	if installed.has(installation) or installed.size() >= goliath_installation_capacity() or credits < cost:
		return false
	installed.append(installation)
	goliath["installed"] = installed
	credits -= cost
	save_profile()
	return true
