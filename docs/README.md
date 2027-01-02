# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox.

---

## Controls (PC & Mobile)

| Action | Desktop (PC) | Mobile / Touch |
| :--- | :--- | :--- |
| **Move** | `WASD` / `Arrows`, or `LMB` (smart ground move or enemy chase) | Tap ground or enemy |
| **Primary Strike** | `F` (hold to repeat) or `LMB` on an enemy | HUD `ATK` button |
| **Fervor Surge (Spender)** | `R`, `RMB`, or hold the `ATK` button | Hold the `ATK` button |
| **Dodge / Evade (charges)** | `Spacebar` | HUD `DODGE` button |
| **Rally (Charge Heal)** | `G` | HUD `RALLY` button |
| **Oath Abilities 1–3** | `Q`, `E`, `V` *(Reserved; no active handler yet)* | HUD `OATH 1–3` buttons *(reserved, rendered disabled/locked)* |
| **Clear Target** | `Esc` | Tap empty ground |

The movement, dodge, attack, Surge and Rally keys can be changed in the in-game Keys panel. Changes last until you leave.

---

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
│                             # EnemyRegistry, EncounterComposer, TelegraphShapes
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
    ├── WorldIndicators/      # Selection diamond and move marker views
    └── Hud/                  # Components/, Widgets/, Effects/, Targeting/
tests/                        # Lune specs, integration/ and helpers/ (RobloxMock)
```

---

## Local Development & Quality Gates

1. **Sync with Roblox Studio:**
   ```powershell
   rojo serve
   ```
   Then connect via **Plugins -> Rojo -> Connect** in Roblox Studio.

2. **Run Formatting, Linting, Unit Tests & Type Checking:**
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   ./check.ps1
   ```
   `check.ps1` runs five steps in order:
   * **StyLua:** Formats `src/` and `tests/` (`stylua src/ tests/`).
   * **`selene_core`:** Lints the pure-Layer-1/2 directories `src/Shared/Data/` and `src/Shared/Core/` with `selene_core.toml`, enforcing zero Roblox globals.
   * **`selene`:** Lints the full `src/` tree with `selene.toml` (Roblox-aware rules for Layer 3).
   * **`lune`:** Runs `tests/run_all.luau` outside Studio, running every spec in `tests/` and `tests/integration/` to verify every layer, including the integration specs.
   * **`luau-lsp`:** Type checks `src/` against the Roblox definitions in `types/`.

---

## Locked-In Oathsworn Glossary

* **Oathsworn:** Player identity & game title.
* **Oaths:** Swappable patron deity kits, earned up a 4-tier Greek ladder from **Hermes** to **Zeus** (see `ROADMAP.md`), with future pantheons.
* **Renown -> Attunement:** Deity reputation earned from Mythic Trials/bounties that scales adaptive **Attunement** stats across Tank, DPS, and Support roles.
* **Armaments & Crests:** Permanent weapons/armor (**Armaments**) socketed with forged build modifiers (**Crests**).
* **Vitality & Rally:** Health pool (**Vitality**) restored by charge-based **Rally** (1 charge to start, more earned; zero potion spam).
* **Falls & Burden:** Each player has **3 Falls** (revives) per trial; each one used applies **Burden** (`-10% max Vitality`).
* **Sanctuary & Waystones:** Social hub (**Sanctuary**) and rest points (**Sacred Flames**) and travel points (**Herm Stones**).
* **Economy:** **Coin** (universal currency), **Seals** (boss pity tokens), **Materials** (crafting ingredients), and **Charms** (shareable luck boosters).
* **HUD & Combat Labels (`Glossary.luau`):** Every player-facing string is sourced from `Glossary.luau`—ability/action labels (**Surge**, **Dodge**, primary `ATK`, **Rally**, **Oath** prefix), telegraph/reserved tags (`SLAM`, `LOCKED`), floating-text fragments (`Charge`, `Hit`), and the PC key hints shown on mobile buttons; layouts and colors live in `Data/Ui/`.
