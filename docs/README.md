# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox.

---

## Controls (PC & Mobile)

| Action | Desktop (PC) | Mobile / Touch |
| :--- | :--- | :--- |
| **Move / Primary Strike** | `LMB` (Smart ground move or enemy chase + auto-attack) or `WASD` / `Arrows` | Tap ground/enemy or HUD `ATK` button |
| **Fervor Surge (Spender)** | `RMB` (Right-Click) | HUD `SURGE` button |
| **Dodge / Evade (2 Charges)** | `Spacebar` | HUD `DODGE` button |
| **Rally (Charge Heal)** | `F` | HUD `RALLY` button |
| **Oath Abilities 1–3** | `Q`, `E`, `R` *(Reserved; no active handler yet)* | HUD `OATH 1–3` buttons *(reserved, rendered disabled/locked)* |
| **Clear Target** | `Esc` | Tap empty ground |

---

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

---

## Local Development & Quality Gates

1. **Sync with Roblox Studio:**
   ```powershell
   rojo serve
   ```
   Then connect via **Plugins -> Rojo -> Connect** in Roblox Studio.

2. **Run Formatting, Linting, & Unit Tests:**
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   ./check.ps1
   ```
   `check.ps1` runs four steps in order:
   * **StyLua:** Formats `src/` and `tests/` (`stylua src/ tests/`).
   * **`selene_core`:** Lints the pure-Layer-1/2 directories `src/Shared/Data/` and `src/Shared/Core/` with `selene_core.toml`, enforcing zero Roblox globals.
   * **`selene`:** Lints the full `src/` tree with `selene.toml` (Roblox-aware rules for Layer 3).
   * **`lune`:** Runs `tests/run_all.luau` outside Studio, auto-discovering and running every `tests/*.spec.luau` file alphabetically to verify combat, enemy AI, movement, targeting, encounter state, and slam behavior.

---

## Locked-In Oathsworn Glossary

* **Oathsworn:** Player identity & game title.
* **Oaths:** Swappable patron deity kits (**Zeus**, **Poseidon**, **Hades**, and future pantheons).
* **Renown -> Attunement:** Deity reputation earned from Mythic Trials/bounties that scales adaptive **Attunement** stats across Tank, DPS, and Support roles.
* **Armaments & Crests:** Permanent weapons/armor (**Armaments**) socketed with forged build modifiers (**Crests**).
* **Vitality & Rally:** Health pool (**Vitality**) restored via a 2–3 charge **Rally** system (zero potion spam).
* **Falls & Burden:** Shared party revive counter (**3 Falls** per Mythic Trial); each revive applies **Burden** (`-10% max Vitality`).
* **Sanctuary & Waystones:** Social hub (**Sanctuary**) and fast-travel/recovery checkpoints (**Waystones**).
* **Economy:** **Coin** (universal currency), **Seals** (boss pity tokens), **Materials** (crafting ingredients), and **Charms** (shareable luck boosters).
* **HUD & Combat Labels (`Glossary.luau`):** Every player-facing string is sourced from `Glossary.luau`—ability/action labels (**Surge**, **Dodge**, primary `ATK`, **Rally**, **Oath** prefix), telegraph/reserved tags (`SLAM`, `LOCKED`), floating-text fragments (`Charge`, `Hit`), and the PC key hints shown on mobile buttons; `UiConfig.luau` remains layout-only.
