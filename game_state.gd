extends Node
## Shared progression and loadout state for every Mech Jockeys mode.

const SAVE_PATH := "user://mech_jockeys_profile.cfg"
var profile_save_path := SAVE_PATH
const INVESTIGATION_CHOICES := {
	"kestrel":["trace_timing","challenge_source","request_archive"],
	"vanta":["reconcile_manifest","question_towline","negotiate_access"],
	"ashfall":["crosscheck_shift","challenge_audit","request_testimony"]
}
const MANUFACTURER_ORDER := ["KESTREL DYNAMICS", "VANTA SALVAGE COOPERATIVE", "ASHFALL FORGEWORKS"]
const PRODUCT_CATEGORY_ORDER := ["FRAME", "HEAD", "ARMS", "LEGS", "CORE"]
const GOLIATH_COMPARTMENT_ROLES: Array[String] = ["UNASSIGNED", "COMMAND", "FABRICATION", "REPAIR", "MEDICAL", "CREW", "CARGO", "SECURITY", "SENSOR", "POWER", "UTILITY"]
const GOLIATH_COMPARTMENT_ROLE_DESCRIPTIONS := {
	"UNASSIGNED":"No dedicated operational purpose has been assigned.",
	"COMMAND":"Improves command energy regeneration by 2% per assigned bay, up to 10%.",
	"FABRICATION":"Reduces custom hull section fabrication cost by 2% per assigned bay, up to 10%.",
	"REPAIR":"Improves Pilot Mech repair effectiveness by 2% per assigned bay, up to 10%.",
	"MEDICAL":"Improves Pilot Mech repair effectiveness by 2% per assigned bay, up to 10%.",
	"CREW":"Improves Jockey experience earned by 2% per assigned bay, up to 10%.",
	"CARGO":"Improves resource intake by 2% per assigned bay, up to 10%.",
	"SECURITY":"Reduces boarding-party damage by 2% per assigned bay, up to 10%.",
	"SENSOR":"Improves sensor effectiveness by 2% per assigned bay, up to 10%.",
	"POWER":"Improves command energy regeneration by 2% per assigned bay, up to 10%.",
	"UTILITY":"Improves Pilot Mech repair effectiveness by 2% per assigned bay, up to 10%."
}
const GOLIATH_INSTALLATION_REQUIREMENTS := {
	"Shield Projector":"DEFENSE",
	"Command Uplink":"COMMAND",
	"Salvage Processor":"SALVAGE",
	"Bulkhead Grid":"DEFENSE",
	"Automated Sentry":"DEFENSE",
	"Signal Scrambler":"COMMAND"
}
const GOLIATH_MODULE_CATALOG := {
	"Auxiliary Deck":{"cost":300,"manufacturer":"Kestrel Dynamics","material":"Lattice Alloy","length":420,"width":420,"height":280,"deck_clearance":2.8,"slots":1,"hardpoints":1,"structural_class":"GENERAL EXPANSION","model":"KD-AD/01","geometry":"Open lattice-frame extension with continuous deck plating.","profile":"LATTICE","function":"Lightweight lattice-frame expansion for flexible installation placement.","install_tags":["GENERAL"]},
	"Industrial Wing":{"cost":420,"manufacturer":"Ashfall Forgeworks","material":"Reinforced Foundry Steel","length":420,"width":420,"height":340,"deck_clearance":2.5,"slots":1,"hardpoints":3,"structural_class":"INDUSTRIAL / DEFENSE","model":"AF-IW/04","geometry":"Reinforced load-bearing bay with paired vertical support frames.","profile":"INDUSTRIAL","function":"Heavy fabrication and logistics section with reinforced load-bearing frames.","install_tags":["DEFENSE","FABRICATION"]},
	"Command Annex":{"cost":500,"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","length":420,"width":420,"height":330,"deck_clearance":2.9,"slots":1,"hardpoints":2,"structural_class":"COMMAND / SENSOR","model":"KD-CA/02","geometry":"Raised command gallery with protected cable runs and a central bridge spine.","profile":"COMMAND","function":"Tactical planning and sensor coordination extension.","install_tags":["COMMAND","SENSOR"]},
	"Hangar Extension":{"cost":600,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Carbon Frame","length":600,"width":600,"height":390,"deck_clearance":3.4,"slots":1,"hardpoints":3,"structural_class":"LAUNCH / SALVAGE","model":"VSC-HE/07","geometry":"Wide open cradle bay with exposed gantry rails and a tall launch aperture.","profile":"HANGAR","function":"Adaptable launch cradle and maintenance section assembled from recovered hull stock.","install_tags":["SALVAGE","LAUNCH"]},
	"Sensor Spine":{"cost":480,"manufacturer":"Kestrel Dynamics","material":"Photonic Mesh Composite","length":320,"width":320,"height":360,"deck_clearance":3.3,"slots":1,"hardpoints":2,"structural_class":"SENSOR / COMMAND","model":"KD-SS/05","geometry":"Narrow high-clearance corridor with an elevated sensor trunk and side conduits.","profile":"SENSOR","function":"Narrow, high-clearance sensor corridor that extends long-range tracking and sensor installation compatibility.","install_tags":["SENSOR","COMMAND"]},
	"Cargo Cradle":{"cost":360,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Rail Alloy","length":500,"width":500,"height":310,"deck_clearance":2.7,"slots":1,"hardpoints":2,"structural_class":"SALVAGE / LAUNCH","model":"VSC-CC/03","geometry":"Wide cargo bay with parallel reinforced recovery rails and cross-bracing.","profile":"CARGO","function":"Wide salvage-handling bay with reinforced cargo rails and recovery-system compatibility.","install_tags":["SALVAGE","LAUNCH"]},
	"Armored Bastion":{"cost":700,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","length":360,"width":360,"height":380,"deck_clearance":2.4,"slots":2,"hardpoints":3,"structural_class":"HEAVY DEFENSE","model":"AF-AB/09","geometry":"Compact armored block with layered bulkheads and two heavy hardpoint housings.","profile":"BASTION","function":"Compact reinforced hull block with two heavy installation hardpoints and defensive-system compatibility.","install_tags":["DEFENSE","FABRICATION"]},
	"Relay Gallery":{"cost":450,"manufacturer":"Kestrel Dynamics","material":"Lattice Signal Ceramic","length":460,"width":460,"height":300,"deck_clearance":2.8,"slots":1,"hardpoints":2,"structural_class":"COMMUNICATIONS / SENSOR","model":"KD-RG/06","geometry":"Long communications gallery with spaced signal nodes and ceramic waveguides.","profile":"RELAY","function":"Long-form communications gallery that supports command and sensor equipment.","install_tags":["COMMAND","SENSOR"]}
}

const GOLIATH_BASE_MODULE_SPECS := {
	"Command Spine":{"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","length":1000,"width":1000,"height":330,"deck_clearance":2.9,"slots":1,"hardpoints":4,"structural_class":"COMMAND / SENSOR","model":"KD-CS/01","geometry":"Central command spine with a raised bridge housing and protected signal trunk.","profile":"COMMAND","install_tags":["COMMAND","SENSOR"]},
	"Fabrication Bay":{"manufacturer":"Ashfall Forgeworks","material":"Reinforced Foundry Steel","length":1000,"width":1000,"height":340,"deck_clearance":2.6,"slots":1,"hardpoints":4,"structural_class":"INDUSTRIAL / FABRICATION","model":"AF-FB/02","geometry":"Industrial hull block with paired load-bearing frames and a reinforced service gantry.","profile":"INDUSTRIAL","install_tags":["FABRICATION","LOGISTICS"]},
	"Sensor Mast":{"manufacturer":"Kestrel Dynamics","material":"Photonic Mesh Composite","length":1000,"width":1000,"height":360,"deck_clearance":3.2,"slots":1,"hardpoints":4,"structural_class":"SENSOR / COMMAND","model":"KD-SM/03","geometry":"Tapered sensor section with a raised mast and shielded photonic conduit.","profile":"SENSOR","install_tags":["SENSOR","COMMAND"]}
}


const GOLIATH_INSTALLATION_HARDPOINT_COST := {
	"Shield Projector":2,
	"Command Uplink":1,
	"Salvage Processor":1,
	"Bulkhead Grid":2,
	"Automated Sentry":1,
	"Signal Scrambler":1
}

const GOLIATH_INSTALLATION_CLEARANCE := {
	"Shield Projector":2.4,
	"Command Uplink":2.6,
	"Salvage Processor":2.7,
	"Bulkhead Grid":2.4,
	"Automated Sentry":2.4,
	"Signal Scrambler":3.25
}

const GOLIATH_INSTALLATION_COSTS := {
	"Shield Projector":180,
	"Command Uplink":220,
	"Salvage Processor":200,
	"Bulkhead Grid":220,
	"Automated Sentry":280,
	"Signal Scrambler":240
}

const GOLIATH_STAT_UPGRADE_BASE_COSTS := {
	"vision":100,
	"fabrication":120,
	"resource_intake":140
}

const GOLIATH_INTERIOR_OBJECT_CATALOG := {
	"Modular Storage Locker":{"cost":60,"manufacturer":"Kestrel Dynamics","material":"Lattice Alloy","size":Vector2(82,104),"function":"A compact lockable locker for field equipment and mission supplies.","color":"#72b8c6","model":"KD-MSL/01","category":"LOGISTICS","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.2},
	"Telemetry Workstation":{"cost":110,"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","size":Vector2(132,96),"function":"A physical console for reviewing relay, navigation and deployment telemetry.","color":"#62d9d1","model":"KD-TW/02","category":"COMMAND","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.4},
	"Salvage Cargo Rack":{"cost":85,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Rail Alloy","size":Vector2(148,108),"function":"A reinforced rack for securing recovered components and cargo containers.","color":"#b58cff","model":"VSC-SCR/01","category":"LOGISTICS","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.5},
	"Armorer Tool Bench":{"cost":125,"manufacturer":"Ashfall Forgeworks","material":"Foundry Steel","size":Vector2(142,96),"function":"A heavy workbench for field repairs, actuator checks and equipment preparation.","color":"#ff9868","model":"AF-ATB/03","category":"MAINTENANCE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.3},
	"Mission Briefing Table":{"cost":150,"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","size":Vector2(180,100),"function":"A tactical projection table for reviewing mission routes, objectives and allied support windows.","color":"#6edbd2","model":"KD-MBT/04","category":"COMMAND","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.5},
	"Field Medical Station":{"cost":210,"manufacturer":"Kestrel Dynamics","material":"Lattice Alloy","size":Vector2(126,132),"function":"A compact medical support station for stabilizing a damaged Pilot Mech interface and preparing field supplies.","color":"#84d8bc","model":"KD-FMS/02","category":"MEDICAL","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.6},
	"Signal Relay Console":{"cost":165,"manufacturer":"Kestrel Dynamics","material":"Photonic Mesh Composite","size":Vector2(104,126),"function":"A dedicated communications terminal for monitoring external relay links and support channels.","color":"#63c9ed","model":"KD-SRC/05","category":"SENSOR","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.8},
	"Cargo Pallet Stack":{"cost":75,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Carbon Frame","size":Vector2(168,112),"function":"A secured stack of recovered cargo pallets for staging mission materials and salvage loads.","color":"#b58cff","model":"VSC-CPS/02","category":"LOGISTICS","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.2},
	"Recovery Drone Rack":{"cost":185,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Rail Alloy","size":Vector2(154,138),"function":"A service rack for charging, storing and preparing small recovery drones between salvage operations.","color":"#a58be8","model":"VSC-RDR/06","category":"SALVAGE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.7},
	"Bulkhead Control Panel":{"cost":120,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","size":Vector2(94,112),"function":"A local control station for sealing deck bulkheads and monitoring structural compartments.","color":"#ff9868","model":"AF-BCP/01","category":"DEFENSE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.4},
	"Navigation Plotter":{"cost":140,"manufacturer":"Kestrel Dynamics","material":"Signal Glass Composite","size":Vector2(128,98),"function":"A route-planning console for comparing location corridors, mission paths and known hazards.","color":"#6cbde3","model":"KD-NP/03","category":"NAVIGATION","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.4},
	"Weapon Calibration Stand":{"cost":170,"manufacturer":"Ashfall Forgeworks","material":"Reinforced Foundry Steel","size":Vector2(146,110),"function":"A heavy calibration fixture for testing Pilot Mech actuator alignment and mounted equipment tolerances.","color":"#ed9a67","model":"AF-WCS/07","category":"MAINTENANCE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.5},
	"Power Distribution Cabinet":{"cost":195,"manufacturer":"Kestrel Dynamics","material":"Lattice Alloy","size":Vector2(102,144),"function":"A protected power-routing cabinet for isolating deck circuits and monitoring installation load.","color":"#78c9e0","model":"KD-PDC/08","category":"POWER","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.7},
	"Emergency Supply Locker":{"cost":95,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Carbon Frame","size":Vector2(86,108),"function":"A sealed reserve locker for emergency repair components, field packs and mission consumables.","color":"#a98de2","model":"VSC-ESL/04","category":"LOGISTICS","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.2},
	"Pilot Mech Service Gantry":{"cost":280,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","size":Vector2(236,164),"function":"A full-height maintenance gantry for inspecting Pilot Mech frame alignment, actuators and armor interfaces.","color":"#f0a06a","model":"AF-PMG/10","category":"MAINTENANCE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":3.0},
	"Thermal Control Manifold":{"cost":155,"manufacturer":"Ashfall Forgeworks","material":"Foundry Steel","size":Vector2(110,132),"function":"A service manifold for routing coolant and monitoring thermal load across deck machinery and fabrication systems.","color":"#e28d69","model":"AF-TCM/05","category":"ENVIRONMENT","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.6},
	"Stairwell Connector":{"cost":220,"manufacturer":"Ashfall Forgeworks","material":"Reinforced Foundry Steel","size":Vector2(142,156),"function":"A reinforced stairwell that creates a second walkable connection between the upper service deck and lower operations deck.","color":"#e49b6d","model":"AF-SC/11","category":"DECK CONNECTION","mounting":"FLOOR","occupancy":"BLOCKING","clearance":3.0,"connector_type":"STAIRWELL"},
	"Secondary Service Lift":{"cost":260,"manufacturer":"Kestrel Dynamics","material":"Sensor Composite","size":Vector2(126,154),"function":"A compact powered lift that creates an additional transfer point between the Goliath's connected decks.","color":"#70d4dc","model":"KD-SSL/09","category":"DECK CONNECTION","mounting":"FLOOR","occupancy":"BLOCKING","clearance":3.0,"connector_type":"LIFT"},
	"Wall-Mounted Comms Panel":{"cost":90,"manufacturer":"Kestrel Dynamics","material":"Photonic Mesh Composite","size":Vector2(104,58),"function":"A wall-mounted communications panel for monitoring external support channels without consuming floor space.","color":"#63c9ed","model":"KD-WCP/10","category":"SENSOR","mounting":"WALL","occupancy":"PASSABLE","clearance":2.0},
	"Wall-Mounted Status Display":{"cost":105,"manufacturer":"Kestrel Dynamics","material":"Signal Glass Composite","size":Vector2(124,62),"function":"A wall-mounted status display showing hull, installation and mission readiness information.","color":"#6edbd2","model":"KD-WSD/12","category":"COMMAND","mounting":"WALL","occupancy":"PASSABLE","clearance":2.0},
	"Mounted Tool Board":{"cost":80,"manufacturer":"Ashfall Forgeworks","material":"Foundry Steel","size":Vector2(138,58),"function":"A wall-mounted maintenance board that keeps field tools and actuator service equipment accessible without blocking the deck.","color":"#ed9a67","model":"AF-MTB/06","category":"MAINTENANCE","mounting":"WALL","occupancy":"PASSABLE","clearance":2.0},
	"Emergency Bulkhead Signal Panel":{"cost":115,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","size":Vector2(92,64),"function":"A wall-mounted alarm and bulkhead status panel for local compartment warnings and emergency deck isolation.","color":"#ff9868","model":"AF-EBSP/02","category":"DEFENSE","mounting":"WALL","occupancy":"PASSABLE","clearance":2.0},
	"Holo-Tactical Projection Table":{"cost":205,"manufacturer":"Kestrel Dynamics","material":"Signal Glass Composite","size":Vector2(184,126),"function":"A physical projection table for laying out hostile patrol routes, deployment windows and coordinated Goliath operations.","color":"#6adbd5","model":"KD-HTP/14","category":"COMMAND","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.7},
	"Signal Trace Antenna Rack":{"cost":145,"manufacturer":"Kestrel Dynamics","material":"Photonic Mesh Composite","size":Vector2(116,68),"function":"A wall-mounted antenna and signal-trace rack for comparing weak contacts and relay interference across local space.","color":"#68cce8","model":"KD-STAR/15","category":"SENSOR","mounting":"WALL","occupancy":"PASSABLE","clearance":2.1},
	"Recovered Drone Service Cradle":{"cost":195,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Carbon Frame","size":Vector2(176,124),"function":"A compact service cradle for charging, inspecting and repairing recovered utility drones between salvage deployments.","color":"#b58cff","model":"VSC-RDSC/08","category":"SALVAGE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.6},
	"Reinforced Breach Kit Cabinet":{"cost":175,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","size":Vector2(112,138),"function":"A secured cabinet for boarding-defense tools, emergency bulkhead hardware and reinforced field repair components.","color":"#f19b70","model":"AF-RBKC/13","category":"DEFENSE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.5},
	"Atmospheric Sampling Station":{"cost":165,"manufacturer":"Kestrel Dynamics","material":"Signal Glass Composite","size":Vector2(118,132),"function":"A sealed environmental analysis station for sampling deck atmosphere, identifying contaminants and checking pressure stability.","color":"#78d6e6","model":"KD-ASS/16","category":"ENVIRONMENT","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.6},
	"Drone Parts Sorting Bench":{"cost":135,"manufacturer":"Vanta Salvage Cooperative","material":"Recovered Rail Alloy","size":Vector2(158,94),"function":"A modular salvage bench for sorting recovered drone actuators, sensor assemblies and reusable flight components.","color":"#b58cff","model":"VSC-DPSB/09","category":"SALVAGE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.3},
	"Portable Shield Service Rack":{"cost":225,"manufacturer":"Ashfall Forgeworks","material":"Layered Foundry Plate","size":Vector2(132,146),"function":"A reinforced service rack for testing shield emitters, replacing projector coils and inspecting defensive field couplings.","color":"#f19b70","model":"AF-PSSR/14","category":"DEFENSE","mounting":"FLOOR","occupancy":"BLOCKING","clearance":2.8}
}

var credits: int = 250
var current_location: String = "Kestrel Reach"
var campaign_stage: int = 0
var final_campaign_stage: int = 0
var final_completed_stages: Array[String] = []
var location_support: Array[String] = []
var organization_standing := {"kestrel_relay_authority":0,"vanta_salvage_cooperative":0,"ashfall_freehold":0}
var completed_stages: Array[String] = []
var jockey := {"body":1,"mind":1,"perception":1,"body_xp":0,"mind_xp":0,"perception_xp":0}
var mech := {
	"name": "Warden",
	"frame": "NOVA",
	"head": "VISOR",
	"arms": "MK-1",
	"legs": "STANDARD",
	"core": "MK-1",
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
	"interior_objects": [],
	"module_specs": {},
	"placements": {},
	"placements_2d": {},
	"rotations_90": {},
	"installation_integrity": {},
	"rooms_unlocked": 3,
	"vision": 1,
	"fabrication": 1,
	"resource_intake": 1,
	"compartment_roles": {},
	"compartment_partition_positions": {},
	"compartment_doors": {},
	"compartment_vertical_links": {}
}
const ELEMENTAL_VARIANTS: Array[String] = ["Neutral", "Arc", "Ember", "Frost", "Storm", "Void", "Radiant", "Umbral", "Plasma", "Tidal", "Terra", "Gale", "Crystal", "Solar", "Lunar", "Chrono"]
const POGO_ELIGIBLE: Array[String] = ["Charged Nova", "Meteor Drop", "Groundbreaker", "Rail Lance", "Iron Verdict", "Overload Crash", "Falling Star", "Quake Driver", "Starfall Barrage", "Breaker Line"]

const MOVE_SLOT_NAMES: Array[String] = ["A","FORWARD A","UP A","DOWN A","B","FORWARD B","UP B","DOWN B","CROUCH A","CROUCH B","AIR A","AIR A FORWARD","AIR A BACKWARD","AIR A UP","AIR A DOWN","R GRAB","R UP","R DOWN","R FORWARD"]
const DEFAULT_MOVE_LOADOUT: Array[String] = ["Driving Palm","Reverse Heel","Rising Talon","Ground Pulse","Charged Nova","Sliding Rush","Spiral Ascent","Groundbreaker","Arc Jab","Cyclone Hook","Comet Drive","Cloud Splitter","Backdraft Elbow","Skyhook","Meteor Drop","Driving Palm","Rising Talon","Meteor Drop","Iron Verdict"]

const MOVE_CATALOG := {
	"Driving Palm":{"damage":12.0,"reach":82.0,"knockback":390.0,"cooldown":0.34},
	"Reverse Heel":{"damage":14.0,"reach":94.0,"knockback":430.0,"cooldown":0.42},
	"Double Impact":{"damage":9.0,"reach":88.0,"knockback":330.0,"cooldown":0.48},
	"Ground Pulse":{"damage":16.0,"reach":112.0,"knockback":460.0,"cooldown":0.62},
	"Charged Nova":{"damage":21.0,"reach":126.0,"knockback":560.0,"cooldown":0.82,"kind":"PROJECTILE","projectile_speed":520.0,"projectile_radius":14.0},
	"Cloud Splitter":{"damage":15.0,"reach":98.0,"knockback":480.0,"cooldown":0.52},
	"Meteor Drop":{"damage":19.0,"reach":88.0,"knockback":520.0,"cooldown":0.7},
	"Spiral Ascent":{"damage":13.0,"reach":104.0,"knockback":410.0,"cooldown":0.56},
	"Comet Drive":{"damage":17.0,"reach":118.0,"knockback":500.0,"cooldown":0.66},
	"Nova Ring":{"damage":11.0,"reach":142.0,"knockback":350.0,"cooldown":0.58},
	"Sliding Rush":{"damage":10.0,"reach":124.0,"knockback":360.0,"cooldown":0.38},
	"Groundbreaker":{"damage":22.0,"reach":92.0,"knockback":590.0,"cooldown":0.9},
	"Arc Jab":{"damage":8.0,"reach":72.0,"knockback":280.0,"cooldown":0.22},
	"Backdraft Elbow":{"damage":13.0,"reach":78.0,"knockback":420.0,"cooldown":0.36},
	"Cyclone Hook":{"damage":16.0,"reach":108.0,"knockback":470.0,"cooldown":0.55},
	"Rail Lance":{"damage":18.0,"reach":155.0,"knockback":490.0,"cooldown":0.72,"kind":"PROJECTILE","projectile_speed":700.0,"projectile_radius":8.0},
	"Echo Burst":{"damage":10.0,"reach":132.0,"knockback":310.0,"cooldown":0.5},
	"Static Snare":{"damage":7.0,"reach":120.0,"knockback":180.0,"cooldown":0.62,"kind":"TRAP","trap_radius":48.0,"trap_life":1.7},
	"Rift Step":{"damage":12.0,"reach":115.0,"knockback":400.0,"cooldown":0.44,"kind":"DASH"},
	"Counter Bloom":{"damage":20.0,"reach":96.0,"knockback":540.0,"cooldown":0.78,"kind":"COUNTER"},
	"Iron Verdict":{"damage":24.0,"reach":90.0,"knockback":620.0,"cooldown":0.96},
	"Rising Talon":{"damage":13.0,"reach":90.0,"knockback":420.0,"cooldown":0.48},
	"Gravity Well":{"damage":9.0,"reach":138.0,"knockback":220.0,"cooldown":0.74,"kind":"PULL"},
	"Pulse Mine":{"damage":18.0,"reach":105.0,"knockback":500.0,"cooldown":0.8,"kind":"TRAP","trap_radius":42.0,"trap_life":2.0},
	"Beacon Shot":{"damage":12.0,"reach":170.0,"knockback":300.0,"cooldown":0.68,"kind":"PROJECTILE","projectile_speed":450.0,"projectile_radius":11.0},
	"Twin Comet":{"damage":8.0,"reach":102.0,"knockback":320.0,"cooldown":0.4},
	"Aegis Break":{"damage":17.0,"reach":86.0,"knockback":500.0,"cooldown":0.64},
	"Vortex Clamp":{"damage":14.0,"reach":80.0,"knockback":250.0,"cooldown":0.6},
	"Shockwave Kick":{"damage":16.0,"reach":122.0,"knockback":450.0,"cooldown":0.57},
	"Overload Crash":{"damage":25.0,"reach":100.0,"knockback":650.0,"cooldown":1.0},
	"Skyhook":{"damage":12.0,"reach":88.0,"knockback":430.0,"cooldown":0.43},
	"Falling Star":{"damage":20.0,"reach":110.0,"knockback":570.0,"cooldown":0.76},
	"Phase Cutter":{"damage":15.0,"reach":136.0,"knockback":440.0,"cooldown":0.58},
	"Resonance Wall":{"damage":11.0,"reach":150.0,"knockback":280.0,"cooldown":0.72},
	"Ember Sweep":{"damage":14.0,"reach":116.0,"knockback":400.0,"cooldown":0.52},
	"Ion Lariat":{"damage":18.0,"reach":108.0,"knockback":510.0,"cooldown":0.67},
	"Quake Driver":{"damage":23.0,"reach":96.0,"knockback":600.0,"cooldown":0.92},
	"Null Parry":{"damage":19.0,"reach":80.0,"knockback":520.0,"cooldown":0.7},
	"Starfall Barrage":{"damage":10.0,"reach":148.0,"knockback":340.0,"cooldown":0.64,"kind":"BARRAGE","projectile_speed":440.0,"projectile_radius":9.0},
	"Breaker Line":{"damage":21.0,"reach":130.0,"knockback":560.0,"cooldown":0.86}
}

const MOVE_FRAME_PROFILES := {
	"Driving Palm":[5, 4, 88, 68, 0.52, -8, 0],
	"Reverse Heel":[7, 5, 100, 62, 0.58, -14, 10],
	"Double Impact":[6, 6, 84, 74, 0.52, -8, 0],
	"Ground Pulse":[10, 5, 120, 52, 0.58, 12, 0],
	"Charged Nova":[16, 3, 28, 28, 1, -8, 0],
	"Cloud Splitter":[8, 4, 108, 72, 0.58, -14, 0],
	"Meteor Drop":[11, 5, 76, 90, 0.45, 24, 0],
	"Spiral Ascent":[8, 5, 86, 96, 0.35, -25, 0],
	"Comet Drive":[9, 5, 110, 72, 0.58, -8, 70],
	"Nova Ring":[10, 4, 150, 88, 0.5, -8, 0],
	"Sliding Rush":[5, 4, 116, 60, 0.6, 8, 95],
	"Groundbreaker":[14, 5, 98, 86, 0.52, 18, 0],
	"Arc Jab":[4, 3, 68, 54, 0.55, -4, 0],
	"Backdraft Elbow":[6, 4, 82, 72, 0.5, -8, 20],
	"Cyclone Hook":[9, 5, 104, 90, 0.54, -14, 0],
	"Rail Lance":[13, 3, 20, 20, 1, -8, 0],
	"Echo Burst":[9, 4, 138, 80, 0.5, -8, 0],
	"Static Snare":[12, 3, 52, 50, 0.7, 14, 0],
	"Rift Step":[6, 4, 90, 70, 0.52, -8, 125],
	"Counter Bloom":[10, 3, 100, 82, 0.5, -8, 0],
	"Iron Verdict":[16, 4, 94, 100, 0.52, -10, 0],
	"Rising Talon":[7, 4, 76, 92, 0.35, -25, 0],
	"Gravity Well":[12, 4, 138, 100, 0.5, -8, 0],
	"Pulse Mine":[12, 3, 46, 48, 0.75, 14, 0],
	"Beacon Shot":[10, 3, 24, 24, 1, -8, 0],
	"Twin Comet":[5, 4, 90, 68, 0.55, -8, 0],
	"Aegis Break":[9, 4, 88, 82, 0.5, -8, 0],
	"Vortex Clamp":[8, 5, 82, 76, 0.5, -8, 0],
	"Shockwave Kick":[9, 5, 126, 68, 0.6, -4, 18],
	"Overload Crash":[17, 4, 106, 108, 0.5, 10, 0],
	"Skyhook":[6, 4, 80, 82, 0.45, -28, 0],
	"Falling Star":[13, 4, 96, 96, 0.5, 18, 0],
	"Phase Cutter":[9, 4, 138, 66, 0.58, -8, 0],
	"Resonance Wall":[12, 4, 148, 92, 0.5, -8, 0],
	"Ember Sweep":[8, 5, 118, 58, 0.6, 12, 22],
	"Ion Lariat":[10, 4, 112, 78, 0.55, -8, 40],
	"Quake Driver":[15, 5, 98, 96, 0.5, 14, 0],
	"Null Parry":[11, 3, 82, 84, 0.5, -8, 0],
	"Starfall Barrage":[12, 3, 26, 26, 1, -8, 0],
	"Breaker Line":[14, 4, 130, 64, 0.58, -6, 35]
}

const MANUFACTURER_PRODUCTS := [
	{"id":"kestrel_wisp_frame","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Wisp Scout Frame","category":"FRAME","price":180,"description":"Lightweight articulated frame with a mobility-focused geometry.","equip":{"frame":"SCOUT"}},
	{"id":"kestrel_lattice_optic","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Lattice Survey Optic","category":"HEAD","price":120,"description":"Wide-band sensor visor with a split-lattice faceplate.","equip":{"head":"LATTICE"}},
	{"id":"kestrel_vector_legs","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Vector Leg Assemblies","category":"LEGS","price":160,"description":"Responsive lightweight leg assemblies tuned for rapid repositioning.","equip":{"legs":"VECTOR"}},
	{"id":"kestrel_ranger_frame","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Ranger Recon Frame","category":"FRAME","price":280,"description":"A responsive long-range chassis with a light structural profile and expanded jump geometry.","equip":{"frame":"RANGER"}},
	{"id":"kestrel_prism_optic","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Prism Survey Optic","category":"HEAD","price":210,"description":"A refractive multi-aperture sensor head that extends Pilot Mech threat detection.","equip":{"head":"PRISM"}},
	{"id":"vanta_flux_arms","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Flux Conduit Arms","category":"ARMS","price":190,"description":"Salvage-fed actuator channels with improved striking output.","equip":{"arms":"MK-2"}},
	{"id":"vanta_surveyor_head","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Surveyor Sensor Crown","category":"HEAD","price":145,"description":"A raised multi-aperture sensor crown for broad environmental scanning.","equip":{"head":"SURVEYOR"}},
	{"id":"vanta_drift_legs","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Drift Hover Assemblies","category":"LEGS","price":195,"description":"Recovered lift modules provide a higher jump profile and low mass.","equip":{"legs":"HOVER"}},
	{"id":"vanta_surveyor_core","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Surveyor Reactor Core","category":"CORE","price":175,"description":"Balanced recovered reactor with improved actuator output.","equip":{"core":"MK-2"}},
	{"id":"vanta_crawler_legs","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Crawler Salvage Assemblies","category":"LEGS","price":225,"description":"Wide-footed lower assemblies favor traction and structural mass over sprint speed.","equip":{"legs":"CRAWLER"}},
	{"id":"ashfall_bastion_frame","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Bastion Heavy Frame","category":"FRAME","price":230,"description":"Reinforced heavy frame built for stability and close-range force.","equip":{"frame":"TANK"}},
	{"id":"ashfall_hammer_arms","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Hammerfall Actuators","category":"ARMS","price":260,"description":"High-torque striking assembly with the highest standard arm output.","equip":{"arms":"MK-3"}},
	{"id":"ashfall_anchor_legs","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Anchor Greaves","category":"LEGS","price":210,"description":"Reinforced lower assemblies trade speed and jump for stability.","equip":{"legs":"ANCHOR"}},
	{"id":"ashfall_forge_core","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Forgeheart Core","category":"CORE","price":240,"description":"Dense reactor assembly boosts striking output and structural mass.","equip":{"core":"MK-3"}},
	{"id":"ashfall_mk4_arms","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Forgehammer Mk-IV Actuators","category":"ARMS","price":310,"description":"A high-torque actuator pair with greater striking output and added arm mass.","equip":{"arms":"MK-4"}},
	{"id":"ashfall_mk4_core","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Forgeheart Mk-IV Reactor","category":"CORE","price":290,"description":"A dense high-output reactor that increases striking power at a substantial weight cost.","equip":{"core":"MK-4"}}
	,{"id":"kestrel_strider_frame","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Strider Survey Frame","category":"FRAME","price":340,"description":"A long-leg reconnaissance chassis tuned for rapid repositioning and controlled aerial movement.","equip":{"frame":"STRIDER"}}
	,{"id":"kestrel_aero_legs","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Aerofoil Vector Assemblies","category":"LEGS","price":275,"description":"Lightweight vector actuators with extended jump range and responsive air control.","equip":{"legs":"AERO"}}
	,{"id":"vanta_mosaic_optic","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Mosaic Survey Crown","category":"HEAD","price":285,"description":"A salvaged multi-spectrum sensor crown with the broadest passive threat-detection envelope.","equip":{"head":"MOSAIC"}}
	,{"id":"vanta_reclaimer_core","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Reclaimer Mk-V Reactor","category":"CORE","price":325,"description":"A rebuilt high-efficiency reactor that improves actuator output without the full mass of a heavy forge core.","equip":{"core":"MK-5"}}
	,{"id":"ashfall_siege_frame","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Siegebreaker Frame","category":"FRAME","price":360,"description":"A reinforced assault chassis with exceptional mass and a deliberately compact mobility profile.","equip":{"frame":"SIEGE"}}
	,{"id":"ashfall_mk5_arms","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Anvil Mk-V Actuators","category":"ARMS","price":390,"description":"A precision-forged high-torque actuator pair built for decisive close-range engagements.","equip":{"arms":"MK-5"}},
	{"id":"kestrel_echo_optic","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Echo Spectrum Optic","category":"HEAD","price":360,"description":"An active-spectrum sensor crown that combines long-range passive detection with a short-cycle threat echo.","equip":{"head":"ECHO"}},
	{"id":"vanta_mag_anchor_legs","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Mag-Anchor Leg Assemblies","category":"LEGS","price":340,"description":"Recovered magnetic traction anchors designed to resist displacement and hold position under heavy impact.","equip":{"legs":"MAG-LOCK"}},
	{"id":"ashfall_mk6_core","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Forgeheart Mk-VI Reactor","category":"CORE","price":450,"description":"A high-output industrial reactor built for sustained heavy actuator loads and reinforced armor systems.","equip":{"core":"MK-6"}},
	{"id":"ashfall_mk6_arms","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Anvil Mk-VI Actuators","category":"ARMS","price":480,"description":"A reinforced high-torque actuator pair designed for extreme close-range force and heavy frame compatibility.","equip":{"arms":"MK-6"}},
	{"id":"kestrel_skyweave_frame","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Skyweave Interceptor Frame","category":"FRAME","price":425,"description":"A featherweight flight-control chassis with extended aerial authority and rapid lateral repositioning.","equip":{"frame":"SKYWEAVE"}},
	{"id":"vanta_patchwork_frame","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Patchwork Recovery Frame","category":"FRAME","price":395,"description":"A modular salvage chassis assembled from compatible wreck sections; balanced for field repair and mixed-terrain operations.","equip":{"frame":"PATCHWORK"}},
	{"id":"ashfall_breachbreaker_frame","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Breachbreaker Assault Frame","category":"FRAME","price":465,"description":"A compact reinforced assault chassis engineered to absorb impact and maintain close-range pressure.","equip":{"frame":"BREACHBREAKER"}},
	{"id":"kestrel_vectorlight_core","manufacturer":"KESTREL DYNAMICS","philosophy":"Precision mobility systems built for long-range reconnaissance and rapid repositioning.","name":"Vectorlight Mk-VII Core","category":"CORE","price":460,"description":"A low-mass photonic reactor core that maintains strong actuator output while preserving high-mobility chassis response.","equip":{"core":"MK-7"}},
	{"id":"vanta_fieldweave_arms","manufacturer":"VANTA SALVAGE COOPERATIVE","philosophy":"Recovered industrial technology rebuilt into adaptable field hardware.","name":"Fieldweave Modular Arms","category":"ARMS","price":430,"description":"A serviceable actuator set built from compatible recovered drive assemblies, balancing striking output and field repairability.","equip":{"arms":"MK-7"}},
	{"id":"ashfall_rampart_legs","manufacturer":"ASHFALL FORGEWORKS","philosophy":"Heavy fabrication doctrine: durable frames and decisive close-range force.","name":"Rampart Breach Greaves","category":"LEGS","price":370,"description":"Broad reinforced lower assemblies built to hold ground under impact while retaining controlled jump capability.","equip":{"legs":"RAMPART"}}
]

var owned_products: Array[String] = []
var commissioned_products: Array[Dictionary] = []
var bounty_wins: int = 0
var bounty_losses: int = 0
var bounty_streak: int = 0
var bounty_best_streak: int = 0
var mission_count: int = 0
var active_mission: String = ""
var active_mission_variant: String = ""
var mission_day: String = ""
var mission_used_today: bool = false
var completed_missions: Array[String] = []
var pilot_integrity: int = 100
var goliath_integrity: int = 100
var breach_active: bool = false
var breach_wave: int = 1
var morrow_rapport: int = 50
var morrow_arc_stage: int = 0
var morrow_history: Array[String] = []
var jockey_skill_unlocks: Array[String] = []
var pending_generated_content: Array[Dictionary] = []
var approved_generated_content: Array[Dictionary] = []
var generated_npc_outcomes: Dictionary = {}
var generated_npc_recon_regions: Array[String] = []
var manufacturer_part_mastery: Dictionary = {}
var investigation_notes: Array[Dictionary] = []
var resolved_investigation_cases: Array[String] = []
var custom_courses: Dictionary = {}

func _ready() -> void:
	load_profile()
	recalculate_mech_stats()
	_refresh_daily_mission_slot()

func record_morrow_event(event_text: String, rapport_delta: int = 0, persist: bool = true) -> void:
	var clean_event := event_text.strip_edges()
	if clean_event.is_empty():
		return
	morrow_rapport = clampi(morrow_rapport + rapport_delta, 0, 100)
	if morrow_history.is_empty() or morrow_history[morrow_history.size() - 1] != clean_event:
		morrow_history.append(clean_event)
	while morrow_history.size() > 8:
		morrow_history.remove_at(0)
	var next_arc_stage := morrow_development_stage_for_rapport(morrow_rapport)
	if next_arc_stage > morrow_arc_stage:
		morrow_arc_stage = next_arc_stage
		var milestone: String = ["CALIBRATION","COORDINATION","PROACTIVE TRUST","SHARED DOCTRINE"][morrow_arc_stage]
		morrow_history.append("Morrow development milestone: " + milestone)
		while morrow_history.size() > 8:
			morrow_history.remove_at(0)
	if persist:
		save_profile()

func morrow_development_stage_for_rapport(value: int) -> int:
	if value >= 85:
		return 3
	if value >= 70:
		return 2
	if value >= 55:
		return 1
	return 0

func morrow_development_stage_name() -> String:
	return ["CALIBRATION", "COORDINATION", "PROACTIVE TRUST", "SHARED DOCTRINE"][clampi(morrow_arc_stage, 0, 3)]

func morrow_development_statement() -> String:
	match clampi(morrow_arc_stage, 0, 3):
		0:
			return "I am keeping my conclusions narrow. Verified telemetry first; assumptions only when clearly marked."
		1:
			return "Our operating pattern is becoming legible. I can coordinate recommendations around the decisions you consistently make."
		2:
			return "I am moving from reporting events to anticipating their consequences. I will flag risks before they become urgent, while leaving every deployment decision with you."
		_:
			return "We have established a shared operating doctrine. I can tailor forecasts to your record, but command authority remains yours. I will challenge a decision when the evidence warrants it."

func morrow_shipwide_status() -> String:
	if breach_active:
		return "INTERNAL BREACH ACTIVE. Protect the core and disable boarder access to critical installations."
	if goliath_integrity <= 30:
		return "HULL INTEGRITY CRITICAL. Construction Bay repairs are the immediate priority."
	if pilot_integrity <= 30:
		return "PILOT INTEGRITY CRITICAL. Repair Gantry service is recommended before deployment."
	if int(goliath.get("installed", []).size()) < goliath_installation_capacity():
		return "Operational assessment: %d installation hardpoints remain available. Fabrication and compatibility are within nominal limits." % (goliath_installation_capacity() - goliath.get("installed", []).size())
	return "Ship systems stable. %s doctrine active; deployment authority remains with the Jockey." % morrow_development_stage_name()

func morrow_recent_event() -> String:
	return morrow_history[morrow_history.size() - 1] if not morrow_history.is_empty() else "No recorded field events yet."

func _course_conditions_valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for condition_key in value:
		var key := str(condition_key)
		var condition_value: Variant = value[condition_key]
		if key in ["require_all_boosts", "require_no_hazard_resets"]:
			if typeof(condition_value) != TYPE_BOOL:
				return false
		elif key == "time_limit_seconds":
			if typeof(condition_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(condition_value)) or not is_equal_approx(float(condition_value), float(int(condition_value))):
				return false
			var limit := int(condition_value)
			if limit not in [0, 60]:
				return false
		else:
			return false
	return true

func _sanitize_course_conditions(value: Variant) -> Dictionary:
	var clean := {"require_all_boosts":false,"require_no_hazard_resets":false,"time_limit_seconds":0}
	if not value is Dictionary:
		return clean
	for condition_key in ["require_all_boosts", "require_no_hazard_resets"]:
		if typeof(value.get(condition_key, false)) == TYPE_BOOL:
			clean[condition_key] = value.get(condition_key, false)
	var raw_limit: Variant = value.get("time_limit_seconds", 0)
	if (typeof(raw_limit) == TYPE_INT or typeof(raw_limit) == TYPE_FLOAT) and is_finite(float(raw_limit)) and is_equal_approx(float(raw_limit), float(int(raw_limit))):
		var limit := int(raw_limit)
		if limit in [0, 60]:
			clean["time_limit_seconds"] = limit
	return clean

func _sanitize_saved_custom_courses(stored: Variant) -> Dictionary:
	var clean: Dictionary = {}
	if typeof(stored) != TYPE_DICTIONARY:
		return clean
	for raw_id in stored.keys():
		if clean.size() >= 12:
			break
		var entry: Variant = stored[raw_id]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var course_name := str(entry.get("name", "")).strip_edges()
		var raw_cells: Variant = entry.get("cells", [])
		if course_name.length() < 3 or course_name.length() > 32 or typeof(raw_cells) != TYPE_ARRAY:
			continue
		var decoded: Dictionary = {}
		for raw_cell in raw_cells:
			if typeof(raw_cell) != TYPE_DICTIONARY:
				continue
			var x := int(raw_cell.get("x", -1))
			var y := int(raw_cell.get("y", -1))
			var tile := int(raw_cell.get("tile", -1))
			if x >= 0 and x < 28 and y >= 0 and y < 10 and tile >= 0 and tile <= 3:
				decoded[Vector2i(x,y)] = tile
		var conditions := _sanitize_course_conditions(entry.get("conditions", {}))
		var validation := custom_course_validate(decoded, conditions)
		if bool(validation.get("valid", false)):
			clean[str(raw_id)] = {"name":course_name,"cells":validation.cells,"conditions":conditions,"platforms":validation.platforms,"hazards":validation.hazards,"boosts":validation.boosts}
	return clean

func custom_course_validate(course_cells: Dictionary, conditions: Dictionary = {}) -> Dictionary:
	if not _course_conditions_valid(conditions):
		return {"valid":false,"reason":"COURSE OBJECTIVE CONDITIONS CONTAIN UNSUPPORTED DATA"}
	if course_cells.size() < 2 or course_cells.size() > 280:
		return {"valid":false,"reason":"COURSE MUST CONTAIN 2–280 TILES"}
	var goal_count := 0
	var platform_count := 0
	var encoded: Array[Dictionary] = []
	for key in course_cells.keys():
		if typeof(key) != TYPE_VECTOR2I:
			return {"valid":false,"reason":"INVALID GRID COORDINATE"}
		var cell: Vector2i = key
		var raw_tile: Variant = course_cells[key]
		if typeof(raw_tile) not in [TYPE_INT, TYPE_FLOAT] or not is_equal_approx(float(raw_tile), float(int(raw_tile))):
			return {"valid":false,"reason":"INVALID TILE TYPE"}
		var tile := int(raw_tile)
		if cell.x < 0 or cell.x >= 28 or cell.y < 0 or cell.y >= 10 or tile < 0 or tile > 3:
			return {"valid":false,"reason":"TILE OUTSIDE COURSE BOUNDS"}
		if tile == 0:
			platform_count += 1
		elif tile == 3:
			goal_count += 1
		encoded.append({"x":cell.x,"y":cell.y,"tile":tile})
	if goal_count != 1:
		return {"valid":false,"reason":"COURSE NEEDS EXACTLY ONE GOAL"}
	if platform_count < 1:
		return {"valid":false,"reason":"COURSE NEEDS AT LEAST ONE PLATFORM"}
	if int(course_cells.get(Vector2i(1, 9), -1)) != 0:
		return {"valid":false,"reason":"COURSE NEEDS A PLATFORM UNDER THE START POSITION"}
	var clean_conditions := _sanitize_course_conditions(conditions)
	var boost_count := course_cells.values().count(2)
	if bool(clean_conditions.get("require_all_boosts", false)) and boost_count == 0:
		return {"valid":false,"reason":"ALL-BOOSTS OBJECTIVE NEEDS AT LEAST ONE BOOST TILE"}
	if bool(clean_conditions.get("require_no_hazard_resets", false)) and course_cells.values().count(1) == 0:
		return {"valid":false,"reason":"CLEAN-RUN OBJECTIVE NEEDS AT LEAST ONE HAZARD TILE"}
	encoded.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.x) == int(b.x):
			return int(a.y) < int(b.y)
		return int(a.x) < int(b.x))
	return {"valid":true,"cells":encoded,"conditions":clean_conditions,"platforms":platform_count,"hazards":course_cells.values().count(1),"boosts":boost_count}

func _custom_course_name_valid(course_name: String) -> bool:
	var clean_name := course_name.strip_edges()
	if clean_name.length() < 3 or clean_name.length() > 32:
		return false
	for index in range(clean_name.length()):
		var code := clean_name.unicode_at(index)
		var valid_character := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code in [32,45,95]
		if not valid_character:
			return false
	return true

func export_custom_course_code(course_name: String, course_cells: Dictionary, conditions: Dictionary = {}) -> String:
	var clean_name := course_name.strip_edges()
	if not _custom_course_name_valid(clean_name) or not _course_conditions_valid(conditions):
		return ""
	var clean_conditions := _sanitize_course_conditions(conditions)
	var validation := custom_course_validate(course_cells, clean_conditions)
	if not bool(validation.get("valid", false)):
		return ""
	var payload := {"format":"MECH_JOCKEYS_COURSE","version":2,"name":clean_name,"cells":validation["cells"],"conditions":clean_conditions}
	var encoded := Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer())
	return "MJCF2:" + encoded

func import_custom_course_code(course_code: String) -> Dictionary:
	var clean_code := course_code.strip_edges()
	var code_version := 1 if clean_code.begins_with("MJCF1:") else 2 if clean_code.begins_with("MJCF2:") else 0
	if clean_code.length() < 12 or clean_code.length() > 16000 or code_version == 0:
		return {"valid":false,"reason":"INVALID COURSE CODE FORMAT"}
	var encoded_data := clean_code.substr(6)
	if encoded_data.is_empty() or encoded_data.length() % 4 != 0:
		return {"valid":false,"reason":"COURSE CODE DATA IS EMPTY OR CORRUPT"}
	var padding_started := false
	var padding_count := 0
	for index in range(encoded_data.length()):
		var code := encoded_data.unicode_at(index)
		var base64_character := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code in [43,47]
		if code == 61:
			padding_started = true
			padding_count += 1
			if padding_count > 2 or index < encoded_data.length() - 2:
				return {"valid":false,"reason":"COURSE CODE DATA CONTAINS INVALID BASE64 PADDING"}
		elif padding_started or not base64_character:
			return {"valid":false,"reason":"COURSE CODE DATA CONTAINS INVALID BASE64 CHARACTERS"}
	var raw_data := Marshalls.base64_to_raw(encoded_data)
	if raw_data.is_empty():
		return {"valid":false,"reason":"COURSE CODE DATA IS EMPTY OR CORRUPT"}
	var parsed: Variant = JSON.parse_string(raw_data.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"valid":false,"reason":"COURSE CODE DOES NOT CONTAIN A VALID COURSE"}
	var payload: Dictionary = parsed
	for payload_key in payload.keys():
		if not ["format", "version", "name", "cells", "conditions"].has(str(payload_key)) or (code_version == 1 and str(payload_key) == "conditions"):
			return {"valid":false,"reason":"COURSE CODE CONTAINS AN UNSUPPORTED FIELD"}
	var version_value: Variant = payload.get("version", 0)
	if str(payload.get("format", "")) != "MECH_JOCKEYS_COURSE" or typeof(version_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(version_value)) or not is_equal_approx(float(version_value), float(int(version_value))) or int(version_value) != code_version:
		return {"valid":false,"reason":"UNSUPPORTED COURSE CODE VERSION"}
	var conditions_value: Variant = payload.get("conditions", {})
	if code_version == 2 and not conditions_value is Dictionary:
		return {"valid":false,"reason":"COURSE OBJECTIVE CONDITIONS ARE INVALID"}
	if conditions_value is Dictionary:
		for condition_key in conditions_value:
			var condition_name := str(condition_key)
			var condition_value: Variant = conditions_value[condition_key]
			if condition_name in ["require_all_boosts", "require_no_hazard_resets"]:
				if typeof(condition_value) != TYPE_BOOL:
					return {"valid":false,"reason":"COURSE OBJECTIVE CONDITIONS CONTAIN UNSUPPORTED DATA"}
			elif condition_name == "time_limit_seconds":
				if typeof(condition_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(condition_value)) or not is_equal_approx(float(condition_value), float(int(condition_value))):
					return {"valid":false,"reason":"COURSE TIME LIMIT MUST BE A VALID INTEGER"}
				var imported_limit := int(condition_value)
				if imported_limit not in [0, 60]:
					return {"valid":false,"reason":"COURSE TIME LIMIT IS OUT OF RANGE"}
			else:
				return {"valid":false,"reason":"COURSE OBJECTIVE CONDITIONS CONTAIN UNSUPPORTED DATA"}
	var conditions := _sanitize_course_conditions(conditions_value)
	var name_value: Variant = payload.get("name", "")
	var cells_value: Variant = payload.get("cells", [])
	if typeof(name_value) != TYPE_STRING or not _custom_course_name_valid(str(name_value)) or typeof(cells_value) != TYPE_ARRAY:
		return {"valid":false,"reason":"COURSE NAME OR TILE DATA IS INVALID"}
	if cells_value.size() < 2 or cells_value.size() > 280:
		return {"valid":false,"reason":"COURSE CODE TILE COUNT IS OUT OF RANGE"}
	var decoded: Dictionary = {}
	for raw_cell in cells_value:
		if typeof(raw_cell) != TYPE_DICTIONARY:
			return {"valid":false,"reason":"COURSE CODE CONTAINS A MALFORMED TILE"}
		var cell: Dictionary = raw_cell
		for cell_key in cell.keys():
			if not ["x", "y", "tile"].has(str(cell_key)):
				return {"valid":false,"reason":"COURSE CODE TILE CONTAINS AN UNSUPPORTED FIELD"}
		for field_name in ["x", "y", "tile"]:
			var field_value: Variant = cell.get(field_name, null)
			if typeof(field_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(field_value)) or not is_equal_approx(float(field_value), float(int(field_value))):
				return {"valid":false,"reason":"COURSE CODE TILE FIELDS MUST BE INTEGERS"}
		var coordinate := Vector2i(int(cell["x"]), int(cell["y"]))
		if decoded.has(coordinate):
			return {"valid":false,"reason":"COURSE CODE CONTAINS DUPLICATE GRID COORDINATES"}
		decoded[coordinate] = int(cell["tile"])
	var validation := custom_course_validate(decoded, conditions)
	if not bool(validation.get("valid", false)):
		return {"valid":false,"reason":str(validation.get("reason", "COURSE CODE FAILED VALIDATION"))}
	return {"valid":true,"name":str(name_value),"cells":decoded,"conditions":conditions,"validation":validation}

func save_custom_course(course_name: String, course_cells: Dictionary, conditions: Dictionary = {}) -> bool:
	var clean_name := course_name.strip_edges()
	if not _custom_course_name_valid(clean_name) or not _course_conditions_valid(conditions):
		return false
	var clean_conditions := _sanitize_course_conditions(conditions)
	var validation := custom_course_validate(course_cells, clean_conditions)
	if not bool(validation.get("valid", false)):
		return false
	var course_id := clean_name.to_lower().replace(" ", "_")
	if not custom_courses.has(course_id) and custom_courses.size() >= 12:
		return false
	var had_previous := custom_courses.has(course_id)
	var previous_entry: Variant = custom_courses.get(course_id, null)
	custom_courses[course_id] = {"name":clean_name,"cells":validation.cells,"conditions":clean_conditions,"platforms":validation.platforms,"hazards":validation.hazards,"boosts":validation.boosts}
	if not save_profile():
		if had_previous:
			custom_courses[course_id] = previous_entry
		else:
			custom_courses.erase(course_id)
		return false
	return true

func get_custom_courses() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for course_id in custom_courses.keys():
		var entry: Dictionary = custom_courses[course_id]
		var conditions := _sanitize_course_conditions(entry.get("conditions", {}))
		result.append({"id":str(course_id),"name":str(entry.get("name", course_id)),"platforms":int(entry.get("platforms", 0)),"hazards":int(entry.get("hazards", 0)),"boosts":int(entry.get("boosts", 0)),"require_all_boosts":bool(conditions.get("require_all_boosts", false)),"require_no_hazard_resets":bool(conditions.get("require_no_hazard_resets", false)),"time_limit_seconds":int(conditions.get("time_limit_seconds", 0))})
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return str(a.name).nocasecmp_to(str(b.name)) < 0)
	return result

func load_custom_course(course_id: String) -> Dictionary:
	if not custom_courses.has(course_id):
		return {}
	var entry: Dictionary = custom_courses[course_id]
	var decoded: Dictionary = {}
	for raw_cell in entry.get("cells", []):
		if typeof(raw_cell) != TYPE_DICTIONARY:
			continue
		var x := int(raw_cell.get("x", -1))
		var y := int(raw_cell.get("y", -1))
		var tile := int(raw_cell.get("tile", -1))
		if x >= 0 and x < 28 and y >= 0 and y < 10 and tile >= 0 and tile <= 3:
			decoded[Vector2i(x,y)] = tile
	var conditions := _sanitize_course_conditions(entry.get("conditions", {}))
	var validation := custom_course_validate(decoded, conditions)
	if not bool(validation.get("valid", false)):
		return {}
	return {"name":str(entry.get("name", course_id)),"cells":decoded,"conditions":conditions,"validation":validation}

func delete_custom_course(course_id: String) -> bool:
	if not custom_courses.has(course_id):
		return false
	var previous_entry: Variant = custom_courses[course_id]
	custom_courses.erase(course_id)
	if not save_profile():
		custom_courses[course_id] = previous_entry
		return false
	return true

func save_profile() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "credits", credits)
	cfg.set_value("profile", "current_location", current_location)
	cfg.set_value("profile", "campaign_stage", campaign_stage)
	cfg.set_value("profile", "final_campaign_stage", final_campaign_stage)
	cfg.set_value("profile", "final_completed_stages", final_completed_stages)
	cfg.set_value("profile", "location_support", location_support)
	cfg.set_value("profile", "organization_standing", organization_standing)
	cfg.set_value("profile", "completed_stages", completed_stages)
	cfg.set_value("profile", "jockey", jockey)
	cfg.set_value("profile", "mech", mech)
	cfg.set_value("profile", "goliath", goliath)
	cfg.set_value("profile", "owned_products", owned_products)
	cfg.set_value("profile", "commissioned_products", commissioned_products)
	cfg.set_value("profile", "bounty_wins", bounty_wins)
	cfg.set_value("profile", "bounty_losses", bounty_losses)
	cfg.set_value("profile", "bounty_streak", bounty_streak)
	cfg.set_value("profile", "bounty_best_streak", bounty_best_streak)
	cfg.set_value("profile", "mission_count", mission_count)
	cfg.set_value("profile", "active_mission", active_mission)
	cfg.set_value("profile", "active_mission_variant", active_mission_variant)
	cfg.set_value("profile", "mission_day", mission_day)
	cfg.set_value("profile", "mission_used_today", mission_used_today)
	cfg.set_value("profile", "completed_missions", completed_missions)
	cfg.set_value("profile", "pilot_integrity", pilot_integrity)
	cfg.set_value("profile", "goliath_integrity", goliath_integrity)
	cfg.set_value("profile", "breach_active", breach_active)
	cfg.set_value("profile", "breach_wave", breach_wave)
	cfg.set_value("profile", "morrow_rapport", morrow_rapport)
	cfg.set_value("profile", "morrow_arc_stage", morrow_arc_stage)
	cfg.set_value("profile", "morrow_history", morrow_history)
	cfg.set_value("profile", "jockey_skill_unlocks", jockey_skill_unlocks)
	cfg.set_value("profile", "pending_generated_content", pending_generated_content)
	cfg.set_value("profile", "approved_generated_content", approved_generated_content)
	cfg.set_value("profile", "generated_npc_outcomes", generated_npc_outcomes)
	cfg.set_value("profile", "generated_npc_recon_regions", generated_npc_recon_regions)
	cfg.set_value("profile", "manufacturer_part_mastery", manufacturer_part_mastery)
	cfg.set_value("profile", "investigation_notes", investigation_notes)
	cfg.set_value("profile", "resolved_investigation_cases", resolved_investigation_cases)
	cfg.set_value("profile", "custom_courses", custom_courses)
	return cfg.save(profile_save_path) == OK

func _sanitize_profile_dictionary(value: Variant, defaults: Dictionary) -> Dictionary:
	var clean := defaults.duplicate(true)
	if not value is Dictionary:
		return clean
	for key in defaults:
		if not value.has(key):
			continue
		var expected: Variant = defaults[key]
		var incoming: Variant = value[key]
		if typeof(incoming) == typeof(expected):
			clean[key] = incoming.duplicate(true) if incoming is Dictionary or incoming is Array else incoming
	return clean

func _sanitize_profile_string_array(value: Variant, maximum: int = 256) -> Array[String]:
	var clean: Array[String] = []
	if not value is Array:
		return clean
	for entry in value:
		if entry is String and not entry.strip_edges().is_empty() and clean.size() < maximum:
			var item: String = entry.strip_edges()
			if not clean.has(item):
				clean.append(item)
	return clean

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	credits = clampi(int(cfg.get_value("profile", "credits", credits)), 0, 9999999)
	var loaded_location := str(cfg.get_value("profile", "current_location", current_location))
	current_location = loaded_location if ["Kestrel Reach", "Vanta Reach", "Ashfall", "Null Meridian"].has(loaded_location) else "Kestrel Reach"
	campaign_stage = clampi(int(cfg.get_value("profile", "campaign_stage", campaign_stage)), 0, 99)
	final_campaign_stage = clampi(int(cfg.get_value("profile", "final_campaign_stage", final_campaign_stage)), 0, 3)
	final_completed_stages = _sanitize_profile_string_array(cfg.get_value("profile", "final_completed_stages", final_completed_stages), 3)
	location_support = _sanitize_profile_string_array(cfg.get_value("profile", "location_support", location_support), 32)
	organization_standing = _sanitize_profile_dictionary(cfg.get_value("profile", "organization_standing", organization_standing), organization_standing)
	for organization_id in organization_standing:
		organization_standing[organization_id] = clampi(int(organization_standing[organization_id]), 0, 100)
	completed_stages = _sanitize_profile_string_array(cfg.get_value("profile", "completed_stages", completed_stages), 256)
	jockey = _sanitize_profile_dictionary(cfg.get_value("profile", "jockey", jockey), jockey)
	for stat_name in ["body", "mind", "perception"]:
		jockey[stat_name] = clampi(int(jockey[stat_name]), 1, 5)
	for xp_name in ["body_xp", "mind_xp", "perception_xp"]:
		jockey[xp_name] = clampi(int(jockey[xp_name]), 0, 999999)
	mech = _sanitize_profile_dictionary(cfg.get_value("profile", "mech", mech), mech)
	mech["name"] = str(mech.get("name", "Warden")).substr(0, 32)
	mech["moves"] = _sanitize_profile_string_array(mech.get("moves", []), MOVE_SLOT_NAMES.size())
	if not mech.has("legs"): mech["legs"] = "STANDARD"
	if not mech.has("core"): mech["core"] = "MK-1"
	goliath = _sanitize_profile_dictionary(cfg.get_value("profile", "goliath", goliath), goliath)
	goliath["modules"] = _sanitize_profile_string_array(goliath.get("modules", []), 64)
	goliath["installed"] = _sanitize_profile_string_array(goliath.get("installed", []), 64)
	var allowed_interior_objects: Array[String] = []
	for object_name in GOLIATH_INTERIOR_OBJECT_CATALOG.keys():
		allowed_interior_objects.append(str(object_name))
	var clean_interior_objects: Array[String] = []
	for object_name in _sanitize_profile_string_array(goliath.get("interior_objects", []), 256):
		if allowed_interior_objects.has(object_name):
			clean_interior_objects.append(object_name)
	goliath["interior_objects"] = clean_interior_objects
	var clean_module_specs: Dictionary = {}
	var stored_module_specs: Variant = goliath.get("module_specs", {})
	if stored_module_specs is Dictionary:
		for module_name in stored_module_specs:
			var module_spec_value: Variant = stored_module_specs[module_name]
			if goliath["modules"].has(str(module_name)) and module_spec_value is Dictionary:
				var clean_module_spec: Dictionary = module_spec_value.duplicate(true)
				var raw_layer_count: Variant = clean_module_spec.get("geometry_layers", 0)
				if (typeof(raw_layer_count) != TYPE_INT and typeof(raw_layer_count) != TYPE_FLOAT) or not is_finite(float(raw_layer_count)):
					clean_module_spec["geometry_layers"] = 0
				else:
					clean_module_spec["geometry_layers"] = clampi(int(raw_layer_count), 0, 8)
				clean_module_specs[str(module_name)] = clean_module_spec
	goliath["module_specs"] = clean_module_specs
	var clean_rotations: Dictionary = {}
	var stored_rotations: Variant = goliath.get("rotations_90", {})
	if stored_rotations is Dictionary:
		for object_name in stored_rotations:
			if allowed_interior_objects.has(str(object_name)) and typeof(stored_rotations[object_name]) == TYPE_BOOL:
				clean_rotations[str(object_name)] = stored_rotations[object_name]
	goliath["rotations_90"] = clean_rotations
	var clean_placements: Dictionary = {}
	var stored_placements: Variant = goliath.get("placements", {})
	if stored_placements is Dictionary:
		for placement_name in stored_placements:
			var placement_x: Variant = stored_placements[placement_name]
			if (typeof(placement_x) == TYPE_INT or typeof(placement_x) == TYPE_FLOAT) and is_finite(float(placement_x)):
				clean_placements[str(placement_name)] = float(placement_x)
	goliath["placements"] = clean_placements
	var clean_placements_2d: Dictionary = {}
	var stored_placements_2d: Variant = goliath.get("placements_2d", {})
	if stored_placements_2d is Dictionary:
		for placement_name in stored_placements_2d:
			var placement_value: Variant = stored_placements_2d[placement_name]
			if placement_value is Vector2 and is_finite(placement_value.x) and is_finite(placement_value.y):
				clean_placements_2d[str(placement_name)] = placement_value
	goliath["placements_2d"] = clean_placements_2d
	var clean_integrity: Dictionary = {}
	var stored_integrity: Variant = goliath.get("installation_integrity", {})
	if stored_integrity is Dictionary:
		for installation_name in stored_integrity:
			if goliath["installed"].has(str(installation_name)):
				var integrity_value: Variant = stored_integrity[installation_name]
				if typeof(integrity_value) == TYPE_INT or typeof(integrity_value) == TYPE_FLOAT:
					clean_integrity[str(installation_name)] = clampi(int(integrity_value), 0, 100)
	goliath["installation_integrity"] = clean_integrity
	var clean_compartment_roles: Dictionary = {}
	var stored_compartment_roles: Variant = goliath.get("compartment_roles", {})
	if stored_compartment_roles is Dictionary:
		for compartment_key in stored_compartment_roles:
			var role_value: Variant = stored_compartment_roles[compartment_key]
			if role_value is String and GOLIATH_COMPARTMENT_ROLES.has(role_value):
				clean_compartment_roles[str(compartment_key)] = role_value
	goliath["compartment_roles"] = clean_compartment_roles
	var clean_compartment_doors: Dictionary = {}
	var stored_compartment_doors: Variant = goliath.get("compartment_doors", {})
	if stored_compartment_doors is Dictionary:
		for door_key in stored_compartment_doors:
			if typeof(stored_compartment_doors[door_key]) == TYPE_BOOL:
				clean_compartment_doors[str(door_key)] = stored_compartment_doors[door_key]
	goliath["compartment_doors"] = clean_compartment_doors
	var clean_partition_positions: Dictionary = {}
	var stored_partition_positions: Variant = goliath.get("compartment_partition_positions", {})
	if stored_partition_positions is Dictionary:
		for partition_key in stored_partition_positions:
			var partition_value: Variant = stored_partition_positions[partition_key]
			if not partition_value is Array:
				continue
			var clean_partition: Array[float] = []
			var partition_valid := true
			for raw_position in partition_value:
				if (typeof(raw_position) != TYPE_INT and typeof(raw_position) != TYPE_FLOAT) or not is_finite(float(raw_position)):
					partition_valid = false
					break
				clean_partition.append(float(raw_position))
			if partition_valid:
				clean_partition_positions[str(partition_key)] = clean_partition
	goliath["compartment_partition_positions"] = clean_partition_positions
	var allowed_vertical_links: Array[String] = ["DECK ELEVATOR"]
	for object_name in GOLIATH_INTERIOR_OBJECT_CATALOG.keys():
		if GOLIATH_INTERIOR_OBJECT_CATALOG[object_name].has("connector_type"):
			allowed_vertical_links.append(str(object_name))
	var stored_vertical_links: Variant = goliath.get("compartment_vertical_links", {})
	var clean_vertical_links: Dictionary = {}
	if stored_vertical_links is Dictionary:
		for link_name in stored_vertical_links:
			var clean_link_name := str(link_name)
			var link_state: Variant = stored_vertical_links[link_name]
			if allowed_vertical_links.has(clean_link_name) and typeof(link_state) == TYPE_BOOL:
				clean_vertical_links[clean_link_name] = link_state
	goliath["compartment_vertical_links"] = clean_vertical_links
	goliath["rooms_unlocked"] = clampi(int(goliath.get("rooms_unlocked", 3)), 1, 64)
	for stat_name in ["vision", "fabrication", "resource_intake"]:
		goliath[stat_name] = clampi(int(goliath.get(stat_name, 1)), 1, 10)
	owned_products = _sanitize_profile_string_array(cfg.get_value("profile", "owned_products", owned_products), 512)
	commissioned_products.clear()
	var stored_commissioned_products: Variant = cfg.get_value("profile", "commissioned_products", [])
	if stored_commissioned_products is Array:
		for stored_product in stored_commissioned_products:
			if stored_product is Dictionary and _commissioned_product_valid(stored_product):
				commissioned_products.append(stored_product.duplicate(true))
	bounty_wins = clampi(int(cfg.get_value("profile", "bounty_wins", bounty_wins)), 0, 999999)
	bounty_losses = clampi(int(cfg.get_value("profile", "bounty_losses", bounty_losses)), 0, 999999)
	bounty_streak = clampi(int(cfg.get_value("profile", "bounty_streak", bounty_streak)), 0, 999999)
	bounty_best_streak = clampi(int(cfg.get_value("profile", "bounty_best_streak", bounty_best_streak)), 0, 999999)
	mission_count = clampi(int(cfg.get_value("profile", "mission_count", mission_count)), 0, 999999)
	active_mission = str(cfg.get_value("profile", "active_mission", active_mission))
	active_mission_variant = str(cfg.get_value("profile", "active_mission_variant", active_mission_variant))
	mission_day = str(cfg.get_value("profile", "mission_day", mission_day))
	mission_used_today = bool(cfg.get_value("profile", "mission_used_today", mission_used_today))
	completed_missions = _sanitize_profile_string_array(cfg.get_value("profile", "completed_missions", completed_missions), 512)
	pilot_integrity = clampi(int(cfg.get_value("profile", "pilot_integrity", pilot_integrity)), 0, 100)
	goliath_integrity = clampi(int(cfg.get_value("profile", "goliath_integrity", goliath_integrity)), 0, 100)
	breach_active = bool(cfg.get_value("profile", "breach_active", breach_active))
	breach_wave = clampi(int(cfg.get_value("profile", "breach_wave", breach_wave)), 1, 3)
	morrow_rapport = clampi(int(cfg.get_value("profile", "morrow_rapport", morrow_rapport)), 0, 100)
	morrow_arc_stage = clampi(int(cfg.get_value("profile", "morrow_arc_stage", morrow_development_stage_for_rapport(morrow_rapport))), 0, 3)
	morrow_arc_stage = maxi(morrow_arc_stage, morrow_development_stage_for_rapport(morrow_rapport))
	morrow_history.clear()
	for event in _sanitize_profile_string_array(cfg.get_value("profile", "morrow_history", []), 200):
		morrow_history.append(event)
	jockey_skill_unlocks.clear()
	for skill_id in _sanitize_profile_string_array(cfg.get_value("profile", "jockey_skill_unlocks", []), 128):
		jockey_skill_unlocks.append(skill_id)
	pending_generated_content.clear()
	for content in cfg.get_value("profile", "pending_generated_content", []):
		if typeof(content) == TYPE_DICTIONARY:
			pending_generated_content.append((content as Dictionary).duplicate(true))
	approved_generated_content.clear()
	for content in cfg.get_value("profile", "approved_generated_content", []):
		if typeof(content) == TYPE_DICTIONARY:
			approved_generated_content.append((content as Dictionary).duplicate(true))
	var stored_npc_outcomes: Variant = cfg.get_value("profile", "generated_npc_outcomes", {})
	generated_npc_outcomes = stored_npc_outcomes.duplicate(true) if typeof(stored_npc_outcomes) == TYPE_DICTIONARY else {}
	generated_npc_recon_regions = _sanitize_profile_string_array(cfg.get_value("profile", "generated_npc_recon_regions", []), 3)
	var stored_custom_courses: Variant = cfg.get_value("profile", "custom_courses", {})
	custom_courses = _sanitize_saved_custom_courses(stored_custom_courses)
	var stored_part_mastery: Variant = cfg.get_value("profile", "manufacturer_part_mastery", {})
	manufacturer_part_mastery = stored_part_mastery.duplicate(true) if typeof(stored_part_mastery) == TYPE_DICTIONARY else {}
	for mastery_id in manufacturer_part_mastery.keys():
		var mastery_entry: Variant = manufacturer_part_mastery[mastery_id]
		if typeof(mastery_entry) == TYPE_INT or typeof(mastery_entry) == TYPE_FLOAT:
			manufacturer_part_mastery[mastery_id] = clampi(int(mastery_entry), 0, 10000)
		else:
			manufacturer_part_mastery.erase(mastery_id)
	investigation_notes.clear()
	resolved_investigation_cases.clear()
	for case_id in cfg.get_value("profile", "resolved_investigation_cases", []):
		resolved_investigation_cases.append(str(case_id))
	for note in cfg.get_value("profile", "investigation_notes", []):
		if typeof(note) == TYPE_DICTIONARY:
			investigation_notes.append((note as Dictionary).duplicate(true))
	for stat in ["vision", "fabrication", "resource_intake"]:
		if not goliath.has(stat):
			goliath[stat] = 1
	_unlock_available_jockey_capstones()

func queue_generated_content(content: Dictionary) -> bool:
	var content_id := str(content.get("id", "")).strip_edges()
	if content_id.is_empty() or content.has("review_status") or not _generated_candidate_valid(content):
		return false
	for existing in pending_generated_content:
		if str(existing.get("id", "")) == content_id:
			return false
	for approved in approved_generated_content:
		if str(approved.get("id", "")) == content_id:
			return false
	var previous_pending := pending_generated_content.duplicate(true)
	var queued_content := content.duplicate(true)
	queued_content["review_status"] = "PENDING OWNER REVIEW"
	pending_generated_content.append(queued_content)
	while pending_generated_content.size() > 100:
		pending_generated_content.remove_at(0)
	if not save_profile():
		pending_generated_content = previous_pending
		return false
	return true

func _generated_candidate_valid(content: Dictionary) -> bool:
	var framework := WorldContentFramework.new()
	var validation := framework.validate_complete_candidate(content)
	return bool(validation.get("valid", false))

func approve_generated_content(content_id: String) -> bool:
	var clean_id := content_id.strip_edges()
	if clean_id.is_empty():
		return false
	for approved in approved_generated_content:
		if str(approved.get("id", "")) == clean_id:
			return false
	for index in range(pending_generated_content.size()):
		var candidate: Dictionary = pending_generated_content[index].duplicate(true)
		if str(candidate.get("id", "")) != clean_id:
			continue
		if not _generated_candidate_valid(candidate):
			return false
		var previous_pending := pending_generated_content.duplicate(true)
		var previous_approved := approved_generated_content.duplicate(true)
		candidate["review_status"] = "OWNER APPROVED"
		approved_generated_content.append(candidate)
		while approved_generated_content.size() > 100:
			approved_generated_content.remove_at(0)
		pending_generated_content.remove_at(index)
		if not save_profile():
			pending_generated_content = previous_pending
			approved_generated_content = previous_approved
			return false
		return true
	return false

func approved_generated_deployments() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_content:
		if not ["MISSION", "BOSS", "STAGE"].has(str(content.get("category", ""))) or not _generated_candidate_valid(content):
			continue
		output.append(content.duplicate(true))
	return output

func approved_generated_missions() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_deployments():
		if str(content.get("category", "")) == "MISSION":
			output.append(content)
	return output

func approved_generated_bosses() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_deployments():
		if str(content.get("category", "")) == "BOSS":
			output.append(content)
	return output

func approved_generated_stages() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_deployments():
		if str(content.get("category", "")) == "STAGE":
			output.append(content)
	return output

func approved_generated_npcs() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_content:
		if str(content.get("category", "")) == "NPC" and _generated_candidate_valid(content):
			output.append(content.duplicate(true))
	return output

func generated_npc_opportunity_outcome(npc_id: String) -> Dictionary:
	var outcome: Variant = generated_npc_outcomes.get(npc_id, {})
	return outcome.duplicate(true) if typeof(outcome) == TYPE_DICTIONARY else {}

func resolve_generated_npc_opportunity(npc_id: String, choice: String) -> bool:
	var clean_id := npc_id.strip_edges()
	if clean_id.is_empty() or generated_npc_outcomes.has(clean_id) or not ["SUPPORT", "SALVAGE", "TRAIN", "RECON"].has(choice):
		return false
	for npc in approved_generated_npcs():
		if str(npc.get("id", "")) != clean_id:
			continue
		var organization_id := ""
		match str(npc.get("location_id", "")):
			"kestrel_reach": organization_id = "kestrel_relay_authority"
			"vanta_reach": organization_id = "vanta_salvage_cooperative"
			"ashfall": organization_id = "ashfall_freehold"
			_: return false
		if not organization_standing.has(organization_id):
			return false
		var previous_credits := credits
		var previous_organization_standing := organization_standing.duplicate(true)
		var previous_location_support := location_support.duplicate(true)
		var previous_owned_products := owned_products.duplicate(true)
		var previous_generated_npc_outcomes := generated_npc_outcomes.duplicate(true)
		var previous_generated_npc_recon_regions := generated_npc_recon_regions.duplicate(true)
		var previous_jockey := jockey.duplicate(true)
		var previous_jockey_skill_unlocks := jockey_skill_unlocks.duplicate(true)
		var previous_morrow_history := morrow_history.duplicate()
		var previous_morrow_rapport := morrow_rapport
		var previous_morrow_arc_stage := morrow_arc_stage
		var summary := ""
		var support_id := ""
		var standing_product := ""
		match organization_id:
			"kestrel_relay_authority":
				support_id = "kestrel_relay_authority"
				standing_product = "kestrel_wisp_frame"
			"vanta_salvage_cooperative":
				support_id = "vanta_salvage_cooperative"
				standing_product = "vanta_surveyor_head"
			"ashfall_freehold":
				support_id = "ashfall_foundry_freehold"
				standing_product = "ashfall_bastion_frame"
		if choice == "SUPPORT":
			var standing_before := organization_reputation(organization_id)
			organization_standing[organization_id] = mini(20, standing_before + 2)
			var standing_gain := organization_reputation(organization_id) - standing_before
			credits += 25
			summary = "You committed resources to the local organization. Standing increased by %d and 25 credits were issued for the field work." % standing_gain
			if organization_reputation(organization_id) >= 5:
				if support_id != "" and not location_support.has(support_id):
					location_support.append(support_id)
				if standing_product != "" and not owned_products.has(standing_product):
					owned_products.append(standing_product)
				summary += " Standing threshold met: regional support is available and %s was added to your equipment inventory." % standing_product.replace("_", " ").to_upper()
		elif choice == "SALVAGE":
			credits += 70
			summary = "You accepted the recoverable salvage instead of making a standing commitment. 70 credits were issued."
		elif choice == "RECON":
			var region_id := str(npc.get("location_id", ""))
			if not ["kestrel_reach", "vanta_reach", "ashfall"].has(region_id) or generated_npc_recon_regions.has(region_id):
				return false
			generated_npc_recon_regions.append(region_id)
			var recon_standing_before := organization_reputation(organization_id)
			organization_standing[organization_id] = mini(20, recon_standing_before + 1)
			credits += 20
			summary = "You funded a local reconnaissance sweep. Regional patrol intelligence is now active across %s; standing increased by %d and 20 credits were issued." % [str(npc.get("location_name", region_id)), organization_reputation(organization_id) - recon_standing_before]
			if organization_reputation(organization_id) >= 5:
				if support_id != "" and not location_support.has(support_id):
					location_support.append(support_id)
				if standing_product != "" and not owned_products.has(standing_product):
					owned_products.append(standing_product)
				summary += " Standing threshold met: regional support and %s were unlocked." % standing_product.replace("_", " ").to_upper()
		else:
			var role := str(npc.get("role", ""))
			var primary_stat := "mind"
			var secondary_stat := "perception"
			match role:
				"Relay Engineer", "Signal Auditor", "Civic Relay Steward", "Signal Forensics Analyst":
					primary_stat = "mind"
					secondary_stat = "perception"
				"Patrol Coordinator", "Tether Cartographer":
					primary_stat = "perception"
					secondary_stat = "mind"
				"Salvage Broker", "Wreck Pilot", "Recovery Specialist":
					primary_stat = "body"
					secondary_stat = "perception"
				"Salvage Rig Mechanic", "Foundry Quartermaster", "Furnace Technician":
					primary_stat = "body"
					secondary_stat = "mind"
				"Freehold Liaison", "Alloy Inspector":
					primary_stat = "mind"
					secondary_stat = "perception"
				"Shift Safety Marshal":
					primary_stat = "body"
					secondary_stat = "perception"
				_:
					match str(npc.get("location_id", "")):
						"kestrel_reach":
							primary_stat = "perception"
							secondary_stat = "mind"
						"vanta_reach":
							primary_stat = "body"
							secondary_stat = "perception"
						"ashfall":
							primary_stat = "body"
							secondary_stat = "mind"
			award_jockey_experience(primary_stat, 35, false)
			award_jockey_experience(secondary_stat, 20, false)
			credits += 15
			summary = "You traded the immediate salvage windfall for field instruction from %s. Jockey training awarded: %s +35 XP, %s +20 XP, and 15 credits." % [role, primary_stat.to_upper(), secondary_stat.to_upper()]
		generated_npc_outcomes[clean_id] = {"choice":choice,"summary":summary,"organization_id":organization_id}
		record_morrow_event("Local contact opportunity resolved: " + str(npc.get("name", clean_id)) + " // " + choice, 1)
		if not save_profile():
			credits = previous_credits
			organization_standing = previous_organization_standing
			location_support = previous_location_support
			owned_products = previous_owned_products
			generated_npc_outcomes = previous_generated_npc_outcomes
			generated_npc_recon_regions = previous_generated_npc_recon_regions
			jockey = previous_jockey
			jockey_skill_unlocks = previous_jockey_skill_unlocks
			morrow_history = previous_morrow_history
			morrow_rapport = previous_morrow_rapport
			morrow_arc_stage = previous_morrow_arc_stage
			return false
		return true
	return false

func approved_generated_manufacturers() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for content in approved_generated_content:
		if str(content.get("category", "")) == "MANUFACTURER" and _generated_candidate_valid(content):
			output.append(content.duplicate(true))
	return output

func approved_generated_deployment(mission_id: String) -> Dictionary:
	for content in approved_generated_deployments():
		if str(content.get("id", "")) == mission_id:
			return content
	return {}

func approved_generated_mission(mission_id: String) -> Dictionary:
	var content := approved_generated_deployment(mission_id)
	return content if str(content.get("category", "")) == "MISSION" else {}

func reject_generated_content(content_id: String) -> bool:
	var clean_id := content_id.strip_edges()
	if clean_id.is_empty():
		return false
	for index in range(pending_generated_content.size()):
		if str(pending_generated_content[index].get("id", "")) == clean_id:
			var previous_pending := pending_generated_content.duplicate(true)
			pending_generated_content.remove_at(index)
			if not save_profile():
				pending_generated_content = previous_pending
				return false
			return true
	return false

func approved_generated_content_summary() -> String:
	if approved_generated_content.is_empty():
		return "No generated content has been approved."
	var lines: Array[String] = []
	for content in approved_generated_content:
		lines.append("%s // %s // %s" % [str(content.get("category", "UNKNOWN")), str(content.get("location_name", "UNASSIGNED")), str(content.get("title", "UNTITLED"))])
	return "\n".join(lines)

func pending_generated_content_summary() -> String:
	if pending_generated_content.is_empty():
		return "No generated content is awaiting review."
	var lines: Array[String] = []
	for content in pending_generated_content:
		lines.append("%s // %s // %s" % [str(content.get("category", "UNKNOWN")), str(content.get("location_name", "UNASSIGNED")), str(content.get("title", "UNTITLED"))])
	return "\n".join(lines)

func get_mech_move_elements() -> Array[String]:
	var result: Array[String] = []
	for i in range(MOVE_SLOT_NAMES.size()):
		result.append("Neutral")
	var stored: Array = mech.get("move_elements", ["Neutral", "Neutral", "Neutral", "Neutral"])
	if stored.size() <= 4:
		if stored.size() > 0: result[0] = str(stored[0])
		if stored.size() > 1: result[4] = str(stored[1])
		if stored.size() > 2: result[2] = str(stored[2])
		if stored.size() > 3: result[3] = str(stored[3])
	else:
		for i in range(mini(stored.size(), result.size())):
			result[i] = str(stored[i])
	for i in range(result.size()):
		if not ELEMENTAL_VARIANTS.has(result[i]):
			result[i] = "Neutral"
	return result

func get_mech_pogo_moves() -> Array[bool]:
	var result: Array[bool] = []
	for i in range(MOVE_SLOT_NAMES.size()):
		result.append(false)
	var stored: Array = mech.get("pogo_moves", [false, false, false, false])
	if stored.size() <= 4:
		if stored.size() > 0: result[0] = bool(stored[0])
		if stored.size() > 1: result[4] = bool(stored[1])
		if stored.size() > 2: result[2] = bool(stored[2])
		if stored.size() > 3: result[3] = bool(stored[3])
	else:
		for i in range(mini(stored.size(), result.size())):
			result[i] = bool(stored[i])
	return result

func set_mech_move_element(slot: int, element: String) -> void:
	if slot < 0 or slot >= MOVE_SLOT_NAMES.size() or not ELEMENTAL_VARIANTS.has(element):
		return
	var elements := get_mech_move_elements()
	elements[slot] = element
	mech["move_elements"] = elements
	save_profile()

func set_mech_pogo_move(slot: int, enabled: bool) -> void:
	if slot < 0 or slot >= MOVE_SLOT_NAMES.size():
		return
	var moves := get_full_mech_moves()
	if slot >= 15 or not move_is_pogo_eligible(moves[slot]):
		enabled = false
	var pogo := get_mech_pogo_moves()
	pogo[slot] = enabled
	mech["pogo_moves"] = pogo
	save_profile()

func move_element_color(element: String) -> Color:
	var colors := {"Arc":"#8bd8ff","Ember":"#ff875d","Frost":"#9deaff","Storm":"#f6df78","Void":"#a78bfa","Radiant":"#fff2a1","Umbral":"#8b79a8","Plasma":"#ff6fe0","Tidal":"#4ccce0","Terra":"#b7a06a","Gale":"#a4e6c3","Crystal":"#c5b8ff","Solar":"#ffb347","Lunar":"#b8c9ff","Chrono":"#72f0d4"}
	return Color(str(colors.get(element, "#e7f3ff")))

func move_is_pogo_eligible(move_name: String) -> bool:
	return POGO_ELIGIBLE.has(move_name)

func jockey_level(stat: String) -> int:
	return clampi(int(jockey.get(stat, 1)), 1, 5)

func jockey_skill_node_data() -> Array[Dictionary]:
	return [
		{"id":"signal_cartography","branch":"PERCEPTION","name":"Signal Cartography","location":"Kestrel Reach","description":"Completing the relay-restoration operation teaches the Jockey to read hostile signal gaps.","effect":"Pilot Mech threat-detection range +12%.","unlock_basis":"Complete the Kestrel Reach regional operation."},
		{"id":"threat_signature_analysis","branch":"PERCEPTION","name":"Threat Signature Analysis","location":"FIELD EXPERIENCE","description":"Repeated reconnaissance work teaches the Jockey to distinguish active threats from background signal noise.","effect":"Pilot Mech threat-detection range +15%.","unlock_basis":"Reach Perception level 3 through field experience."},
		{"id":"multi_spectrum_tracking","branch":"PERCEPTION","name":"Multi-Spectrum Tracking","location":"FIELD EXPERIENCE","description":"Advanced sensor interpretation combines weak signatures across multiple channels to reveal threats beyond ordinary visual confirmation.","effect":"Pilot Mech threat-detection range +10%.","unlock_basis":"Reach Perception level 4 through field experience."},
		{"id":"predictive_target_reading","branch":"PERCEPTION","name":"Predictive Target Reading","location":"FIELD EXPERIENCE","description":"Veteran reconnaissance turns movement patterns into early threat predictions and more reliable target acquisition.","effect":"Pilot Mech threat-detection range +10%.","unlock_basis":"Reach Perception level 5 through field experience."},
		{"id":"salvage_logistics","branch":"MIND","name":"Salvage Logistics","location":"Vanta Reach","description":"The wreck-recovery operation develops rapid resource assessment and deployment planning.","effect":"Collected material-orb energy +10%.","unlock_basis":"Complete the Vanta Reach regional operation."},
		{"id":"command_cycle_optimization","branch":"MIND","name":"Command Cycle Optimization","location":"FIELD EXPERIENCE","description":"Repeated deployment planning improves command-cycle timing and reduces wasted decision latency.","effect":"Goliath command energy regeneration +12%.","unlock_basis":"Reach Mind level 3 through field experience."},
		{"id":"rapid_command_cycling","branch":"MIND","name":"Rapid Command Cycling","location":"FIELD EXPERIENCE","description":"Experienced command operators reduce idle transitions between deployment decisions without bypassing resource limits.","effect":"Goliath command energy regeneration +10%.","unlock_basis":"Reach Mind level 4 through field experience."},
		{"id":"operational_reserve","branch":"MIND","name":"Operational Reserve","location":"FIELD EXPERIENCE","description":"Expert command planning maintains a steadier reserve flow during prolonged engagements.","effect":"Goliath command energy regeneration +10%.","unlock_basis":"Reach Mind level 5 through field experience."},
		{"id":"breach_conditioning","branch":"BODY","name":"Breach Conditioning","location":"Ashfall","description":"The foundry-sabotage operation builds the physical discipline required to survive close-quarters pressure.","effect":"Incoming Pilot Mech damage reduced by a further 8%.","unlock_basis":"Complete the Ashfall regional operation."},
		{"id":"field_repair_protocol","branch":"BODY","name":"Field Repair Protocol","location":"FIELD EXPERIENCE","description":"Repeated maintenance and recovery work teaches the Jockey to prioritize critical repairs and use available materials efficiently.","effect":"Repair Gantry credit efficiency +15%.","unlock_basis":"Reach Body level 3 through field experience."},
		{"id":"adaptive_repair_technique","branch":"BODY","name":"Adaptive Repair Technique","location":"FIELD EXPERIENCE","description":"Advanced maintenance practice improves material selection and reduces wasted repair effort under pressure.","effect":"Repair Gantry credit efficiency +10%.","unlock_basis":"Reach Body level 4 through field experience."},
		{"id":"breach_endurance","branch":"BODY","name":"Breach Endurance","location":"FIELD EXPERIENCE","description":"Elite Jockey conditioning improves resilience during sustained close-quarters engagements.","effect":"Incoming Pilot Mech damage reduced by a further 5%.","unlock_basis":"Reach Body level 5 through field experience."},
		{"id":"titan_protocol","branch":"BODY","name":"Titan Protocol","location":"CAPSTONE // BODY","description":"Complete mastery of close-quarters survival turns every repair, guard and recovery lesson into a unified defensive doctrine.","effect":"Incoming Pilot Mech damage reduced by a further 8%.","unlock_basis":"Reach Body level 5 and complete the Ashfall regional operation.","capstone":true},
		{"id":"command_overdrive","branch":"MIND","name":"Command Overdrive","location":"CAPSTONE // MIND","description":"The Jockey coordinates deployment windows, energy reserves and squad timing as one continuous command cycle.","effect":"Goliath command energy regeneration +15%.","unlock_basis":"Reach Mind level 5 and complete the Vanta Reach regional operation.","capstone":true},
		{"id":"predictive_combat_matrix","branch":"PERCEPTION","name":"Predictive Combat Matrix","location":"CAPSTONE // PERCEPTION","description":"Sensor interpretation and combat pattern recognition combine into an early-warning model for high-threat encounters.","effect":"Threat-detection range +15% and boss attack telegraphs +0.15 seconds.","unlock_basis":"Reach Perception level 5 and complete the Kestrel Reach regional operation.","capstone":true}
	]

func jockey_skill_node_unlocked(skill_id: String) -> bool:
	return jockey_skill_unlocks.has(skill_id)

func unlock_jockey_skill(skill_id: String, persist: bool = true) -> bool:
	var valid_ids := ["signal_cartography", "salvage_logistics", "breach_conditioning", "threat_signature_analysis", "command_cycle_optimization", "field_repair_protocol", "multi_spectrum_tracking", "predictive_target_reading", "rapid_command_cycling", "operational_reserve", "adaptive_repair_technique", "breach_endurance", "titan_protocol", "command_overdrive", "predictive_combat_matrix"]
	if not valid_ids.has(skill_id) or jockey_skill_unlocks.has(skill_id):
		return false
	if ["titan_protocol", "command_overdrive", "predictive_combat_matrix"].has(skill_id):
		return false
	jockey_skill_unlocks.append(skill_id)
	record_morrow_event("Jockey skill node unlocked: " + skill_id.replace("_", " "), 1, persist)
	_unlock_available_jockey_capstones(persist)
	if persist:
		save_profile()
	return true

func _unlock_available_jockey_capstones(persist: bool = true) -> void:
	var capstone_requirements := {
		"titan_protocol":{"stat":"body","regional":"breach_conditioning"},
		"command_overdrive":{"stat":"mind","regional":"salvage_logistics"},
		"predictive_combat_matrix":{"stat":"perception","regional":"signal_cartography"}
	}
	for capstone_id in capstone_requirements:
		var requirement: Dictionary = capstone_requirements[capstone_id]
		if jockey_level(str(requirement["stat"])) >= 5 and jockey_skill_node_unlocked(str(requirement["regional"])) and not jockey_skill_node_unlocked(str(capstone_id)):
			jockey_skill_unlocks.append(str(capstone_id))
			record_morrow_event("Jockey capstone unlocked: " + str(capstone_id).replace("_", " "), 2, persist)

func jockey_sensor_multiplier() -> float:
	var multiplier := 1.12 if jockey_skill_node_unlocked("signal_cartography") else 1.0
	for skill_id in ["threat_signature_analysis", "multi_spectrum_tracking", "predictive_target_reading"]:
		if jockey_skill_node_unlocked(skill_id):
			multiplier *= 1.15 if skill_id == "threat_signature_analysis" else 1.10
	if jockey_skill_node_unlocked("predictive_combat_matrix"):
		multiplier *= 1.15
	multiplier *= goliath_compartment_role_multiplier("SENSOR")
	return multiplier

func jockey_resource_multiplier() -> float:
	var multiplier := 1.10 if jockey_skill_node_unlocked("salvage_logistics") else 1.0
	multiplier *= goliath_compartment_role_multiplier("CARGO")
	return multiplier

func jockey_command_regen_multiplier() -> float:
	var multiplier := 1.12 if jockey_skill_node_unlocked("command_cycle_optimization") else 1.0
	for skill_id in ["rapid_command_cycling", "operational_reserve"]:
		if jockey_skill_node_unlocked(skill_id):
			multiplier *= 1.10
	if jockey_skill_node_unlocked("command_overdrive"):
		multiplier *= 1.15
	multiplier *= goliath_compartment_role_multiplier("COMMAND") * goliath_compartment_role_multiplier("POWER")
	return multiplier

func jockey_repair_multiplier() -> float:
	var multiplier := 1.15 if jockey_skill_node_unlocked("field_repair_protocol") else 1.0
	if jockey_skill_node_unlocked("adaptive_repair_technique"):
		multiplier *= 1.10
	multiplier *= goliath_compartment_role_multiplier("REPAIR") * goliath_compartment_role_multiplier("MEDICAL") * goliath_compartment_role_multiplier("UTILITY")
	return multiplier

func jockey_damage_multiplier() -> float:
	var multiplier := 1.0 - float(jockey_level("body") - 1) * 0.02
	if jockey_skill_node_unlocked("breach_conditioning"):
		multiplier *= 0.92
	if jockey_skill_node_unlocked("breach_endurance"):
		multiplier *= 0.95
	if jockey_skill_node_unlocked("titan_protocol"):
		multiplier *= 0.92
	return multiplier

func jockey_experience(stat: String) -> int:
	return maxi(0, int(jockey.get(stat + "_xp", 0)))

func award_jockey_experience(stat: String, amount: int, persist: bool = true) -> void:
	if not ["body", "mind", "perception"].has(stat) or amount <= 0:
		return
	var xp_key := stat + "_xp"
	var adjusted_amount := maxi(1, roundi(float(amount) * goliath_compartment_role_multiplier("CREW")))
	jockey[xp_key] = int(jockey.get(xp_key, 0)) + adjusted_amount
	while jockey_level(stat) < 5 and int(jockey[xp_key]) >= jockey_level(stat) * 100:
		jockey[xp_key] = int(jockey[xp_key]) - jockey_level(stat) * 100
		jockey[stat] = jockey_level(stat) + 1
	var level_nodes := {
		"body": {3:"field_repair_protocol",4:"adaptive_repair_technique",5:"breach_endurance"},
		"mind": {3:"command_cycle_optimization",4:"rapid_command_cycling",5:"operational_reserve"},
		"perception": {3:"threat_signature_analysis",4:"multi_spectrum_tracking",5:"predictive_target_reading"}
	}
	var unlocked_for_stat: Dictionary = level_nodes.get(stat, {})
	for required_level in [3, 4, 5]:
		if jockey_level(stat) >= required_level:
			unlock_jockey_skill(str(unlocked_for_stat.get(required_level, "")), persist)
	_unlock_available_jockey_capstones(persist)
	if persist:
		save_profile()

func move_catalog_names() -> Array:
	return MOVE_CATALOG.keys()

func move_data(move_name: String) -> Dictionary:
	var move: Dictionary = (MOVE_CATALOG.get(move_name, MOVE_CATALOG["Driving Palm"]) as Dictionary).duplicate(true)
	var kind := str(move.get("kind", "MELEE"))
	var total_frames := maxi(1, roundi(float(move["cooldown"]) * 60.0))
	var profile: Array = MOVE_FRAME_PROFILES.get(move_name, [6, 4, float(move["reach"]) * 1.2, 72.0, 0.55, -8.0, 0.0])
	var startup_frames := clampi(int(profile[0]), 1, total_frames - 1)
	var active_frames := clampi(int(profile[1]), 1, maxi(1, total_frames - startup_frames))
	move["id"] = move_name.to_lower().replace(" ", "_")
	move["kind"] = kind
	move["cooldown_frames"] = total_frames
	move["startup_frames"] = startup_frames
	move["active_frames"] = active_frames
	move["recovery_frames"] = maxi(0, total_frames - startup_frames - active_frames)
	move["hitbox"] = {"width":float(profile[2]),"height":float(profile[3]),"offset":Vector2(float(move["reach"]) * float(profile[4]), float(profile[5]))}
	move["strike_part"] = "LEG" if move_name in ["Reverse Heel", "Ground Pulse", "Meteor Drop", "Sliding Rush", "Groundbreaker", "Rising Talon", "Shockwave Kick", "Falling Star", "Ember Sweep", "Quake Driver"] else "ARM"
	move["movement"] = Vector2(float(profile[6]), 0.0)
	move["pogo_delay_frames"] = 10
	move["pogo_damage_multiplier"] = 1.5
	move["elemental_visual_only"] = true
	if kind in ["PROJECTILE", "BARRAGE"]:
		move["projectile_properties"] = {"speed":float(move.get("projectile_speed", 480.0)),"radius":float(move.get("projectile_radius", 10.0))}
	if kind == "TRAP":
		move["trap_properties"] = {"radius":float(move.get("trap_radius", 44.0)),"life":float(move.get("trap_life", 1.8))}
	return move

func get_full_mech_moves() -> Array[String]:
	var result: Array[String] = DEFAULT_MOVE_LOADOUT.duplicate()
	var stored: Array = mech.get("moves", DEFAULT_MOVE_LOADOUT)
	if stored.size() <= 4:
		if stored.size() > 0: result[0] = str(stored[0])
		if stored.size() > 1: result[4] = str(stored[1])
		if stored.size() > 2: result[2] = str(stored[2])
		if stored.size() > 3: result[3] = str(stored[3])
	else:
		for i in range(MOVE_SLOT_NAMES.size()):
			if i < stored.size():
				result[i] = str(stored[i])
	for i in range(result.size()):
		if not MOVE_CATALOG.has(result[i]):
			result[i] = DEFAULT_MOVE_LOADOUT[i]
	return result

func get_mech_moves() -> Array[String]:
	var full := get_full_mech_moves()
	return [full[0], full[4], full[2], full[3]]

func set_mech_move(slot: int, move_name: String) -> void:
	if slot < 0 or slot >= MOVE_SLOT_NAMES.size() or not MOVE_CATALOG.has(move_name):
		return
	var moves := get_full_mech_moves()
	moves[slot] = move_name
	mech["moves"] = moves
	save_profile()

func is_mech_part_unlocked(slot: String, part: String) -> bool:
	for product in commissioned_products:
		var dynamic_equip: Dictionary = product.get("equip", {})
		if str(dynamic_equip.get(slot, "")) == part:
			return owned_products.has(str(product.get("id", "")))
	var product_id := ""
	match slot:
		"frame":
			if part == "NOVA": return true
			if part == "SCOUT": product_id = "kestrel_wisp_frame"
			elif part == "TANK": product_id = "ashfall_bastion_frame"
			elif part == "RANGER": product_id = "kestrel_ranger_frame"
			elif part == "STRIDER": product_id = "kestrel_strider_frame"
			elif part == "SIEGE": product_id = "ashfall_siege_frame"
			elif part == "SKYWEAVE": product_id = "kestrel_skyweave_frame"
			elif part == "PATCHWORK": product_id = "vanta_patchwork_frame"
			elif part == "BREACHBREAKER": product_id = "ashfall_breachbreaker_frame"
		"head":
			if part == "PRISM": product_id = "kestrel_prism_optic"
			elif part == "MOSAIC": product_id = "vanta_mosaic_optic"
			elif part == "ECHO": product_id = "kestrel_echo_optic"
			else: return true
		"arms":
			if part == "MK-1": return true
			if part == "MK-2": product_id = "vanta_flux_arms"
			elif part == "MK-3": product_id = "ashfall_hammer_arms"
			elif part == "MK-4": product_id = "ashfall_mk4_arms"
			elif part == "MK-5": product_id = "ashfall_mk5_arms"
			elif part == "MK-6": product_id = "ashfall_mk6_arms"
			elif part == "MK-7": product_id = "vanta_fieldweave_arms"
		"legs":
			if part == "STANDARD": return true
			if part == "VECTOR": product_id = "kestrel_vector_legs"
			elif part == "HOVER": product_id = "vanta_drift_legs"
			elif part == "ANCHOR": product_id = "ashfall_anchor_legs"
			elif part == "CRAWLER": product_id = "vanta_crawler_legs"
			elif part == "AERO": product_id = "kestrel_aero_legs"
			elif part == "MAG-LOCK": product_id = "vanta_mag_anchor_legs"
			elif part == "RAMPART": product_id = "ashfall_rampart_legs"
		"core":
			if part == "MK-1": return true
			if part == "MK-2": product_id = "vanta_surveyor_core"
			elif part == "MK-3": product_id = "ashfall_forge_core"
			elif part == "MK-4": product_id = "ashfall_mk4_core"
			elif part == "MK-5": product_id = "vanta_reclaimer_core"
			elif part == "MK-6": product_id = "ashfall_mk6_core"
			elif part == "MK-7": product_id = "kestrel_vectorlight_core"
		_:
			return true
	return product_id != "" and owned_products.has(product_id)

func manufacturer_product_for_part(category: String, part_name: String) -> Dictionary:
	var equip_key := ""
	match category:
		"FRAME": equip_key = "frame"
		"HEAD": equip_key = "head"
		"ARMS": equip_key = "arms"
		"LEGS": equip_key = "legs"
		"CORE": equip_key = "core"
	if equip_key.is_empty():
		return {}
	for product in manufacturer_products():
		var equip: Dictionary = product.get("equip", {})
		if str(product.get("category", "")) == category and str(equip.get(equip_key, "")) == part_name:
			return product.duplicate(true)
	return {}

func calculate_mech_stats(frame_name: String, legs_name: String, core_name: String, arms_name: String, head_name: String = "VISOR") -> Dictionary:
	var frame_data := {"SCOUT":{"speed":1.0,"weight":1.0,"jump":1.0},"TANK":{"speed":0.86,"weight":1.2,"jump":0.86},"NOVA":{"speed":1.0,"weight":1.0,"jump":1.05},"RANGER":{"speed":1.08,"weight":0.94,"jump":1.08},"STRIDER":{"speed":1.12,"weight":0.92,"jump":1.15},"SIEGE":{"speed":0.78,"weight":1.34,"jump":0.82},"SKYWEAVE":{"speed":1.16,"weight":0.88,"jump":1.2},"PATCHWORK":{"speed":0.96,"weight":1.08,"jump":1.03},"BREACHBREAKER":{"speed":0.82,"weight":1.42,"jump":0.78},"AEROLANCE":{"speed":1.14,"weight":0.88,"jump":1.2},"BULWARK":{"speed":0.88,"weight":1.25,"jump":0.86}}
	var leg_data := {"STANDARD":{"speed":1.0,"weight":1.0,"jump":1.0,"stride":1.0,"stance":1.0},"VECTOR":{"speed":1.08,"weight":0.98,"jump":1.05,"stride":1.08,"stance":0.96},"ANCHOR":{"speed":0.9,"weight":1.15,"jump":0.9,"stride":0.88,"stance":1.18},"HOVER":{"speed":1.0,"weight":0.92,"jump":1.18,"stride":1.02,"stance":0.9},"CRAWLER":{"speed":0.94,"weight":1.12,"jump":0.9,"stride":0.92,"stance":1.22},"AERO":{"speed":1.12,"weight":0.9,"jump":1.22,"stride":1.14,"stance":0.9},"MAG-LOCK":{"speed":0.88,"weight":1.35,"jump":0.82,"stride":0.9,"stance":1.28},"RAMPART":{"speed":0.9,"weight":1.22,"jump":0.94,"stride":0.94,"stance":1.2},"VECTOR-STEP":{"speed":1.1,"weight":0.96,"jump":1.12,"stride":1.12,"stance":0.94},"MAG-ANCHOR":{"speed":0.88,"weight":1.28,"jump":0.84,"stride":0.9,"stance":1.25}}
	var core_data := {"MK-1":{"weight":1.0,"power":1.0},"MK-2":{"weight":1.05,"power":1.08},"MK-3":{"weight":1.12,"power":1.18},"MK-4":{"weight":1.16,"power":1.28},"MK-5":{"weight":1.02,"power":1.34},"MK-6":{"weight":1.2,"power":1.52},"MK-7":{"weight":0.94,"power":1.42},"ION-STACK":{"weight":0.92,"power":1.3},"FORGEHEART":{"weight":1.18,"power":1.45}}
	var arm_data := {"MK-1":{"weight":1.0,"power":1.0,"reach":1.0,"width":1.0},"MK-2":{"weight":1.04,"power":1.15,"reach":1.03,"width":1.04},"MK-3":{"weight":1.1,"power":1.3,"reach":1.05,"width":1.08},"MK-4":{"weight":1.14,"power":1.42,"reach":1.08,"width":1.1},"MK-5":{"weight":1.18,"power":1.55,"reach":1.10,"width":1.12},"MK-6":{"weight":1.35,"power":1.78,"reach":1.14,"width":1.18},"MK-7":{"weight":1.08,"power":1.48,"reach":1.11,"width":1.15},"MK-8":{"weight":1.22,"power":1.68,"reach":1.16,"width":1.2}}
	var head_data := {"VISOR":{"sensor_range":1.0},"CREST":{"sensor_range":0.96},"ANTENNA":{"sensor_range":1.08},"DUAL FIN":{"sensor_range":1.0},"LATTICE":{"sensor_range":1.15},"SURVEYOR":{"sensor_range":1.22},"PRISM":{"sensor_range":1.32},"MOSAIC":{"sensor_range":1.4},"ECHO":{"sensor_range":1.52}}
	var frame: Dictionary = frame_data.get(frame_name, frame_data["NOVA"])
	var legs: Dictionary = leg_data.get(legs_name, leg_data["STANDARD"])
	var core: Dictionary = core_data.get(core_name, core_data["MK-1"])
	var arms: Dictionary = arm_data.get(arms_name, arm_data["MK-1"])
	var head: Dictionary = head_data.get(head_name, head_data["VISOR"])
	for product in commissioned_products:
		if not _commissioned_product_valid(product):
			continue
		var category := str(product.get("category", ""))
		var equipment: Dictionary = product.get("equip", {})
		var part_name := str(equipment.get(category.to_lower(), ""))
		if category == "FRAME" and part_name == frame_name:
			frame.merge(product.get("stats", {}), true)
		elif category == "HEAD" and part_name == head_name:
			head.merge(product.get("stats", {}), true)
		elif category == "ARMS" and part_name == arms_name:
			arms.merge(product.get("stats", {}), true)
		elif category == "LEGS" and part_name == legs_name:
			legs.merge(product.get("stats", {}), true)
		elif category == "CORE" and part_name == core_name:
			core.merge(product.get("stats", {}), true)
	var mobility_mastery := manufacturer_mastery_multiplier("FRAME", frame_name) * manufacturer_mastery_multiplier("LEGS", legs_name)
	var power_mastery := manufacturer_mastery_multiplier("CORE", core_name, 0.02) * manufacturer_mastery_multiplier("ARMS", arms_name, 0.02)
	var sensor_mastery := manufacturer_mastery_multiplier("HEAD", head_name, 0.02)
	return {
		"speed":float(frame["speed"]) * float(legs["speed"]) * mobility_mastery,
		"jump":float(frame["jump"]) * float(legs["jump"]) * mobility_mastery,
		"weight":float(frame["weight"]) * float(legs["weight"]) * float(core["weight"]) * float(arms["weight"]),
		"arm_power":float(core["power"]) * float(arms["power"]) * power_mastery,
		"arm_reach":float(arms["reach"]),
		"arm_width":float(arms["width"]),
		"leg_stride":float(legs["stride"]),
		"leg_stance":float(legs["stance"]),
		"sensor_range":float(head["sensor_range"]) * sensor_mastery
	}

func recalculate_mech_stats() -> void:
	var stats := calculate_mech_stats(str(mech.get("frame", "NOVA")), str(mech.get("legs", "STANDARD")), str(mech.get("core", "MK-1")), str(mech.get("arms", "MK-1")), str(mech.get("head", "VISOR")))
	for stat in stats:
		mech[stat] = stats[stat]

func set_mech_loadout(loadout: Dictionary) -> void:
	var previous_mech := mech.duplicate(true)
	mech = loadout.duplicate(true)
	recalculate_mech_stats()
	if not save_profile():
		mech = previous_mech

func complete_stage(stage_id: String, reward: int) -> void:
	if not ["kestrel_reach_operation_01", "vanta_reach_operation_01", "ashfall_operation_01"].has(stage_id) or reward < 0 or reward > 500 or completed_stages.has(stage_id):
		return
	var previous_completed := completed_stages.duplicate(true)
	var previous_credits := credits
	var previous_mastery := manufacturer_part_mastery.duplicate(true)
	var previous_campaign_stage := campaign_stage
	var previous_jockey := jockey.duplicate(true)
	var previous_skill_unlocks := jockey_skill_unlocks.duplicate(true)
	var previous_support := location_support.duplicate(true)
	var previous_morrow_history := morrow_history.duplicate(true)
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_stage := morrow_arc_stage
	completed_stages.append(stage_id)
	credits += reward
	award_equipped_manufacturer_mastery(40, false)
	campaign_stage = mini(campaign_stage + 1, 3)
	var support_id := ""
	match stage_id:
		"kestrel_reach_operation_01":
			award_jockey_experience("perception", 45, false)
			award_jockey_experience("mind", 15, false)
			unlock_jockey_skill("signal_cartography", false)
			support_id = "kestrel_relay_authority"
		"vanta_reach_operation_01":
			award_jockey_experience("mind", 45, false)
			award_jockey_experience("perception", 15, false)
			unlock_jockey_skill("salvage_logistics", false)
			support_id = "vanta_salvage_cooperative"
		"ashfall_operation_01":
			award_jockey_experience("body", 45, false)
			award_jockey_experience("mind", 15, false)
			unlock_jockey_skill("breach_conditioning", false)
			support_id = "ashfall_foundry_freehold"
		_:
			award_jockey_experience("body", 35, false)
			award_jockey_experience("perception", 25, false)
	if support_id != "" and not location_support.has(support_id):
		location_support.append(support_id)
	record_morrow_event("Operation completed: " + stage_id.replace("_", " "), 2, false)
	if not save_profile():
		completed_stages = previous_completed
		credits = previous_credits
		manufacturer_part_mastery = previous_mastery
		campaign_stage = previous_campaign_stage
		jockey = previous_jockey
		jockey_skill_unlocks = previous_skill_unlocks
		location_support = previous_support
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_stage

func has_location_support(support_id: String) -> bool:
	if not location_support.has(support_id):
		return false
	var required_location := {"kestrel_relay_authority":"Kestrel Reach","vanta_salvage_cooperative":"Vanta Reach","ashfall_foundry_freehold":"Ashfall"}
	return current_location == str(required_location.get(support_id, ""))

func record_bounty_set(player_won: bool) -> void:
	var previous_wins := bounty_wins
	var previous_losses := bounty_losses
	var previous_streak := bounty_streak
	var previous_best_streak := bounty_best_streak
	var previous_credits := credits
	var previous_jockey := jockey.duplicate(true)
	var previous_mastery := manufacturer_part_mastery.duplicate(true)
	var previous_unlocks := jockey_skill_unlocks.duplicate(true)
	var previous_history := morrow_history.duplicate(true)
	var previous_rapport := morrow_rapport
	var previous_arc_stage := morrow_arc_stage
	if player_won:
		record_morrow_event("Bounty set victory recorded", 1, false)
		bounty_wins += 1
		bounty_streak += 1
		award_jockey_experience("body", 20, false)
		award_jockey_experience("mind", 25, false)
		bounty_best_streak = maxi(bounty_best_streak, bounty_streak)
		award_equipped_manufacturer_mastery(25, false)
		credits += 75
	else:
		record_morrow_event("Bounty set loss recorded", -1, false)
		bounty_losses += 1
		bounty_streak = 0
		award_equipped_manufacturer_mastery(10, false)
		award_jockey_experience("mind", 10, false)
	if not save_profile():
		bounty_wins = previous_wins
		bounty_losses = previous_losses
		bounty_streak = previous_streak
		bounty_best_streak = previous_best_streak
		credits = previous_credits
		jockey = previous_jockey
		manufacturer_part_mastery = previous_mastery
		jockey_skill_unlocks = previous_unlocks
		morrow_history = previous_history
		morrow_rapport = previous_rapport
		morrow_arc_stage = previous_arc_stage

func manufacturer_part_mastery_xp(product_id: String) -> int:
	return maxi(0, int(manufacturer_part_mastery.get(product_id, 0)))

func manufacturer_part_mastery_level(product_id: String) -> int:
	var xp := manufacturer_part_mastery_xp(product_id)
	if xp >= 600:
		return 4
	if xp >= 300:
		return 3
	if xp >= 100:
		return 2
	return 1

func manufacturer_mastery_multiplier(category: String, part: String, per_rank_bonus: float = 0.015) -> float:
	var product := manufacturer_product_for_part(category, part)
	var product_id := str(product.get("id", ""))
	if product_id.is_empty() or not owned_products.has(product_id):
		return 1.0
	var level := manufacturer_part_mastery_level(product_id)
	return 1.0 + float(level - 1) * clampf(per_rank_bonus, 0.0, 0.05)

func manufacturer_product_mastery_bonus_percent(product_id: String) -> int:
	var product := manufacturer_product_spec(product_id)
	if product.is_empty():
		return 0
	var equipment: Dictionary = product.get("equip", {})
	for slot in equipment:
		var category := str(product.get("category", ""))
		var step := 0.015 if ["FRAME", "LEGS"].has(category) else 0.02
		return roundi((manufacturer_mastery_multiplier(category, str(equipment[slot]), step) - 1.0) * 100.0)
	return 0

func award_equipped_manufacturer_mastery(amount: int, persist: bool = true) -> void:
	if amount <= 0:
		return
	var equipped_parts := [
		{"category":"FRAME","part":str(mech.get("frame", "NOVA"))},
		{"category":"HEAD","part":str(mech.get("head", "VISOR"))},
		{"category":"ARMS","part":str(mech.get("arms", "MK-1"))},
		{"category":"LEGS","part":str(mech.get("legs", "STANDARD"))},
		{"category":"CORE","part":str(mech.get("core", "MK-1"))}
	]
	for equipped in equipped_parts:
		var product := manufacturer_product_for_part(str(equipped["category"]), str(equipped["part"]))
		var product_id := str(product.get("id", ""))
		if product_id.is_empty() or not owned_products.has(product_id):
			continue
		manufacturer_part_mastery[product_id] = mini(10000, manufacturer_part_mastery_xp(product_id) + amount)
	if persist:
		save_profile()

const COMMISSIONABLE_PRODUCT_PARTS := {
	"FRAME":["AEROLANCE", "BULWARK"],
	"HEAD":["SURVEYOR", "ANTENNA", "CREST", "DUAL FIN"],
	"ARMS":["MK-8"],
	"LEGS":["VECTOR-STEP", "MAG-ANCHOR"],
	"CORE":["ION-STACK", "FORGEHEART"]
}

const COMMISSIONED_CATEGORY_STAT_KEYS := {
	"FRAME":["speed", "weight", "jump"],
	"HEAD":["sensor_range"],
	"ARMS":["weight", "power", "reach", "width"],
	"LEGS":["speed", "weight", "jump", "stride", "stance"],
	"CORE":["weight", "power"]
}

func _commissioned_stats_valid(category: String, stats: Variant) -> bool:
	if not stats is Dictionary:
		return false
	var expected: Array = COMMISSIONED_CATEGORY_STAT_KEYS.get(category, [])
	if expected.is_empty() or stats.size() != expected.size():
		return false
	for stat_key in expected:
		if not stats.has(stat_key):
			return false
		var value: Variant = stats[stat_key]
		if (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT) or not is_finite(float(value)) or float(value) < 0.70 or float(value) > 1.80:
			return false
	return true

func _commissioned_product_valid(product: Dictionary) -> bool:
	var product_id := str(product.get("id", ""))
	var category := str(product.get("category", ""))
	var equipment: Variant = product.get("equip", null)
	var equipment_key := category.to_lower()
	var part_name := str(equipment.get(equipment_key, "")) if equipment is Dictionary else ""
	var allowed_parts: Array = COMMISSIONABLE_PRODUCT_PARTS.get(category, [])
	var has_authored_stats := product.has("stats")
	var stats_valid := _commissioned_stats_valid(category, product.get("stats", {})) if has_authored_stats else true
	return product_id.begins_with("commissioned_") and product_id.length() <= 100 and allowed_parts.has(part_name) and equipment is Dictionary and equipment.size() == 1 and str(product.get("source_concept_id", "")).length() > 0 and str(product.get("name", "")).length() > 0 and str(product.get("name", "")).length() <= 72 and int(product.get("price", 0)) >= 50 and int(product.get("price", 0)) <= 1000 and MANUFACTURER_ORDER.has(str(product.get("manufacturer", ""))) and str(product.get("description", "")).length() > 0 and str(product.get("description", "")).length() <= 280 and stats_valid

func has_commissioned_generated_product(concept_id: String) -> bool:
	for product in commissioned_products:
		if str(product.get("source_concept_id", "")) == concept_id and _commissioned_product_valid(product):
			return true
	return false

func has_commissioned_generated_product_for_category(concept_id: String, category: String) -> bool:
	for product in commissioned_products:
		if str(product.get("source_concept_id", "")) == concept_id and str(product.get("category", "")) == category and _commissioned_product_valid(product):
			return true
	return false

func commission_generated_manufacturer_product(concept_id: String, category: String = "HEAD", authored_stats: Dictionary = {}) -> bool:
	var clean_id := concept_id.strip_edges()
	var clean_category := category.strip_edges().to_upper()
	var available_parts: Array = COMMISSIONABLE_PRODUCT_PARTS.get(clean_category, [])
	if not _commissioned_stats_valid(clean_category, authored_stats):
		return false
	if clean_id.is_empty() or available_parts.is_empty() or has_commissioned_generated_product_for_category(clean_id, clean_category):
		return false
	var concept: Dictionary = {}
	for candidate in approved_generated_manufacturers():
		if str(candidate.get("id", "")) == clean_id:
			concept = candidate
			break
	if concept.is_empty():
		return false
	var selected_part := ""
	for part_name in available_parts:
		if manufacturer_product_for_part(clean_category, str(part_name)).is_empty():
			selected_part = str(part_name)
			break
	if selected_part.is_empty():
		return false
	var safe_id := clean_id.to_lower().replace("-", "_").replace(" ", "_")
	var product_id := "commissioned_" + safe_id if clean_category == "HEAD" else "commissioned_" + safe_id + "_" + clean_category.to_lower()
	for existing in manufacturer_products():
		if str(existing.get("id", "")) == product_id:
			return false
	var family := str(concept.get("product_family", "Regional Hardware")).strip_edges()
	var manufacturer := str(concept.get("manufacturer", "LOCAL MANUFACTURER")).strip_edges()
	var philosophy := str(concept.get("design_philosophy", "Regional engineering concept.")).strip_edges()
	var summary := str(concept.get("summary", "A commissioned regional equipment assembly.")).strip_edges()
	var category_label: String = str({"FRAME":"FRAME","HEAD":"SENSOR OPTIC","ARMS":"ACTUATOR ASSEMBLY","LEGS":"LEG ASSEMBLY","CORE":"REACTOR CORE"}.get(clean_category, "EQUIPMENT"))
	var category_price: int = int({"FRAME":240,"HEAD":180,"ARMS":260,"LEGS":200,"CORE":230}.get(clean_category, 200))
	var product := {
		"id": product_id,
		"source_concept_id": clean_id,
		"manufacturer": manufacturer.to_upper(),
		"philosophy": philosophy,
		"name": (family + " " + selected_part + " " + category_label).substr(0, 72),
		"category": clean_category,
		"price": int(category_price),
		"description": (summary + " Commissioned as a " + selected_part + " " + category_label.to_lower() + ".").substr(0, 280),
		"equip": {clean_category.to_lower(): selected_part},
		"stats": authored_stats.duplicate(true)
	}
	if not _commissioned_product_valid(product):
		return false
	var previous_morrow_history: Array[String] = morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	commissioned_products.append(product)
	record_morrow_event("Manufacturer concept commissioned into a " + selected_part + " " + category_label.to_lower() + ": " + family, 1, false)
	if not save_profile():
		commissioned_products.remove_at(commissioned_products.size() - 1)
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return false
	return true
func manufacturer_products() -> Array:
	var products: Array = MANUFACTURER_PRODUCTS.duplicate(true)
	for commissioned in commissioned_products:
		if _commissioned_product_valid(commissioned):
			products.append(commissioned.duplicate(true))
	products.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var manufacturer_a := MANUFACTURER_ORDER.find(str(a.get("manufacturer", "")))
		var manufacturer_b := MANUFACTURER_ORDER.find(str(b.get("manufacturer", "")))
		if manufacturer_a != manufacturer_b:
			return manufacturer_a < manufacturer_b
		var category_a := PRODUCT_CATEGORY_ORDER.find(str(a.get("category", "")))
		var category_b := PRODUCT_CATEGORY_ORDER.find(str(b.get("category", "")))
		if category_a != category_b:
			return category_a < category_b
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return products

func manufacturer_product_spec(product_id: String) -> Dictionary:
	for product in manufacturer_products():
		if str(product.get("id", "")) == product_id:
			return product.duplicate(true)
	return {}

func has_manufacturer_product(product_id: String) -> bool:
	return owned_products.has(product_id)

func purchase_manufacturer_product(product_id: String) -> bool:
	for product in manufacturer_products():
		if str(product["id"]) != product_id:
			continue
		var price := int(product.get("price", 0))
		if owned_products.has(product_id) or price < 0 or credits < price:
			return false
		var previous_credits := credits
		var previous_owned_products := owned_products.duplicate()
		var previous_mech := mech.duplicate(true)
		credits -= price
		owned_products.append(product_id)
		var equipment: Dictionary = product.get("equip", {})
		for stat in equipment:
			mech[stat] = equipment[stat]
		recalculate_mech_stats()
		if not save_profile():
			credits = previous_credits
			owned_products = previous_owned_products
			mech = previous_mech
			return false
		return true
	return false

func equip_manufacturer_product(product_id: String) -> bool:
	if not owned_products.has(product_id):
		return false
	for product in manufacturer_products():
		if str(product["id"]) == product_id:
			var previous_mech := mech.duplicate(true)
			var equipment: Dictionary = product.get("equip", {})
			for stat in equipment:
				mech[stat] = equipment[stat]
			recalculate_mech_stats()
			if not save_profile():
				mech = previous_mech
				return false
			return true
	return false

func regular_campaign_complete() -> bool:
	return completed_stages.has("kestrel_reach_operation_01") and completed_stages.has("vanta_reach_operation_01") and completed_stages.has("ashfall_operation_01")

func final_campaign_stage_experience(stage_index: int) -> Dictionary:
	match stage_index:
		0:
			return {"perception":45,"mind":20}
		1:
			return {"body":45,"perception":20}
		2:
			return {"body":35,"mind":35}
	return {}

func complete_final_campaign_stage(stage_index: int, reward: int) -> void:
	if stage_index < 0 or stage_index > 2 or reward < 0 or reward > 500 or final_completed_stages.has("null_meridian_stage_%02d" % (stage_index + 1)):
		return
	var previous_completed := final_completed_stages.duplicate(true)
	var previous_mastery := manufacturer_part_mastery.duplicate(true)
	var previous_credits := credits
	var previous_jockey := jockey.duplicate(true)
	var previous_unlocks := jockey_skill_unlocks.duplicate(true)
	var previous_final_stage := final_campaign_stage
	var previous_history := morrow_history.duplicate(true)
	var previous_rapport := morrow_rapport
	var previous_arc_stage := morrow_arc_stage
	final_completed_stages.append("null_meridian_stage_%02d" % (stage_index + 1))
	award_equipped_manufacturer_mastery(50, false)
	credits += reward
	var stage_experience: Dictionary = final_campaign_stage_experience(stage_index)
	for stat in stage_experience:
		award_jockey_experience(str(stat), int(stage_experience[stat]), false)
	final_campaign_stage = mini(3, stage_index + 1)
	if not save_profile():
		final_completed_stages = previous_completed
		manufacturer_part_mastery = previous_mastery
		credits = previous_credits
		jockey = previous_jockey
		jockey_skill_unlocks = previous_unlocks
		final_campaign_stage = previous_final_stage
		morrow_history = previous_history
		morrow_rapport = previous_rapport
		morrow_arc_stage = previous_arc_stage

func _refresh_daily_mission_slot() -> void:
	var today := Time.get_date_string_from_system()
	if mission_day != today:
		mission_day = today
		mission_used_today = false
		save_profile()

func accept_mission(mission_id: String, location: String, variant: String) -> bool:
	_refresh_daily_mission_slot()
	if mission_id.is_empty() or not ["CONTROLLED", "HIGH-RISK"].has(variant):
		return false
	var reward_profile := mission_reward_profile(mission_id)
	var organization_id := str(reward_profile.get("organization_id", ""))
	var expected_location := ""
	match organization_id:
		"kestrel_relay_authority":
			expected_location = "Kestrel Reach"
		"vanta_salvage_cooperative":
			expected_location = "Vanta Reach"
		"ashfall_freehold":
			expected_location = "Ashfall"
		_:
			return false
	if location != expected_location or not organization_standing.has(organization_id):
		return false
	if active_mission != "":
		return active_mission == mission_id and active_mission_variant == variant and current_location == location
	var previous_active_mission := active_mission
	var previous_active_variant := active_mission_variant
	var previous_location := current_location
	var previous_daily_used := mission_used_today
	var previous_morrow_history := morrow_history.duplicate(true)
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	active_mission = mission_id
	active_mission_variant = variant
	current_location = location
	mission_used_today = true
	record_morrow_event("Mission accepted: " + mission_id.replace("_", " "), 1, false)
	if not save_profile():
		active_mission = previous_active_mission
		active_mission_variant = previous_active_variant
		current_location = previous_location
		mission_used_today = previous_daily_used
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return false
	return true

func has_investigation_note(mission_id: String, choice_id: String) -> bool:
	var note_id := mission_id + "::" + choice_id
	for note in investigation_notes:
		if str(note.get("id", "")) == note_id:
			return true
	return false

func record_investigation_note(mission_id: String, choice_id: String, organization_id: String, note_text: String) -> bool:
	var clean_note := note_text.strip_edges()
	var mission_prefix := mission_id.get_slice("_", 0)
	var reward_profile := mission_reward_profile(mission_id)
	if mission_id.is_empty() or choice_id.is_empty() or clean_note.is_empty() or clean_note.length() > 480 or organization_id.is_empty() or not organization_standing.has(organization_id) or str(reward_profile.get("organization_id", "")) != organization_id or not INVESTIGATION_CHOICES.get(mission_prefix, []).has(choice_id) or has_investigation_note(mission_id, choice_id):
		return false
	var previous_notes := investigation_notes.duplicate(true)
	var previous_standing := organization_standing.duplicate(true)
	var previous_history := morrow_history.duplicate(true)
	var previous_rapport := morrow_rapport
	var previous_arc_stage := morrow_arc_stage
	investigation_notes.append({"id":mission_id + "::" + choice_id,"mission_id":mission_id,"choice_id":choice_id,"organization_id":organization_id,"note":clean_note})
	while investigation_notes.size() > 120:
		investigation_notes.remove_at(0)
	organization_standing[organization_id] = mini(20, organization_reputation(organization_id) + 1)
	record_morrow_event("Evidence verified: " + clean_note, 1, false)
	if not save_profile():
		investigation_notes = previous_notes
		organization_standing = previous_standing
		morrow_history = previous_history
		morrow_rapport = previous_rapport
		morrow_arc_stage = previous_arc_stage
		return false
	return true

func investigation_notes_for_mission(mission_id: String) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for note in investigation_notes:
		if str(note.get("mission_id", "")) == mission_id:
			output.append(note.duplicate(true))
	return output

func investigation_case_ready(mission_id: String) -> bool:
	if mission_id.is_empty() or resolved_investigation_cases.has(mission_id):
		return false
	var mission_prefix := mission_id.get_slice("_", 0)
	var valid_choices: Array = INVESTIGATION_CHOICES.get(mission_prefix, [])
	if valid_choices.size() != 3:
		return false
	for choice_id in valid_choices:
		if not has_investigation_note(mission_id, str(choice_id)):
			return false
	return true

func resolve_investigation_case(mission_id: String) -> bool:
	if not investigation_case_ready(mission_id):
		return false
	var profile := mission_reward_profile(mission_id)
	var organization_id := str(profile.get("organization_id", ""))
	if organization_id.is_empty() or not organization_standing.has(organization_id):
		return false
	var previous_resolved := resolved_investigation_cases.duplicate(true)
	var previous_credits := credits
	var previous_standing := organization_standing.duplicate(true)
	var previous_history := morrow_history.duplicate(true)
	var previous_rapport := morrow_rapport
	var previous_arc_stage := morrow_arc_stage
	resolved_investigation_cases.append(mission_id)
	credits += 25
	organization_standing[organization_id] = mini(20, organization_reputation(organization_id) + 1)
	record_morrow_event("Case synthesis completed for " + mission_id + ". Three independent evidence paths now agree; the organization has a verified operational conclusion.", 2, false)
	if not save_profile():
		resolved_investigation_cases = previous_resolved
		credits = previous_credits
		organization_standing = previous_standing
		morrow_history = previous_history
		morrow_rapport = previous_rapport
		morrow_arc_stage = previous_arc_stage
		return false
	return true

func investigation_case_resolved(mission_id: String) -> bool:
	return resolved_investigation_cases.has(mission_id)

func regional_investigation_intel_active(location: String) -> bool:
	var mission_prefix := location.to_lower().replace(" ", "_")
	if mission_prefix == "vanta_reach":
		mission_prefix = "vanta"
	elif mission_prefix == "kestrel_reach":
		mission_prefix = "kestrel"
	elif mission_prefix == "ashfall":
		mission_prefix = "ashfall"
	else:
		return false
	if generated_npc_recon_regions.has(mission_prefix):
		return true
	for case_id in resolved_investigation_cases:
		if str(case_id).begins_with(mission_prefix + "_"):
			return true
	return false

func generated_npc_recon_available(location_id: String) -> bool:
	var clean_region := location_id.strip_edges().to_lower()
	return ["kestrel_reach", "vanta_reach", "ashfall"].has(clean_region) and not generated_npc_recon_regions.has(clean_region) and not regional_investigation_intel_active(clean_region)

func organization_reputation(organization_id: String) -> int:
	return maxi(0, int(organization_standing.get(organization_id, 0)))

func mission_reward_profile(mission_id: String) -> Dictionary:
	match mission_id:
		"kestrel_signal_intercept":
			return {"organization_id":"kestrel_relay_authority","high_risk_product":"kestrel_lattice_optic","standing_product":"kestrel_wisp_frame","support_id":"kestrel_relay_authority"}
		"kestrel_deadband_mapping":
			return {"organization_id":"kestrel_relay_authority","high_risk_product":"kestrel_prism_optic","standing_product":"kestrel_vector_legs","support_id":"kestrel_relay_authority"}
		"kestrel_civic_relay_escort":
			return {"organization_id":"kestrel_relay_authority","high_risk_product":"kestrel_ranger_frame","standing_product":"kestrel_lattice_optic","support_id":"kestrel_relay_authority"}
		"vanta_wreck_recovery":
			return {"organization_id":"vanta_salvage_cooperative","high_risk_product":"vanta_flux_arms","standing_product":"vanta_surveyor_head","support_id":"vanta_salvage_cooperative"}
		"vanta_drone_recovery":
			return {"organization_id":"vanta_salvage_cooperative","high_risk_product":"vanta_drift_legs","standing_product":"vanta_surveyor_core","support_id":"vanta_salvage_cooperative"}
		"vanta_towline_breaker":
			return {"organization_id":"vanta_salvage_cooperative","high_risk_product":"vanta_crawler_legs","standing_product":"vanta_flux_arms","support_id":"vanta_salvage_cooperative"}
		"ashfall_foundry_sabotage":
			return {"organization_id":"ashfall_freehold","high_risk_product":"ashfall_hammer_arms","standing_product":"ashfall_bastion_frame","support_id":"ashfall_foundry_freehold"}
		"ashfall_shift_evacuation":
			return {"organization_id":"ashfall_freehold","high_risk_product":"ashfall_anchor_legs","standing_product":"ashfall_forge_core","support_id":"ashfall_foundry_freehold"}
		"ashfall_forge_audit":
			return {"organization_id":"ashfall_freehold","high_risk_product":"ashfall_mk4_arms","standing_product":"ashfall_mk4_core","support_id":"ashfall_foundry_freehold"}
		"kestrel_warden_hunt":
			return {"organization_id":"kestrel_relay_authority","high_risk_product":"kestrel_prism_optic","standing_product":"kestrel_vector_legs","support_id":"kestrel_relay_authority"}
		"vanta_harvester_hunt":
			return {"organization_id":"vanta_salvage_cooperative","high_risk_product":"vanta_crawler_legs","standing_product":"vanta_flux_arms","support_id":"vanta_salvage_cooperative"}
		"ashfall_colossus_hunt":
			return {"organization_id":"ashfall_freehold","high_risk_product":"ashfall_mk4_arms","standing_product":"ashfall_mk4_core","support_id":"ashfall_foundry_freehold"}
	for content in approved_generated_deployments():
		if str(content.get("id", "")) != mission_id:
			continue
		var location_id := str(content.get("location_id", ""))
		var organization_id := ""
		var support_id := ""
		match location_id:
			"kestrel_reach":
				organization_id = "kestrel_relay_authority"
				support_id = "kestrel_relay_authority"
			"vanta_reach":
				organization_id = "vanta_salvage_cooperative"
				support_id = "vanta_salvage_cooperative"
			"ashfall":
				organization_id = "ashfall_freehold"
				support_id = "ashfall_foundry_freehold"
		if organization_id == "":
			return {}
		var framework := WorldContentFramework.new()
		var local_framework := framework.location_framework(location_id)
		var local_products: Array = local_framework.get("reward_products", [])
		var reward_product := str(content.get("reward_product", ""))
		if reward_product.is_empty() and not local_products.is_empty():
			reward_product = str(local_products[0])
		var standing_product := reward_product
		for product_id in local_products:
			if str(product_id) != reward_product:
				standing_product = str(product_id)
				break
		return {"organization_id":organization_id,"high_risk_product":reward_product,"standing_product":standing_product,"support_id":support_id}
	return {}

func complete_mission(mission_id: String, reward: int) -> void:
	if mission_id.is_empty() or active_mission != mission_id or reward < 0 or reward > 500:
		return
	var reward_profile := mission_reward_profile(mission_id)
	var organization_id := str(reward_profile.get("organization_id", ""))
	if organization_id.is_empty() or not organization_standing.has(organization_id):
		push_error("MISSION_REWARD_FAIL // No valid organization mapping for " + mission_id)
		return
	var expected_location := ""
	match organization_id:
		"kestrel_relay_authority":
			expected_location = "Kestrel Reach"
		"vanta_salvage_cooperative":
			expected_location = "Vanta Reach"
		"ashfall_freehold":
			expected_location = "Ashfall"
		_:
			return
	if current_location != expected_location or not ["CONTROLLED", "HIGH-RISK"].has(active_mission_variant):
		return
	var previous_credits := credits
	var previous_mission_count := mission_count
	var previous_completed_missions := completed_missions.duplicate(true)
	var previous_active_mission := active_mission
	var previous_active_mission_variant := active_mission_variant
	var previous_organization_standing := organization_standing.duplicate(true)
	var previous_owned_products := owned_products.duplicate(true)
	var previous_location_support := location_support.duplicate(true)
	var previous_mastery := manufacturer_part_mastery.duplicate(true)
	var previous_jockey := jockey.duplicate(true)
	var previous_skill_unlocks := jockey_skill_unlocks.duplicate(true)
	var previous_morrow_history := morrow_history.duplicate(true)
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	var high_risk_product := str(reward_profile.get("high_risk_product", ""))
	var standing_product := str(reward_profile.get("standing_product", ""))
	var support_id := str(reward_profile.get("support_id", ""))
	if not completed_missions.has(mission_id):
		completed_missions.append(mission_id)
	mission_count += 1
	credits += reward
	record_morrow_event("Mission completed: " + mission_id.replace("_", " "), 2, false)
	award_equipped_manufacturer_mastery(30, false)
	award_jockey_experience("perception", 35, false)
	award_jockey_experience("mind", 20, false)
	organization_standing[organization_id] = mini(20, organization_reputation(organization_id) + (2 if active_mission_variant == "CONTROLLED" else 1))
	if active_mission_variant == "HIGH-RISK" and high_risk_product != "" and not owned_products.has(high_risk_product):
		owned_products.append(high_risk_product)
	if organization_reputation(organization_id) >= 5:
		if support_id != "" and not location_support.has(support_id):
			location_support.append(support_id)
		if standing_product != "" and not owned_products.has(standing_product):
			owned_products.append(standing_product)
	active_mission = ""
	active_mission_variant = ""
	if not save_profile():
		credits = previous_credits
		mission_count = previous_mission_count
		completed_missions = previous_completed_missions
		active_mission = previous_active_mission
		active_mission_variant = previous_active_mission_variant
		organization_standing = previous_organization_standing
		owned_products = previous_owned_products
		location_support = previous_location_support
		manufacturer_part_mastery = previous_mastery
		jockey = previous_jockey
		jockey_skill_unlocks = previous_skill_unlocks
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage

func begin_goliath_breach() -> void:
	if not breach_active:
		breach_active = true
		breach_wave = 1
		goliath_integrity = maxi(goliath_integrity, 45)
		record_morrow_event("Hostile boarding breach detected", -1)
		save_profile()

func set_goliath_integrity(value: int) -> void:
	var next_integrity := clampi(value, 0, 100)
	if next_integrity == goliath_integrity:
		return
	goliath_integrity = next_integrity
	save_profile()

func damage_goliath_core(amount: int) -> void:
	goliath_integrity = maxi(0, goliath_integrity - amount)
	save_profile()

func repair_goliath_hull() -> int:
	var missing := 100 - goliath_integrity
	var restored := mini(missing, int(credits / 2))
	if restored <= 0:
		return 0
	var previous_integrity := goliath_integrity
	var previous_credits := credits
	var previous_morrow_history := morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	credits -= restored * 2
	goliath_integrity += restored
	record_morrow_event("Goliath hull repaired by %d integrity" % restored, 1)
	if not save_profile():
		goliath_integrity = previous_integrity
		credits = previous_credits
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return 0
	return restored

func resolve_goliath_breach() -> void:
	var previous_breach_active := breach_active
	var previous_breach_wave := breach_wave
	var previous_goliath_integrity := goliath_integrity
	var previous_jockey := jockey.duplicate(true)
	var previous_jockey_skill_unlocks := jockey_skill_unlocks.duplicate(true)
	var previous_morrow_history := morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	breach_active = false
	breach_wave = 1
	record_morrow_event("Boarding breach contained", 2, false)
	award_jockey_experience("body", 35, false)
	award_jockey_experience("mind", 20, false)
	goliath_integrity = maxi(goliath_integrity, 60)
	if not save_profile():
		breach_active = previous_breach_active
		breach_wave = previous_breach_wave
		goliath_integrity = previous_goliath_integrity
		jockey = previous_jockey
		jockey_skill_unlocks = previous_jockey_skill_unlocks
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage

func set_pilot_integrity(value: int) -> void:
	pilot_integrity = clampi(value, 0, 100)
	save_profile()

func repair_pilot_mech() -> int:
	var missing := 100 - pilot_integrity
	if missing <= 0 or credits <= 0:
		return 0
	var repair_efficiency := 2.0 * (1.0 + float(jockey_level("body") - 1) * 0.04) * jockey_repair_multiplier()
	var restored := mini(missing, int(float(credits) * repair_efficiency))
	var cost := int(ceil(float(restored) / repair_efficiency))
	var previous_integrity := pilot_integrity
	var previous_credits := credits
	var previous_morrow_history := morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	credits -= cost
	pilot_integrity += restored
	record_morrow_event("Pilot Mech repaired by %d integrity" % restored, 1)
	if not save_profile():
		pilot_integrity = previous_integrity
		credits = previous_credits
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return 0
	return restored

func goliath_level(stat: String) -> int:
	return clampi(int(goliath.get(stat, 1)), 1, 5)

func upgrade_goliath_stat(stat: String, cost: int) -> bool:
	if not GOLIATH_STAT_UPGRADE_BASE_COSTS.has(stat) or goliath_level(stat) >= 5:
		return false
	var expected_cost := int(GOLIATH_STAT_UPGRADE_BASE_COSTS[stat]) * goliath_level(stat)
	if cost != expected_cost or credits < expected_cost:
		return false
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	credits -= expected_cost
	goliath[stat] = goliath_level(stat) + 1
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		return false
	return true

func award_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	save_profile()

func goliath_placement(installation: String, fallback_x: float) -> float:
	var placements: Dictionary = goliath.get("placements", {})
	return float(placements.get(installation, fallback_x))

func goliath_placement_2d(installation: String, fallback: Vector2) -> Vector2:
	var placements: Dictionary = goliath.get("placements_2d", {})
	if placements.has(installation) and placements[installation] is Vector2:
		return placements[installation]
	return Vector2(goliath_placement(installation, fallback.x), fallback.y)

func set_goliath_placement_2d(installation: String, position: Vector2) -> bool:
	if installation.strip_edges().is_empty() or not is_finite(position.x) or not is_finite(position.y):
		return false
	var previous_placements_2d: Dictionary = goliath.get("placements_2d", {}).duplicate(true)
	var previous_placements: Dictionary = goliath.get("placements", {}).duplicate(true)
	var placements_2d := previous_placements_2d.duplicate(true)
	var placements := previous_placements.duplicate(true)
	placements_2d[installation] = position
	placements[installation] = position.x
	goliath["placements_2d"] = placements_2d
	goliath["placements"] = placements
	if not save_profile():
		goliath["placements_2d"] = previous_placements_2d
		goliath["placements"] = previous_placements
		return false
	return true

func set_goliath_placement(installation: String, x_position: float) -> bool:
	var allowed := ["DECK ELEVATOR", "FABRICATION BAY", "REPAIR GANTRY", "RECON ARRAY", "SECURITY CONSOLE", "RESOURCE RECLAIMER", "DEPLOYMENT CONSOLE", "COCKPIT", "CONSTRUCTION BAY", "SHIELD PROJECTOR", "COMMAND UPLINK", "SALVAGE PROCESSOR", "MORROW // SHIP INTELLIGENCE", "BULKHEAD GRID", "AUTOMATED SENTRY", "SIGNAL SCRAMBLER"]
	if not allowed.has(installation) or not is_finite(x_position) or x_position < 0.0 or x_position > goliath_ship_length():
		return false
	var previous_placements: Dictionary = goliath.get("placements", {}).duplicate(true)
	var placements := previous_placements.duplicate(true)
	placements[installation] = x_position
	goliath["placements"] = placements
	if not save_profile():
		goliath["placements"] = previous_placements
		return false
	return true

func goliath_ship_length() -> float:
	var modules: Array = goliath.get("modules", [])
	var length := 3000.0
	for i in range(3, modules.size()):
		length += float(goliath_module_spec(str(modules[i])).get("length", 420))
	return length

func goliath_installation_capacity() -> int:
	var modules: Array = goliath.get("modules", [])
	var capacity := 6
	for i in range(3, modules.size()):
		capacity += int(goliath_module_spec(str(modules[i])).get("slots", 1))
	return mini(10, capacity)

func remove_goliath_module(module_name: String) -> bool:
	var modules: Array = goliath.get("modules", []).duplicate()
	var module_index := modules.find(module_name)
	if module_index < 3:
		return false
	var module_spec := goliath_module_spec(module_name)
	var removed_start := 0.0
	for i in range(module_index):
		var previous_length := 1000.0 if i < 3 else float(goliath_module_spec(str(modules[i])).get("length", 420))
		removed_start += previous_length
	var removed_length := float(module_spec.get("length", 420))
	var removed_end := removed_start + removed_length
	var default_positions := {
		"DEPLOYMENT CONSOLE":1210.0,"REPAIR GANTRY":560.0,"RECON ARRAY":760.0,
		"SHIELD PROJECTOR":1900.0,"COMMAND UPLINK":2120.0,"SALVAGE PROCESSOR":2340.0,
		"BULKHEAD GRID":2560.0,"AUTOMATED SENTRY":2780.0,"SIGNAL SCRAMBLER":3000.0
	}
	for installation_name in goliath.get("installed", []):
		var installation_key := str(installation_name).to_upper()
		var fallback_x := float(default_positions.get(installation_key, -10000.0))
		var installed_position := goliath_placement_2d(installation_key, Vector2(fallback_x, 0.0))
		var installation_width := 145.0
		if installed_position.x < removed_end and installed_position.x + installation_width > removed_start:
			return false
	var next_capacity := 6
	for i in range(3, modules.size()):
		if i == module_index:
			continue
		next_capacity += int(goliath_module_spec(str(modules[i])).get("slots", 1))
	next_capacity = mini(10, next_capacity)
	var installed: Array = goliath.get("installed", [])
	if installed.size() > next_capacity:
		return false
	var remaining_tags: Array[String] = ["COMMAND", "FABRICATION", "SENSOR", "LOGISTICS"]
	var remaining_clearance := 0.0
	for i in range(modules.size()):
		if i == module_index:
			continue
		var other_spec := goliath_module_spec(str(modules[i]))
		remaining_clearance = maxf(remaining_clearance, float(other_spec.get("deck_clearance", 2.4)))
		for tag in other_spec.get("install_tags", []):
			if not remaining_tags.has(str(tag)):
				remaining_tags.append(str(tag))
	for installation in installed:
		var requirement := goliath_installation_requirement(str(installation))
		if requirement != "GENERAL" and not remaining_tags.has(requirement):
			return false
		if remaining_clearance < goliath_installation_min_clearance(str(installation)):
			return false
	var next_modules: Array = modules.duplicate()
	next_modules.remove_at(module_index)
	if not goliath_module_connections_valid(next_modules):
		return false
	var next_length := goliath_ship_length() - removed_length
	var placements: Dictionary = goliath.get("placements", {}).duplicate(true)
	var placements_2d: Dictionary = goliath.get("placements_2d", {}).duplicate(true)
	var hardpoints_by_section: Dictionary = {}
	for installation in installed:
		var key := str(installation).to_upper()
		var x_position := float(placements.get(key, default_positions.get(key, 0.0)))
		if x_position >= removed_end:
			x_position -= removed_length
		if x_position > 0.0 and x_position + 145.0 > next_length:
			return false
		placements[key] = x_position
		if placements_2d.has(key) and placements_2d[key] is Vector2:
			var installation_position: Vector2 = placements_2d[key]
			if installation_position.x >= removed_end:
				installation_position.x -= removed_length
			placements_2d[key] = installation_position
			x_position = installation_position.x
		var section := _goliath_layout_section_at_x(next_modules, x_position)
		if section.is_empty() or x_position + 145.0 > float(section.get("end", 0.0)):
			return false
		var section_spec: Dictionary = section.get("spec", {})
		var requirement := goliath_installation_requirement(str(installation))
		var section_tags: Array = section_spec.get("install_tags", [])
		if requirement != "GENERAL" and not section_tags.has(requirement):
			return false
		if _goliath_layout_footprint_clearance(next_modules, x_position, 145.0) < goliath_installation_min_clearance(str(installation)):
			return false
		var section_name := str(section.get("name", ""))
		var used_hardpoints := int(hardpoints_by_section.get(section_name, 0)) + goliath_installation_hardpoint_cost(str(installation))
		if used_hardpoints > int(section_spec.get("hardpoints", section_spec.get("slots", 1))):
			return false
		hardpoints_by_section[section_name] = used_hardpoints
	var interior_objects: Array = goliath.get("interior_objects", [])
	for i in range(interior_objects.size()):
		var object_name := str(interior_objects[i])
		var object_spec := goliath_interior_object_spec(object_name)
		var object_size: Vector2 = object_spec.get("size", Vector2(120.0, 100.0))
		var saved_rotations: Dictionary = goliath.get("rotations_90", {})
		if bool(saved_rotations.get(object_name, false)):
			object_size = Vector2(object_size.y, object_size.x)
		var fallback_position := Vector2(1600.0 + float(i) * 190.0, 500.0)
		var object_position: Vector2 = placements_2d.get(object_name, Vector2(placements.get(object_name, fallback_position.x), fallback_position.y))
		if object_position.x < removed_end and object_position.x + object_size.x > removed_start:
			return false
		if object_position.x >= removed_end:
			object_position.x -= removed_length
		if object_position.x < 220.0 or object_position.x + object_size.x > next_length - 40.0:
			return false
		var object_deck := 1 if object_position.y + object_size.y * 0.5 < 330.0 else 0
		if not _goliath_layout_compartment_contains_footprint(next_modules, object_deck, object_position.x, object_size.x):
			return false
		if _goliath_layout_footprint_clearance(next_modules, object_position.x, object_size.x) < float(object_spec.get("clearance", 2.1)):
			return false
		placements_2d[object_name] = object_position
		placements[object_name] = object_position.x
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	modules = next_modules
	goliath["modules"] = modules
	goliath["placements"] = placements
	goliath["placements_2d"] = placements_2d
	var saved_specs: Dictionary = goliath.get("module_specs", {}).duplicate(true)
	saved_specs.erase(module_name)
	goliath["module_specs"] = saved_specs
	var partition_positions: Dictionary = goliath.get("compartment_partition_positions", {}).duplicate(true)
	var compartment_roles: Dictionary = goliath.get("compartment_roles", {}).duplicate(true)
	var compartment_doors: Dictionary = goliath.get("compartment_doors", {}).duplicate(true)
	var module_compartment_prefix := module_name + "::D"
	for partition_key in partition_positions.keys():
		if str(partition_key).begins_with(module_compartment_prefix):
			partition_positions.erase(partition_key)
	for role_key in compartment_roles.keys():
		if str(role_key).begins_with(module_compartment_prefix):
			compartment_roles.erase(role_key)
	for door_key in compartment_doors.keys():
		if str(door_key).contains(module_compartment_prefix):
			compartment_doors.erase(door_key)
	goliath["compartment_partition_positions"] = partition_positions
	goliath["compartment_roles"] = compartment_roles
	goliath["compartment_doors"] = compartment_doors
	credits += int(floor(float(module_spec.get("cost", 0)) * 0.5))
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		return false
	return true

func _goliath_layout_section_at_x(module_names: Array, world_x: float) -> Dictionary:
	if not is_finite(world_x) or world_x < 0.0:
		return {}
	var cursor := 0.0
	for module_index in range(module_names.size()):
		var name := str(module_names[module_index])
		var spec := goliath_module_spec(name)
		var section_length := 1000.0 if module_index < 3 else float(spec.get("length", 420.0))
		if world_x >= cursor and world_x < cursor + section_length:
			return {"name":name,"start":cursor,"end":cursor + section_length,"length":section_length,"spec":spec}
		cursor += section_length
	return {}

func goliath_clearance_for_world_footprint(world_x: float, footprint_width: float) -> float:
	return _goliath_layout_footprint_clearance(goliath.get("modules", []), world_x, footprint_width)

func _goliath_layout_footprint_clearance(module_names: Array, world_x: float, footprint_width: float) -> float:
	if not is_finite(world_x) or not is_finite(footprint_width) or world_x < 0.0 or footprint_width <= 0.0:
		return 0.0
	var minimum_clearance := INF
	var covered_width := 0.0
	var cursor := 0.0
	var footprint_end := world_x + footprint_width
	for module_index in range(module_names.size()):
		var name := str(module_names[module_index])
		var spec := goliath_module_spec(name)
		var section_length := 1000.0 if module_index < 3 else float(spec.get("length", 420.0))
		var section_end := cursor + section_length
		var overlap_start := maxf(world_x, cursor)
		var overlap_end := minf(footprint_end, section_end)
		if overlap_end > overlap_start:
			var clearance := goliath_module_clearance_for_footprint(name, overlap_start - cursor, overlap_end - overlap_start)
			minimum_clearance = minf(minimum_clearance, clearance)
			covered_width += overlap_end - overlap_start
		cursor = section_end
	if not is_equal_approx(covered_width, footprint_width) or not is_finite(minimum_clearance):
		return 0.0
	return minimum_clearance

func reorder_goliath_module(module_name: String, direction: int) -> bool:
	var modules: Array = goliath.get("modules", []).duplicate()
	var index := modules.find(module_name)
	if index < 3 or direction == 0:
		return false
	var destination := clampi(index + signi(direction), 3, modules.size() - 1)
	if destination == index:
		return false
	var moved = modules.pop_at(index)
	modules.insert(destination, moved)
	if not goliath_module_connections_valid(modules):
		return false
	var next_length := 0.0
	for module_index in range(modules.size()):
		var next_name := str(modules[module_index])
		var next_spec := goliath_module_spec(next_name)
		next_length += 1000.0 if module_index < 3 else float(next_spec.get("length", 420.0))
	var default_positions := {
		"DEPLOYMENT CONSOLE":1210.0,"REPAIR GANTRY":560.0,"RECON ARRAY":760.0,
		"SHIELD PROJECTOR":1900.0,"COMMAND UPLINK":2120.0,"SALVAGE PROCESSOR":2340.0,
		"BULKHEAD GRID":2560.0,"AUTOMATED SENTRY":2780.0,"SIGNAL SCRAMBLER":3000.0
	}
	var hardpoints_by_section: Dictionary = {}
	for installation in goliath.get("installed", []):
		var key := str(installation).to_upper()
		var fallback_x := float(default_positions.get(key, -10000.0))
		var position := goliath_placement_2d(key, Vector2(fallback_x, 0.0))
		var section := _goliath_layout_section_at_x(modules, position.x)
		if section.is_empty() or position.x + 145.0 > float(section.get("end", 0.0)):
			return false
		var section_spec: Dictionary = section.get("spec", {})
		var requirement := goliath_installation_requirement(str(installation))
		var tags: Array = section_spec.get("install_tags", [])
		if requirement != "GENERAL" and not tags.has(requirement):
			return false
		if _goliath_layout_footprint_clearance(modules, position.x, 145.0) < goliath_installation_min_clearance(str(installation)):
			return false
		var section_name := str(section.get("name", ""))
		var used := int(hardpoints_by_section.get(section_name, 0)) + goliath_installation_hardpoint_cost(str(installation))
		if used > int(section_spec.get("hardpoints", section_spec.get("slots", 1))):
			return false
		hardpoints_by_section[section_name] = used
	var interior_objects: Array = goliath.get("interior_objects", [])
	for object_index in range(interior_objects.size()):
		var object_name := str(interior_objects[object_index])
		var object_spec := goliath_interior_object_spec(object_name)
		var object_size: Vector2 = object_spec.get("size", Vector2(120.0, 100.0))
		var saved_rotations: Dictionary = goliath.get("rotations_90", {})
		if bool(saved_rotations.get(object_name, false)):
			object_size = Vector2(object_size.y, object_size.x)
		var fallback_position := Vector2(1600.0 + float(object_index) * 190.0, 500.0)
		var object_position := goliath_placement_2d(object_name, Vector2(goliath_placement(object_name, fallback_position.x), fallback_position.y))
		if object_position.x < 220.0 or object_position.x + object_size.x > next_length - 40.0:
			return false
		var object_deck := 1 if object_position.y + object_size.y * 0.5 < 330.0 else 0
		if not _goliath_layout_compartment_contains_footprint(modules, object_deck, object_position.x, object_size.x):
			return false
		if _goliath_layout_footprint_clearance(modules, object_position.x, object_size.x) < float(object_spec.get("clearance", 2.1)):
			return false
	var previous_goliath := goliath.duplicate(true)
	goliath["modules"] = modules
	if not save_profile():
		goliath = previous_goliath
		return false
	return true

func goliath_compartment_key(module_name: String, deck: int, bay_index: int) -> String:
	return "%s::DECK_%d::BAY_%d" % [module_name, deck + 1, bay_index + 1]

func goliath_compartment_role(module_name: String, deck: int, bay_index: int) -> String:
	var key := goliath_compartment_key(module_name, deck, bay_index)
	var assignments: Dictionary = goliath.get("compartment_roles", {})
	var role := str(assignments.get(key, "UNASSIGNED"))
	return role if GOLIATH_COMPARTMENT_ROLES.has(role) else "UNASSIGNED"

func goliath_compartment_role_count(role: String) -> int:
	if not GOLIATH_COMPARTMENT_ROLES.has(role) or role == "UNASSIGNED":
		return 0
	var count := 0
	for compartment in goliath_compartment_layout():
		if goliath_compartment_role(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"])) == role:
			count += 1
	return count

func goliath_compartment_role_bonus(role: String, per_bay: float = 0.02, maximum: float = 0.10) -> float:
	if not is_finite(per_bay) or not is_finite(maximum) or per_bay <= 0.0 or maximum <= 0.0:
		return 0.0
	return clampf(float(goliath_compartment_role_count(role)) * per_bay, 0.0, maximum)

func goliath_compartment_role_multiplier(role: String) -> float:
	return 1.0 + goliath_compartment_role_bonus(role)

func goliath_fabrication_cost(base_cost: int) -> int:
	if base_cost <= 0:
		return 0
	return maxi(1, int(ceil(float(base_cost) * (1.0 - goliath_compartment_role_bonus("FABRICATION")))))

func set_goliath_compartment_role(module_name: String, deck: int, bay_index: int, role: String) -> bool:
	var modules: Array = goliath.get("modules", [])
	if not modules.has(module_name) or deck < 0 or deck > 1 or not GOLIATH_COMPARTMENT_ROLES.has(role):
		return false
	var bay_count := goliath_compartment_partition_positions(module_name, deck).size() + 1
	if bay_index < 0 or bay_index >= bay_count:
		return false
	var assignments: Dictionary = goliath.get("compartment_roles", {}).duplicate(true)
	assignments[goliath_compartment_key(module_name, deck, bay_index)] = role
	var previous_assignments: Dictionary = goliath.get("compartment_roles", {}).duplicate(true)
	goliath["compartment_roles"] = assignments
	if not save_profile():
		goliath["compartment_roles"] = previous_assignments
		return false
	return true

func goliath_module_bay_count(module_name: String, deck: int = 0) -> int:
	if not (goliath.get("modules", []) as Array).has(module_name) or deck < 0 or deck > 1:
		return 0
	return goliath_compartment_partition_positions(module_name, deck).size() + 1

func goliath_compartment_partition_positions(module_name: String, deck: int) -> Array[float]:
	var modules: Array = goliath.get("modules", [])
	var module_index := modules.find(module_name)
	if module_index < 0 or deck < 0 or deck > 1:
		return []
	var module_length := 1000.0 if module_index < 3 else float(goliath_module_spec(module_name).get("length", 420.0))
	var default_bay_count := clampi(int(ceil(module_length / 520.0)), 1, 3)
	var default_positions: Array[float] = []
	for boundary_index in range(default_bay_count - 1):
		default_positions.append(module_length * float(boundary_index + 1) / float(default_bay_count))
	var partition_key := "%s::D%d" % [module_name, deck + 1]
	var all_positions: Dictionary = goliath.get("compartment_partition_positions", {})
	if not all_positions.has(partition_key):
		return default_positions
	var stored: Variant = all_positions[partition_key]
	var maximum_boundaries := mini(4, maxi(0, int(floor(module_length / 180.0)) - 1))
	if not stored is Array or stored.size() > maximum_boundaries:
		return default_positions
	var clean_positions: Array[float] = []
	for boundary_index in range(stored.size()):
		var raw: Variant = stored[boundary_index]
		if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(raw)):
			return default_positions
		var position := float(raw)
		if position < 180.0 or position > module_length - 180.0:
			return default_positions
		if not clean_positions.is_empty() and position - clean_positions[clean_positions.size() - 1] < 180.0:
			return default_positions
		clean_positions.append(position)
	return clean_positions

func _goliath_partition_crosses_placement(module_name: String, deck: int, local_position: float) -> bool:
	var modules: Array = goliath.get("modules", [])
	var module_index := modules.find(module_name)
	if module_index < 0:
		return true
	var module_start := 0.0
	for index in range(module_index):
		module_start += 1000.0 if index < 3 else float(goliath_module_spec(str(modules[index])).get("length", 420.0))
	var world_boundary := module_start + local_position
	var interior_objects: Array = goliath.get("interior_objects", [])
	for object_index in range(interior_objects.size()):
		var object_name := str(interior_objects[object_index])
		var object_spec := goliath_interior_object_spec(object_name)
		var object_size: Vector2 = object_spec.get("size", Vector2(120.0, 100.0))
		var object_position := goliath_placement_2d(object_name, Vector2(1600.0 + float(object_index) * 190.0, 500.0))
		var object_deck := 1 if object_position.y + object_size.y * 0.5 < 330.0 else 0
		if object_deck == deck and object_position.x < world_boundary and object_position.x + object_size.x > world_boundary:
			return true
	var placements: Dictionary = goliath.get("placements_2d", {})
	for installation in goliath.get("installed", []):
		var placement_key := str(installation).to_upper()
		if not placements.has(placement_key) or not placements[placement_key] is Vector2:
			continue
		var installation_position: Vector2 = placements[placement_key]
		var installation_deck := 1 if installation_position.y < 330.0 else 0
		if installation_deck == deck and installation_position.x < world_boundary and installation_position.x + 145.0 > world_boundary:
			return true
	return false

func add_goliath_compartment_partition(module_name: String, deck: int, local_position: float) -> bool:
	var modules: Array = goliath.get("modules", [])
	var module_index := modules.find(module_name)
	if module_index < 0 or deck < 0 or deck > 1 or not is_finite(local_position):
		return false
	var module_length := 1000.0 if module_index < 3 else float(goliath_module_spec(module_name).get("length", 420.0))
	var boundaries := goliath_compartment_partition_positions(module_name, deck)
	var maximum_boundaries := mini(4, maxi(0, int(floor(module_length / 180.0)) - 1))
	if boundaries.size() >= maximum_boundaries or local_position < 180.0 or local_position > module_length - 180.0:
		return false
	for boundary in boundaries:
		if absf(local_position - boundary) < 180.0:
			return false
	if _goliath_partition_crosses_placement(module_name, deck, local_position):
		return false
	var split_bay_index := 0
	for boundary in boundaries:
		if local_position > boundary:
			split_bay_index += 1
	boundaries.append(local_position)
	boundaries.sort()
	var previous_positions: Dictionary = goliath.get("compartment_partition_positions", {}).duplicate(true)
	var previous_roles: Dictionary = goliath.get("compartment_roles", {}).duplicate(true)
	var previous_doors: Dictionary = goliath.get("compartment_doors", {}).duplicate(true)
	var next_roles := previous_roles.duplicate(true)
	for old_bay in range(boundaries.size() - 1, split_bay_index, -1):
		var old_key := goliath_compartment_key(module_name, deck, old_bay)
		var next_key := goliath_compartment_key(module_name, deck, old_bay + 1)
		if previous_roles.has(old_key):
			next_roles[next_key] = previous_roles[old_key]
			next_roles.erase(old_key)
	var next_doors := previous_doors.duplicate(true)
	var door_fragment := "%s::D%d::B" % [module_name, deck + 1]
	for door_key in next_doors.keys():
		if str(door_key).contains(door_fragment):
			next_doors.erase(door_key)
	var all_positions: Dictionary = previous_positions.duplicate(true)
	all_positions["%s::D%d" % [module_name, deck + 1]] = boundaries.duplicate()
	goliath["compartment_partition_positions"] = all_positions
	goliath["compartment_roles"] = next_roles
	goliath["compartment_doors"] = next_doors
	if not save_profile():
		goliath["compartment_partition_positions"] = previous_positions
		goliath["compartment_roles"] = previous_roles
		goliath["compartment_doors"] = previous_doors
		return false
	return true

func remove_goliath_compartment_partition(module_name: String, deck: int, boundary_index: int) -> bool:
	var boundaries := goliath_compartment_partition_positions(module_name, deck)
	if boundary_index < 0 or boundary_index >= boundaries.size():
		return false
	boundaries.remove_at(boundary_index)
	var partition_key := "%s::D%d" % [module_name, deck + 1]
	var previous_positions: Dictionary = goliath.get("compartment_partition_positions", {}).duplicate(true)
	var previous_roles: Dictionary = goliath.get("compartment_roles", {}).duplicate(true)
	var previous_doors: Dictionary = goliath.get("compartment_doors", {}).duplicate(true)
	var all_positions: Dictionary = previous_positions.duplicate(true)
	all_positions[partition_key] = boundaries.duplicate()
	goliath["compartment_partition_positions"] = all_positions
	var next_roles := previous_roles.duplicate(true)
	var removed_role_key := goliath_compartment_key(module_name, deck, boundary_index + 1)
	next_roles.erase(removed_role_key)
	for old_bay in range(boundary_index + 2, boundaries.size() + 2):
		var old_key := goliath_compartment_key(module_name, deck, old_bay)
		var next_key := goliath_compartment_key(module_name, deck, old_bay - 1)
		if previous_roles.has(old_key):
			next_roles[next_key] = previous_roles[old_key]
			next_roles.erase(old_key)
	var next_doors := previous_doors.duplicate(true)
	var door_fragment := "%s::D%d::B" % [module_name, deck + 1]
	for door_key in next_doors.keys():
		if str(door_key).contains(door_fragment):
			next_doors.erase(door_key)
	goliath["compartment_roles"] = next_roles
	goliath["compartment_doors"] = next_doors
	if not save_profile():
		goliath["compartment_partition_positions"] = previous_positions
		goliath["compartment_roles"] = previous_roles
		goliath["compartment_doors"] = previous_doors
		return false
	return true

func set_goliath_compartment_partition(module_name: String, deck: int, boundary_index: int, local_position: float) -> bool:
	var modules: Array = goliath.get("modules", [])
	var bay_count := goliath_module_bay_count(module_name, deck)
	if not modules.has(module_name) or deck < 0 or deck > 1 or boundary_index < 0 or boundary_index >= bay_count - 1 or not is_finite(local_position):
		return false
	var module_index := modules.find(module_name)
	var module_length := 1000.0 if module_index < 3 else float(goliath_module_spec(module_name).get("length", 420.0))
	var boundaries := goliath_compartment_partition_positions(module_name, deck)
	var minimum := 180.0 if boundary_index == 0 else boundaries[boundary_index - 1] + 180.0
	var maximum := module_length - 180.0 if boundary_index == boundaries.size() - 1 else boundaries[boundary_index + 1] - 180.0
	if local_position < minimum or local_position > maximum or _goliath_partition_crosses_placement(module_name, deck, local_position):
		return false
	boundaries[boundary_index] = local_position
	var previous_positions: Dictionary = goliath.get("compartment_partition_positions", {}).duplicate(true)
	var all_positions: Dictionary = previous_positions.duplicate(true)
	all_positions["%s::D%d" % [module_name, deck + 1]] = boundaries.duplicate()
	goliath["compartment_partition_positions"] = all_positions
	if not save_profile():
		goliath["compartment_partition_positions"] = previous_positions
		return false
	return true

func goliath_compartment_layout() -> Array[Dictionary]:
	var layout: Array[Dictionary] = []
	var modules: Array = goliath.get("modules", [])
	var section_x := 0.0
	for module_index in range(modules.size()):
		var module_name := str(modules[module_index])
		var module_length := 1000.0 if module_index < 3 else float(goliath_module_spec(module_name).get("length", 420.0))
		for deck in range(2):
			var boundaries := goliath_compartment_partition_positions(module_name, deck)
			var bay_count := boundaries.size() + 1
			var positions: Array[float] = [0.0]
			positions.append_array(boundaries)
			positions.append(module_length)
			for bay_index in range(bay_count):
				var bay_start := positions[bay_index]
				var bay_end := positions[bay_index + 1]
				layout.append({"module":module_name,"module_index":module_index,"deck":deck,"bay":bay_index,"x":section_x + bay_start,"width":bay_end - bay_start})
		section_x += module_length
	return layout

func _goliath_layout_compartment_contains_footprint(module_names: Array, deck: int, world_x: float, footprint_width: float) -> bool:
	if deck < 0 or deck > 1 or not is_finite(world_x) or not is_finite(footprint_width) or footprint_width <= 0.0:
		return false
	var cursor := 0.0
	for module_index in range(module_names.size()):
		var module_name := str(module_names[module_index])
		var spec := goliath_module_spec(module_name)
		var section_length := 1000.0 if module_index < 3 else float(spec.get("length", 420.0))
		var previous_boundary := 0.0
		var boundaries := goliath_compartment_partition_positions(module_name, deck)
		for boundary in boundaries:
			var room_start := cursor + previous_boundary
			var room_end := cursor + float(boundary)
			if world_x >= room_start and world_x + footprint_width <= room_end:
				return true
			previous_boundary = float(boundary)
		var final_room_start := cursor + previous_boundary
		var final_room_end := cursor + section_length
		if world_x >= final_room_start and world_x + footprint_width <= final_room_end:
			return true
		cursor += section_length
	return false

func goliath_compartment_contains_footprint(deck: int, world_x: float, footprint_width: float) -> bool:
	return _goliath_layout_compartment_contains_footprint(goliath.get("modules", []), deck, world_x, footprint_width)

func goliath_compartment_contents(module_name: String, deck: int, bay_index: int) -> Dictionary:
	var target: Dictionary = {}
	for compartment in goliath_compartment_layout():
		if str(compartment.get("module", "")) == module_name and int(compartment.get("deck", -1)) == deck and int(compartment.get("bay", -1)) == bay_index:
			target = compartment
			break
	if target.is_empty():
		return {"furnishings":[],"installations":[]}
	var room_start := float(target.get("x", 0.0))
	var room_end := room_start + float(target.get("width", 0.0))
	var furnishings: Array[String] = []
	var placements_2d: Dictionary = goliath.get("placements_2d", {})
	var interior_objects: Array = goliath.get("interior_objects", [])
	for object_index in range(interior_objects.size()):
		var object_name := str(interior_objects[object_index])
		var spec := goliath_interior_object_spec(object_name)
		var size: Vector2 = spec.get("size", Vector2(120.0, 100.0))
		var fallback := Vector2(1600.0 + float(object_index) * 190.0, 500.0)
		var object_position := goliath_placement_2d(object_name, fallback)
		var object_deck := 1 if object_position.y + size.y * 0.5 < 330.0 else 0
		if object_deck == deck and object_position.x >= room_start and object_position.x + size.x <= room_end:
			furnishings.append(object_name)
	var installations: Array[String] = []
	for installation in goliath.get("installed", []):
		var installation_key := str(installation).to_upper()
		if not placements_2d.has(installation_key) or not placements_2d[installation_key] is Vector2:
			continue
		var installation_position: Vector2 = placements_2d[installation_key]
		var installation_deck := 1 if installation_position.y < 330.0 else 0
		if installation_deck == deck and installation_position.x >= room_start and installation_position.x + 145.0 <= room_end:
			installations.append(str(installation))
	return {"furnishings":furnishings,"installations":installations}

func goliath_compartment_door_key(left_module: String, deck: int, left_bay: int, right_module: String, right_bay: int) -> String:
	return "%s::D%d::B%d><%s::D%d::B%d" % [left_module, deck + 1, left_bay + 1, right_module, deck + 1, right_bay + 1]

func goliath_compartment_door_open(left_module: String, deck: int, left_bay: int, right_module: String, right_bay: int) -> bool:
	var doors: Dictionary = goliath.get("compartment_doors", {})
	return bool(doors.get(goliath_compartment_door_key(left_module, deck, left_bay, right_module, right_bay), true))

func set_goliath_compartment_door(left_module: String, deck: int, left_bay: int, right_module: String, right_bay: int, is_open: bool) -> bool:
	var modules: Array = goliath.get("modules", [])
	if deck < 0 or deck > 1:
		return false
	var left_module_index := modules.find(left_module)
	var right_module_index := modules.find(right_module)
	if left_module_index < 0 or right_module_index < 0:
		return false
	var left_count := goliath_module_bay_count(left_module, deck)
	var right_count := goliath_module_bay_count(right_module, deck)
	var adjacent := left_module_index == right_module_index and right_bay == left_bay + 1
	if right_module_index == left_module_index + 1:
		adjacent = left_bay == left_count - 1 and right_bay == 0
	if left_bay < 0 or left_bay >= left_count or right_bay < 0 or right_bay >= right_count or not adjacent:
		return false
	var previous_doors: Dictionary = goliath.get("compartment_doors", {}).duplicate(true)
	var doors: Dictionary = previous_doors.duplicate(true)
	doors[goliath_compartment_door_key(left_module, deck, left_bay, right_module, right_bay)] = is_open
	goliath["compartment_doors"] = doors
	if not save_profile():
		goliath["compartment_doors"] = previous_doors
		return false
	return true

func goliath_compartment_plan_connected() -> bool:
	var layout := goliath_compartment_layout()
	if layout.is_empty():
		return false
	var adjacency: Dictionary = {}
	for compartment in layout:
		var key := goliath_compartment_key(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))
		adjacency[key] = []
	for deck in range(2):
		var deck_layout: Array[Dictionary] = []
		for compartment in layout:
			if int(compartment["deck"]) == deck:
				deck_layout.append(compartment)
		for index in range(deck_layout.size() - 1):
			var left: Dictionary = deck_layout[index]
			var right: Dictionary = deck_layout[index + 1]
			var left_module := str(left["module"])
			var right_module := str(right["module"])
			var left_bay := int(left["bay"])
			var right_bay := int(right["bay"])
			if not goliath_compartment_door_open(left_module, deck, left_bay, right_module, right_bay):
				continue
			var left_key := goliath_compartment_key(left_module, deck, left_bay)
			var right_key := goliath_compartment_key(right_module, deck, right_bay)
			adjacency[left_key].append(right_key)
			adjacency[right_key].append(left_key)
	var connector_positions := goliath_deck_connector_positions()
	for connector in connector_positions:
		var lower_key := ""
		var upper_key := ""
		var connector_x := connector.x
		for compartment in layout:
			var start_x := float(compartment["x"])
			var end_x := start_x + float(compartment["width"])
			if connector_x < start_x or connector_x > end_x:
				continue
			var key := goliath_compartment_key(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))
			if int(compartment["deck"]) == 0:
				lower_key = key
			else:
				upper_key = key
		if lower_key != "" and upper_key != "":
			adjacency[lower_key].append(upper_key)
			adjacency[upper_key].append(lower_key)
	var start_key := ""
	for connector in connector_positions:
		for compartment in layout:
			if int(compartment["deck"]) != 0:
				continue
			var start_x := float(compartment["x"])
			if connector.x >= start_x and connector.x <= start_x + float(compartment["width"]):
				start_key = goliath_compartment_key(str(compartment["module"]), 0, int(compartment["bay"]))
				break
		if start_key != "":
			break
	if start_key == "":
		return false
	var queue: Array[String] = [start_key]
	var visited: Dictionary = {start_key:true}
	for _iteration in range(adjacency.size()):
		if queue.is_empty():
			break
		var current: String = queue.pop_front()
		var neighbours: Array = adjacency.get(current, [])
		for neighbour in neighbours:
			var neighbour_key := str(neighbour)
			if visited.has(neighbour_key) or not adjacency.has(neighbour_key):
				continue
			visited[neighbour_key] = true
			queue.append(neighbour_key)
	return visited.size() == adjacency.size()

func goliath_interior_object_catalog() -> Dictionary:
	return GOLIATH_INTERIOR_OBJECT_CATALOG.duplicate(true)

func goliath_deck_connector_records() -> Array[Dictionary]:
	var records: Array[Dictionary] = [{"name":"DECK ELEVATOR","position":goliath_placement_2d("DECK ELEVATOR", Vector2(265.0, 390.0)),"open":goliath_deck_connector_is_open("DECK ELEVATOR")}]
	for object_name in goliath.get("interior_objects", []):
		var clean_name := str(object_name)
		var spec := goliath_interior_object_spec(clean_name)
		if spec.has("connector_type"):
			records.append({"name":clean_name,"position":goliath_placement_2d(clean_name, Vector2.ZERO),"open":goliath_deck_connector_is_open(clean_name)})
	return records

func goliath_deck_connector_is_open(connector_name: String) -> bool:
	var links: Variant = goliath.get("compartment_vertical_links", {})
	if typeof(links) != TYPE_DICTIONARY:
		return true
	return bool(links.get(connector_name, true))

func set_goliath_deck_connector_open(connector_name: String, is_open: bool) -> bool:
	var clean_name := connector_name.strip_edges()
	var found := clean_name == "DECK ELEVATOR"
	if not found:
		for object_name in goliath.get("interior_objects", []):
			var spec := goliath_interior_object_spec(str(object_name))
			if str(object_name) == clean_name and spec.has("connector_type"):
				found = true
				break
	if not found:
		return false
	var stored_links: Variant = goliath.get("compartment_vertical_links", {})
	var previous_links: Dictionary = stored_links.duplicate(true) if stored_links is Dictionary else {}
	if bool(previous_links.get(clean_name, true)) == is_open:
		return true
	var links: Dictionary = previous_links.duplicate(true)
	links[clean_name] = is_open
	goliath["compartment_vertical_links"] = links
	if not save_profile():
		goliath["compartment_vertical_links"] = previous_links
		return false
	return true

func goliath_deck_connector_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for record in goliath_deck_connector_records():
		if bool(record.get("open", true)):
			positions.append(record["position"])
	return positions

func goliath_deck_connector_access(world_x: float, max_distance: float = 100.0, connector_name: String = "") -> Dictionary:
	var layout := goliath_compartment_layout()
	var nearest_position := Vector2.ZERO
	var nearest_distance := INF
	for record in goliath_deck_connector_records():
		if not bool(record.get("open", true)):
			continue
		if not connector_name.is_empty() and str(record.get("name", "")) != connector_name:
			continue
		var connector_position: Vector2 = record["position"]
		var distance := absf(connector_position.x - world_x)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_position = connector_position
	if nearest_distance > max_distance:
		return {}
	var lower_compartment := ""
	var upper_compartment := ""
	for compartment in layout:
		var start_x := float(compartment["x"])
		var end_x := start_x + float(compartment["width"])
		if nearest_position.x < start_x or nearest_position.x > end_x:
			continue
		var compartment_key := goliath_compartment_key(str(compartment["module"]), int(compartment["deck"]), int(compartment["bay"]))
		if int(compartment["deck"]) == 0:
			lower_compartment = compartment_key
		else:
			upper_compartment = compartment_key
	if lower_compartment == "" or upper_compartment == "":
		return {}
	return {"available":true,"position":nearest_position,"distance":nearest_distance,"lower_compartment":lower_compartment,"upper_compartment":upper_compartment}

func goliath_interior_object_spec(object_name: String) -> Dictionary:
	return GOLIATH_INTERIOR_OBJECT_CATALOG.get(object_name, {})

func goliath_interior_object_blocks_floor(object_name: String) -> bool:
	var spec := goliath_interior_object_spec(object_name)
	return str(spec.get("mounting", "FLOOR")) == "FLOOR" and str(spec.get("occupancy", "BLOCKING")) == "BLOCKING"

func build_goliath_interior_object(object_name: String, cost: int, assigned_position: Variant = null) -> bool:
	if not GOLIATH_INTERIOR_OBJECT_CATALOG.has(object_name):
		return false
	if assigned_position != null and (not (assigned_position is Vector2) or not is_finite(assigned_position.x) or not is_finite(assigned_position.y)):
		return false
	var objects: Array = goliath.get("interior_objects", []).duplicate()
	if objects.has(object_name) or credits < cost or cost != int(GOLIATH_INTERIOR_OBJECT_CATALOG[object_name]["cost"]):
		return false
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	credits -= cost
	objects.append(object_name)
	goliath["interior_objects"] = objects
	if assigned_position is Vector2:
		var placements_2d: Dictionary = goliath.get("placements_2d", {}).duplicate(true)
		var placements: Dictionary = goliath.get("placements", {}).duplicate(true)
		placements_2d[object_name] = assigned_position
		placements[object_name] = assigned_position.x
		goliath["placements_2d"] = placements_2d
		goliath["placements"] = placements
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		return false
	return true

func remove_goliath_interior_object(object_name: String) -> bool:
	if not GOLIATH_INTERIOR_OBJECT_CATALOG.has(object_name):
		return false
	var objects: Array = goliath.get("interior_objects", []).duplicate()
	var object_index := objects.find(object_name)
	if object_index < 0:
		return false
	var original_goliath: Dictionary = goliath.duplicate(true)
	var previous_credits := credits
	objects.remove_at(object_index)
	goliath["interior_objects"] = objects
	var object_spec: Dictionary = GOLIATH_INTERIOR_OBJECT_CATALOG[object_name]
	if object_spec.has("connector_type") and not goliath_compartment_plan_connected():
		goliath = original_goliath
		return false
	var placements: Dictionary = goliath.get("placements_2d", {}).duplicate(true)
	placements.erase(object_name)
	goliath["placements_2d"] = placements
	var rotations: Dictionary = goliath.get("rotations_90", {}).duplicate(true)
	rotations.erase(object_name)
	goliath["rotations_90"] = rotations
	var vertical_links: Dictionary = goliath.get("compartment_vertical_links", {}).duplicate(true)
	vertical_links.erase(object_name)
	goliath["compartment_vertical_links"] = vertical_links
	credits += int(floor(float(object_spec.get("cost", 0)) * 0.5))
	if not save_profile():
		goliath = original_goliath
		credits = previous_credits
		return false
	return true

func goliath_module_connections_valid(module_names: Array, override_specs: Dictionary = {}) -> bool:
	for index in range(1, module_names.size()):
		var left_name := str(module_names[index - 1])
		var right_name := str(module_names[index])
		var left_spec: Dictionary = override_specs.get(left_name, goliath_module_spec(left_name))
		var right_spec: Dictionary = override_specs.get(right_name, goliath_module_spec(right_name))
		var rear := str(left_spec.get("rear_connector", "UNIVERSAL"))
		var front := str(right_spec.get("front_connector", "UNIVERSAL"))
		if rear != "UNIVERSAL" and front != "UNIVERSAL" and rear != front:
			return false
		var rear_offset := float(left_spec.get("rear_port_offset", 0.0))
		var front_offset := float(right_spec.get("front_port_offset", 0.0))
		var rear_angle := float(left_spec.get("rear_port_angle", 0.0))
		var front_angle := float(right_spec.get("front_port_angle", 0.0))
		var rear_width := float(left_spec.get("rear_port_width", 2.4))
		var front_width := float(right_spec.get("front_port_width", 2.4))
		if absf(rear_offset - front_offset) > 0.5 or absf(rear_angle - front_angle) > 10.0 or absf(rear_width - front_width) > 0.5:
			return false
	return true

func goliath_module_spec(module_name: String) -> Dictionary:
	if GOLIATH_MODULE_CATALOG.has(module_name):
		return GOLIATH_MODULE_CATALOG[module_name].duplicate(true)
	if GOLIATH_BASE_MODULE_SPECS.has(module_name):
		return GOLIATH_BASE_MODULE_SPECS[module_name].duplicate(true)
	var saved_specs: Dictionary = goliath.get("module_specs", {})
	var saved_spec: Variant = saved_specs.get(module_name, null)
	if saved_spec is Dictionary:
		return saved_spec.duplicate(true)
	return {}

func goliath_module_tags() -> Array[String]:
	var tags: Array[String] = ["COMMAND", "FABRICATION", "SENSOR", "LOGISTICS"]
	var modules: Array = goliath.get("modules", [])
	for i in range(3, modules.size()):
		var spec := goliath_module_spec(str(modules[i]))
		for tag in spec.get("install_tags", []):
			if not tags.has(str(tag)):
				tags.append(str(tag))
	return tags

func goliath_installation_requirement(installation: String) -> String:
	return str(GOLIATH_INSTALLATION_REQUIREMENTS.get(installation, "GENERAL"))

func _goliath_contour_offset_at(spec: Dictionary, contour_key: String, local_x: float) -> float:
	var contour: Array = spec.get(contour_key, [])
	if contour.size() < 2:
		return 0.0
	var x_key := "geometry_lower_contour_x" if contour_key == "geometry_lower_contour" else "geometry_contour_x"
	var x_positions: Array = spec.get(x_key, spec.get("geometry_contour_x", []))
	var normalized_x := clampf(local_x / maxf(1.0, float(spec.get("length", 420.0))) * 100.0, 0.0, 100.0)
	for index in range(contour.size() - 1):
		var left_x := float(x_positions[index]) if x_positions.size() == contour.size() else 100.0 * float(index) / float(contour.size() - 1)
		var right_x := float(x_positions[index + 1]) if x_positions.size() == contour.size() else 100.0 * float(index + 1) / float(contour.size() - 1)
		if normalized_x <= right_x:
			var span := maxf(0.001, right_x - left_x)
			var amount := clampf((normalized_x - left_x) / span, 0.0, 1.0)
			return lerpf(float(contour[index]), float(contour[index + 1]), amount)
	return float(contour[contour.size() - 1])

func goliath_module_clearance_at_local_x(module_name: String, local_x: float) -> float:
	var spec := goliath_module_spec(module_name)
	var rated_clearance := float(spec.get("deck_clearance", 2.4))
	var upper_contour: Array = spec.get("geometry_contour", [])
	if upper_contour.size() < 2:
		return rated_clearance
	var upper_offset := _goliath_contour_offset_at(spec, "geometry_contour", local_x)
	var lower_contour: Array = spec.get("geometry_lower_contour", [])
	var lower_offset := _goliath_contour_offset_at(spec, "geometry_lower_contour", local_x) if lower_contour.size() == upper_contour.size() else 0.0
	# The 80-unit neutral cross-section is the authored baseline; a narrowed local
	# gap reduces usable clearance but geometry cannot exceed the section's rating.
	var local_gap := maxf(0.0, 80.0 + lower_offset - upper_offset)
	return minf(rated_clearance, rated_clearance * local_gap / 80.0)

func goliath_module_clearance_for_footprint(module_name: String, local_x: float, footprint_width: float) -> float:
	if not is_finite(local_x) or not is_finite(footprint_width) or footprint_width <= 0.0:
		return 0.0
	var spec := goliath_module_spec(module_name)
	var section_length := float(spec.get("length", 420.0))
	if not is_finite(section_length) or section_length <= 0.0 or local_x < 0.0 or local_x + footprint_width > section_length + 0.001:
		return 0.0
	var minimum_clearance := minf(goliath_module_clearance_at_local_x(module_name, local_x), goliath_module_clearance_at_local_x(module_name, local_x + footprint_width))
	for contour_key in ["geometry_contour", "geometry_lower_contour"]:
		var contour: Array = spec.get(contour_key, [])
		if contour.size() < 2:
			continue
		var x_key := "geometry_lower_contour_x" if contour_key == "geometry_lower_contour" else "geometry_contour_x"
		var contour_x: Array = spec.get(x_key, spec.get("geometry_contour_x", []))
		for vertex_index in range(contour.size()):
			var normalized_x := float(contour_x[vertex_index]) if contour_x.size() == contour.size() else 100.0 * float(vertex_index) / float(contour.size() - 1)
			var vertex_local_x := section_length * normalized_x / 100.0
			if vertex_local_x > local_x and vertex_local_x < local_x + footprint_width:
				minimum_clearance = minf(minimum_clearance, goliath_module_clearance_at_local_x(module_name, vertex_local_x))
	return minimum_clearance if is_finite(minimum_clearance) else 0.0
	return goliath_module_clearance_at_local_x(module_name, local_x)

func goliath_module_clearance() -> float:
	var clearance := 0.0
	for module_name in goliath.get("modules", []):
		var spec := goliath_module_spec(str(module_name))
		clearance = maxf(clearance, float(spec.get("deck_clearance", 2.4)))
	return clearance

func goliath_installation_min_clearance(installation: String) -> float:
	return float(GOLIATH_INSTALLATION_CLEARANCE.get(installation, 0.0))

func goliath_module_sections() -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var modules: Array = goliath.get("modules", [])
	var cursor := 0.0
	for index in range(modules.size()):
		var module_name := str(modules[index])
		var spec := goliath_module_spec(module_name)
		var section_length := 1000.0 if index < 3 else float(spec.get("length", 420))
		sections.append({"name":module_name,"start":cursor,"end":cursor + section_length,"length":section_length,"spec":spec})
		cursor += section_length
	return sections

func goliath_module_section_at_x(position_x: float) -> Dictionary:
	for section in goliath_module_sections():
		if position_x >= float(section["start"]) and position_x < float(section["end"]):
			return section
	return {}

func goliath_installation_hardpoint_cost(installation: String) -> int:
	return int(GOLIATH_INSTALLATION_HARDPOINT_COST.get(installation, 1))

func _goliath_section_hardpoints_used(section_name: String, excluded_installation: String = "") -> int:
	var used := 0
	for installed_name in goliath.get("installed", []):
		var name := str(installed_name)
		if name == excluded_installation:
			continue
		var position := goliath_placement_2d(name, Vector2(-10000.0, 0.0))
		var other_section := goliath_module_section_at_x(position.x)
		if not other_section.is_empty() and str(other_section["name"]) == section_name:
			used += goliath_installation_hardpoint_cost(name)
	return used

func goliath_compatible_module_position(installation: String, footprint_width: float = 120.0) -> Vector2:
	var requirement := goliath_installation_requirement(installation)
	var required_clearance := goliath_installation_min_clearance(installation)
	var required_hardpoints := goliath_installation_hardpoint_cost(installation)
	for section in goliath_module_sections():
		var spec: Dictionary = section["spec"]
		var tags: Array = spec.get("install_tags", [])
		if requirement != "GENERAL" and not tags.has(requirement):
			continue
		var centered_start := (float(section["length"]) - footprint_width) * 0.5
		if goliath_module_clearance_for_footprint(str(section["name"]), centered_start, footprint_width) < required_clearance:
			continue
		var capacity := int(spec.get("hardpoints", spec.get("slots", 1)))
		if _goliath_section_hardpoints_used(str(section["name"]), installation) + required_hardpoints > capacity:
			continue
		return Vector2(float(section["start"]) + (float(section["length"]) - footprint_width) * 0.5, 400.0)
	return Vector2(-1.0, -1.0)

func can_place_goliath_installation(installation: String, position: Vector2, footprint_width: float = 120.0) -> bool:
	var section := goliath_module_section_at_x(position.x)
	if section.is_empty() or position.x + footprint_width > float(section["end"]):
		return false
	var spec: Dictionary = section["spec"]
	var requirement := goliath_installation_requirement(installation)
	var tags: Array = spec.get("install_tags", [])
	if requirement != "GENERAL" and not tags.has(requirement):
		return false
	if goliath_module_clearance_for_footprint(str(section["name"]), position.x - float(section["start"]), footprint_width) < goliath_installation_min_clearance(installation):
		return false
	var capacity := int(spec.get("hardpoints", spec.get("slots", 1)))
	return _goliath_section_hardpoints_used(str(section["name"]), installation) + goliath_installation_hardpoint_cost(installation) <= capacity

func can_install_goliath_system(installation: String) -> bool:
	return goliath_compatible_module_position(installation).x >= 0.0

func is_goliath_installation_built(installation: String) -> bool:
	return goliath.get("installed", []).has(installation)

func goliath_installation_integrity(installation: String) -> int:
	var integrity: Dictionary = goliath.get("installation_integrity", {})
	return clampi(int(integrity.get(installation, 100)), 0, 100)

func has_goliath_installation(installation: String) -> bool:
	return is_goliath_installation_built(installation) and goliath_installation_integrity(installation) > 0

func damage_goliath_installation(installation: String, amount: int) -> int:
	if not is_goliath_installation_built(installation):
		return 0
	var integrity: Dictionary = goliath.get("installation_integrity", {})
	var next_integrity := maxi(0, goliath_installation_integrity(installation) - maxi(0, amount))
	integrity[installation] = next_integrity
	goliath["installation_integrity"] = integrity
	save_profile()
	return next_integrity

func repair_goliath_installation(installation: String) -> int:
	if not is_goliath_installation_built(installation):
		return 0
	var missing := 100 - goliath_installation_integrity(installation)
	var restored := mini(missing, credits)
	if restored <= 0:
		return 0
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	credits -= restored
	var integrity: Dictionary = goliath.get("installation_integrity", {})
	integrity[installation] = goliath_installation_integrity(installation) + restored
	goliath["installation_integrity"] = integrity
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		return 0
	return restored

func install_goliath_module(module_name: String, cost: int) -> bool:
	if not GOLIATH_MODULE_CATALOG.has(module_name) or goliath.get("modules", []).has(module_name):
		return false
	var module_spec: Dictionary = goliath_module_spec(module_name)
	var actual_cost := int(module_spec.get("cost", cost))
	var added_slots := int(module_spec.get("slots", 1))
	if cost != actual_cost or credits < actual_cost or goliath_installation_capacity() + added_slots > 10:
		return false
	var modules: Array = goliath.get("modules", []).duplicate()
	modules.append(module_name)
	if not goliath_module_connections_valid(modules):
		return false
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	var previous_jockey := jockey.duplicate(true)
	var previous_jockey_skill_unlocks := jockey_skill_unlocks.duplicate(true)
	goliath["modules"] = modules
	var module_specs: Dictionary = goliath.get("module_specs", {})
	module_specs[module_name] = GOLIATH_MODULE_CATALOG[module_name].duplicate(true)
	goliath["module_specs"] = module_specs
	award_jockey_experience("mind", 30, false)
	credits -= actual_cost
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		jockey = previous_jockey
		jockey_skill_unlocks = previous_jockey_skill_unlocks
		return false
	return true

func commission_custom_goliath_section(section_name: String, manufacturer: String, material: String, length: float, height: float, clearance: float, hardpoints: int, profile: String, front_connector: String = "UNIVERSAL", rear_connector: String = "UNIVERSAL", geometry_parts: Array = [], connector_geometry: Dictionary = {}, geometry_contour: Array = [], geometry_contour_x: Array = [], geometry_lower_contour: Array = [], geometry_layers: int = 2, geometry_lower_contour_x: Array = []) -> bool:
	var clean_name := section_name.strip_edges()
	if clean_name.length() < 4 or clean_name.length() > 28 or not clean_name.replace(" ", "").replace("-", "").replace("_", "").is_valid_identifier():
		return false
	if not ["Kestrel Dynamics", "Vanta Salvage Cooperative", "Ashfall Forgeworks"].has(manufacturer):
		return false
	if not ["Lattice Alloy", "Sensor Composite", "Recovered Rail Alloy", "Reinforced Foundry Steel", "Layered Foundry Plate"].has(material):
		return false
	if not is_finite(length) or not is_finite(height) or not is_finite(clearance) or length < 240.0 or length > 900.0 or height < 220.0 or height > 480.0 or clearance < 2.0 or clearance > 4.0 or hardpoints < 1 or hardpoints > 3 or geometry_layers < 0 or geometry_layers > 8:
		return false
	if not ["LATTICE", "INDUSTRIAL", "COMMAND", "SENSOR", "HANGAR", "CARGO", "BASTION", "RELAY"].has(profile):
		return false
	var connector_types := ["UNIVERSAL", "COMMAND", "INDUSTRIAL", "SENSOR", "SALVAGE", "DEFENSE"]
	if not connector_types.has(front_connector) or not connector_types.has(rear_connector):
		return false
	var front_offset := float(connector_geometry.get("front_offset", 0.0))
	var rear_offset := float(connector_geometry.get("rear_offset", 0.0))
	var front_angle := float(connector_geometry.get("front_angle", 0.0))
	var rear_angle := float(connector_geometry.get("rear_angle", 0.0))
	var passage_width := float(connector_geometry.get("passage_width", 2.4))
	if not is_finite(front_offset) or not is_finite(rear_offset) or not is_finite(front_angle) or not is_finite(rear_angle) or not is_finite(passage_width) or absf(front_offset) > 1.0 or absf(rear_offset) > 1.0 or absf(front_angle) > 30.0 or absf(rear_angle) > 30.0 or passage_width < 1.6 or passage_width > 3.2:
		return false
	var allowed_geometry_parts := ["SIDE POD", "REINFORCED SPINE", "SENSOR MAST", "CARGO RAIL", "DOCKING GANTRY", "DEFENSE BULKHEAD"]
	if geometry_parts.size() > 6:
		return false
	if not geometry_contour.is_empty() and (geometry_contour.size() < 3 or geometry_contour.size() > 64):
		return false
	var clean_contour: Array[float] = []
	for contour_value in geometry_contour:
		if typeof(contour_value) != TYPE_INT and typeof(contour_value) != TYPE_FLOAT:
			return false
		var contour_height := float(contour_value)
		if not is_finite(contour_height) or contour_height < -120.0 or contour_height > 80.0:
			return false
		clean_contour.append(contour_height)
	if not geometry_contour_x.is_empty() and geometry_contour_x.size() != geometry_contour.size():
		return false
	if not geometry_lower_contour.is_empty() and geometry_lower_contour.size() != geometry_contour.size():
		return false
	if not geometry_lower_contour_x.is_empty() and geometry_lower_contour_x.size() != geometry_lower_contour.size():
		return false
	var clean_lower_contour: Array[float] = []
	for lower_value in geometry_lower_contour:
		if typeof(lower_value) != TYPE_INT and typeof(lower_value) != TYPE_FLOAT:
			return false
		var lower_offset := float(lower_value)
		if not is_finite(lower_offset) or lower_offset < 0.0 or lower_offset > 120.0:
			return false
		clean_lower_contour.append(lower_offset)
	var clean_contour_x: Array[float] = []
	for contour_index in range(geometry_contour.size()):
		var horizontal_value: Variant = geometry_contour_x[contour_index] if not geometry_contour_x.is_empty() else (100.0 * float(contour_index) / float(maxi(1, geometry_contour.size() - 1)))
		if typeof(horizontal_value) != TYPE_INT and typeof(horizontal_value) != TYPE_FLOAT:
			return false
		var contour_x := float(horizontal_value)
		if not is_finite(contour_x) or contour_x < 0.0 or contour_x > 100.0:
			return false
		if not clean_contour_x.is_empty() and contour_x <= clean_contour_x[clean_contour_x.size() - 1]:
			return false
		clean_contour_x.append(contour_x)
	if clean_contour_x.size() >= 2 and (clean_contour_x[0] > 0.0 or clean_contour_x[clean_contour_x.size() - 1] < 100.0):
		return false
	var clean_lower_contour_x: Array[float] = []
	for lower_index in range(clean_lower_contour.size()):
		var lower_horizontal_value: Variant = geometry_lower_contour_x[lower_index] if not geometry_lower_contour_x.is_empty() else clean_contour_x[lower_index]
		if typeof(lower_horizontal_value) != TYPE_INT and typeof(lower_horizontal_value) != TYPE_FLOAT:
			return false
		var lower_contour_x := float(lower_horizontal_value)
		if not is_finite(lower_contour_x) or lower_contour_x < 0.0 or lower_contour_x > 100.0:
			return false
		if not clean_lower_contour_x.is_empty() and lower_contour_x <= clean_lower_contour_x[clean_lower_contour_x.size() - 1]:
			return false
		clean_lower_contour_x.append(lower_contour_x)
	if clean_lower_contour_x.size() >= 2 and (clean_lower_contour_x[0] > 0.0 or clean_lower_contour_x[clean_lower_contour_x.size() - 1] < 100.0):
		return false
	var clean_geometry_parts: Array[String] = []
	for geometry_part in geometry_parts:
		var clean_part := str(geometry_part).strip_edges().to_upper()
		if not allowed_geometry_parts.has(clean_part) or clean_geometry_parts.has(clean_part):
			return false
		clean_geometry_parts.append(clean_part)
	if clean_geometry_parts.is_empty():
		clean_geometry_parts.append("REINFORCED SPINE")
	var modules: Array = goliath.get("modules", []).duplicate()
	var module_specs: Dictionary = goliath.get("module_specs", {}).duplicate(true)
	if modules.size() >= 12 or module_specs.has(clean_name) or modules.has(clean_name) or GOLIATH_MODULE_CATALOG.has(clean_name) or GOLIATH_BASE_MODULE_SPECS.has(clean_name):
		return false
	var tags_by_profile := {
		"LATTICE":["GENERAL"], "INDUSTRIAL":["DEFENSE","FABRICATION"], "COMMAND":["COMMAND","SENSOR"],
		"SENSOR":["SENSOR","COMMAND"], "HANGAR":["SALVAGE","LAUNCH"], "CARGO":["SALVAGE","LOGISTICS"],
		"BASTION":["DEFENSE","FABRICATION"], "RELAY":["COMMAND","SENSOR"]
	}
	var base_cost := int(180 + length * 0.28 + height * 0.12 + hardpoints * 65 + clean_geometry_parts.size() * 45 + geometry_layers * 25)
	var cost := goliath_fabrication_cost(base_cost)
	var slots := 2 if hardpoints >= 3 else 1
	if credits < cost or goliath_installation_capacity() + slots > 10:
		return false
	var model_prefix := "KD" if manufacturer == "Kestrel Dynamics" else ("VSC" if manufacturer == "Vanta Salvage Cooperative" else "AF")
	var spec := {
		"cost":cost, "manufacturer":manufacturer, "material":material, "length":length,
		"width":length, "height":height, "deck_clearance":clearance, "slots":slots,
		"hardpoints":hardpoints, "structural_class":"CUSTOM / " + profile,
		"model":model_prefix + "-CUSTOM/" + str(modules.size() + 1).pad_zeros(2),
		"geometry":"Owner-authored modular section: " + profile + " structural profile with " + ", ".join(clean_geometry_parts) + ".",
		"geometry_parts":clean_geometry_parts.duplicate(),
		"geometry_contour":clean_contour.duplicate(), "geometry_contour_x":clean_contour_x.duplicate(), "geometry_lower_contour":clean_lower_contour.duplicate(), "geometry_lower_contour_x":clean_lower_contour_x.duplicate(), "geometry_layers":geometry_layers,
		"front_port_offset":front_offset, "rear_port_offset":rear_offset,
		"front_port_angle":front_angle, "rear_port_angle":rear_angle,
		"front_port_width":passage_width, "rear_port_width":passage_width,
		"profile":profile, "front_connector":front_connector, "rear_connector":rear_connector, "function":"Custom-built hull section with owner-selected dimensions and compatible hardpoints.",
		"install_tags":tags_by_profile[profile].duplicate()
	}
	modules.append(clean_name)
	module_specs[clean_name] = spec
	if not goliath_module_connections_valid(modules, module_specs):
		return false
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	var previous_morrow_history := morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	goliath["modules"] = modules
	goliath["module_specs"] = module_specs
	credits -= cost
	record_morrow_event("Custom Goliath hull section commissioned: " + clean_name, 2)
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return false
	return true

func dismantle_goliath_installation(installation: String) -> bool:
	var protected := ["Deployment Console", "Repair Gantry", "Recon Array"]
	var installed: Array = goliath.get("installed", [])
	if protected.has(installation) or not installed.has(installation):
		return false
	var refunds := {"Shield Projector":90, "Command Uplink":110, "Salvage Processor":100, "Bulkhead Grid":110, "Automated Sentry":140, "Signal Scrambler":120}
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	installed.erase(installation)
	goliath["installed"] = installed
	var integrity: Dictionary = goliath.get("installation_integrity", {})
	integrity.erase(installation)
	goliath["installation_integrity"] = integrity
	credits += int(refunds.get(installation, 0))
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		return false
	return true

func build_goliath_installation(installation: String, cost: int) -> bool:
	if not GOLIATH_INSTALLATION_COSTS.has(installation) or cost != int(GOLIATH_INSTALLATION_COSTS[installation]) or not can_install_goliath_system(installation):
		return false
	var installed: Array = goliath.get("installed", [])
	if installed.has(installation) or installed.size() >= goliath_installation_capacity() or credits < cost:
		return false
	var previous_goliath := goliath.duplicate(true)
	var previous_credits := credits
	var previous_morrow_history := morrow_history.duplicate()
	var previous_morrow_rapport := morrow_rapport
	var previous_morrow_arc_stage := morrow_arc_stage
	installed.append(installation)
	goliath["installed"] = installed
	var integrity: Dictionary = goliath.get("installation_integrity", {})
	integrity[installation] = 100
	goliath["installation_integrity"] = integrity
	credits -= cost
	record_morrow_event("Goliath installation commissioned: " + installation, 1)
	if not save_profile():
		goliath = previous_goliath
		credits = previous_credits
		morrow_history = previous_morrow_history
		morrow_rapport = previous_morrow_rapport
		morrow_arc_stage = previous_morrow_arc_stage
		return false
	return true
