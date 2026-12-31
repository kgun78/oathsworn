Oathsworn — Comprehensive Game & Technical Roadmap


Strategy: Foundation First → Single-Deity Vertical Template → Rapid Content Scale

1. Engineering Bedrock (Slices 5.5–5.7): Lock down the long-term multi-mythos folder layout, centralized error handling/rate-limiting, and headless lune integration testing before expanding gameplay systems.
2. UI & Trial Dungeon Loop (Slices 6–7): Upgrade the HUD bubbles and turn TestArena into a small, multi-stage handcrafted Trial dungeon (~12 enemies in staged packs + Waystone + Minotaur mini-boss finale).
3. The "Zeus Template" (Slices 8–10): Build the full end-to-end progression loop around one deity (Zeus)—skill tree, respecs, quests/bounties, achievements, persistent DataStore profile, and hub reforging/bank/trading—establishing a reusable data-driven blueprint.
4. Multi-Deity & Multi-Mythos Scale (Slices 11–13): Clone the Zeus template to rapidly ship Triton and Hades, add cross-deity ability mixing, endgame Trial Sigils, custom animations/audio, and future Mythos Eras.

Completed Baseline (Slices 1–5 + 3-Layer Refactor)

• Primary 3-hit combo (LMB), Fervor Surge (RMB/Q), charge-based Rally (F), click-to-target/smart chase, Waystone healing, and Minotaur slam telegraphs.
• Strict 3-layer separation (Shared/Data -> Shared/Core -> Client & Server) verified by ./check.ps1 (stylua, selene_core, selene, luau-analyze, lune).

Phase A — Engineering Bedrock (Architecture, Error Handling & Headless Testing)


Slice 5.5 — Long-Term Multi-Mythos Folder Scaffolding

• Goal: Establish clean, future-proof namespaces across all 3 layers before adding quests, persistence, or deity kits.
• Deliverables:
	• src/Shared/Data/: Scaffold pure data modules/folders for StatConfig.luau, Oaths/, Items/, Quests/, Achievements/, Events/, and AudioConfig.luau alongside Eras/Greek/.
	• src/Shared/Core/: Organize pure domain models (Models/ for PlayerProfileModel, CharacterStatsModel, InventoryModel, QuestController, AchievementController) alongside CombatController, MovementController, EnemyController, and Behaviors/.
	• src/Server/ & src/Client/: Reserve clean package folders (Server/{Persistence,Economy,Quests,Social,Worlds/Hubs}, Client/{Panels,Animation,Audio}).

Slice 5.6 — Centralized Error Handling, Safe Boundaries & Telemetry — ✅ COMPLETE (Phase 0.2)

• Goal: Guarantee malformed client inputs, tick exceptions, or DataStore failures degrade gracefully without crashing the server or corrupting player state.
• Deliverables:
	• Structured Result Envelopes (Layer 2): Standardize Core/ returns to { ok: boolean, code: string?, data: any? } (never throwing error() or printing in Layer 2).
	• Server Error Boundary & Rate-Limited Logger (src/Server/Shared/Logger.luau): Tagged structured logs ([IntentRouter], [EncounterService], [Persistence]), per-player invalid-intent throttling, and xpcall guards around server heartbeat loops so one bad tick never freezes an active Trial.
	• Persistence Guard (src/Server/Persistence/SafeStore.luau): Reusable pcall retry + exponential backoff wrapper for all future DataStore operations.

Slice 5.7 — Headless Integration Testing Framework (Lune + Roblox Mock Shim)

• Goal: Exercise full server-to-client combat loops and error boundaries headlessly inside ./check.ps1 in under 1 second, reserving Roblox Studio (F5) for camera feel and visual "vibes."
• Deliverables:
	• tests/helpers/RobloxMock.luau: Pure-Luau mocks for Instance.new("RemoteEvent"), signal connections (:Connect(), :FireClient(), :FireServer()), Vector3, CFrame, and DataStoreService.
	• Headless Integration Specs (tests/integration/):
		• End-to-end encounter flow (TARGET_SELECT -> PRIMARY_ATTACK -> CAST_Q -> RALLY -> enemy defeat & wave progression).
		• Malicious/invalid client intent rejection (out-of-range hits, insufficient Fervor, spam throttling).
	• Unified Runner: Update tests/run_all.luau and ./check.ps1 to auto-run both tests/*.spec.luau and tests/integration/*.spec.luau.

Phase B — HUD Polish & Small Trial Dungeon


Slice 6 — Bubble-Integrated HUD Fills & Accessibility Polish

• Goal: Replace external floating cooldown bars and the separate Fervor gauge bar with internal timer/resource fills directly inside the circular Thumb Arc bubbles.
• Status: 6.1 is COMPLETE: Fervor, Rally and Dodge fills, a blue ready outline on ATK, no Fervor bar or Surge button, and the hero frame moved to bottom-center. Holding ATK casts Surge on touch. Still open: the settings drawer.
• Deliverables:
	• Attack / Surge Bubble: ✅ ATK fills from Fervor and its outline changes at the spend threshold.
	• Dodge Bubble: ✅ Fills by charges plus recharge progress. Server-authoritative i-frames are Slice 6.2.
	• Rally & Ability Bubbles: ✅ Rally fills by charges. Oath ability fills arrive with the abilities (Slice 8).
	• Settings Drawer: Basic UIScale (80%–130%) and keybind display wired to Data/Ui/.

Slice 6.2 — Server-Authoritative Dodge Invulnerability (i-frames)

• Goal: A dodge briefly protects the hero from damage, decided by the server rather than the client.
• Deliverables:
	• A DODGE intent validated on the server (charges and recharge tracked in Shared/Core/), so a client cannot grant itself invulnerability.
	• A configurable invulnerability window in Shared/Data/, applied when enemy telegraphs resolve.
	• Headless tests for blocked damage, expiry, and dodge spam.

Slice 7 — Small Multi-Stage Trial Dungeon (~12 Enemies + Minotaur Mini-Boss)

• Goal: Expand TestArena into a handcrafted, multi-stage starter Trial dungeon with ~12 enemies across 3–4 encounter packs, a mid-trial Waystone checkpoint, and the Minotaur as the finale mini-boss.
• Deliverables:
	• Handcrafted Dungeon Layout (src/Server/Worlds/): Connected courtyard/corridor rooms with clear isometric sightlines, gated progression barriers that unlock when each pack is cleared, and a mid-run Waystone heal/checkpoint.
	• Enemy Archetype Variety (src/Shared/Core/Behaviors/): Add 1–2 lightweight trash archetypes (e.g., fast melee Bronze Hoplite and ranged Storm Acolyte with telegraphed ground lines/circles) alongside the Minotaur mini-boss at the final chamber.
	• Seeded Pack Spawns & Mythic Trial Rules: Server-seeded pack compositions, 3-Fall shared party revive counter with Burden stacks (-10% max Vitality per revive), and Trial completion summary.

Phase C — The "Zeus Template" (First Deity, Quests, Persistence & Hub)


Slice 8 — First Deity Kit & Diablo 2 Skill Tree (Zeus Template)

• Goal: Establish the reusable data-driven Deity Oath pattern by shipping Zeus end-to-end (active abilities Q, E, R + Surge, passive stat nodes, cross-skill synergies, and frictionless respecs).
• Deliverables:
	• Layer 1 Oath Schema (src/Shared/Data/Oaths/ZeusOath.luau): Declarative tree nodes, point costs, synergy multipliers, and ability tuning.
	• Layer 2 Stat & Skill Engine (CharacterStatsModel.luau, SkillTreeModel.luau): Computes base stats (MaxVitality, MaxFervor, AttackPower, AbilityPower, Armor, MoveSpeed, CooldownHaste, CritChance) + Zeus passive nodes + respec validation.
	• Layer 3 Execution & UI: Server-validated CAST_E / CAST_R intents (Chain Lightning, Thunderclap, Avatar of the Storm), client VFX, and a clean Skill Tree & Respec UI panel.

Slice 9 — Quests, Bounties, Achievements & Persistent Profile (DataStore)

• Goal: Give players persistent progression across sessions and repeatable/story objectives tied to the Zeus Trial dungeon.
• Deliverables:
	• Layer 2 Profile & Quest/Achievement Engines: PlayerProfileModel.luau (single-hero schema, saved Build Loadouts, currencies: Coin, Seals, Materials, Charms), QuestController.luau (repeatable Trial Bounties + multi-step Zeus Quest Arc), and AchievementController.luau (career milestones granting permanent micro-stat bonuses and equipable Titles).
	• Layer 3 DataStore Persistence: Batched, session-locked SafeStore persistence on player exit and major milestones (Trial clear, quest step, respec).

Slice 10 — Olympus Hub Flow, Armament Reforging, Bank & Trading

• Goal: Connect the Title/Synopsis entry -> Proving Grounds -> Olympus / Greek Forum Hub -> Zeus Trial loop with permanent gear progression.
• Deliverables:
	• Onboarding & Hub Flow: Title/overview synopsis screen -> Proving Grounds intro -> Olympus Hub with Zeus Shrine NPC, Quest Board, and Training Dummies.
	• Armaments, Crests & Reforging: Rarity tiers, socketing Crests (including Oath Word combinations), and hub forging to reroll affixes and upgrade gear using Coin & Materials.
	• Inventory, Hub Bank & Atomic Trading: Bag vs. Hub Vault storage (InventoryModel.luau) and dual-confirm server-authoritative player trading (TradeService.luau).

Phase D — Content Scale (Additional Deities, Endgame & Custom Art/Audio)


Slice 11 — Additional Greek Deities (Triton & Hades) + Cross-Deity Mixing

• Goal: Clone the established ZeusOath pattern to ship Triton (tidal mobility/control) and Hades (underworld drain/DoTs) rapidly, plus multi-deity ability/passive mix-and-match.

Slice 12 — Endgame Trial Sigils, Elite Affixes & Seasonal Events

• Goal: Add craftable Trial Sigils (risk/reward run modifiers), randomized Elite Enemy Affixes, Deity Set Bonuses, and data-driven Seasonal Events (src/Shared/Data/Events/).

Slice 13 — Custom Rigs, Animations, Audio/VO & New Mythos Eras

• Goal: Upgrade placeholder rigs to custom R15/skinned models with Motor6D animations, add adaptive Era music, 3D combat SFX, and deity Voice-Overs (AudioConfig.luau), and launch Era 2 (e.g., Norse Mythos) using the modular Era pack structure.
