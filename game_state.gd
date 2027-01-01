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
	"rooms_unlocked": 3
}
var mission_count: int = 0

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

func set_mech_loadout(loadout: Dictionary) -> void:
	mech = loadout.duplicate(true)
	save_profile()

func complete_stage(stage_id: String, reward: int) -> void:
	if not completed_stages.has(stage_id):
		completed_stages.append(stage_id)
		credits += reward
		campaign_stage = mini(campaign_stage + 1, 3)
		save_profile()

func award_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	save_profile()
