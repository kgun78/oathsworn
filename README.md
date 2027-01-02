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
│   │   ├── Rooms/            # One text map per room (docs/ROOM_GUIDE.md)
│   │   └── *.luau            # Arena, Audio, Combat, Dungeon, Room, DevMenu and other configs, Glossary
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
│   ├── Dev/                  # Studio-only test menu server
│   ├── Persistence/          # SafeStore
│   ├── Shared/               # Logger
│   └── Worlds/               # Rooms/ (room loader and builder), Dev/TestArena/ courtyard
└── Client/
    ├── CombatHud.client.luau
    ├── IsometricMovement.client.luau
    ├── TestMenu.client.luau
    ├── DevMenu/              # Studio-only test menu
    ├── Movement/             # Camera, input, targeting and indicator adapters
    ├── Input/                # Key bindings and the Keys panel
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
