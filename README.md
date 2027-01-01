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
- Two-deck walkable, expandable Goliath interior with an elevator, physical stations, 2D movable installations, hull modules and repair systems.
- Morrow, the Goliath ship intelligence, with interactive ship, pilot and deployment assessments.
- Pilot Mech avatar customization, manufacturer products and a 40-move catalog.
- Full 19-input move configuration, elemental cosmetic variants and eligible delayed pogo variants.
- Side-view direct combat Bounty sets against a local rival opponent.
- Four-road Goliath strategy battle with randomized premade battlefield columns, terrain effects, resource orbs and Pilot Mech control.
- Regional platforming campaigns, daily field contracts and a three-stage linear endgame theatre.
- Persistent Jockey Body/Mind/Perception progression, regional support relationships, campaign rewards and Bounty records.
- Playable Goliath boarding defense with three escalating waves.

## Build and verification

Open `project.godot` in Godot 4.8. The GitHub Actions workflow `.github/workflows/godot-smoke.yml` imports/parses the project and launches the main scene headlessly.

The current branch is an integration build. It is not a finished online release: online matchmaking, authoritative multiplayer, full animation/hitbox production, complete modular hull assembly, the full manufacturer/world simulation and broad AI-generated content pipelines remain future work.
