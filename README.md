# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox. See `docs/README.md` for controls, the locked-in glossary, and local setup details.

## Architecture (Strict 3-Layer Separation)

```text
src/
├── Shared/
│   ├── Data/                 # Layer 1: Pure primitive config tables (zero Roblox globals)
│   └── Core/                 # Layer 2: Deterministic 2D (x, z) simulation & unit-tested logic
├── Server/
│   ├── Combat/               # EncounterService orchestrator, EncounterState, SnapshotBuilder,
│   │                         # WaystoneService, IntentRouter, RemoteRegistry, Rigs/, mapper
│   └── Worlds/Dev/TestArena/ # CourtyardGeometry, WaystoneBuilder, PartFactory, TempleLighting
└── Client/
    ├── Movement/             # Isometric camera, input acquisition, targeter, movement mapper
    └── Hud/                  # Accessible HUD widgets, targeting selector, floating text
tests/                        # Lune unit tests validating Layer 2 Core modules offline
```

## Local Development & Quality Gates

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # StyLua, selene_core, selene, and Lune unit tests
```
