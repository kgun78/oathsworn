# Oathsworn — Engineering & Architecture Handoff

> **Historical note (Dec 25, 2026 snapshot):** This handoff records an earlier
> milestone and is kept for history. Several pointers below were later superseded:
> Layer 2 now lives in `src/Shared/Core/` (no `src/Shared/Domain/`); current
> simulations are `CombatController`, `MovementController`, `EnemyController`,
> `TargetingResolver`, `EncounterState`, and `Behaviors/SlamBehavior`; client input
> acquisition moved to `src/Client/Movement/MovementInput.luau`; and `check.ps1`
> now runs StyLua, `selene_core` on Data/Core, `selene` on `src/`, and Lune tests.
> Use root `README.md`, `docs/README.md`, and `PLAN.md` for the current tree.

## 1. Project Overview & Toolchain
* **Project:** *Oathsworn* (Roblox ARPG / Soulslike-lite combat prototype)
* **Local Repository Path:** `c:\users\kevin\dev\oathsworn`
* **Sync & Quality Toolchain:**
  * **Rojo** (`default.project.json` + `sourcemap.json`) for filesystem-to-Studio syncing
  * **Luau (`--!strict`)** with static dot-path `require(...)` resolution for `luau-lsp`
  * **Quality Gate Script (`./check.ps1`)** running StyLua, `selene_core` (Data/Core), `selene` (`src/`), and Lune tests (at the time of this handoff it was described as `luau-lsp`, `selene`, and `stylua`)
* **Design Philosophy (3-Layer Clean Architecture + Java Clean Code):**
  * Apply Single Responsibility Principle (`SRP`), explicit typed interfaces, zero magic numbers, and keep individual modules concise (~30–120 lines) so each file fits on a single screen and isolates debugging.
* **Clean Coding Conventions:** Enforce Single Responsibility (SRP), small cohesive functions, self-documenting names, explicit --!strict types, and guard clauses—keeping every file under ~120 lines with zero magic numbers or side-effecting constructors.
  * **Layer 1 (`src/Shared/Data/`):** Pure immutable configuration tables (`CombatConfig.luau`, `UiConfig.luau`) with zero runtime dependencies.
  * **Layer 2 (`src/Shared/Core/`):** Pure deterministic simulation (`CombatController.luau`, `MovementController.luau`, `EnemyController.luau`, `Behaviors/SlamBehavior.luau`, etc.) decoupled from Roblox `Instance`s. *(Historical note: at handoff time this layer was planned as `src/Shared/Domain/` with `CombatEngine.luau`/`EnemySession.luau`; those paths do not exist in the current tree.)*
  * **Layer 3 (`src/Server/` & `src/Client/`):** Authoritative server validation/orchestration and minimalist 4-zone presentation HUD.

---

## 2. Completed Milestones (Slices 1–5)
All core combat and targeting mechanics are implemented, synced via Rojo, and verified in Roblox Studio (`F5`):
1. **Primary 3-Hit Combo (`LMB`):** Escalating strike damage, server-validated hit cooldowns, and **Fervor (Static Charge)** generation on hit.
2. **Static Surge (`Q`):** Consumes Fervor (`35`) to unleash a high-damage lightning burst when Fervor threshold is met.
3. **Rally (`F`):** Charge-based Vitality heal (`2/2` max charges), automatically restoring `+1` Rally charge upon defeating an enemy.
4. **Enemy AI & Telegraphed Slams:** Two **Iron Sentinel** arena encounters running a deterministic state loop (`IDLE` -> `TELEGRAPH` -> `SLAM` -> `DEFEATED` -> respawn) that damages players within slam range.
5. **Click-to-Target & Attack-to-Target:**
   * Left-clicking an enemy raycasts its `EnemyId`, locks a 3D neon golden ground ring beneath its feet, and reveals the Top-Center Selected Target Bar (`NAME [PHASE]` + Vitality bar).
   * Attacking with no target selected automatically locks onto the closest enemy in range.
   * Pressing **`Esc`** clears the active target selection and hides the target bar.
---

## 3. Progress Made: Client Presentation Clean-Code Refactor (`src/Client/`)
The monolithic `CombatHud.client.luau` was refactored into a Java-style package structure under `src/Client/Hud/`, separating styling utilities, UI widgets, 3D targeting, and floating combat effects:

```text
src/Client/
├── CombatHud.client.luau           # Thin Composition Root (~105 lines: wires inputs, Remotes & sub-packages)
└── Hud/
    ├── UiStyle.luau                # Shared rgb(), addStroke(), addCorner() helpers (~28 lines)
    ├── Widgets/
    │   ├── HeroFrame.luau          # Top-Left Hero Portrait medallion + Nameplate + Vitality Bar (~95 lines)
    │   ├── TargetBar.luau          # Top-Center Selected Enemy Health Bar (~95 lines)
    │   ├── ResourceBar.luau        # Bottom-Center Fervor Pill + Rally Charge Badge (~80 lines)
    │   └── ThumbArc.luau           # Bottom-Right Circular 6-Button Thumb Arc (~85 lines)
    ├── Targeting/
    │   └── TargetSelector.luau     # Click-to-Target 3D raycast, golden ground ring & Esc deselect (~110 lines)
    └── Effects/
        └── FloatingText.luau       # 3D BillboardGui floating damage, heal & Rally popups (~45 lines)
```

### Verification Notes from Client Refactor
* `sourcemap.json` was regenerated (`rojo sourcemap default.project.json -o sourcemap.json`) and verified against `.\check.ps1`.
* Note: A harmless Studio Output warning (`ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`) originates from Roblox's local catalog avatar loader during `F5` playtesting and is unrelated to project scripts.
---

## 4. Immediate Next Step (In Progress): Server & Shared Refactor
Before adding new gameplay features, refactor `src/Server/CombatServer.server.luau` and `src/Shared/` to match the Client's Clean Code standards (`SRP`, strict typing, ~50–120 lines per file):

### Workflow Agreed Upon
1. **Export & Share Current Repo Snapshot:**
   Run this PowerShell command in `c:\users\kevin\dev\oathsworn` to bundle all `.luau`, `.json`, `.toml`, and `.ps1` files into a single snapshot file (or upload `src/Server/` and `src/Shared/` files directly):
   ```powershell
   Get-ChildItem -Recurse -Include *.luau,*.json,*.toml,*.ps1 | Where-Object { $_.FullName -notmatch '\\(sourcemap\.json|\.git)\\' } | ForEach-Object { "=== $($_.FullName.Replace((Get-Location).Path + '\', '')) ==="; Get-Content $_.FullName; "" } | Out-File -Encoding utf8 repo_snapshot.txt   
```
2. **Design & Approve Target Folder Structure First:**
   Review the full snapshot and define the clean package layout before writing code—extracting:
   * `src/Shared/Data/EnemyConfig.luau` (enemy stats, spawn coordinates, telegraph/slam timings)
   * `src/Shared/Domain/CombatTypes.luau` (shared strict Luau types/interfaces)
   * `src/Server/Combat/RemoteRegistry.luau` (typed `RemoteEvent` setup)
   * `src/Server/Combat/ArenaSpawner.luau` (3D enemy rig creation & visual telegraph/hit flashes)
   * `src/Server/Combat/EncounterService.luau` (player sessions, enemy AI tick loop & state snapshots)
   * `src/Server/CombatServer.server.luau` (thin Composition Root)
3. **Generate Refactored Files One-by-One on Request:**
   Output each refactored file individually on demand so every block is complete, cleanly commented, and copy-pasteable.
4. **Run Quality Gates & Studio Smoke Test:**
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   .\check.ps1
   ```
   Verify zero warnings/errors and identical combat/targeting behavior in Studio (`F5`).

---

## 5. Full Upcoming Feature Roadmap (Post-Refactor: Slices 6–10)
Once the Server & Shared Clean Code refactor passes `.\check.ps1`, resume vertical-slice delivery in order:

* **Slice 6 — Charge-Based Dodge (`Space` / `Shift`):**
  * 2 recharging dodge charges (`4.0s` recharge per charge) to prevent infinite spam while keeping combat responsive.
  * Server-authoritative invulnerability frames (`i-frames`, `~0.35s`) that negate Iron Sentinel Heavy Slams and pop `DODGED!` feedback.
  * Short directional dash impulse on the client + live charge counter updates on the Bottom-Right Thumb Arc `DODGE [SPC]` button.
* **Slice 7 — Additional Thumb Arc Abilities (`E`, `R`, `C`):**
  * Wire the remaining circular Thumb Arc buttons (`ABILITY 2 [E]`, `ULTIMATE [R]`, `GUARD / PARRY [C]`) into `CombatConfig`, `CombatEngine`, and `CombatServer` with distinct cooldowns, Fervor interactions, and telegraphed counter-play.
* **Slice 8 — Custom Character, Weapon & Enemy Visuals (Blender / ComfyUI / Roblox Rigging):**
  * Replace placeholder geometric Sentinel blocks with custom R15/skinned enemy rigs, Oathsworn greatsword/halberd mesh attachments, slash trails, and lightning VFX.
* **Slice 9 — UI Polish, Settings & Responsive Accessibility:**
  * Add an in-game Settings drawer allowing players to adjust `UIScale` (`80%`–`130%`, wired to `UiConfig.DefaultUiScale`), keybind hints, and custom bronze/runic UI frame textures.
* **Slice 10 — Multi-Wave Encounters, Boss Phase Transitions & Progression:**
  * Expand the arena into wave/boss encounters with multi-phase boss mechanics, defeat/victory flow, and persistent Oathsworn progression.
