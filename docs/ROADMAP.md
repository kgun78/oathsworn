Oathsworn — Comprehensive Game & Technical Roadmap


Strategy: Foundation First → Complete Dungeon Blueprint → Hub & Systems → Pantheon Climb

1. Engineering Bedrock & Combat Feel (Slices 5.5–6.2): Folder layout and headless testing (done), then the HUD settings drawer, real-device touch play and server-authoritative Dodge invulnerability (i-frames) before scaling content.
2. The "Labyrinth Blueprint" (Slice 7 — Complete Intro Trial): Build the Cretan Labyrinth end-to-end—multi-stage rooms, Hero & Minotaur rigs/animations, music, 3D combat SFX, a basic saved profile and escape rewards—establishing a reusable data-driven Trial Dungeon Pattern for all later deity trials.
3. The Sanctuary Hub & Tier 0 Foundation (Slice 8): Connect the Labyrinth escape to a central Sanctuary Hub anchored by the Tier 0 gods (Hermes for Waystone travel & Starter Oath, Hestia for Hearth/Rally upgrades, Hephaestus for forging), then add co-op parties.
4. Progression Systems (Slices 9–10): The reusable Oath Skill Tree engine (starting with Hermes), Quests/Bounties, Achievements, Inventory/Vault, Gear Reforging and trading.
5. Climbing the Pantheon & Multi-Mythos Scale (Slices 11–13): Clone the proven Trial Dungeon and Oath templates across Tier 1 (Wilds & Hunt), Tier 2 (War, Wisdom & Light) and Tier 3 (Cosmic Sovereigns, culminating in Zeus), followed by endgame Trial Sigils and future Mythos Eras.

Completed Baseline (Slices 1–5.7 + 6.1 + 3-Layer Refactor)

• Core Combat & Telegraphs: Primary 3-hit combo (LMB), Fervor Surge (RMB, or hold ATK on touch), charge-based Rally (F), click-to-target/smart chase, Waystone healing, and Temple Minotaur slam telegraphs.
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
• Hermes (Travel, Speed & Boundaries): Unlock trial is the Cretan Labyrinth (intro dungeon, Temple Minotaur). Unlocks the Waystone Network (fast travel between hub and trials) and the Starter Oath (mobility/dash & Fervor flow).
• Hestia (The Hearth & Sanctuary): Unlock trial is The Ashen Sanctum (hub hearth-lighting quest / mini-trial). Unlocks the Sanctuary Hearth: persistent hub upgrades, Rally / Ambrosia Flask capacity scaling and passive blessings.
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

Phase A — Remaining HUD Polish & Combat Feel


Slice 6 (Remaining) — Touch Play & Settings Drawer

• Goal: Make the game properly playable on phones and tablets and finish the HUD settings.
• Deliverables:
	• Thumbstick Movement: The default Roblox thumbstick drives the hero through the same movement input as WASD, including dodge direction (https://github.com/kgun78/oathsworn/issues/2).
	• Real-Device Test: Work through the tablet checklist in issue 2.
	• Slam Flicker: Fix the one-time screen flicker on the first Minotaur slam (https://github.com/kgun78/oathsworn/issues/1).
	• Settings Drawer: UIScale (80%–130%), keybind display and Music / SFX / VO volume sliders (sliders take effect once audio arrives in 7.3), wired to Shared/Data/Ui/.

Slice 6.2 — Server-Authoritative Dodge Invulnerability (i-frames)

• Goal: A dodge briefly protects the hero from damage, decided by the server rather than the client.
• Deliverables:
	• A DODGE intent validated on the server (charges and recharge tracked in Shared/Core/), so a client cannot grant itself invulnerability.
	• A configurable invulnerability window in Shared/Data/, applied when enemy telegraphs resolve.
	• Headless tests for blocked damage, expiry and dodge spam.

Phase B — The Cretan Labyrinth & Reusable Trial Dungeon Blueprint


Slice 7.1 — Multi-Stage Labyrinth Layout & Enemy Archetypes

• Goal: Expand TestArena into the handcrafted Cretan Labyrinth (~12 enemies across 3–4 encounter packs, mid-run Waystone checkpoint and the Temple Minotaur finale).
• Deliverables:
	• Handcrafted Labyrinth Geometry (src/Server/Worlds/): Connected stone corridors and courtyards with clear isometric sightlines, progression barriers that open when each pack is cleared, and a mid-run Waystone checkpoint.
	• Trash Enemy Variety (src/Shared/Core/Behaviors/): 1–2 lightweight archetypes (e.g., fast melee Labyrinth Cultist / Bronze Automaton and ranged Torch Acolyte with telegraphed ground lines/circles).
	• Mythic Trial Rules: Server-seeded pack spawns and a 3-Fall revive counter with Burden stacks (-10% max Vitality per revive). Solo until parties arrive in 8.3.

Slice 7.2 — Articulated Hero & Minotaur Rigs + Combat Animations

• Goal: Replace boxy placeholders with articulated rigs (Motor6D joints, weapon attachments) and readable combat animations.
• Scope: First pass covers the Hero and Minotaur only; other enemies follow. Animation assets have to be made or sourced.
• Deliverables:
	• Layer 1 Rig & Animation Manifests (src/Shared/Data/): Rig proportions, attachment points and animation timings/IDs.
	• Layer 2 State & Timing Windows (src/Shared/Core/): Windup, active swing, recovery, dodge-roll and stagger timing verified by Lune tests.
	• Layer 3 Rig Builders & Animation Controllers (src/Client/ & src/Server/): Movement cycles, 3-hit combos, Surge bursts, Dodge rolls and the telegraphed ground slam.

Slice 7.3 — Dungeon Audio: Adaptive Music, 3D Combat SFX & Escape Encounter

• Goal: Bring the Labyrinth to life with dungeon music, spatialized combat sound and Hermes's greeting at the exit. Audio assets have to be made or sourced.
• Deliverables:
	• Data-Driven Audio Config (src/Shared/Data/AudioConfig.luau): Sound IDs, volume curves, pitch variance and crossfade rules for exploration vs. combat/boss intensity.
	• Client Audio Controller (src/Client/Audio/): 3D positional SFX for swings, impacts, Surge, Dodge, Rally and the Minotaur slam, plus music transitions.
	• Labyrinth Exit Dialogue: A brief scripted encounter where Hermes acknowledges the escape and opens the path to the Sanctuary Hub.

Slice 7.4 — Basic Saved Profile & Character Levels

• Goal: Make rewards and unlocks survive leaving the game, before any are handed out.
• Deliverables:
	• Persistent Profile (PlayerProfileModel.luau + SafeStore): Session-locked, batched saves of Coin, Materials, gear, deity unlocks and onboarding completion.
	• Character Levels: XP, level curve and level gates defined in Shared/Data/ and computed in Shared/Core/.

Slice 7.5 — Reusable Trial Dungeon Schema & Escape Rewards

• Goal: Codify the Labyrinth into a data-driven Trial Dungeon Blueprint (TrialDefinition) and grant the first progression rewards.
• Deliverables:
	• Declarative Trial Schema (src/Shared/Data/Trials/): Room sequence, enemy packs, boss, music/lighting theme, level/gear gates and reward tables (CretanLabyrinth.luau as Template #1).
	• Trial Completion & Reward Summary: Post-run screen granting the Hermes unlock (Waystone Network; Starter Oath recorded now, its abilities arrive in Slice 9), XP, Coin, Materials and starter gear.

Phase C — The Sanctuary Hub & Tier 0 Foundation Gods


Slice 8.1 — Sanctuary Hub, Hermes Waystone & Hestia's Hearth

• Goal: Build the hub players enter after escaping the Labyrinth.
• Deliverables:
	• Title Screen & Hub Flow: Title/synopsis entry → Cretan Labyrinth intro → Sanctuary Hub with Training Dummies, Quest Board and Tier 0 NPC stations.
	• Hermes (Waystone Network): Waystone UI to launch unlocked Trials and view level/gear requirements for locked ones.
	• The Ashen Sanctum: A short hearth-lighting quest that unlocks Hestia.
	• Hestia (The Sanctuary Hearth): Spend Materials/Coin to upgrade Rally / Ambrosia Flask charges and potency and unlock persistent blessings.

Slice 8.2 — Hephaestus's Foundry Trial & The Forge

• Goal: Clone the Trial Blueprint to ship the Foundry of Mount Etna and unlock the Forge.
• Deliverables:
	• Foundry Trial (src/Shared/Data/Trials/FoundryOfEtna.luau), gated behind Labyrinth completion.
	• The Forge (src/Shared/Core/Models/ForgeModel.luau & UI): Craft and upgrade Tier 0–1 weapons and armor to meet the power threshold for Tier 1 trials.

Slice 8.3 — Co-Op Parties & Trial Teleport

• Goal: Let 1–4 players run trials together.
• Deliverables:
	• Party formation in the hub and server-validated TeleportService transfer into reserved trial servers.
	• Shared 3-Fall counter, encounter health scaling, personal loot and graceful disconnect/rejoin handling.

Phase D — Core Progression Systems, Quests & Itemization


Slice 9 — Data-Driven Oath Skill Tree & Respecs (Starting With Hermes)

• Goal: Establish the reusable Diablo-style Oath Skill Tree engine using Hermes's Starter Oath (active abilities Q, E, R, passive nodes, cross-skill synergies and frictionless respecs), so every later god plugs into the same schema.
• Deliverables:
	• Layer 1 Oath Schema (src/Shared/Data/Oaths/HermesOath.luau): Tree nodes, point costs, synergy multipliers and ability tuning.
	• Layer 2 Stat & Skill Engine (CharacterStatsModel.luau, SkillTreeModel.luau): Base stats (MaxVitality, MaxFervor, AttackPower, AbilityPower, Armor, MoveSpeed, CooldownHaste, CritChance) + passive nodes + respec validation.
	• Layer 3 Execution & UI: Server-validated CAST_E / CAST_R intents, Oath HUD bubble fills, client VFX and a Skill Tree & Respec panel.

Slice 10 — Quests, Achievements & Armament Reforging

• Goal: Add structured objectives, deeper itemization, hub storage and trading on top of the Slice 7.4 profile.
• Deliverables:
	• Profile Extensions: Skill Tree loadouts, Seals, Charms and hub upgrades, with saves on player exit and major milestones.
	• Quests, Bounties & Achievements (QuestController.luau, AchievementController.luau): Repeatable Trial Bounties, deity story quests and career milestones granting micro-stat bonuses and Titles.
	• Reforging, Inventory, Vault & Trading: Rarity tiers, Crest socketing (Oath Word combinations), affix rerolling, Bag vs. Hub Vault (InventoryModel.luau) and dual-confirm server-authoritative trading (TradeService.luau).

Phase E — Climbing Tiers 1 → 3 & Multi-Mythos Scale


Slice 11 — Tier 1 Olympians: The Wilds & Hunt (Artemis, Demeter, Dionysus)

• Goal: Clone the Trial Dungeon + Oath templates to ship Tier 1 (Artemis first), gated behind Tier 0 forged gear.

Slice 12 — Tier 2 Olympians: War, Wisdom & Light (Athena, Ares, Apollo)

• Goal: Ship Tier 2 trials (Athena first), introducing cross-deity ability mixing and higher-tier forged armaments.

Slice 13 — Tier 3 Cosmic Sovereigns (Hades, Poseidon, Zeus), Endgame & Era 2

• Goal: Ship the apex trials (Hades, then Poseidon, culminating in Zeus), craftable Trial Sigils with Elite Enemy Affixes, Deity Set Bonuses, seasonal events (Shared/Data/Events/) and Era 2 (e.g., Norse Mythos) using the modular Era pack layout.
• Polish: Custom R15/skinned models for the remaining placeholder rigs, and deity Voice-Overs.
