Oathsworn — Prototype Status & Session Handoff


1. Repository & Reference Docs

• Repo: c:/users/kevin/dev/oathsworn (kgun78/oathsworn, branch main) — Roblox isometric ARPG in --!strict Luau.
• Master Docs:
	• docs/GAME_OVERVIEW.md — Full game vision, Diablo 2 skill trees, stats, quests/achievements, economy, and multi-mythos rules.
	• docs/ROADMAP.md — Complete green-field development roadmap (Phase 0 -> Phase 4).
	• AGENTS.md — Strict 3-layer rules, SRP (~30–130 lines/file), zero magic numbers, detailed comments in every .luau file, forward-slash paths only, and non-color accessibility cues.
• Quality Gates (./check.ps1): rojo sourcemap default.project.json -o sourcemap.json followed by ./check.ps1 (stylua, selene_core, selene, luau-analyze, lune).

2. What Has Been Accomplished So Far (Rapid Combat Prototype)

We have built and verified a playable Combat & Movement Prototype in a clean 3-layer Luau architecture:
• Core Combat & Movement Mechanics:
	• Hybrid PC/Mobile isometric movement (WASD + smart click-to-move/chase state machine + virtual thumbstick).
	• Primary 3-hit combo (LMB / tap) generating Fervor, Surge spender (RMB / Q), charge-based Rally heal (F, 2/2 charges, +1 on enemy defeat), and 2-Charge Dodge (Space / mobile button).
	• Click-to-target 3D ground ring, auto-lock closest enemy on attack, Esc deselect, and floating combat feedback popups.
	• TestArena courtyard encounter featuring the Minotaur (IDLE -> TELEGRAPH -> SLAM -> DEFEATED AI loop) and a healing Waystone.
• Clean 3-Layer Codebase (src/ & tests/):
	• Layer 1 (src/Shared/Data/): Pure config tables (ArenaConfig, CombatConfig, EnemyConfig, MovementConfig, Glossary, UiConfig, Eras/).
	• Layer 2 (src/Shared/Core/): Deterministic, engine-free simulation (CombatController, MovementController, EnemyController, Behaviors/SlamBehavior) covered by offline lune unit specs (tests/*.spec.luau).
	• Layer 3 (src/Client/ & src/Server/): Thin composition roots (CombatHud.client.luau, IsometricMovement.client.luau), decoupled Client/{Movement,Hud} modules, authoritative Server/Combat/{EncounterService,EncounterState,WaystoneService,IntentRouter,RemoteRegistry,CombatRulesMapper,Rigs/MinotaurRig}, and Server/Worlds/Dev/TestArena/ builders.

3. Immediate Next Task: Phase 0 (Production Bedrock)

Before building new gameplay features, execute Phase 0 from docs/ROADMAP.md so the repository is structured for long-term scale and testable headlessly outside Roblox Studio:
1. 0.1 Multi-Mythos Folder Scaffolding: Audit and prepare clean namespaces across Shared/Data/, Shared/Core/Models/, Server/{Persistence,Economy,Quests,Social,Worlds}, and Client/{Panels,Animation,Audio} aligned with default.project.json.
2. 0.2 Centralized Error Handling & Safe Boundaries: Standardize Layer 2 result envelopes ({ ok, code, data }), add src/Server/Shared/Logger.luau (rate-limited logging, per-player invalid-intent throttling, xpcall tick guards), and add src/Server/Persistence/SafeStore.luau (pcall retry/backoff wrapper).
3. 0.3 Headless Integration Testing (Lune + Roblox Mock Shim): Build tests/helpers/RobloxMock.luau and tests/integration/*.spec.luau to test full server intent routing, encounter loops, and malformed-input rejection inside ./check.ps1.