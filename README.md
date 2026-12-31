# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox. See `docs/README.md` for controls, the locked-in glossary, and local setup details.

## Architecture (Strict 3-Layer Separation)

```text
src/
├── Shared/
│   ├── Data/                 # Layer 1: pure data tables (zero Roblox globals)
│   │   ├── Ui/               # UiTheme, HudLayout, ThumbArc, FloatingText, WorldIndicator configs
│   │   ├── Telegraphs/       # One file per telegraph
│   │   ├── Eras/Greek/       # GreekStrings, Enemies/, Dungeons/
│   │   └── *.luau            # Arena, Audio, Combat, Dungeon, Movement, Persistence, Stat, Glossary
│   └── Core/                 # Layer 2: deterministic, unit-tested rules
│       ├── Behaviors/        # TelegraphedStrikeBehavior
│       ├── Models/           # ResultContract and typed model stubs
│       └── *.luau            # Combat, Movement, Enemy, Targeting, EncounterState,
│                             # EnemyRegistry, EncounterComposer, TelegraphShapes,
│                             # PlanarMath, HUD fill and placement rules
├── Server/
│   ├── ArenaBuilder.server.luau
│   ├── CombatServer.server.luau
│   ├── Combat/               # Encounter orchestration, intents, snapshots, Waystone, remotes
│   ├── Enemies/              # ContentLoader, EnemySpawner, EnemyView, TelegraphViews/
│   ├── Persistence/          # SafeStore
│   ├── Shared/               # Logger
│   └── Worlds/Dev/TestArena/ # Courtyard, Waystone, parts, lighting
└── Client/
    ├── CombatHud.client.luau
    ├── IsometricMovement.client.luau
    ├── Movement/             # Camera, input, targeting and indicator adapters
    ├── WorldIndicators/      # Selection diamond and move marker views
    └── Hud/                  # Components/, Widgets/, Effects/, Targeting/
tests/                        # Lune specs, integration/ and helpers/ (RobloxMock)
types/                        # Roblox type definitions for the type checker
```

## Local Development & Quality Gates

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # StyLua, selene_core, selene, Lune unit tests, and luau-lsp type checking
```
