# Mech Jockeys

Mech Jockeys is a systems-driven mech combat and campaign game built in Godot 4.8. The player is a Jockey: an independently operating military specialist whose home, headquarters, transportation and deployment platform is a large military spacecraft called a Goliath. The Jockey commands a separate Pilot Mech battlefield avatar.

## Current project

- Engine: Godot 4.8
- Main scene: `hub.tscn`
- Shared persistent profile: `game_state.gd`
- Primary integration branch: `integration/mech-jockeys-connected-foundation`
- Design reference: [DESIGN_BIBLE.md](DESIGN_BIBLE.md)

## Current playable systems

- Command Deck hub and persistent profile.
- Two-deck walkable, expandable Goliath interior with an elevator, twenty-six manufacturer-built physical furnishings and equipment types, touchscreen arrangement, manufacturer-specific hull modules, a dedicated visual Hull Assembly Bay with owner-designed custom section fabrication, up to three composable physical subassemblies, a three-point editable hull contour and editable front/rear connector deck offsets, joint angles and passage widths. Connector-family and dimensional compatibility are validated before attachment, and the Goliath interior visualizes the resulting joint geometry. Morrow's structural diagnostics report section-to-section connector tolerances and hull continuity, and a CALL MORROW control opens dialogue from anywhere aboard the Goliath.
- Morrow, the Goliath ship intelligence, with an interactive holographic conversation, native device text-to-speech playback, a shipwide Command Deck relay, reactive ambient guidance based on nearby equipment and critical ship/pilot conditions across both decks, optional system-voice playback, opt-in event-triggered spoken alerts for boarding breaches, critical integrity and disabled installations, a persistent four-stage development arc and operational event log.
- Pilot Mech frame, head, arms, legs and reactor-core customization, a 26-product manufacturer network and derived Speed/Weight/Jump/arm-output attributes. The Avatar Lab exposes every owned advanced assembly (including STRIDER/SIEGE frames, AERO legs, MOSAIC heads and MK-5 arms/cores) with animated reactor, actuator and mobility-thruster preview effects.
- Full 19-input move configuration backed by 40 authored move definitions with stable IDs, startup/active/recovery timing and move-specific hitbox geometry, elemental cosmetic variants, eligible delayed pogo variants and distinct projectile/barrage/pull/dash/counter/trap behaviors.
- Side-view direct combat Bounty sets against a local rival or a direct-IP network opponent. The host simulates combat authoritatively; remote input is streamed to the host and state snapshots are sent to the client. Touch play uses only A/B action buttons: tap for the selected move, hold A for grab/throw, and hold B for guard/dodge; joystick direction selects the contextual direction.
- Four-road Goliath strategy battle with twenty authored battlefield columns (four distinct selections per match), four variable back-road connector layouts, cover, hazard, boost, gravity-distortion and ion-interference terrain effects, resource orbs, Pilot Mech control using a left virtual joystick and two configurable A/B move buttons, and touchscreen card drag-and-drop support-unit deployment.
- Regional platforming campaigns with timed relay-discharge, magnetic-pull and furnace-vent hazard cycles; twelve daily field contracts (including three dedicated regional boss hunts); and a three-stage linear endgame theatre. Authored bosses now escalate into distinct, visibly marked second phases at half integrity, with denser boss-specific projectile patterns, increased damage and faster attack cycles. Campaign touch controls now share the left virtual joystick plus configurable A/B move buttons; joystick-up jumps and objective interaction is contextual at the objective.
- Persistent Jockey Body/Mind/Perception progression with fifteen skill nodes: three regional-operation unlocks, three field-experience tiers per attribute, and three mastery capstones gated by both level-five field experience and the matching regional operation. Titan Protocol further reduces incoming damage, Command Overdrive improves command regeneration, and Predictive Combat Matrix extends threat detection and boss telegraph time; distinct attribute experience awards reward each final-campaign stage; regional support relationships, evidence-based contact interviews with persistent case notes and standing rewards, one-time three-path case synthesis with persistent regional cross-contract patrol intelligence (12% reduced hostile integrity and 10% reduced hostile damage across related local operations, plus a +35-credit bonus on the originating contract), campaign rewards and Bounty records. Morrow now reports unresolved and resolved evidence cases and flags verified intelligence in matching operation briefings.
- Playable Goliath boarding defense with three escalating waves, multi-deck connector routing, destructible reinforced bulkheads on both decks, shared joystick/A-B controls, contextual grab/throw and guard/dodge, frame-synchronized authored strike windows, specialized projectile/barrage/pull/dash/counter/trap moves, nine distinct color-coded boarder roles including field medics, signal jammers (who disrupt nearby Pilot Mech movement), ranged deck marksmen and shield bearers (who protect nearby same-squad allies), organized into independent coordinator-led squads, coordinated breach leaders with squad movement/attack buffs, installation disablement and repair.

## World content framework

The regional mission board now offers **nine contracts** from nine named contacts across Kestrel Reach, Vanta Reach and Ashfall. Six contracts use additional authored location-specific stage layouts; all have three-objective routes, controlled/high-risk variants and distinct manufacturer-part rewards.

The Command Deck exposes a **WORLD FOUNDRY** workbench for selecting a regular location and content category, generating the next deterministic seed from expanded five-variant mission, NPC and manufacturer libraries per region, validating it, and copying an agent brief to the clipboard. Returned JSON can be validated against the selected seed and queued persistently for owner review. The owner can revalidate and explicitly approve entries into a separate persistent archive or reject them. Owner-approved mission and boss entries become additional contracts on the mission board, using existing fixed authored campaign layouts and location-grounded manufacturer rewards. Approved bosses use their validated regional attack-pattern sequence and the existing telegraphed multi-phase boss combat system, while approved NPCs appear as named local contacts with their authored motivation and opportunity dialogue, and approved manufacturer entries appear as non-purchasable development concepts until full product specifications are commissioned. Approved stage entries become additional regional contracts on the matching authored fixed layout, with the approved regional boss identity; no procedural map geometry is introduced.

`world_content_framework.gd` provides deterministic, location-grounded seeds for mission, NPC, manufacturer, stage and boss encounter content. Each seed carries the local organization, manufacturer, resource, conflict, playstyle identity and progression-node basis. The validator rejects foreign reward products, unsupported objective types, new stats or movement verbs, procedural room/map generation and random furnishing spawns.

This is an agent-facing framework rather than an in-game AI service: it produces structured briefs for an external content agent, while the project owner retains creative direction and approval. It deliberately does not generate map geometry; stages remain fixed authored layouts and furnishing randomization may only rearrange or transform authored objects.

## Direct-IP Bounty prototype

1. From the Command Deck, open **ONLINE BOUNTY // DIRECT IP**.
2. One player selects **HOST BOUNTY MATCH**. The host listens on UDP port `24590`.
3. The host shares a reachable IP address with the other player. Depending on the network, the host may need to allow/forward UDP port `24590` through its firewall/router.
4. The other player enters that IP and selects **JOIN BOUNTY MATCH**.

The host is authoritative for fighter simulation and round results. The client sends controls and its equipped loadout; the host returns state snapshots at approximately 30 Hz. Remote input packets are validated and bounded by the host before simulation. The lobby supports opt-in local-network UDP host discovery plus manual IP entry. This is an early direct-connection prototype with limited automatic client reconnection attempts and a reliable authoritative match-state snapshot after reconnection; there is no public internet matchmaking, NAT traversal, relay service, latency compensation or anti-cheat layer.

## Build and verification

Open `project.godot` in Godot 4.8. The GitHub Actions workflow `.github/workflows/godot-smoke.yml` imports/parses the project and launches the main scene headlessly.

The current branch is an integration build, not a finished release. Public matchmaking, relay services, robust session-state restoration after reconnect, latency compensation, anti-cheat, full animation/hitbox production, detailed connector-joint editing, animated part-specific attachment previews, the full manufacturer/world simulation and broad AI-generated content pipelines remain future work.
