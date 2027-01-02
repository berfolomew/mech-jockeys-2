# Mech Jockeys — Design Bible

This document is the governing design reference for the Mech Jockeys project. It records established direction, current prototype implementation and unresolved production work. New features should extend this framework rather than quietly replace it.

## 1. Core identity

**Mech Jockeys** is a competitive mech combat game with a substantial single-player world and progression layer.

The player is a **Jockey**: a military operator designed to function independently for extended periods, effectively a self-sufficient one-person sleeper army. Jockeys live aboard enormous military spacecraft called **Goliaths**.

A Goliath is the Jockey's home, headquarters, transportation, operational base and deployment platform. It is physically explorable and strategically consequential.

The **Pilot Mech** is a separate semi-personal battlefield avatar linked to the Goliath. The Jockey is not the ground-level fighter; the player controls the Pilot Mech.

Each Goliath has a supervising ship intelligence. It is a genuine character and operational companion, not merely a menu or status screen.

## 2. Scope boundaries

Keep:
- Physical Goliath exploration and customization.
- Modular ship construction and functional installations.
- Pilot Mech creation, part customization and moveset customization.
- Offline Bounty combat against NPC rivals, with direct local-network play as an optional nearby-player mode.
- Strategic Goliath battles.
- Travel, nonlinear regional campaigns, missions, NPCs, organizations, businesses, manufacturers and resources.
- Goliath infiltration and defense.
- A supervising Goliath AI character.
- Single-player platforming campaigns.

Release boundary: the current release is offline-capable and does not depend on a hosted matchmaking API, public relay, account service or internet connection. Public matchmaking and hosted relay deployment are deferred; the existing NPC opponent and direct local-network host/join path remain in scope.

Do not reintroduce as required gameplay:
- Master Bedroom functions or activities.
- Main Room personal-life activities.
- General personal-life simulation.
- Five-phase Operator Upkeep routines or mandatory daily upkeep.

The game is not a life simulator. Physical ship traversal remains central.

## 3. Three independent character/system layers

### Jockey
Jockey attributes:
- Body
- Mind
- Perception

These are the operator's own capabilities. Do not conflate them with Pilot Mech or Goliath statistics.

Jockey attributes improve through experience earned by doing:
- Body improves Repair Gantry efficiency.
- Mind improves command energy regeneration.
- Perception improves battlefield reconnaissance range.
Levels and experience persist. Growth comes from campaign, mission, Bounty and ship-defense experiences rather than a mandatory upkeep routine.

### Pilot Mech
Pilot Mech attributes:
- Speed
- Weight
- Jump

The mech is customized through modular physical parts: frame, head, arm assemblies, leg assemblies and reactor core. Part appearance and manufacturer identity are visible in the avatar lab. Its preview renders articulated upper/lower arm and leg assemblies, shoulder/elbow/hip/knee joint housings, actuator pistons, tier-specific reinforcement and distinct foot hardware rather than relying on single solid limb blocks. Speed, Weight, Jump and arm output are derived from the equipped frame, legs, core and arms. Kestrel, Vanta and Ashfall each offer coordinated part families with distinct engineering tradeoffs. The baseline Nova frame, Standard legs, MK-1 core and MK-1 arms are available initially; advanced frames, legs, cores and arms are unlocked through manufacturer purchases or mission outcomes and appear in the avatar lab when owned.

Combat uses direct side-view platform-fighter controls. The design is inspired by the precision, spacing and knockback dynamics of classic platform fighters, but should use original moves and original presentation.

Established movement:
- Left/right movement, gravity, air steering and jump.
- Grounded crouch.
- Standard double jump.
- No wall jump, air dodge or fast-fall unless separately designed and approved as a coherent extension.

Customizable move inputs:
- A, Forward A, Up A, Down A.
- B, Forward B, Up B, Down B.
- Crouching A, Crouching B.
- Air A, Air A Forward, Air A Backward, Air A Up, Air A Down.
- R grab, R Up, R Down, R Forward.
- Trigger blocks; trigger plus direction performs a dodge dash.

Combat health is numeric HP, not Smash-style damage percentage. Baseline fighter health is 100. Throw distance does not scale with HP.

### Goliath
Goliath strategic attributes:
- Vision: battlefield information, reconnaissance and target acquisition.
- Fabrication: quality and capability of deployed support units.
- Resource Intake: conversion of collected material into usable command energy.

Goliath statistics are independent of Jockey and Pilot Mech attributes.

## 4. Goliath construction and operations

### Construction model
The intended construction system has two stages:

1. Assemble the Goliath from modular physical hull parts. Geometry, size, material, slots, classification, manufacturer and model determine compatibility and interior space.
2. Explore the ship in a continuous 2D side-scrolling environment and construct its traversable interior with physical objects and functional installations.

Rooms and decks must physically connect through walkable connections, stairs or elevators. Installations are physical objects, not only menu entries.

Functional installations have strategic effects and can be damaged or disabled during infiltration. The ship is a player-built base, not a fixed hallway with decorative stations.

### Existing prototype construction
The current prototype includes:
- Persistent installation catalog and installation capacity.
- Eight purchasable hull sections: Auxiliary Deck, Industrial Wing, Command Annex, Hangar Extension, Sensor Spine, Cargo Cradle, Armored Bastion and Relay Gallery. Their lengths, materials, manufacturers, installation-slot counts and compatibility tags differ.
- Attached hull sections can be reordered in the Construction Bay; their physical sequence is saved and reflected in the continuous walkable ship layout.
- Two walkable service decks connected by a physical elevator.
- Twenty-nine physical interior furnishings and equipment types can be built, including manufacturer-specific command, sensor, salvage, maintenance, defense, power and deck-connection hardware. Each has catalogued manufacturer, material, footprint, mounting and occupancy rules; placed objects can be repositioned with saved clearance-aware placement across either service deck.
- Each added hull section carries manufacturer, material, geometry, installation-slot and compatibility-tag metadata. Its own length and slot count extend the deck and hardpoint capacity. Industrial Wing and Armored Bastion supply DEFENSE/FABRICATION compatibility; Hangar Extension and Cargo Cradle supply SALVAGE/LAUNCH; Command Annex, Sensor Spine and Relay Gallery supply COMMAND/SENSOR; Auxiliary Deck supplies general expansion. Strategic installations enforce these compatibility requirements.
- Grid-snapped 2D drag-and-drop placement with horizontal and vertical positioning, clearance checks and persistence.
- Physical furnishing placement persists across sessions and uses saved per-object positions, footprint checks and clearance-aware drag placement; wall-mounted passable fixtures do not consume floor occupancy. Interior furnishings can also be rotated in 90-degree increments from a touchscreen control; rotation and drag placement share hull-boundary, neighbour-clearance and Pilot-access validation. Automatic initial placement also respects hull margins, existing furnishing clearance and Pilot access. The swapped footprint and orientation are saved and reconstructed when the Goliath interior is reopened; rejected rotations leave the previous geometry and saved orientation intact. Failed placement or rotation saves restore the prior visible geometry and stored layout. Goliath touch movement and arrangement drags are released when the app loses focus.
- Fabrication Bay, Recon Array, Resource Reclaimer, Deployment Console, Cockpit, Construction Bay, Repair Gantry and Security Console.
- Shield Projector, Command Uplink, Salvage Processor, Bulkhead Grid, Automated Sentry and Signal Scrambler as purchasable systems.
- Goliath hull integrity and credit-funded repair.
- Goliath module installation and safe removal are transactional: failed profile writes restore the prior hull specification, credits and Jockey experience state. Installation commissioning also enforces the canonical catalogue price instead of trusting a caller-supplied cost. Installation build/dismantle, repair and physical placement persistence roll back their affected state when profile storage fails. Interior furnishing purchases and refunds now use the same transactional guarantee, restoring the previous furnishing inventory, placement metadata and credits if profile persistence fails.

A dedicated visual Hull Assembly Bay is accessible from the Command Deck. It presents the assembled section sequence as manufacturer-coded physical module cards and exposes install, reorder and safe-removal actions. The owner can now fabricate custom hull sections by choosing manufacturer, material, structural profile, length, height, deck clearance, hardpoint rating and front/rear attachment-port types. Non-universal attachment ports must match across adjacent sections, and the same connection validator governs custom fabrication and section reordering. Each custom section is persisted in the hull sequence and participates in the same capacity, compatibility and interior-layout calculations. Custom sections now support up to six composed hull subassemblies plus paired editable upper and lower hull cross-section contours with three to sixty-four independently positioned horizontal and vertical vertices, front/rear connector deck offsets, joint angles and passage width. Each vertex has its own horizontal percentage, upper offset and lower offset; the editor preserves endpoint order and inserts new vertices within the existing contour span. The hull renderer closes the authored upper and lower profiles into a two-sided hull silhouette; contour validation rejects fewer than three or more than sixty-four vertices, mismatched coordinate arrays, non-finite or out-of-range coordinates, mismatched upper/lower contour counts and crossed horizontal vertex ordering. The 64-vertex limit is enforced consistently by the editor, persisted specification validator and hull renderer. Custom hull sections also accept zero to eight owner-selected internal reinforcement rails; the selected layer count is validated, persisted, included in fabrication cost and rendered between the upper/lower contour surfaces. Sequential attachment validation rejects incompatible connector families, vertical offsets, joint angles and passage widths; the Goliath interior renders each joint's measured geometry. The walkable interior includes an opt-in cutaway planner overlay that divides every installed hull section into bounded bays on both decks, labels each compartment, exposes the walkable spine and marks vertical deck links. Pilot movement now validates the complete body-width footprint against every authored contour vertex and advances through hull-clearance transitions in bounded small steps, preventing narrow contour peaks from being skipped. A touchscreen COMPARTMENT PLAN panel now assigns persistent operational roles to each authored bay on either deck; assignments follow their named hull section when the section sequence is reordered, and the planner maps each installed vertical link to its physical hull bay. Each bay also lists its physically placed furnishings and installed systems, exposing room contents alongside its operational role and door state. A BUILD HERE action makes the selected bay the target for the next furnishing fit-out; placement is constrained to that room's bounds, every furnishing footprint must remain wholly inside one bay, and the build is rejected before purchase if no valid footprint is available. Morrow's COMPARTMENT PLAN report distinguishes assigned and unassigned bays and explicitly separates a planned room role from a physically installed deck connector. The planner also exposes persistent OPEN/CLOSED states for every adjacent same-deck bay door, renders structural compartment partitions and their open/sealed doorway states in the walkable view as well as the cutaway, maps installed vertical connectors to their hull bay and runs a graph-connectivity check from the built-in elevator. Morrow reports whether every compartment is reachable through open planned doors and installed vertical links, and the planner displays a live green/red connectivity status that updates immediately when a planned door is opened or closed. Closed planned compartment doors now block both hostile boarder routing and Pilot Mech movement across the deck; ordinary boarders require three breach actions while breachers and demolitionists can force the door in two, after which the persistent door state is reopened. Door closure is blocked while the Pilot Mech occupies the threshold, and the movement clamp prevents crossing in either direction while the door is sealed.

### Infiltration and defense
A hostile force can reach and breach the Goliath, navigate its physical interior and attack the core or installations. Destroying the Pilot Mech alone does not end the strategic conflict.

The current prototype has a playable three-wave boarding defense. Destroying the player Goliath core in Scrap Circuit automatically transitions into the boarding-defense encounter; a failed defense can be retried from the Security Console. Hull integrity carries between strategic battles and can be repaired in the Construction Bay.

The defense includes:
- Three escalating waves with five distinct boarder roles: raider, breacher, heavy, saboteur and demolitionist, plus a breach coordinator embedded in each wave.
- Boarders can prioritize installed systems, move to their saved physical deck positions, and damage persistent installation integrity until a system is disabled; surviving boarders then resume their advance toward the core. Each wave now includes a breach coordinator that prioritizes command/defense systems and grants nearby same-deck squadmates a movement and attack bonus while active; its command aura is visibly telegraphed and disappears when the coordinator is neutralized.
- The player directly controls the Pilot Mech to intercept boarders using the shared left joystick and two configurable A/B action buttons; short presses select grounded/directional moves, holding A performs a contextual grab/throw, holding B guards, and B plus a direction performs an evasive dash. The elevator remains a traversal interaction. Boarding attacks now use authored startup and active frames, move-specific hitbox widths and offsets, visible wind-up cues and active hitbox frames, alongside projectile/barrage, trap, counter, dash and pull behaviors.
- Recon Array and Automated Sentry provide automated deck defense.
- Fabrication and Command Uplink improve defensive strike output.
- Bulkhead Grid slows boarders and reduces core damage; Shield Projector further reduces core damage.
- Signal Scrambler delays reinforcement arrivals.
- Pilot integrity, installation integrity and Goliath hull integrity persist.
- The Repair Gantry and Construction Bay provide repair paths.

Boarders and the Pilot Mech traverse the two connected service decks through the built-in elevator or purchased stairwell/service-lift connectors. Boarders route to installation targets using the nearest available connector. When Bulkhead Grid is installed, reinforced barriers on both decks physically obstruct boarders whose route crosses them; boarders attack the barrier until it is breached, and the Pilot Mech can destroy it with a strike to reopen the route. Eight hostile roles now have distinct profiles and readable color identities: raiders pressure the Pilot Mech, breachers prioritize reinforced barriers, heavies absorb punishment, saboteurs target critical installations, demolitionists damage bulkheads more quickly, field medics restore up to two nearby same-squad boarders on their deck, signal jammers prioritize command/sensor systems, deal increased installation damage and disrupt nearby Pilot Mech movement while they remain on the same deck, and deck marksmen hold medium range to fire aimed projectiles at the Pilot Mech. Breach coordinators rally nearby boarders, improving their movement and attack output. Each squad shares its coordinator's installation objective; when that system is disabled or becomes unavailable, the squad atomically retargets the next valid strategic installation, with all members retaining the same installation objective and deck while preserving their individual mirrored flanking offsets. Each four-member squad uses a coordinator lane, opposing left/right approach lanes and a wider support lane; squad parity mirrors the formation direction. Once all members reach their assigned lanes, a shared breach signal holds them for a short synchronized wind-up before a single coordinated installation strike; a shared cooldown prevents duplicate strikes from one signal. This preserves coordinated intent without stacking every boarder on one approach point. Squads also spread cross-deck routes across viable installed lifts when the detour is modest, while falling back to the nearest lift when only one is available or the preferred route is too costly. Tactical multi-axis maneuver planning remains future work.

## 5. Goliath strategic battle

The strategic layer is a real-time deployment battle across four roads. The player can directly control the Pilot Mech or switch to Goliath command; the match continues during control switching.

- Goliath command spends energy to deploy support units by dragging a unit card onto one of the four roads; road buttons remain as an alternate input.
- Only the directly controlled Pilot Mech collects material orbs.
- AI-controlled Pilot Mechs do not collect orbs.
- Goliath core destruction prevents further replacement units.
- The opponent's final Pilot Mech must then be eliminated to win.
- Both sides field a Pilot Mech. Enemy combat units can damage the player's directly controlled or autonomous Pilot Mech, while the opposing Pilot Mech can be intercepted and destroyed by the player. If either Pilot Mech is destroyed while its own Goliath core remains operational, a replacement is fabricated after a short delay; once that core is destroyed, no further replacement can be produced and any surviving opposing Pilot Mech becomes the final unit that must be eliminated. Player Pilot integrity persists and is repaired at the Goliath Repair Gantry.
- Losing the player's Goliath core creates an internal boarding alert.

The battlefield has four parallel roads with two connecting alley/back-road corridors. Four authored connector-layout presets vary the corridor positions between matches while preserving the rule that lane changes are only possible inside those corridors. The Pilot Mech can change roads only while inside one of these connector corridors; lane switching is not unrestricted anywhere on the battlefield. Environments contain structures and platforming challenges, not just enemies.

The current prototype has:
- Four lane roads.
- Four distinct randomly selected authored terrain columns per match from a forty-column environment library, including eight additional regional variants for Kestrel Reach, Vanta Reach, Ashfall and Null Meridian.
- Cover reduces incoming damage; hazards and radiation damage units; boost and overcharge accelerate movement; gravity fields slow movement; ion interference halves command-energy regeneration; overcharge increases command-energy regeneration; EMP fields slow movement and suppress command-energy regeneration.
- Resource orbs.
- Support-unit deployment.
- Direct Pilot Mech / Goliath command switching.
- Pilot Mech direct control uses a left virtual joystick and two configurable A/B move buttons; joystick direction selects directional move slots, and road changes remain restricted to connector corridors.
- Final enemy Pilot Mech phase after enemy core destruction.

The current battle is a playable local prototype, not an online authoritative PvP implementation. The four-road connector rules are now active; online synchronization remains future work.

## 6. Competitive Bounty combat

Bounty matches are repeatable competitive Pilot Mech combat sets. There is no mandatory upkeep loop between matches.

The current prototype provides a local rival opponent and a best-of-three Bounty set:
- Each round is a three-stock fight.
- First to two round wins takes the set.
- Rival pressure increases across consecutive rounds.
- Set wins/losses, current streak, best streak and credits persist.
- Touchscreen controls use a left virtual joystick for movement, jumping and crouching, plus only two configurable A/B action buttons. Direction and stance contextualize the selected move; holding A invokes grab/throw and holding B invokes guard/dodge, with joystick direction selecting the contextual direction. Grab, throw, block and dodge are not separate touchscreen buttons.

The regional platforming campaign now uses the same two-button touchscreen combat language: a left virtual joystick handles movement and jump, while A/B select the configured move slots with directional context. Pressing either action near an active mission objective interacts with it, so no separate objective button is required. The current Bounty rival is a local CPU-controlled opponent and is the default offline play mode. Fighter presentation uses articulated upper/lower arm and leg segments with visible shoulder, elbow, hip and knee joints; attack extension, guarding, crouching, dodge lean and locomotion gait drive the pose, with manufacturer-accent armor detailing on the player Pilot Mech. The avatar lab preview reads equipped arm reach/width and leg stride/stance statistics, so limb proportions and preview gait reflect the same part-derived geometry used in combat. Equipped arm reach/width and leg stride/stance also scale authored strike reach, width, height and offsets in regional campaign and boarding defense; both modes use the same part-specific scaling rules so a Pilot Mech assembly does not change its combat footprint when the player changes modes. Optional nearby-player play uses an ENet Bounty host/join connection with host-authoritative combat simulation, remote input, 30 Hz state snapshots, RTT measurement and limited automatic client reconnection. The local lobby accepts validated IPv4, IPv6 or hostname endpoints, exposes a configurable UDP port in the valid 1–65535 range, and carries the advertised port through LAN discovery into the join form; invalid endpoint attempts are rejected before an active session is closed. Public matchmaking clients, hosted queue services and public relay deployment are deferred and are not required for this release. Host-authoritative snapshot reconciliation with acknowledged-input replay and bounded client-side movement prediction are implemented. The host records a bounded 250 ms defender history and uses synchronized client input timestamps, bound to fresh host-issued ping challenges, to adjudicate remote melee position, crouch and guard state against the historical target while applying outcomes to current authoritative state. Melee collision volumes and their rendered outlines follow the articulated elbow-to-wrist or knee-to-foot strike axis rather than using a fixed axis-aligned torso box. The target silhouette is resolved as separate head, chest and pelvis contact regions plus capsule segments for both arms and both legs, with limb radii scaled by equipped geometry. Bounty lag-compensation samples retain the exact articulated joint positions and contact radii from sample time, so later animation cannot rewrite a historical hit result. Melee strikes, swept projectiles and area/trap contacts all query that same articulated silhouette. Boarding-defense strikes now use the full authored two-dimensional hitbox width, height and offset for both boarder and bulkhead contact, and the displayed active hitbox matches the collision rectangle.

## 7. Moves and combat variants

The shared move catalog currently contains 40 original move concepts, including:
- Driving Palm, Reverse Heel, Double Impact, Ground Pulse, Charged Nova.
- Cloud Splitter, Meteor Drop, Spiral Ascent, Comet Drive, Nova Ring.
- Sliding Rush, Groundbreaker, Arc Jab, Backdraft Elbow, Cyclone Hook.
- Rail Lance, Echo Burst, Static Snare, Rift Step, Counter Bloom.
- Iron Verdict, Rising Talon, Gravity Well, Pulse Mine, Beacon Shot.
- Twin Comet, Aegis Break, Vortex Clamp, Shockwave Kick, Overload Crash.
- Skyhook, Falling Star, Phase Cutter, Resonance Wall, Ember Sweep.
- Ion Lariat, Quake Driver, Null Parry, Starfall Barrage, Breaker Line.

The current implementation exposes all 19 input slots through the Move Lab and gives all 40 moves individually authored startup, active and recovery frames plus hitbox dimensions, offsets and strike-limb assignment. Arm strikes use the animated wrist pose; authored kicks, sweeps and stomps extend the articulated lead leg, with the collision volume attached to the same animated foot and scaled by leg equipment geometry. Bounty combat and regional campaign strikes now use authored startup timing, active-window display and move-specific hitbox dimensions/offsets; the campaign also renders a wind-up cue before the active hitbox. Ground, directional, crouching, aerial and grab/throw slots are connected to combat input; touchscreen play uses a left virtual joystick and only the two A/B action buttons, with movement and stance contextualizing those actions.

Elemental variants are cosmetic only. The current list includes 15 non-neutral visual variants: Arc, Ember, Frost, Storm, Void, Radiant, Umbral, Plasma, Tidal, Terra, Gale, Crystal, Solar, Lunar and Chrono.

Ten eligible moves can use the pogo-style gameplay variant:
- Adds 10 frames of startup anticipation.
- Adds 50% damage.
- Preserves the normal active hit window after the delay.
- Uses a distinct anticipation effect.

The shared move catalog now drives specialized projectile, barrage, trap, counter, dash and pull behaviors in Bounty, regional campaign and boarding defense, alongside authored startup/active/recovery windows and move-specific hitboxes. Regional campaign and boarding strikes show startup cues and active hitboxes; campaign enemies and bosses now telegraph incoming attacks before firing. Active melee hitboxes and their visible strike indicators now share the same articulated pose: arm strikes follow the animated shoulder/elbow/wrist chain, while authored kicks, sweeps and stomps extend the lead leg and attach collision to its animated foot. Arm reach/width and leg stride/stance scale their respective collision geometry; remote move selection and elemental presentation now resolve from the locked remote loadout. Expanded move-specific animation sets and full competitive combat production remain.

### Course Forge

- Course Forge validates the selected objective against the current tile layout before playtesting, saving, and sharing. The all-boost objective requires at least one boost tile and is persisted with saved courses and share codes.
The Course Forge is a player-authored platform-course workbench, not a procedural campaign-map generator. Its 28×10 grid supports platform, hazard, boost, goal and erase tools with tap/drag editing. A course must contain at least one platform, a platform beneath the fixed runner spawn, and exactly one goal; all saved tile coordinates and tile types are validated against the authored grid bounds. Up to twelve named courses persist in the shared player profile; the player can save, load, overwrite by name and delete courses. The editor accepts native touchscreen tap and drag events as well as mouse input, and the playtest mode supports touchscreen left/right/jump controls plus keyboard input. Held touch controls and the fixed-step accumulator reset when the app loses focus, preventing stale movement input on return. Playtest entry is blocked until the authored layout passes course validation, and the runner is constrained to the course grid. The circular runner collision shape is tested against complete tile rectangles for hazards, boosts and goals; platform support and landing account for overlap across adjacent cells rather than relying on the runner's center column. Playtest movement runs through a bounded 120 Hz fixed-step accumulator to avoid frame-rate-dependent acceleration and reduce collision tunneling; boost launch occurs on contact entry and can retrigger after the runner leaves and re-enters the tile, without repeatedly firing while stationary on it. Boost tiles remain in the authored course after activation so they can be reused on subsequent runs. Objective mode defaults to the original single-goal behavior, with an optional all-boosts-plus-goal condition that requires each boost tile to be activated once before the goal completes. Version-2 portable course codes preserve objective conditions and continue to import version-1 codes with the original goal-only behavior; format, version, coordinate, tile and objective fields are strictly validated. Community publishing, more tile types, additional objective types and richer playtest physics remain open.

## 8. Travel, campaigns and missions

### Regional campaign
Players can start at any regular location and complete regular locations in any order. Each location has a distinct identity, environment, circumstances, NPCs, organizations, businesses, resources and opportunities. The current World Foundry executable content categories are missions, NPCs, manufacturers, stages and bosses; business/service-provider generation is a future content category, not a currently implemented gameplay loop.

Current regular locations:
- **Kestrel Reach** — industrial relay territory.
- **Vanta Reach** — orbital salvage frontier.
- **Ashfall** — contested foundry district.

Each currently has an authored platforming operation and a location boss. Regional stages also use timed, visibly telegraphed environmental hazards: Kestrel relay discharge arcs, Vanta magnetic recovery fields that pull the Pilot Mech, and Ashfall furnace vents. Hazard cycles include warning, active and cooldown phases. Boss and patrol attacks display readable warning telegraphs before firing. Completing a regional operation unlocks a location-specific external support relationship:
- Kestrel Relay Authority: improved reconnaissance while operating in Kestrel Reach.
- Vanta Salvage Cooperative: improved material-orb yield while operating in Vanta Reach.
- Ashfall Foundry Freehold: improved deployed-unit performance while operating in Ashfall.

These are external support relationships, not intrinsic permanent stat buffs. Their current prototype effects are active when operating in their associated location.

### Field missions
Missions are distinct deployments offered by local organizations, not simply the regional campaign itself. One contract may be active at a time; there is no daily acceptance cap. An accepted contract remains resumable until completed, and completed contracts can be repeated whenever the player is ready for another deployment. Each contract has two approaches: **Controlled** uses a safer route and builds more organizational standing; **High-Risk** changes objective locations, adds hostile patrols, pays extra credits and unlocks a manufacturer part. Organization standing persists, increases later contract payouts by five credits per standing point, capped at a 100-credit bonus, and unlocks regional support plus a manufacturer part at standing five. High-risk hardware rewards can be equipped through the Manufacturer Network.

Current mission contracts:
- Kestrel Reach — Signal Intercept: recalibrate three relay nodes.
- Kestrel Reach — Deadband Cartography: map three unstable signal pockets.
- Kestrel Reach — Civic Relay Restoration: reconnect three civic checkpoints.
- Kestrel Reach — Warden Hunt: recalibrate three anchors and defeat the upgraded Relay Warden.
- Vanta Reach — Wreck Recovery: recover three navigation-core fragments.
- Vanta Reach — Recovery Drone Blackboxes: recover three drone flight recorders.
- Vanta Reach — Towline Breaker: disable three seized salvage anchors.
- Vanta Reach — Harvester Hunt: secure three salvage tethers and defeat the upgraded autonomous Harvester.
- Ashfall — Foundry Sabotage: disable three production relays.
- Ashfall — Shift Evacuation: recover three worker transponder records.
- Ashfall — Forge Material Audit: secure three production records.
- Ashfall — Colossus Hunt: stabilize three furnace regulators and defeat the overdriven Foundry Colossus.
All three boss-hunt contracts require both objective completion and boss defeat before extraction; their bosses escalate into phase two at half integrity. Owner-approved boss encounters may author one to three phases; three-phase bosses enter a final critical phase at 25% integrity with a six-shot Prime spread, faster projectiles and increased damage.

Each has its own objectives and specialized reward. The two approaches alter objective positions, patrol density, credits, organization standing and manufacturer-part rewards. The mission board now has nine named local contacts with distinct roles and operational briefings, offering twelve contracts across the three regions, including three boss-hunt rematches that require objective completion and boss defeat before extraction. Each regional contact offers three location-specific evidence approaches; verified case notes persist, duplicate rewards are blocked, and each note increases the associated organization's standing by one. Reopening a contact surfaces previously recorded evidence. Dialogue reflects regional circumstances and changes when the Jockey earns standing five. Evidence investigations support a persistent one-time case-synthesis outcome: all three independent local evidence paths must be recorded before the contact can resolve the case, granting a 25-credit completion reward and one additional organization-standing point while adding a verified synthesis event to Morrow's operational history. Duplicate synthesis is rejected. Evidence-note recording and case synthesis now roll back notes, standing, credits, resolved-case state and Morrow rapport/history if profile persistence fails. Mission acceptance validates the contract's regional organization and approach; mission completion requires the matching active contract and region, then commits its rewards, mastery, Jockey experience and relationship changes as one persistence transaction. Repeated deployments remain permitted, while completion history keeps unique contract identifiers. A resolved case now materially changes its matching and related operations within the same region: verified patrol intelligence is displayed in the briefing, hostile unit integrity is reduced by 12%, and hostile damage is reduced by 10%. The exact originating contract also receives a 35-credit mission-completion bonus; related contracts inherit the intelligence effect without repeating that reward. Duplicate synthesis is rejected. Deeper branching outcomes and authored alternate mission variants remain.

### Final theatre
Completing all three regular regional operations unlocks the **Null Meridian** final theatre. It is not a normal travel location and does not provide ordinary regional support bonuses.

Its three operations are strictly linear:
1. Outer Array — Perimeter Breach.
2. Control Vault — Warden Prime.
3. Central Heart — Meridian Core.

The player cannot select a later final operation early. Progress persists between stages. Each final guardian has a distinct authored pattern identity: the Meridian Gatekeeper deploys the Meridian Lattice, Warden Prime uses the Vault Seal, and the Meridian Core Avatar releases the Heart Nova. Each guardian cycles its signature pattern with supporting regional patterns, escalates at half integrity, and enters a unique empowered phase at 25% integrity; the final phase widens attack coverage and increases projectile speed and damage. These encounters use the existing telegraph, projectile and three-phase boss framework rather than introducing new movement verbs or statistics.

## 9. Manufacturers and economy

Manufacturers produce coordinated ecosystems of Pilot Mech parts, Goliath components, construction objects, military equipment and specialized technology. Their products should express a consistent engineering philosophy and playstyle.

Current prototype manufacturers:
- **Kestrel Dynamics** — precision mobility and reconnaissance hardware.
- **Vanta Salvage Cooperative** — recovered industrial technology rebuilt for adaptable field use.
- **Ashfall Forgeworks** — heavy fabrication, durable frames and decisive close-range force.

The current Manufacturer Network offers 32 persistent purchasable Pilot Mech products across frame, head, arms, legs and reactor categories. New Echo Spectrum Optic, Mag-Anchor Leg Assemblies, Forgeheart Mk-VI Reactor and Anvil Mk-VI Actuators extend the catalog with active-spectrum detection, magnetic traction and heavy assault hardware. Skyweave, Patchwork and Breachbreaker frame families add distinct Kestrel aerial mobility, Vanta field adaptability and Ashfall impact resistance profiles. Vectorlight Mk-VII cores, Fieldweave modular arms and Rampart breach greaves extend the ecosystem across Kestrel core, Vanta actuator and Ashfall leg categories. New Strider and Aerofoil mobility assemblies, Mosaic and Reclaimer sensor/reactor systems, and Siegebreaker/Anvil heavy hardware expand the three manufacturers' distinct engineering profiles. New Ranger, Prism, Crawler and Mk-IV products add distinct Speed, Weight, Jump, arm-power and sensor-range profiles; the Prism head's sensor-range bonus extends Pilot Mech-controlled threat detection. Purchasing unlocks the part and equips it; owned parts can be re-equipped later. Equipped manufacturer parts earn persistent mastery experience from Bounty sets and campaign/contract completions, advancing through four displayed mastery ranks without changing the established chassis stat boundaries. The Avatar Lab now exposes every owned advanced assembly, including STRIDER/SIEGE/SKYWEAVE/PATCHWORK/BREACHBREAKER frames, AERO/RAMPART legs, MOSAIC heads and MK-5/MK-7 arms/cores, with animated reactor, actuator and mobility-thruster preview effects. The catalog should expand further into specialized military equipment and broader cross-category product lines.

The economy currently uses credits from campaign operations, mission contracts and Bounty set wins. Contract acceptance is not throttled by a daily slot; one contract may be active at a time, and another can be accepted after completion. Pricing and progression balance are provisional.

## 10. Goliath ship intelligence

**Morrow** is the current prototype identity for the Goliath's ship intelligence.

Character direction:
- Calm, observant, restrained and operationally direct.
- Speaks as a genuine presence aboard the ship, not as a detached menu.
- Monitors ship integrity, installations, Pilot Mech condition and deployment records.
- Gives clear recommendations without taking control away from the Jockey.
- Treats the Jockey as the decision-maker.

Morrow currently has an interactive holographic presence in the Goliath interior and can discuss ship status, Pilot Mech status, deployment assessment and system priorities. Its working characterization is a measured, evidence-led supervisory intelligence: concise, protective of ship and Pilot integrity, willing to disagree, and occasionally dry rather than sentimental. It advises but does not override the Jockey's deployment authority. Morrow keeps persistent operational memory of repairs, installations, mission outcomes, Bounty results and boarding events; operational rapport changes dialogue tone, and recent events inform status reports. A four-stage persistent character-development arc is now active, and the Command Deck includes a shipwide Morrow operational relay that surfaces rapport, current doctrine and recent operational memory. Morrow dialogue now includes native system text-to-speech playback with a calm, slightly measured delivery and a stop control; voice availability depends on the device's installed speech engine. Verified-case intelligence and hull-joint diagnostic topics connect Morrow to persistent evidence synthesis and measured physical connector tolerances. A shipwide CALL MORROW control opens the dialogue from either walkable deck, rather than requiring travel to the intelligence station. Morrow now provides reactive ambient guidance across both decks, prioritizing active boarding alerts, critical hull or Pilot Mech integrity, and the nearest physical installation or furnishing; ambient guidance can be spoken on demand through the device's system voice. An opt-in AUTO VOICE control announces newly detected boarding breaches, critical hull or Pilot Mech integrity, and disabled installations, with a cooldown to prevent repeated interruptions. Morrow's dialogue now includes Jockey-development advice that separates pilot progression from chassis hardware, manufacturer-network inventory and standing analysis, active field-contract context, and practical boarding-defense doctrine tied to the ship's installed systems and physical deck transfer points. A live INTERIOR CONSTRUCTION topic reports hull-module, compartment, furnishing, installation-capacity, room-role and open-connector status from the current ship layout. Boarding doctrine now reports damaged defensive installations, live security-role mitigation, sealed internal doors and current compartment connectivity, with repair and route warnings derived from the current ship state. More character-specific commentary beyond ship construction and operational diagnostics remains open.

## 11. World/content generation philosophy

The world should contain the seeds of its own content. AI agents generate bulk content within user-defined frameworks; they do not own the creative direction.

Underlying relationships, constraints, circumstances and systems should allow agents to derive coherent:
- NPCs and organizations.
- Missions and branching objectives.
- Manufacturers and coordinated product catalogs.
- Locations, stages, bosses and rewards.
- Interior objects, military equipment and support services.

Creative standards:
- **Style** — the visual and tonal identity.
- **Lore** — the facts and causal relationships of the world.
- **Personality** — the behavior and voice of characters and organizations.

Distinguish established facts from reasonable new derivations. New content must fit existing lore and not contradict it.

## 12. Production priorities still open

The connected prototype is not the complete game. Current accounting of the major systems:
1. **Implemented release scope — Goliath hull assembly.** Eight manufacturer-specific expansion sections plus three base hull sections carry model, manufacturer, material, structural class, geometry, length, width, height, deck clearance, per-section hardpoint capacity and compatibility tags. Distinct hull profiles are drawn in the walkable interior; installation placement now validates the specific module's tags, contour-derived local clearance sampled at every contour vertex beneath the full footprint and available hardpoints. Reordering validates all installed-system and furnishing footprints against the proposed module sequence; safe section removal shifts downstream placements and is rejected if it would strand an installation or leave a furnishing without its required clearance. Module specifications, installation integrity, furnishing positions/rotations and compartment plans are retained and sanitized on profile reload. Custom owner-authored section fabrication supports up to six independently selected, non-duplicated physical subassemblies (side pods, reinforced spines, sensor masts, cargo rails, docking gantries and defense bulkheads) in addition to the primary structural profile; all six selectors are exposed in the Assembly Bay, the composed geometry metadata is persisted with the section and the renderer displays each selected component. Paired upper and lower hull surfaces each support up to 64 independently adjustable vertices with independent horizontal positions and vertical offsets; clearance checks and the walkable renderer interpolate each surface separately, and installation footprint validation samples vertices from both contours. The two-deck compartment planner exposes persistent partition-boundary controls with 180-unit minimum bay clearance, per-bay operational roles, adjacent door states and independently sealed vertical links; the resulting connectivity graph is live and doors/links constrain physical traversal. Owner-authored internal reinforcement rails now provide zero to eight interpolated structural layers between the paired contour surfaces; both paired surfaces are independently authored, while additional multi-surface layering beyond this paired hull shell is outside the current construction model. Planned compartment doors now act as physical Pilot Mech movement barriers on their own deck; sealed doors render as solid barriers and open doors expose a traversable full-height doorway in the normal walkable view, with the cutaway retaining the same state. Opening a planned door restores passage in both directions. Vertical transfers now require a registered connector position shared by both decks; destination landings are checked against blocking floor furnishings, and obstructed transfers are rejected instead of placing the Pilot inside an object.
2. **Implemented release scope — interior construction.** Physical installations and twenty-nine manufacturer-built operational furnishing/equipment types have footprints, saved positions and clearance-aware drag placement on either deck. Automatic placement evaluates the complete hull contour footprint, and saved furnishing positions are revalidated and safely recovered when a hull edit changes local clearance. Floor-mounted blocking furnishings now stop player movement on their own deck and support vertical landings; passable or wall-mounted fixtures do not block traversal, and jumping clears floor obstacles. Floor-blocking equipment and wall-mounted passable fixtures use separate placement/overlap rules. Two walkable decks, a built-in elevator, purchasable stairwell connectors and secondary service lifts are present; the Pilot Mech can use the connectors and boarders route through the nearest available deck link. The planner edits bay boundaries, doors, vertical links and operational roles, and now supports owner-created rooms by splitting a bay or merging adjacent bays. Each module/deck supports up to five bays where the module length permits, with a minimum 180-unit width per bay; new or moved partitions are rejected if they would cross existing furnishings or installations. Bay roles shift with existing rooms when a split or merge changes bay indices; door states on the edited module/deck reset open so no stale door key can seal the wrong passage. Partition edits roll back if profile persistence fails. Each bay lists its physical contents and can be selected as the target for new fit-out; furnishings must fit wholly inside one bay, and a build is rejected before purchase if no valid room footprint exists. A broader furnishing catalog remains.
3. **Implemented release scope — boarding.** Three escalating waves, target-prioritizing boarders, persistent installation damage and a Repair Gantry loop are present. Nine hostile specialist roles are active: raiders, breachers, heavies, saboteurs, demolitionists, field medics, signal jammers, deck marksmen with medium-range projectile attacks, and shield bearers who reduce incoming damage to nearby same-squad allies on their deck. Pilot Mech and hostile boarding projectiles use swept segment collision against their targets, preventing fast shots from passing through a target between physics updates. Each wave is split into independent four-boarder squads with a coordinator at each squad's head; coordinator bonuses, medic recovery and shield coverage are restricted to that squad and deck. Each squad follows mirrored three-lane flanking offsets that survive objective retargeting and influence cross-deck lift selection. Each coordinator selects a squad-specific valid installation objective, and non-medic squadmates inherit that target and its deck position so each squad advances as a coordinated strike group rather than selecting unrelated systems. Medics restore up to two nearby same-squad boarders on their deck; jammers prioritize command/sensor installations, inflict increased system damage and reduce Pilot Mech movement speed while they are within disruption range on the same deck. Boarders and the Pilot Mech traverse two connected service decks through the built-in elevator or any purchased stairwell/service lift; boarders select the nearest available deck link and route toward installations using their saved 2D deck positions. Installed Bulkhead Grid creates a destructible reinforced barrier on each deck: boarders must breach a barrier that intersects their route, while Pilot Mech strikes can destroy it and reopen passage. Additional specialist roles and larger coordinated multi-squad tactics remain.
4. **Implemented release scope — Pilot Mech combat.** All 19 loadout slots and 40 individually authored move frame/hitbox profiles are connected to local Bounty combat, with specialized projectile, barrage, trap, counter, dash and pull behaviors also implemented in regional campaign and boarding defense. Fast Bounty projectiles use swept segment-versus-target collision, resolving contact along the full movement step rather than checking only the final projectile position. Equipped arm reach/width and leg stride/stance now drive arena limb articulation, attack reach and part-specific hitbox scaling, including bounded remote profile values. Client movement prediction reconciles to host snapshots and replays only unacknowledged input; reconnects clear stale prediction history. Boarding squads retain mirrored multi-lane flanking positions when their shared installation objective is retargeted. Melee contact now resolves against discrete head, torso and pelvis regions plus articulated target arm/leg segments; bounded lag-compensation history preserves target facing, velocity, stance, limb dimensions and active attack pose. Further balance tuning and production online combat remain separate from functional scope.
5. **Implemented release scope — modular Pilot Mech.** Frame, head, arms, legs and reactor customization plus manufacturer products and derived Speed/Weight/Jump stats are present. The Avatar Lab now exposes every owned advanced assembly with animated reactor, actuator and mobility-thruster preview effects. Part-specific arm/leg combat animation and hitbox synchronization is implemented; mastery applies bounded performance bonuses to the equipped product category: Frame/Leg mastery improves Speed and Jump, Core/Arm mastery improves arm output, and Head mastery improves sensor range. Bonuses rise by 1.5% per rank for mobility parts and 2% per rank for power/sensor parts, capped at rank four; mastery remains tied to owned equipment.
6. **Implemented release scope — Bounty combat and local play.** Offline NPC Bounty sets are the default playable mode and do not require a network connection. The optional nearby-player mode uses direct-IP ENet host/join with opt-in local-network UDP host discovery, validated IPv4/IPv6/hostname entry, configurable UDP ports, discovered-port handoff, remote input, host-authoritative fighter simulation and 30 Hz state snapshots. A reliable authoritative state snapshot restores fighters, projectiles, traps, round score and set progression after a client reconnects. Remote input packets are strictly type-checked, sequence-validated and rate-limited before simulation; movement is clamped, incoming mech stat multipliers are bounded, and remote move/pogo/element loadouts are sanitized against the host's authoritative catalog and slot count, then locked for the duration of that connection to prevent mid-match equipment changes. Public matchmaking, hosted queue services and public relay deployment are explicitly deferred and are not required for this release. Stronger competitive anti-cheat and production live-service operations remain outside the current release target.
7. **Implemented release scope — four-road battlefield.** Forty authored map columns are available and four distinct columns are selected per match; eight region-labelled variants add distinct terrain ordering for Kestrel Reach, Vanta Reach, Ashfall and Null Meridian, with regression checks for every authored name. gravity-distortion zones slow Pilot Mech and support-unit movement, boost lanes accelerate units, ion-interference zones suppress command-energy regeneration, radiation fields damage the Pilot Mech and units that traverse them, overcharge zones improve movement and command-energy regeneration, EMP zones slow movement while suppressing command-energy regeneration, and REPAIR zones restore five Pilot Mech integrity per second while occupied; road changes are restricted to connector alleys, and both sides field Pilot Mechs with core-dependent replacement. Signal Saboteurs can disable external support links for 12 seconds, suppressing recon, salvage or fabrication bonuses. Regional campaign stages also use timed telegraphed relay arcs, magnetic-pull fields and furnace vents. Additional authored road-column variants remain.
8. **Implemented release scope — regional progression.** Three nonlinear regular locations, a final linear campaign, nine named NPC contacts across three regional organizations and twelve distinct mission contracts are present, including three boss-hunt rematches. Nine additional contracts have authored location-specific stage layouts, reachable three-objective routes, controlled/high-risk variants and distinct manufacturer-part rewards; boss-hunt extraction requires both objectives and boss defeat. Bosses escalate into visibly marked phase-two attack patterns at half integrity. Controlled routes build standing while high-risk routes trade some standing for immediate equipment. More stages, deeper branching outcomes and consequential opportunities remain.
9. **Implemented release scope — manufacturer ecosystem.** Three manufacturers supply 32 persistent Pilot Mech products and Goliath hull/furnishing families. Echo Spectrum Optic, Mag-Anchor Leg Assemblies, Forgeheart Mk-VI Reactor and Anvil Mk-VI Actuators add specialized sensor, traction and heavy-assault assemblies. Owner-approved concepts can now be commissioned into any of the five canonical hardware categories with complete owner-authored bounded stat profiles; additional product families are content expansion rather than missing commissioning functionality.
10. **Implemented release scope — Jockey skill tree.** Body, Mind and Perception gain experience; three stage-linked nodes unlock from Kestrel, Vanta and Ashfall operations, with three tiers of field-experience nodes for each attribute. Level three unlocks the established repair, command-regeneration and threat-detection specialization; levels four and five unlock advanced and expert nodes that further improve the same branch capability. The 15-node tree has persistent unlocks and cumulative effects: Body improves Repair Gantry efficiency and damage resilience, Mind improves command energy regeneration, and Perception improves threat-detection range. Three mastery capstones now require both level five and their associated regional operation: Titan Protocol further reduces incoming damage, Command Overdrive increases command energy regeneration, and Predictive Combat Matrix extends threat detection and boss telegraph time. Existing profiles are checked for eligible capstones when loaded. The three final-campaign stages award distinct attribute experience packages aligned to their operation focus; additional skill branches remain.
11. **Implemented release scope — Morrow.** A holographic presence, shipwide Command Deck relay, system-priority dialogue, persistent operational memory, rapport-sensitive status reports, native device text-to-speech playback, verified case-intelligence reports and dimensional hull-joint diagnostics are present. Morrow also provides contextual shipwide operational guidance on both walkable decks, prioritizing active boarding breaches, critical hull integrity and critical Pilot Mech integrity before routine construction advice. A four-stage, persistent character-development arc moves from verified telemetry through coordination and proactive trust to a shared operating doctrine; an operational-log topic surfaces the recent events behind that development, including boss phase escalations and victories. Ambient guidance can be spoken on demand through the device's system voice. An opt-in AUTO VOICE control announces newly detected boarding breaches, critical hull or Pilot Mech integrity, and disabled installations, with a cooldown to prevent repeated interruptions. Morrow's operational log now interprets recent boss phase escalations, boss victories, boarding events, repairs, installation changes and contract outcomes with evidence-bounded tactical assessments rather than merely repeating event names. It also distinguishes Bounty set performance from general readiness, location-bound support from global progression, organization standing from generic reputation, Jockey skill growth from chassis hardware, owner-approved World Foundry content from pending submissions, and measured hull-joint constraints from cosmetic geometry. Boarding doctrine additionally inspects live defensive-system integrity, sealed compartment doors, security-role mitigation and graph connectivity before recommending repairs or route changes. Deeper character-specific commentary remains open.
12. **Implemented release scope — framework-driven AI content generation.** WorldContentFramework provides five deterministic mission, NPC and manufacturer seed variants per regular location, plus location-grounded stage and boss seeds. Validation enforces lore relationships, location-specific boss attack patterns and stage/boss hazard provenance, supported mission approaches, strict list and phase field types, fixed authored maps, existing-object-only transformations, stat/movement boundaries and reward provenance. The World Foundry workbench creates and copies external-agent briefs, validates returned JSON against the selected seed and a complete candidate schema, and stores only valid payloads in a persistent owner-review queue. Candidate validation protects deterministic identity and immutable framework fields, rejects unknown category fields, enforces regional provenance and bounded text/list data, and prevents external payloads from assigning their own review status. The owner can revalidate and explicitly approve entries into a separate persistent approved-content archive or reject them. Queue, approval and rejection transitions restore their prior pending/approved arrays if profile persistence fails; a failed NPC opportunity save also rolls back its credits, standing, support unlocks, training, reconnaissance state and Morrow relationship changes. Owner-approved mission and boss entries now appear on the mission board as additional contracts, use existing fixed authored campaign geometry with deterministic objective positions, and retain location-grounded organization standing and manufacturer rewards. Generated missions currently use the supported contextual-interaction objective; collect/defeat/sabotage objective types are not accepted until they have distinct runtime implementations. Approved boss entries spawn their owner-approved boss identity and use their validated regional attack-pattern sequence, with one to three authored phases. Three-phase bosses enter a distinct phase-three state at 25% integrity, with a wider Prime spread, faster projectiles, increased damage and a unique visual/telegraph treatment. Owner-approved NPC entries appear as named local contacts with their approved motivation and opportunity dialogue. Each generated contact offers a persistent, one-time four-way choice: commit to the local organization for up to two standing and 25 credits; take a 70-credit salvage payout without the standing increase; request role-grounded field training for 35 XP in a primary Jockey attribute, 20 XP in a secondary attribute and 15 credits; or fund a regional reconnaissance sweep for 20 credits and one standing. Reconnaissance creates persistent regional patrol intelligence that applies the same 12% hostile-integrity and 10% hostile-damage reduction as a synthesized evidence case across that region, including both the region operation and its field contracts. It does not award the evidence-case-only 35-credit completion bonus. Duplicate resolutions are rejected. Kestrel contacts train Perception/Mind, Vanta contacts train Body/Perception, and Ashfall contacts train Body/Mind. Duplicate resolutions are rejected. Reaching standing five through the support choice also unlocks that region's support relationship and its local standing product; duplicate resolutions are rejected. Approved manufacturer entries appear in the Manufacturer Network as clearly labeled development concepts. The owner can commission an approved concept into an unassigned canonical frame, head, arms, legs or core assembly. Each commission requires a complete owner-authored category-specific stat profile (FRAME: speed/weight/jump; HEAD: sensor range; ARMS: weight/power/reach/width; LEGS: speed/weight/jump/stride/stance; CORE: weight/power), with every multiplier finite and bounded from 0.70 to 1.80. The profile is stored with the product and applied to derived Pilot Mech stats when that assembly is equipped; products enter the normal purchase/equip/mastery catalog and unlock the selected assembly in the Avatar Lab. Duplicate commissions and malformed or incomplete persisted specifications are rejected. Approved stage entries become additional regional contracts that reuse the matching authored location layout and its approved regional boss identity; no generated map geometry is introduced. Morrow reports approved mission, boss, stage, NPC and manufacturer-concept counts alongside pending review totals. Direct external-agent execution is now supported through a runtime-configured OpenAI-compatible chat-completions endpoint; the workbench handles transport, response extraction, framework validation and owner-review queue insertion, while keeping bearer tokens out of profile persistence. Additional NPC opportunity branches and new authored stage layouts remain.

## 13. Project integrity

- Continue development on `integration/mech-jockeys-connected-foundation`.
- Keep `main` untouched.
- Keep PR #1 draft/open unless the owner explicitly requests otherwise.
- Verify code with Godot 4.8 GitHub Actions before claiming a change passes.
- Do not describe prototypes as finished production systems.
- Preserve the established scope boundaries above.


Hull geometry diagnostics: Morrow reports each custom section's contour-vertex count and composed physical component count alongside connector-family and dimensional tolerance checks.


Operational compartment bonuses: each assigned bay contributes 2% to its mapped role effect, capped at 10% per role. Command and Power improve Goliath command-energy regeneration; Fabrication reduces custom hull commission cost; Repair, Medical and Utility improve Pilot Mech repair effectiveness; Crew increases Jockey XP; Cargo increases resource intake; Security reduces boarding-party damage; Sensor improves sensor effectiveness. Morrow's compartment report surfaces the active role counts and bonus percentages.


Pilot Mech equipment geometry: equipped arms contribute arm reach and width, while leg assemblies contribute stride and stance. Arena limb articulation uses those values, and the same arm reach/width scales the corresponding attack hitbox and grab/pull distance. Remote loadouts carry these geometry values through the host's bounded profile validation so visuals and collision remain synchronized without accepting unbounded dimensions.


Latest implementation status: the two-deck compartment planner now has persistent role assignment, open/closed doors, live connectivity feedback, safe Pilot Mech door clearance and hostile boarding-door breach behavior. Role assignments grant capped operational bonuses (2% per assigned bay, maximum 10% per role) to energy regeneration, custom hull commissioning cost, Pilot Mech repair, Jockey XP, resource intake, boarding defense and sensor effectiveness. Equipped Pilot Mech arm reach/width and leg stride/stance now affect both Avatar Lab preview and Bounty arena movement/attack collision. Remote arena loadouts are bounded before those geometry values are applied.

Vertical deck-link planning: each installed elevator, stairwell or service connector can be independently opened or sealed in the compartment planner. Sealed connectors cannot be used for deck transfers and are excluded from the live compartment connectivity graph; closing every vertical link correctly marks the two-deck plan as disconnected. A connector cannot be sealed while the Pilot Mech occupies its access platform, preventing the player from being trapped by a closure. Link states are persisted in the Goliath profile and sanitized against the installed connector catalogue. The cutaway view and Morrow's compartment report distinguish installed connectors from currently open passages.


Morrow's verified-intelligence report now lists funded reconnaissance regions alongside evidence-case progress. It explains the shared 12% hostile-integrity and 10% hostile-damage reduction across regional operations and field contracts, while preserving the 35-credit bonus as an originating synthesized-contract reward.
