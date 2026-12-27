# Oathsworn Refactoring Plan

Grounded strictly in the actual files under `src/` and `tests/` (audited file-by-file on the `main` branch). No invented files, constants, or systems.

---

## 1. Current Architecture & Cross-Folder Dependency Audit

### Layer inventory (verified against `git ls-files`)

| Layer | Path | Status |
|---|---|---|
| L1 Data | `src/Shared/Data/` (`ArenaConfig`, `CombatConfig`, `EnemyConfig`, `MovementConfig`, `Glossary`, `UiConfig`, `Eras/`) | Clean: pure primitive tables, zero Roblox types |
| L2 Core | `src/Shared/Core/` (`CombatController`, `MovementController`, `EnemyController`, `Behaviors/SlamBehavior`) | Clean: `--!strict`, no engine globals, deterministic `dt` stepping |
| L3 Client | `src/Client/` (composition roots + `Movement/`, `Hud/`) | Mostly clean; issues below |
| L3 Server | `src/Server/` (composition roots + `Combat/`, `Worlds/Dev/TestArena/`) | Mostly clean; issues below |
| Tests | `tests/` (`CombatController.spec`, `EnemyController.spec`, `MovementController.spec`, `run_all`) | `run_all.luau` auto-discovers `*.spec.luau` alphabetically |

### Dependency shape (verified)

- **Client → Shared:** client scripts require via the runtime `ReplicatedStorage.Shared.*` path (e.g. `require(ReplicatedStorage.Shared.Data.UiConfig)`); server files use the same runtime path or script-relative requires. Both resolve identically at runtime; the plan standardizes on the `ReplicatedStorage.Shared.*` form everywhere for traceability.
- **Client → Server:** none at source level (correct). Communication is string intents over `ReplicatedStorage.Remotes`.
- **RemoteRegistry split:** only `src/Server/Combat/RemoteRegistry.luau` creates remotes (`CombatIntent`, `CombatFeedback` inside a `Remotes` folder). `src/Client/CombatHud.client.luau` independently waits for that folder at runtime. This is a workable server-authoritative pattern; the plan documents it rather than duplicating the registry, and moves the `"Remotes"` / `"CombatIntent"` / `"CombatFeedback"` string literals into one place (Phase 1).
- **Intent flow (unchanged, correct):** client sends `"TARGET_SELECT"` / `"TARGET_CLEAR"` / `"PRIMARY_ATTACK"` / `"CAST_Q"` / `"RALLY"` → `src/Server/Combat/IntentRouter.luau` routes via `CombatController.try*` → `EncounterService:sendSnapshot` pushes feedback. Clients never send damage numbers.

### Confirmed-clean modules (no plan action)

- All six `src/Shared/Data/*.luau` config tables — pure primitives.
- `src/Shared/Core/CombatController.luau`, `MovementController.luau`, `EnemyController.luau`, `Behaviors/SlamBehavior.luau` — `--!strict`, deterministic, no engine globals.
- `src/Server/Combat/CombatRulesMapper.luau` — clean PascalCase→camelCase adapter.
- `src/Client/Hud/UiStyle.luau`, `Widgets/HeroFrame.luau`, `Widgets/ResourceBar.luau`, `Widgets/TargetBar.luau`, `Widgets/ThumbArc.luau` — strict, SRP-clean, read layout/colors from `UiConfig`/`CombatConfig`.
- `src/Client/Hud/Targeting/TargetSelector.luau` — SRP-clean, correctly uses `UiConfig.Palette`; only the selection-ring literal `Color3.fromRGB(90, 225, 255)` needs relocating (Phase 1).

### Audited issues to fix (each mapped to a phase)

| # | File | Finding | Phase |
|---|---|---|---|
| A1 | `src/Client/Hud/Effects/FloatingText.luau` | Hardcoded layout constants + unseeded `math.random(-15, 15)` | 1 |
| A2 | `src/Client/Movement/ClickMoveTargeter.luau` | Hardcoded selection ring `Color3.fromRGB(90, 225, 255)`; mutable gameplay state (`chasedEnemyId`, `pendingAttackOnArrive`, `rayParams`, marker) mixed with presentation | 1 (color), 2 (split) |
| A3 | `src/Client/Movement/ClickMoveInput.luau` | Both an input listener and a keyboard-axis reader (`readKeyboardAxis()` for WASD/arrows, Spacebar dodge, RMB `CAST_Q`, LMB tap forwarding) — single responsibility violation | 2 |
| A4 | `src/Client/Movement/MovementInput.luau` | **Empty file (0 lines)** — dead code | 4 |
| A5 | `src/Client/IsometricMovement.client.luau` | Inline PascalCase→camelCase config mapping in composition root; magic number `18 * dt` at line 83 | 1 (magic number), 2 (mapper) |
| A6 | `src/Client/Movement/IsometricCamera.luau` | Module-local `DEFAULT_CAMERA_FOV = 70` outside config | 1 |
| A7 | `src/Server/Combat/EncounterService.luau` | 239-line orchestrator; local `WAYSTONE_HEAL_PER_SECOND = 40`; module-level `COMBAT_RULES` duplicated in spirit from mapper | 3 |
| A8 | `src/Server/Combat/Rigs/MinotaurRig.luau` | Hardcoded `BASE_TORSO_COLOR` / `HIT_FLASH_COLOR` Color3s outside config | 1 |
| A9 | `src/Server/Worlds/Dev/TestArena/CourtyardGeometry.luau`, `WaystoneBuilder.luau` | Duplicated `makePart` helper; local Color3 palettes (`IVORY_MARBLE`, `WARM_LIMESTONE`, `GILDED_BRONZE`, `DARK_SLATE_TRIM`, `WAYSTONE_CYAN`) not sourced from config | 3 |
| A10 | `src/Server/Worlds/Dev/TestArena/TempleLighting.luau` | Post-effect tuning numbers (bloom `Intensity = 0.45`, atmosphere `Glare`, color-correction values) inline while sibling values already read from `ArenaConfig` | 3 |
| A11 | `src/Client/CombatHud.client.luau` | `"Remotes"` / `"CombatIntent"` string literals duplicated with server `RemoteRegistry` | 1 |
| A12 | `PLAN-old.md`, `.kilo/`, modified `sourcemap.json` | Untracked/stale artifacts; old plan must be superseded | 4 |

---

## 2. Guardrails

Enforced on every phase; verified by the existing quality gates in `check.ps1` (stylua → selene_core on `Data`/`Core` → selene on `src` → lune tests):

1. **No `.luau`/`.json` edits outside the phase's task list.** Run `rojo sourcemap default.project.json -o sourcemap.json` then `./check.ps1` after every phase; resolve all errors before starting the next phase.
2. **Layer 1 stays pure:** `src/Shared/Data/*.luau` remain primitive tables — zero Roblox types/globals. New extracted values go here as plain numbers/strings.
3. **Layer 2 stays engine-free:** `src/Shared/Core/` remains `--!strict`, `std = "lua51"` selene-enforced, deterministic (explicit RNG/seed, never unseeded `math.random`), returns structured result tables, never prints.
4. **Server authority is non-negotiable:** clients send intent strings only; every server handler validates through `Core/` before mutating state; `DataStore` access stays wrapped in `pcall` with batched saves.
5. **Zero magic numbers/strings:** every new tuning value lives in `src/Shared/Data/` (numeric) or `src/Shared/Data/Glossary.luau` (player-facing nouns); local math invariants become `UPPER_SNAKE_CASE` constants at module top.
6. **Cross-platform parity:** no mouse-hover-only mechanics; touch equivalents for every PC input; telegraphs never conveyed by color alone.
7. **Tests:** every new `src/Shared/Core/` module gets `tests/<ModuleName>.spec.luau` ending in `return true`; `tests/run_all.luau` auto-discovers specs alphabetically — no manual registration needed.
8. **Docs-as-code:** update the nearest `README.md` and the root `README.md` structure section in the same phase that moves files.
9. **Acyclic dependency graph** across layers: `Data` ← `Core` ← `Server`/`Client`; client never requires server modules; no new cross-feature imports.

---

## 3. Phased Refactoring Roadmap

### Phase 1 — Shared constants, types & config extraction

**Goal:** Eliminate every magic number/color/string from Layers 3 client and server files by extracting them into `src/Shared/Data/` config tables and `Glossary.luau`.

- [x] `src/Shared/Data/UiConfig.luau` — add `SelectionRingRGB = {90, 225, 255}` (from `ClickMoveTargeter.luau` and `TargetSelector.luau`), `FloatingText` layout constants (rise distance, jitter bound currently `15`, lifetime, offsets from `src/Client/Hud/Effects/FloatingText.luau`), and Minotaur palette entries (`MinotaurTorsoRGB`, `HitFlashRGB` from `src/Server/Combat/Rigs/MinotaurRig.luau`).
- [x] `src/Shared/Data/MovementConfig.luau` — add `CameraDefaultFOV = 70` (from `src/Client/Movement/IsometricCamera.luau`) and `CameraLerpSharpness = 18` (from the `18 * dt` literal at line 83 of `src/Client/IsometricMovement.client.luau`).
- [x] `src/Shared/Data/CombatConfig.luau` — add `WaystoneHealPerSecond = 40` (from local constant in `src/Server/Combat/EncounterService.luau`) and the remote-instance names `RemotesFolderName = "Remotes"`, `CombatIntentName = "CombatIntent"`, `CombatFeedbackName = "CombatFeedback"` consumed by both `src/Server/Combat/RemoteRegistry.luau` and `src/Client/CombatHud.client.luau`.
- [x] `src/Shared/Data/ArenaConfig.luau` — add the TestArena world palette (`IvoryMarbleRGB`, `WarmLimestoneRGB`, `GildedBronzeRGB`, `DarkSlateTrimRGB`, `WaystoneCyanRGB`) and post-effect tuning (bloom intensity/size/threshold, atmosphere glare/decay/tint, color-correction values) currently inlined in `src/Server/Worlds/Dev/TestArena/{CourtyardGeometry,WaystoneBuilder,TempleLighting}.luau` (full move of these literals lands in Phase 3; only the table entries are added here so nothing is hardcoded twice).
- [x] `src/Shared/Data/Glossary.luau` — verify every player-facing noun used by client UI flows through it; add any new keys found during Phases 2–3 discovery rather than pre-creating speculative keys.
- [x] Update `src/Shared/Data/README.md` with the new table sections.

**Phase 1 completion summary (changed files):**
- `src/Shared/Data/{UiConfig,MovementConfig,CombatConfig,ArenaConfig}.luau` — pure primitive table entries only (zero Roblox types/globals): selection-ring RGB, `FloatingText` layout/seed constants, Minotaur palette, camera FOV/lerp sharpness, Waystone heal rate, shared remote names, TestArena palette and atmosphere/bloom/color-correction tuning.
- `src/Client/Hud/Effects/FloatingText.luau` — reads layout/lifetime from `UiConfig.FloatingText` and uses a fixed-seed `Random` generator instead of unseeded `math.random`.
- `src/Client/Movement/ClickMoveTargeter.luau` — consumes `UiConfig.SelectionRingRGB` (state split remains Phase 2).
- `src/Client/Movement/IsometricCamera.luau`, `src/Client/IsometricMovement.client.luau` — consume `MovementConfig.CameraDefaultFOV` / `CameraLerpSharpness` and `CombatConfig` remote names.
- `src/Server/Combat/Rigs/MinotaurRig.luau` — consumes `UiConfig.MinotaurTorsoRGB` / `HitFlashRGB`.
- `src/Server/Combat/EncounterService.luau` — consumes `CombatConfig.WaystoneHealPerSecond`.
- `src/Server/Combat/RemoteRegistry.luau`, `src/Client/CombatHud.client.luau` — consume shared `CombatConfig` remote names.
- `src/Shared/Data/README.md`, `PLAN.md` — documentation updated; `Glossary.luau` verified with no new speculative keys required in Phase 1 (TestArena palette/post-effect consumers remain intentionally deferred to Phase 3).

**Verification:**
```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # stylua, selene_core, selene, lune (3 specs) — all must pass
```
Manual: grep `src/Client` and `src/Server` for remaining `Color3.fromRGB(` literals and `* dt` tunables — only approved module-level `UPPER_SNAKE_CASE` constants may remain.

---

### Phase 2 — Client/Movement & input decoupling

**Goal:** Separate input acquisition from movement/targeting logic on the client so each module owns exactly one responsibility and PC/mobile input paths are symmetric.

- [x] Split `src/Client/Movement/ClickMoveInput.luau` into:
  - `src/Client/Movement/MovementInput.luau` (**currently an empty 0-line file — repurpose it, don't delete**) as the sole input-acquisition module: exposes `readKeyboardAxis()` (WASD/arrows → planar `(x, z)` intent), Spacebar dodge intent, and RMB `CAST_Q` / LMB tap forwarding. It emits structured intent tables only; no raycasts, no scene reads.
  - Keep click-to-world raycast translation in `ClickMoveInput.luau` (screen point → world `(x, z)` via `rayParams`), reduced to pure input→coordinate math.
- [x] Split `src/Client/Movement/ClickMoveTargeter.luau` into:
  - `src/Client/Movement/TargetingResolver.luau` (new): mutable gameplay-targeting state (`chasedEnemyId`, `pendingAttackOnArrive`) and the chase/arrive state machine, deterministic where possible.
  - `ClickMoveTargeter.luau`: retains only visual feedback — move marker, selection ring using `UiConfig.SelectionRingRGB` (Phase 1) with shape/icon pairing per the telegraph rule.
  - Clean up both halves with explicit `.new()` / `:start()` / `:destroy()` lifecycle; no side effects in constructors.
- [x] `src/Client/IsometricMovement.client.luau` — replace the `18 * dt` literal with `MovementConfig.CameraLerpSharpness` and move the inline PascalCase→camelCase config mapping into a dedicated `src/Client/Movement/MovementRulesMapper.luau` mirroring the `src/Server/Combat/CombatRulesMapper.luau` pattern (Layer 1 `PascalCase` → camelCase rule contract).
- [x] `src/Client/Movement/IsometricCamera.luau` — consume `MovementConfig.CameraDefaultFOV` instead of the module-local `DEFAULT_CAMERA_FOV`.
- [x] `src/Client/Movement/ClickMoveTargeter.luau` / `TargetSelector` ring color — consume `UiConfig.SelectionRingRGB`; pair ring color with a distinct shape so selection is never color-only.
- [x] Update `src/Client/README.md` structure section with the new/repurposed files.

**Verification:**
```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1
```
Manual: Play in Studio — WASD movement, click-to-move, chase-attack, Spacebar dodge, RMB cast, and mobile touch equivalents all behave identically to before; no module exceeds ~130 lines.

---

### Phase 3 — Server authority & combat modularization

**Goal:** Reduce `EncounterService` to a thin orchestrator, centralize world-builder geometry helpers, and finish sourcing all server-side literals from config.

- [x] Decompose `src/Server/Combat/EncounterService.luau` (239 lines) into focused collaborators under `src/Server/Combat/`:
  - `EncounterState.luau` — owns the encounter state table with exported Luau `type` and safe `or defaultValue` fallbacks for persisted data.
  - `WaystoneService.luau` — waystone heal tick, consuming `CombatConfig.WaystoneHealPerSecond` instead of the local constant.
  - `EncounterService.luau` — keeps only orchestration: wave spawning via `EnemyController`, snapshot broadcasting to `RemoteRegistry` remotes, intent dispatch to `IntentRouter`. Target ≤130 lines.
- [x] `src/Server/Combat/IntentRouter.luau` — no behavior change; re-verify all five intents (`TARGET_SELECT`, `TARGET_CLEAR`, `PRIMARY_ATTACK`, `CAST_Q`, `RALLY`) validate through `CombatController` and rate-limit untrusted-client logging.
- [x] Extract the duplicated `makePart` helper from `src/Server/Worlds/Dev/TestArena/CourtyardGeometry.luau` and `WaystoneBuilder.luau` into `src/Server/Worlds/Dev/TestArena/PartFactory.luau` (single source for anchored-part construction: `TopSurface`/`BottomSurface` smoothing, collision defaults).
- [x] Source all TestArena literals from config: palette from `ArenaConfig` (Phase 1 entries), post-effect values from `ArenaConfig` in `TempleLighting.luau`.
- [x] `src/Server/Combat/Rigs/MinotaurRig.luau` — read `BASE_TORSO_COLOR`/`HIT_FLASH_COLOR` from the new `UiConfig`/`ArenaConfig` entries instead of module-local literals.
- [x] Document the RemoteRegistry split in `src/Server/README.md`: server creates, client consumes; names sourced from `CombatConfig` on both sides.
- [x] Update `src/Server/README.md` and root `README.md` structure diagrams.

**Verification:**
```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1
```
Manual: Studio playtest — full enemy encounter loop (target → attack → rally heal → waystone regen → wave clear) produces identical snapshot feedback; `EncounterService.luau` ≤130 lines.

---

### Phase 4 — Dead-code cleanup, sourcemap & test verification

**Goal:** Remove every dead/stale artifact, lock in test coverage for all remaining pure-logic surfaces, and leave the repo green with a regenerated sourcemap.

- [x] Delete `src/Client/Movement/MovementInput.luau` **only if** Phase 2 did not repurpose it (it is currently empty, 0 lines); confirm via `git ls-files` it is tracked and unreferenced first.
- [x] Delete or archive `PLAN-old.md` (untracked, superseded by this file) and remove the `.kilo/` directory if confirmed tooling scratch space; restore/commit `sourcemap.json` deliberately rather than leaving it dirty.
- [x] Verify `tests/MovementController.spec.luau` covers guard-clause/blocked states added during Phase 2's input split.
- [x] Add new spec files for any new deterministic logic introduced in Phases 2–3 (e.g. `tests/TargetingResolver.spec.luau` if the targeting state machine is pure enough to test, `tests/EncounterState.spec.luau` for snapshot fallbacks). Each ends with `return true`; auto-discovered by `tests/run_all.luau` — no registration edit needed.
- [x] Run the full gate suite and fix everything until green:
  ```powershell
  rojo sourcemap default.project.json -o sourcemap.json
  ./check.ps1
  ```
- [x] Final hygiene pass: grep `src/` for `Color3.fromRGB` outside `UiConfig`/approved builders, for `math.random` outside seeded contexts, and for hardcoded remote-name strings outside `CombatConfig`; all clean.
- [x] Update root `README.md` project structure to match the final tree; confirm `.git/hooks/pre-commit` still passes on a test commit.

**Phase 4 completion summary (changed files):**
- **Dead-code audit:** `src/Client/Movement/MovementInput.luau` is tracked and actively consumed by `src/Client/IsometricMovement.client.luau`, so it was retained. `PLAN-old.md` and `.kilo/` are absent from both the working tree and `git ls-files`; no stale artifacts remained to delete. `sourcemap.json` was regenerated from the final tree.
- **Pure Layer 2 extraction for offline tests:** added `src/Shared/Core/TargetingResolver.luau` and `src/Shared/Core/EncounterState.luau` (zero Roblox globals, deterministic state machines); converted `src/Client/Movement/TargetingResolver.luau` and `src/Server/Combat/EncounterState.luau` into thin Layer 3 adapters that read Roblox state or inject controllers while keeping their public APIs unchanged.
- **Tests:** replaced the duplicate-module `tests/MovementController.spec.luau` with real Arrange–Act–Assert coverage for constructor defaults, ground snap/stop guards, direct-input cancellations, dodge blocked/recharge states, enemy stop range, and camera lead. Added `tests/TargetingResolver.spec.luau` and `tests/EncounterState.spec.luau` (both end with `return true`, auto-discovered by `tests/run_all.luau`).
- **Hygiene cleanup:** moved remaining numeric `Color3.fromRGB` literals into `UiConfig` (`FloatingTextPalette`, target-bar palette entries, Minotaur crest/telegraph colors) and `ArenaConfig` (`WaystoneLabelRGB`, brazier flame/light palette), then updated `CombatHud.client.luau`, `TargetBar.luau`, `MinotaurRig.luau`, `CourtyardGeometry.luau`, and `WaystoneBuilder.luau` to consume them. No unseeded `math.random` calls or hardcoded remote-name strings remain outside `CombatConfig`.
- **Docs:** refreshed root `README.md`, `docs/README.md`, `src/Shared/Core/README.md`, `src/Shared/Data/README.md`, `src/Client/README.md`, and `src/Server/README.md` to match the final tree and Layer 2/3 boundaries.

**Verification:**
```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1        # 0 errors: stylua, selene_core, selene, lune (all specs, ending `return true`)
git status          # only intentional changes; sourcemap.json consistent with src/
```
