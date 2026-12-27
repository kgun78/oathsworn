# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox. See `docs/README.md` for controls, the locked-in glossary, and local setup details.

## Architecture (Strict 3-Layer Separation)

```text
src/
├── Shared/
│   ├── Data/                 # Layer 1: Pure primitive config tables (zero Roblox globals)
│   │   ├── ArenaConfig.luau  # Courtyard geometry, world palette, atmosphere/post-processing
│   │   ├── CombatConfig.luau # Combat tuning, Waystone heal rate, shared remote names
│   │   ├── EnemyConfig.luau  # Enemy stats, aggro/leash, slam telegraph tuning
│   │   ├── Eras/             # Era content packs (README placeholders: Greek/)
│   │   ├── Glossary.luau     # Canonical player-facing terminology
│   │   ├── MovementConfig.luau # Walk/dodge tuning and isometric camera settings
│   │   └── UiConfig.luau     # HUD layout, palette, floating text, Minotaur/telegraph colors
│   └── Core/                 # Layer 2: Deterministic 2D (x, z) simulation & unit-tested logic
│       ├── Behaviors/        # Pluggable attack strategies (SlamBehavior)
│       ├── CombatController.luau
│       ├── EncounterState.luau
│       ├── EnemyController.luau
│       ├── MovementController.luau
│       └── TargetingResolver.luau
├── Server/
│   ├── ArenaBuilder.server.luau
│   ├── CombatServer.server.luau
│   ├── Combat/               # EncounterService orchestrator, EncounterState adapter,
│   │                         # SnapshotBuilder, WaystoneService, IntentRouter, RemoteRegistry,
│   │                         # CombatRulesMapper, Rigs/MinotaurRig
│   └── Worlds/Dev/TestArena/ # CourtyardGeometry, WaystoneBuilder, PartFactory, TempleLighting
└── Client/
    ├── CombatHud.client.luau
    ├── IsometricMovement.client.luau
    ├── Movement/             # IsometricCamera, MovementInput, DodgeRequestBridge, ClickMoveInput,
    │                         # TargetingResolver, ClickMoveTargeter, MovementRulesMapper
    └── Hud/                  # UiStyle, Effects/FloatingText, Targeting/TargetSelector,
                              # Widgets/{HeroFrame, ResourceBar, TargetBar, ThumbArc}
tests/                        # Lune specs: CombatController, EnemyController, MovementController,
                              # TargetingResolver, EncounterState, SlamBehavior (auto-discovered by run_all.luau)
```

## Local Development & Quality Gates

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # StyLua, selene_core, selene, and Lune unit tests
```
