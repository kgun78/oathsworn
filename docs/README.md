# Oathsworn

A cross-platform PC & Mobile tactical live-action isometric MMO/ARPG built in strict, typed Luau for Roblox.

---

## Controls (PC & Mobile)

| Action | Desktop (PC) | Mobile / Touch |
| :--- | :--- | :--- |
| **Move / Primary Strike** | `LMB` (Smart ground move or enemy chase + auto-attack) or `WASD` / `Arrows` | Tap ground/enemy or HUD `STRIKE` button |
| **Fervor Surge (Spender)** | `RMB` (Right-Click) | HUD `SURGE` button |
| **Dodge / Evade (2 Charges)** | `Spacebar` | HUD Dodge / Mobility gesture |
| **Rally (Charge Heal)** | `F` | HUD `RALLY` button |
| **Oath Abilities 1–3** | `Q`, `E`, `R` *(Reserved for active Oath kits)* | HUD `OATH 1–3` buttons |
| **Clear Target** | `Esc` | Tap empty ground |

---

## Architecture (Strict 3-Layer Separation)

```text
src/
├── Shared/
│   ├── Data/                 # Layer 1: Pure primitive config tables (zero Roblox globals)
│   └── Core/                 # Layer 2: Deterministic 2D (x, z) simulation & unit-tested logic
├── Server/
│   ├── Combat/               # EncounterService orchestrator, EncounterState, SnapshotBuilder,
│   │                         # WaystoneService, IntentRouter, RemoteRegistry, Rigs/
│   └── Worlds/Dev/TestArena/ # CourtyardGeometry, WaystoneBuilder, PartFactory, TempleLighting
└── Client/
    ├── Movement/             # Isometric camera, input acquisition, targeter, movement mapper
    └── Hud/                  # Accessible HUD widgets, targeting selector, floating text
tests/                        # Lune unit tests validating Layer 2 Core modules offline
```

---

## Local Development & Quality Gates

1. **Sync with Roblox Studio:**
   ```powershell
   rojo serve
   ```
   Then connect via **Plugins -> Rojo -> Connect** in Roblox Studio.

2. **Run Static Analysis, Linting, & Unit Tests:**
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   .\(\check.\)ps1
   ```
   * **`luau-analyze`:** Validates `--!strict` types across the entire project using `sourcemap.json`.
   * **`selene`:** Enforces zero Roblox engine globals inside `src/Shared/Core/` via `selene_core.toml`.
   * **`lune`:** Runs `tests/run_all.luau` outside Studio to verify combat, enemy AI, and movement math.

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
