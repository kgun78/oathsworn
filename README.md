# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox. See `docs/README.md` for controls, the locked-in glossary, and local setup details.

## Architecture (Strict 3-Layer Separation)

```text
src/
├── Shared/
│   ├── Data/                 # Layer 1: Pure primitive config tables (zero Roblox globals)
│   │   ├── Achievements/     # Achievement definition packs (README placeholder)
│   │   ├── ArenaConfig.luau  # Courtyard geometry, world palette, atmosphere/post-processing
│   │   ├── AudioConfig.luau  # Audio cue keys (telegraphs, abilities, UI); always paired with visual cues
│   │   ├── CombatConfig.luau # Combat tuning, Waystone heal rate, shared remote names
│   │   ├── EnemyConfig.luau  # Enemy stats, aggro/leash, slam telegraph tuning
│   │   ├── Eras/             # Era content packs (README placeholders: Greek/)
│   │   ├── Events/           # World-event config packs (README placeholder)
│   │   ├── Glossary.luau     # Canonical player-facing terminology
│   │   ├── Items/            # Item definition packs (README placeholder)
│   │   ├── MovementConfig.luau # Walk/dodge tuning and isometric camera settings
│   │   ├── Oaths/            # Oath/faction definition packs (README placeholder)
│   │   ├── PersistenceConfig.luau # DataStore retry/backoff tuning consumed by Server/Persistence/SafeStore
│   │   ├── Quests/           # Quest definition packs (README placeholder)
│   │   ├── StatConfig.luau   # Canonical stat keys (MaxVitality…CritChance) per GAME_OVERVIEW
│   │   └── UiConfig.luau     # HUD layout, palette, floating text, Minotaur/telegraph colors
│   └── Core/                 # Layer 2: Deterministic 2D (x, z) simulation & unit-tested logic
│       ├── Behaviors/        # Pluggable attack strategies (SlamBehavior)
│       ├── CombatController.luau
│       ├── EncounterState.luau
│       ├── EnemyController.luau
│       ├── Models/           # Typed contract stubs: ResultContract, PlayerProfileModel,
│       │                       CharacterStatsModel, InventoryModel, QuestController, AchievementController
│       ├── MovementController.luau
│       └── TargetingResolver.luau
├── Server/
│   ├── ArenaBuilder.server.luau
│   ├── CombatServer.server.luau
│   ├── Combat/               # EncounterService orchestrator, EncounterState adapter,
│   │                         # SnapshotBuilder, WaystoneService, IntentRouter, RemoteRegistry,
│   │                         # CombatRulesMapper, Rigs/MinotaurRig
│   ├── Economy/              # Reserved: currency/loot authority (README placeholder)
│   ├── Persistence/          # SafeStore.luau: pcall retry + exponential backoff DataStore wrapper
│   ├── Shared/               # Logger.luau: tagged, throttled diagnostics + runGuarded loop guards
│   ├── Quests/              # Reserved: server-side quest progression authority (README placeholder)
│   ├── Social/              # Reserved: party/friend/guild services (README placeholder)
│   └── Worlds/
│       ├── Dev/TestArena/   # CourtyardGeometry, WaystoneBuilder, PartFactory, TempleLighting
│       ├── Greek/            # Reserved: Greek mythos world pack (README placeholder)
│       └── Hubs/            # Reserved: shared hub worlds (README placeholder)
└── Client/
    ├── Animation/            # Reserved: rig animation controllers (README placeholder)
    ├── Audio/               # Reserved: cue player + audio settings (README placeholder)
    ├── CombatHud.client.luau
    ├── IsometricMovement.client.luau
    ├── Movement/             # IsometricCamera, MovementInput, DodgeRequestBridge, ClickMoveInput,
    │                         # TargetingResolver, ClickMoveTargeter, MovementRulesMapper
    ├── Panels/              # Reserved: quest/character/inventory panel roots (README placeholder)
    └── Hud/                  # UiStyle, Effects/FloatingText, Targeting/TargetSelector,
                              # Widgets/{HeroFrame, ResourceBar, TargetBar, ThumbArc}
tests/                        # Lune specs: CombatController, EnemyController, MovementController, tests/helpers/RobloxMock.luau, tests/integration/IntentValidation.spec.luau,
                              # TargetingResolver, EncounterState, SlamBehavior, SafeStore, ResultContract
                              # (auto-discovered by run_all.luau)
```

## Local Development & Quality Gates

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # StyLua, selene_core, selene, and Lune unit tests
```
