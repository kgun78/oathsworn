Oathsworn — Comprehensive Game & Technical Roadmap


Strategy: Core Dungeon Mechanics → Look & Sound → Saving & Gear → Hub & Systems → Pantheon Climb

1. Core Dungeon Mechanics (Slices 7–12): Make the Cretan Labyrinth play well with placeholder shapes—server-authoritative dodge, touch movement, rooms, enemies, revives and a reusable data-driven dungeon format.
2. Look & Sound (Slices 13–14.5): Fit Hero & Minotaur animations to the timings set in Phase A, then add music, 3D combat SFX, the settings drawer and environment art.
3. Saving & Gear (Slices 15–17.5): A basic saved profile, then items that change the hero's appearance, escape rewards, and favor upgrades and Boons.
4. Hub & Shop (Slices 18–21): The Sanctuary Hub with Hermes and Hestia, Hephaestus's Forge, the shop and co-op parties.
5. Progression Systems (Slices 22–23): The reusable Oath Skill Tree engine (starting with Hermes), Quests/Bounties, Achievements, Inventory/Vault, Gear Reforging and trading.
6. Climbing the Pantheon & Multi-Mythos Scale (Slices 24–26): Clone the proven Trial Dungeon and Oath templates across Tier 1 (Wilds & Hunt), Tier 2 (War, Wisdom & Light) and Tier 3 (Cosmic Sovereigns, culminating in Zeus), followed by endgame Trial Sigils and future Mythos Eras.

Solo until parties arrive in Slice 21, but new dungeon code must handle more than one player from the start (enemy targeting, damage, revives).

Completed Baseline (Slices 1–5.7 + 6.1 + 3-Layer Refactor)

• Core Combat & Telegraphs: Primary 3-hit combo (LMB or F), Fervor Surge (RMB or R, or hold ATK on touch), charge-based Rally (G), click-to-target/smart chase, Waystone healing, and Temple Minotaur slam telegraphs.
• Surge is a basic hero ability that belongs to no god, so Zeus's Oath remains a late reward.
• Multi-Mythos Folder Scaffolding (Slice 5.5): Data, Core, Server and Client namespaces reserved. Domain models in Core/Models/ are typed placeholders.
• Safe Boundaries (Slice 5.6): Tagged rate-limited Logger, xpcall heartbeat guards and the SafeStore DataStore retry wrapper. The { ok, code, data } envelope (ResultContract) is defined for the placeholder models; combat results still use success/reason.
• Headless Testing (Slice 5.7): RobloxMock and integration specs run inside ./check.ps1.
• Quality Gates: ./check.ps1 runs StyLua, selene_core, selene, the Lune tests and luau-lsp type checking.
• Bubble-Integrated HUD (Slice 6.1): Fills inside ATK (Fervor + ready outline), Rally (charges) and Dodge (charges + recharge); legacy bars removed; hero frame bottom-center; target health bar in the top bar.
• Code Audit: Worked through against AGENTS.md, with a few functions and files still slightly over the size guidelines.

Greek Pantheon & System Progression (4-Tier Ladder)

Progression is structured around mythic trials. Players overcome themed trials—gated by character level and forged gear—to earn divine audiences, unlock hub stations and claim new Oaths.

Tier 0: The Foundation (Hub & Core Mechanics)
Role: Establishes the central hub, fast travel, crafting and survivability loops before players challenge the major Olympians.
• Hermes (Travel, Speed & Boundaries): Unlock trial is the Cretan Labyrinth (intro dungeon, Temple Minotaur). Unlocks the Herm Stones (TravelPoint: travel between hub and trials) and the Starter Oath (mobility/dash & Fervor flow).
• Hestia (The Hearth & Sanctuary): Unlock trial is The Ashen Sanctum (hub hearth-lighting quest / mini-trial). Unlocks the Sanctuary Hearth: persistent hub upgrades, Rally upgrades, Boons and passive blessings.
• Hephaestus (Forge, Fire & Craft): Unlock trial is the Foundry of Mount Etna (Talos / clockwork constructs). Unlocks the Forge: weapon and armor crafting, tier upgrades and the gear required to survive Tier 1+ trials.

Tier 1: The Wilds & Hunt (Early Olympian Trials)
Role: First true Olympian combat trials, requiring Tier 0 forged gear; introduces environmental hazards and build specialization.
• Artemis (The Hunt): Precision, critical strikes and ranged/agile burst Oaths.
• Demeter (Nature & Harvest): Regeneration, defensive sustain and crowd-control Oaths.
• Dionysus (Frenzy & Revelry): High-risk, high-reward Fervor generation and berserker pacing Oaths.

Tier 2: War, Wisdom & Light (Mid-Late Olympian Trials)
Role: High-skill martial trials requiring upgraded armor, refined telegraph reading and multi-Oath synergies.
• Athena (Strategy & Discipline): Counter-attacks, parry/dodge window bonuses and precision shields.
• Ares (Brutal Warfare): Heavy melee cleave, bleed/armor-shred and aggressive close-quarters Oaths.
• Apollo (Solar & Prophecy): Radiant AoE bursts, burn effects and cooldown/Fervor tempo Oaths.

Tier 3: The Cosmic Sovereigns (Apex Endgame)
Role: The pinnacle trials, gated behind endgame forged relics and mastery of earlier tiers.
• Hades (The Underworld): Gates of Styx trial; shadow/soul mechanics and death-defying endgame Oaths.
• Poseidon (Seas & Earthquakes): Abyssal Temple trial; heavy crowd-control, wave/shockwave AoEs and raw force Oaths.
• Zeus (Sky & King of Olympus): Spire of Olympus apex trial; lightning/storm Oaths and final mythic progression.

Vertical Spine MVP Priority

Build one vertical spine up the ladder before expanding into sibling deities:
1. Tier 0: Hermes (Labyrinth intro) → Hestia (Hearth / Rally upgrades) → Hephaestus (The Forge)
2. Tier 1: Artemis (or Demeter)
3. Tier 2: Athena (or Ares)
4. Tier 3: Zeus (apex endgame trial)

Phase A — Core Dungeon Mechanics

Build Order to the First Dungeon

Slice numbers describe the work; these steps say what gets built when. Room sizes stay provisional until three rooms have been tried.

1. Test menu and one room (part of Slice 9): room map reader with tests, one-room builder, Studio test menu, and removing enemies when switching rooms.
2. A few rooms (Slice 9): square, rectangle and L shapes, and one walkable grid built from the room map, including slow ground and click-to-move paths round walls.
3. Dungeon layout (part of Slice 9), ahead of enemies: chain rooms from a seed with quarter turns; then walk it in Studio with start, rest and boss rooms; then mirroring and more rooms (eight combat rooms each for solo and party).
4. New enemies (Slices 10 and 7): roles (melee, ranged), enemies using the room paths, line of sight, aimed attacks, the server-side dodge with per-hero values, and spikes and trap plates.
5. First dungeon (rest of Slice 9, Slices 11 and 12): one-way doors, revives, rest points and the trial format.

Touch movement and camera turns (Slice 8) follow the first dungeon, so testing is on PC until then.

Code Changes the Design Needs (found by reading the code)
• One shared encounter: all enemies spawn at startup and cannot be removed. Each room must wake, reset and clear separately (steps 1 and 5).
• Nothing knows about walls: enemy movement, attacks in both directions and click-to-move all use the walkable grid, built once (steps 2 and 4).
• Attacks aim from the attacker only: a ranged enemy cannot place a circle on a hero (step 4).
• Dodge runs only on the client: the server must decide protection (step 4).
• All heroes share one set of rules: charges, recharge and Boons need values per hero (step 4).
• WASD follows the world, not the screen, so W moves diagonally (Slice 8).

Slice 7 — Server-Authoritative Dodge Invulnerability (i-frames) (BUILT, ahead of step 4)

• Goal: A dodge briefly protects the hero from damage, decided by the server rather than the client.
• Deliverables:
	• A DODGE intent validated on the server (charges and recharge tracked in Shared/Core/), so a client cannot grant itself invulnerability.
	• A configurable invulnerability window in Shared/Data/, applied when enemy telegraphs resolve.
	• Headless tests for blocked damage, expiry and dodge spam.
	• Align the code with docs/DUNGEON_DESIGN.md: 1 starting dodge and Rally charge, with charges and recharge read per hero so favor can raise them later.

Slice 8 — Touch Movement, Camera Turns & Real-Device Test

• Goal: Make the game properly playable on phones and tablets.
• Deliverables:
	• Thumbstick Movement: The default Roblox thumbstick drives the hero through the same movement input as WASD, including dodge direction (https://github.com/kgun78/oathsworn/issues/2).
	• Camera Turns: The isometric camera turns in 90° steps (Z / C on PC, two buttons on touch). WASD, thumbstick and dodge directions follow the view, walls between the camera and hero fade out, and ground telegraphs stay visible.
	• Real-Device Test: Work through the tablet checklist in issue 2.

Slice 9 — Labyrinth Layout: Rooms, Doors & Rest Point

• Goal: Expand TestArena into the Cretan Labyrinth, built from room templates.
• Deliverables:
	• Room Templates (src/Shared/Data/): Base shapes (square, rectangle, L) and about eight combat room variations plus start, rest and boss rooms, written as text maps with melee/ranged spots. Room data holds a list of flat levels, starting with one.
	• Layout Generator & Pathing (src/Shared/Core/): Seeded room connection, reachability checks and enemy pathing around walls, verified by Lune tests.
	• World Builder (src/Server/Worlds/): Builds the rooms in the theme's materials, with clear isometric sightlines.
	• Room-Based Enemies: Replace the 45-stud leash and 28-stud notice range with room-wide waking and resets, and stop dungeon enemies respawning (the Courtyard may keep it).
	• Studio Test Menu: Play opens a Studio-only menu to load one room (later a dungeon or the hub). Rules are in docs/DUNGEON_DESIGN.md.
	• Encounter Flow: Three combat rooms, one-way doors that clear when each pack is defeated and a rest point (Sacred Flame) with a banked rest before the boss. Rules are in docs/DUNGEON_DESIGN.md.

Slice 9 also aligns the code with the naming rule:
	• Rename Waystone identifiers (WaystoneService, WaystoneBuilder, ArenaConfig and CombatConfig keys, Glossary.Checkpoint, specs and READMEs) to RestPoint.
	• Add RestPoint, BankedRest and TravelPoint labels to the Greek era strings (Sacred Flame, Ember of Hestia, Herm Stone).

Slice 10 — Enemy Archetypes

• Goal: Give the Labyrinth roughly 12 enemies of differing behavior ahead of the Temple Minotaur finale.
• Deliverables:
	• Trash Enemy Variety (src/Shared/Core/Behaviors/): 1–2 lightweight archetypes (e.g., fast melee Labyrinth Cultist / Bronze Automaton and ranged Torch Acolyte with telegraphed ground lines/circles).
	• Attack timings (windup, active, recovery) set in Shared/Data/ with placeholder shapes, for animations to follow.

Slice 11 — Revives, Failure & Victory

• Goal: Make a run something that can be lost or won.
• Deliverables:
	• 3 revives per player with Burden stacks (-10% max Vitality per revive). Rules are in docs/DUNGEON_DESIGN.md.
	• Replace Roblox's automatic respawn, which today resets a hero's combat values, with the revive rules.
	• Start runs with full Vitality and charges and no Fervor, replacing today's test values (140 Vitality, 35 Fervor).
	• Run failure, restart, and a victory state at the exit once the Minotaur falls.

Slice 12 — Reusable Trial Dungeon Format

• Goal: Codify the Labyrinth into a data-driven Trial Dungeon Blueprint (TrialDefinition) while it is still fresh.
• Deliverables:
	• Declarative Trial Schema (src/Shared/Data/Trials/): Room sequence, enemy packs, boss and rest points (CretanLabyrinth.luau as Template #1), with optional fields for music/lighting theme, level/gear gates and reward tables filled by later slices.

Phase B — Look & Sound


Slice 13 — Articulated Hero & Minotaur Rigs + Combat Animations

• Goal: Replace boxy placeholders with articulated characters and readable combat animations.
• Scope: First pass covers the Hero and Minotaur only; other enemies follow. The Hero is the player's standard R15 avatar (see Slice 16). Animation assets have to be made or sourced.
• Deliverables:
	• Layer 1 Rig & Animation Manifests (src/Shared/Data/): Rig proportions, attachment points and animation timings/IDs.
	• Layer 2 State & Timing Windows (src/Shared/Core/): Windup, active swing, recovery, dodge-roll and stagger timing verified by Lune tests.
	• Layer 3 Rig Builders & Animation Controllers (src/Client/ & src/Server/): Movement cycles, 3-hit combos, Surge bursts, Dodge rolls and the telegraphed ground slam.

Slice 14 — Dungeon Audio, Settings Drawer & Polish

• Goal: Bring the Labyrinth to life and let players tune it. Audio assets have to be made or sourced.
• Deliverables:
	• Data-Driven Audio Config (src/Shared/Data/AudioConfig.luau): Sound IDs, volume curves, pitch variance and crossfade rules for exploration vs. combat/boss intensity.
	• Client Audio Controller (src/Client/Audio/): 3D positional SFX for swings, impacts, Surge, Dodge, Rally and the Minotaur slam, plus music transitions.
	• Settings Drawer: UIScale (80%–130%), keybind display and Music / SFX / VO volume sliders, wired to Shared/Data/Ui/.
	• Slam Flicker: Fix the one-time screen flicker on the first Minotaur slam (https://github.com/kgun78/oathsworn/issues/1).
	• Labyrinth Exit Dialogue: A brief scripted encounter where Hermes acknowledges the escape and opens the path to the Sanctuary Hub.

Slice 14.5 — Environment Art

• Goal: The Labyrinth must not look blocky. Text maps still decide collision and gameplay.
• Deliverables:
	• Theme Kit: Modelled wall, corner, floor and prop pieces with variants. Models have to be made or sourced, and free models checked for unwanted scripts.
	• Builder Dressing (src/Server/Worlds/): Pieces chosen by their surroundings, plus seeded decoration that never blocks movement or hides ground warnings.
	• Lighting and atmosphere for the theme, checked for performance on a real tablet.

Phase C — Saving & Gear


Slice 15 — Basic Saved Profile & Character Levels

• Goal: Make rewards and unlocks survive leaving the game, before any are handed out.
• Deliverables:
	• Persistent Profile (PlayerProfileModel.luau + SafeStore): Session-locked, batched saves of Coin, Materials, gear, deity unlocks and onboarding completion.
	• Character Levels: XP, level curve and level gates defined in Shared/Data/ and computed in Shared/Core/.

Slice 16 — Items, Equipment & Appearance

• Goal: Gear that drops, can be equipped and visibly changes the hero. Details and open questions are in docs/ITEM_DESIGN.md (draft).
• Deliverables:
	• Avatar: Players keep their face and hair; the game supplies gear and a standard R15 body size.
	• Slots: Weapon, Helm, Chest and Boots first, each with a visible model. Models have to be made or sourced.
	• Server-rolled loot, rarity and a basic stat calculation (CharacterStatsModel.luau).
	• A simple inventory and equip screen (InventoryModel.luau).

Slice 17 — Escape Rewards

• Goal: Grant the first progression rewards for completing a trial.
• Deliverables:
	• Trial Completion & Reward Summary: Post-run screen granting the Hermes unlock (Herm Stones; Starter Oath recorded now, its abilities arrive in Slice 22), XP, Coin, Materials and starter gear.

Slice 17.5 — Favor: Upgrades & Boons

• Goal: Completing a god's trials changes how the hero plays. Rules are in docs/DUNGEON_DESIGN.md.
• Deliverables:
	• Permanent upgrades (charges, recharge) and slotted Boons with three ranks, defined in Shared/Data/ and computed in Shared/Core/.
	• Saved on the profile, with Boon slots swapped in the hub (a Studio test option until the hub exists).
	• Hermes Boons first (dodge through enemies), then Hestia's with her trial.

Phase D — The Sanctuary Hub, Forge, Shop & Co-Op


Slice 18 — Sanctuary Hub, Hermes's Herm Stone & Hestia's Hearth

• Goal: Build the hub players enter after escaping the Labyrinth.
• Deliverables:
	• Title Screen & Hub Flow: Title/synopsis entry → Cretan Labyrinth intro → Sanctuary Hub with Training Dummies, Quest Board and Tier 0 NPC stations.
	• Hermes (Herm Stone): TravelPoint UI to launch unlocked Trials and view level/gear requirements for locked ones.
	• The Ashen Sanctum: A short hearth-lighting quest that unlocks Hestia.
	• Hestia (The Sanctuary Hearth): Spend Materials/Coin to upgrade the hearth and unlock persistent blessings. Rally upgrades and Boons are earned from trials (Slice 17.5).

Slice 19 — Hephaestus's Foundry Trial & The Forge

• Goal: Clone the Trial Blueprint to ship the Foundry of Mount Etna and unlock the Forge.
• Deliverables:
	• Foundry Trial (src/Shared/Data/Trials/FoundryOfEtna.luau), gated behind Labyrinth completion.
	• The Forge (src/Shared/Core/Models/ForgeModel.luau & UI): Craft and upgrade Tier 0–1 weapons and armor to meet the power threshold for Tier 1 trials.

Slice 20 — Shop & Cosmetics

• Goal: Sell cosmetics and better loot chances, never exclusive power.
• Deliverables:
	• Cosmetics: Weapon glows and trails, armor dyes, ability color effects and transmog.
	• Loot Boost: Real odds shown as numbers before purchase and updated while active, with ineligible players excluded through PolicyService (https://create.roblox.com/docs/production/monetization/paid-random-items; re-check before building).
	• Server-validated purchases that are never granted twice or lost.

Slice 21 — Co-Op Parties & Trial Teleport

• Goal: Let 1–4 players run trials together.
• Deliverables:
	• Party formation in the hub and server-validated TeleportService transfer into reserved trial servers.
	• Downed state and teammate saves, spectating, encounter health scaling, personal loot and graceful disconnect/rejoin handling.

Phase E — Core Progression Systems & Quests


Slice 22 — Data-Driven Oath Skill Tree & Respecs (Starting With Hermes)

• Goal: Establish the reusable Diablo-style Oath Skill Tree engine using Hermes's Starter Oath (active abilities Q, E, V, passive nodes, cross-skill synergies and frictionless respecs), so every later god plugs into the same schema.
• Deliverables:
	• Layer 1 Oath Schema (src/Shared/Data/Oaths/HermesOath.luau): Tree nodes, point costs, synergy multipliers and ability tuning.
	• Layer 2 Stat & Skill Engine (SkillTreeModel.luau, extending CharacterStatsModel.luau from Slice 16): Full base stats (MaxVitality, MaxFervor, AttackPower, AbilityPower, Armor, MoveSpeed, CooldownHaste, CritChance) + passive nodes + respec validation.
	• Layer 3 Execution & UI: Server-validated CAST_E / CAST_V intents, Oath HUD bubble fills, client VFX and a Skill Tree & Respec panel.

Slice 23 — Quests, Achievements & Armament Reforging

• Goal: Add structured objectives, deeper itemization, hub storage and trading on top of the Slice 15 profile.
• Deliverables:
	• Profile Extensions: Skill Tree loadouts, Seals, Charms and hub upgrades, with saves on player exit and major milestones.
	• Quests, Bounties & Achievements (QuestController.luau, AchievementController.luau): Repeatable Trial Bounties, deity story quests and career milestones granting micro-stat bonuses and Titles.
	• Reforging, Vault & Trading: Crest socketing (Oath Word combinations), affix rerolling, Bag vs. Hub Vault (InventoryModel.luau) and dual-confirm server-authoritative trading (TradeService.luau).

Phase F — Climbing Tiers 1 → 3 & Multi-Mythos Scale


Slice 24 — Tier 1 Olympians: The Wilds & Hunt (Artemis, Demeter, Dionysus)

• Goal: Clone the Trial Dungeon + Oath templates to ship Tier 1 (Artemis first), gated behind Tier 0 forged gear.

Slice 25 — Tier 2 Olympians: War, Wisdom & Light (Athena, Ares, Apollo)

• Goal: Ship Tier 2 trials (Athena first), introducing cross-deity ability mixing and higher-tier forged armaments.

Slice 26 — Tier 3 Cosmic Sovereigns (Hades, Poseidon, Zeus), Endgame & Era 2

• Goal: Ship the apex trials (Hades, then Poseidon, culminating in Zeus), craftable Trial Sigils with Elite Enemy Affixes, Deity Set Bonuses, seasonal events (Shared/Data/Events/) and Era 2 (e.g., Norse Mythos) using the modular Era pack layout.
• Polish: Custom R15/skinned models for the remaining placeholder rigs, and deity Voice-Overs.
