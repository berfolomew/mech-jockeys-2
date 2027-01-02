# Mech Jockeys — Content Creation Principles & Reference Framework

**Purpose:** This document is the shared creative operating guide for ChatGPT, ZivaSwarm, and any other contributor creating or extending Mech Jockeys content. It preserves the project's established reference framework ("the wood") and the principles used to turn it into cohesive original game content.

This document supplements the governing `DESIGN_BIBLE.md`. It does not override the Design Bible, expand the release scope by implication, or authorize features that the Design Bible explicitly excludes.

## 1. The fundamental principle: references are wood, not blueprints

The reference library supplies design substance, useful patterns, variables, and inspiration. It is not a list of specifications to copy. Do not recreate a referenced game's characters, levels, mechanics, interface, dialogue, art, terminology, or identity.

Use references as raw material. Extract the underlying design principle, understand why it works, and synthesize it with:
- Mech Jockeys' established core identity and gameplay principles.
- Existing mechanics and system architecture.
- The project's narrative seeds, lore, locations, organizations, manufacturers, and character relationships.
- The intended role of the content in the wider game.
- Existing technical and release-scope constraints.

The result must feel native to Mech Jockeys. A reference should inform a design decision, not dictate the finished design.

## 2. Reference mappings

These mappings identify where a reference library can provide useful design substance. They are starting points, not exclusive or mandatory assignments.

| Reference | Useful design territory |
|---|---|
| Mega Man — enemy design | Platforming enemy behavior, readable enemy archetypes, deployable-unit concepts |
| Mega Man — stage hazards | Platforming hazards, environmental interactions, level layout and hazard sequencing |
| The World Ends With You | UI, menus, NPC interaction presentation, information hierarchy and expressive interface feedback |
| Disco Elysium | Exploration gameplay, discovery, contextual interaction, dialogue and knowledge-driven presentation |
| Armored Core | Equipment identity, mech customization, modular hardware, Goliath construction and engineering tradeoffs |
| Front Mission | Equipment identity, mech customization, modular hardware, Goliath construction and engineering tradeoffs |
| Ready 2 Rumble Boxing | Main Room gameplay inspiration where applicable to already-approved functionality |
| Toca Boca Home Designer | Spatial editing, object placement and arrangement interaction principles where applicable to already-approved functionality |
| Super Smash Bros. | Combat move design, move differentiation, readable interactions, spacing and balancing |
| Super Mario Maker | Goliath internal construction/editing, spatial authoring, validation and player-facing creation tools |

Do not interpret a mapping as a requirement to add a new system. First determine whether the relevant design principle belongs in an existing system and whether that system has a genuine functional gap.

## 3. Content creation method

For each proposed content item or family:

1. **Identify its purpose.** State what gameplay, worldbuilding, character, strategic, expressive, or systemic role it serves.
2. **Ground it in Mech Jockeys.** Connect it to established lore, a location, organization, manufacturer, character, relationship, conflict, or gameplay system where appropriate. Do not invent a connection merely to fill a field.
3. **Extract principles, not surface features.** Ask what makes the reference useful: readable behavior, meaningful tradeoffs, expressive feedback, spatial problem-solving, distinct identity, strategic choice, or another underlying quality.
4. **Synthesize an original result.** Combine relevant principles with project-specific context. Avoid one-to-one reskins and obvious imitation.
5. **Respect system boundaries.** Use existing mechanics and schemas. Do not create a new mechanic, field, resource, stat, interaction verb, or subsystem unless it is actually needed and approved by the governing design.
6. **Make differences meaningful.** Variants should change behavior, decisions, constraints, relationships, tactical use, or player experience—not just names, colors, or numerical values.
7. **Check coherence.** Ensure the item fits the world's technology, tone, geography, factions, economy, timeline, and established character knowledge.
8. **Validate execution.** Content must only promise behaviors that the runtime actually supports. If a behavior is not implemented, label it as a proposal or future work rather than presenting it as executable content.
9. **Preserve provenance.** Keep content traceable to its approved seed, source context, and validation rules when using World Foundry or other generated-content workflows.

## 4. Originality and quality standards

Good Mech Jockeys content should:
- Have a clear identity that can be understood through its behavior and context.
- Create meaningful choices, tradeoffs, or discoveries.
- Be grounded in the setting rather than feeling imported from a reference.
- Reinforce the game's central identity: Jockeys, Pilot Mechs, Goliaths, their operational relationships, and the wider world.
- Use established systems deeply before proposing more systems.
- Support multiple viable approaches where the underlying gameplay calls for them.
- Be internally consistent and technically executable.
- Avoid filler, arbitrary complexity, redundant variants, and content that exists only to increase counts.

Do not assume that more content is automatically better. Prefer a smaller number of coherent, distinctive, well-integrated pieces over a large collection of shallow variations.

## 5. Shared foundations, specialized behavior

Where useful, different content categories may share underlying infrastructure:
- Entity identity, state, and behavior lifecycle.
- Events, triggers, and conditional responses.
- Timing, sequencing, and telegraphing.
- Spatial interaction, navigation, and collision context.
- Relationships, knowledge, awareness, and disposition.
- Performance evaluation and outcome recording.
- Component compatibility and dependency validation.
- Contextual presentation and feedback.
- Persistence, consequences, and state restoration.

Shared infrastructure must not flatten meaningful differences. An enemy, deployable unit, NPC, hazard, equipment component, or environmental object may reuse common foundations while retaining its own specialized rules, goals, capabilities, and presentation.

## 6. Narrative, characters, and relationships

- Treat narrative seeds as starting points for coherent development, not prompts to exhaustively define every detail immediately.
- Preserve established lore and continuity. Do not silently overwrite facts or relationships.
- Let character behavior reflect role, knowledge, motivation, disposition, history, and current circumstances.
- Distinguish what a character knows from what the player or other characters know.
- Make relationship changes arise from meaningful interactions and consequences, not arbitrary meters or repetitive dialogue.
- Use dialogue and presentation to reveal character and context; avoid exposition that merely restates interface data.
- Keep each organization, manufacturer, region, and character recognizably distinct without relying on superficial naming or color alone.

## 7. System and scope discipline

The governing `DESIGN_BIBLE.md` is authoritative for scope. In particular:
- Do not add Master Bedroom functions or activities.
- Do not add Main Room personal-life activities or general personal-life simulation.
- Do not add mandatory daily upkeep routines.
- Do not add public matchmaking, hosted queues, or public relay infrastructure to the current release scope.
- Do not expand progression or content volume when the task is functional completion.
- Do not treat a reference mapping as authorization to create a new feature.
- Do not replace working architecture with a reference-inspired redesign.

If a proposed idea conflicts with the Design Bible, do not implement it. If it appears valuable but requires a scope change, record it as a proposal and seek owner direction rather than quietly expanding scope.

## 8. Guidance for ZivaSwarm and contributors

Before creating content, read:
1. `DESIGN_BIBLE.md` for canonical identity, mechanics, scope, and current implementation status.
2. This document for the reference framework and content creation method.
3. Relevant existing schemas, seed definitions, catalogues, and runtime code before proposing new fields or behavior.

When producing content:
- Prefer the project's established schemas and deterministic seed framework.
- Preserve immutable seed/framework fields and required provenance.
- Do not invent unsupported runtime behavior.
- Do not use reference names as in-world names unless independently established by the project.
- Do not copy protected characters, art, dialogue, level designs, or signature content.
- Avoid changing code or schemas merely to accommodate a content idea.
- Separate executable content from concepts awaiting implementation or owner approval.
- Report assumptions, unsupported ideas, validation failures, and scope conflicts explicitly.

**Decision rule:** If a content idea is exciting but does not fit the established world, systems, or scope, adapt it or leave it out. Coherence with Mech Jockeys takes priority over fidelity to any reference.

## 9. Authority and maintenance

The Design Bible governs project truth and release scope. This document governs the shared method for interpreting references and creating original content. Where details conflict, the Design Bible takes precedence for game identity, mechanics, and scope.

Update this guide only when the owner establishes a durable change to the reference framework or content methodology. Do not silently remove or reinterpret established principles.
