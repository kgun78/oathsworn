# Oathsworn Refactoring Plan 1 — Audit Remediation

Follow-up to `PLAN.md`, grounded in the audit performed on `main` after Phase 4
commit `fda125f`. Implements the remaining findings so the tree fully satisfies
`PLAN.md` guardrails and `AGENTS.md`.

---

## 0. Baseline & Scope

All existing automated gates currently pass (`./check.ps1`: StyLua, `selene_core`,
`selene`, Lune 5/5 specs; `sourcemap.json` in sync; working tree clean). This plan
does not redo Phases 1–4 of `PLAN.md`; it closes the delta listed below.

### Findings to resolve (mapped to phases)

| # | Finding | Affected files | Phase |
|---|---|---|---|
| F1 | `UiConfig.ThumbArcButtons` has no `SURGE` entry, while `ThumbArc` looks up `buttons["SURGE"]` (always nil). `DODGE` and `OATH_I/II/III` buttons are created but never bound. Mobile lacks Surge/Dodge/Oath parity. | `src/Shared/Data/UiConfig.luau`, `src/Client/Hud/Widgets/ThumbArc.luau`, `src/Client/CombatHud.client.luau`, docs | 1 |
| F2 | `Glossary.luau` is defined but required nowhere; player-facing labels are hardcoded in Client/Server/UiConfig. | `src/Shared/Data/Glossary.luau`, `UiConfig.luau`, `ResourceBar`, `HeroFrame`, `ThumbArc`, `CombatHud.client`, `WaystoneBuilder`, `MinotaurRig` | 2 |
| F3 | Stale comments/docs after Phases 2–4: `CombatHud` points to `ClickMoveInput` for RMB; `ArenaConfig` says post-FX "once wired in Phase 3"; `Core/README` claims manual test registration; `docs/README` claims `check.ps1` runs `luau-analyze`; root/docs trees omit `Data/Eras/`; `SlamBehavior` has no direct spec despite Core README wording. | `CombatHud.client.luau`, `ArenaConfig.luau`, `src/Shared/Core/README.md`, `docs/README.md`, `README.md`, `tests/` | 3 |
| F4 | Residual manual config reads / local tuning literals: `IsometricMovement.client` reads `MovementConfig.*` directly outside `MovementRulesMapper`; `MovementController` hardcodes `0.35` stop defaults and `0.85` enemy stop ratio; `IsometricCamera` hardcodes focus Y offset `1.5`. | `MovementRulesMapper.luau`, `MovementController.luau`, `IsometricMovement.client.luau`, `MovementConfig.luau`, `IsometricCamera.luau`, `tests/MovementController.spec.luau` | 4 |
| F5 | No final cross-check gate ensuring the fixes stay green and docs stay synchronized after the edits above. | `check.ps1` usage, all READMEs, `sourcemap.json` | 5 |

### Guardrails (apply to every phase)

1. **No unrelated edits.** Touch only files named in the phase. Do not alter
   gameplay balance beyond moving existing values into config unchanged.
2. **Layer rules stay intact.** Layer 1 (`src/Shared/Data/`) remains pure primitives
   with zero Roblox types/globals. Layer 2 (`src/Shared/Core/`) remains `--!strict`,
   engine-free, deterministic, zero `print`/`warn`. Layer 3 handlers validate via
   `Core/`; clients send intent strings only.
3. **Per-phase gate.** After each phase run:
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   ./check.ps1
   ```
   Resolve every StyLua, Selene, and Lune failure before starting the next phase.
4. **Docs-as-code.** When files, config keys, or labels change, update the nearest
   `README.md` and root `README.md` tree in the same phase.
5. **Test rules.** Any new file under `src/Shared/Core/` gets a matching
   `tests/<ModuleName>.spec.luau` ending in `return true` (auto-discovered by
   `tests/run_all.luau`; never edit `run_all.luau` to register tests).
6. **Cross-platform acceptance.** Every PC interaction in `docs/README.md` controls
   table must have a working HUD touch equivalent; no color-only cues.

---

## Phase 1 — Cross-platform HUD parity (`ThumbArc` / `UiConfig` / `CombatHud`)

**Goal:** Every button rendered by `ThumbArc` is accounted for, `SURGE` exists and
works on mobile, and `DODGE` / `OATH_I–III` are either wired or explicitly
disabled/reserved with matching documentation.

### Tasks

- [x] **1.1 Add the missing `SURGE` button definition** in
  `src/Shared/Data/UiConfig.luau` (`ThumbArcButtons`): canonical id `"SURGE"`,
  PC key `"RMB"` (label sourced from `Glossary`, see Phase 2; until Phase 2 lands,
  keep the existing literal convention), and a non-overlapping arc position near
  the existing satellite buttons (`dx`/`dy`). Verify all button coordinates stay
  inside the 180x150 anchor frame and do not overlap `OATH_I` (`-68,-56`),
  `OATH_III` (`14,-82`), or `RALLY` (`-126,-4`).
- [x] **1.2 Remove orphan lookups in `ThumbArc.luau`.** After 1.1, `buttons["SURGE"]`
  resolves. Keep lookup guards for future layout edits, but ensure `surgeButton` is
  non-nil for the default `UiConfig`.
- [x] **1.3 Wire `DODGE`.** Extend `ThumbArcCallbacks` with `onDodge` and bind
  `buttons["DODGE"].Activated` to it. Route the callback to the same dodge path as
  Spacebar (`MovementController.tryDodge` through the client movement flow) via a
  small client-side bridge owned by the `Movement/` package (no Server or new
  cross-feature dependency). Do not duplicate dodge simulation state in `CombatHud`.
- [x] **1.4 Decide `OATH_I/II/III` explicitly.** They are documented as reserved
  (`docs/README.md:15`). Add a `reserved = true` flag on those `UiConfig` button
  entries and have `ThumbArc` render them visibly disabled, or bind no-op callbacks
  with clear comments. Never leave visible enabled buttons with no handler.
- [x] **1.5 Update `CombatHud.client.luau`** to pass the new `onDodge` callback (and
  any reserved wiring) to `ThumbArc.new`; keep existing `PRIMARY`/`SURGE`/`RALLY`
  intents unchanged.
- [x] **1.6 Documentation sync:** update `src/Client/README.md` widget list and
  `docs/README.md` controls table to match the actual bound buttons (including
  reserved Oath buttons and mobile Dodge/Surge).

### Verification

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1
```
Manual Studio check: `SURGE` button visible and fires `CAST_Q`; `DODGE` button
consumes a charge; `PRIMARY` and `RALLY` unchanged; reserved Oath buttons appear
disabled rather than dead. Automated safety grep:
```powershell
rg -n 'buttons\["' src/Client/Hud/Widgets/ThumbArc.luau
```
Every id looked up must exist in `UiConfig.ThumbArcButtons`.

---

## Phase 2 — Wire `Glossary.luau` as player-facing single source of truth

**Goal:** No player-facing game term is hardcoded in Layer 3; widgets, floating
combat text, and world labels read from `src/Shared/Data/Glossary.luau`.

### Tasks

- [x] **2.1 Add `--!strict`** to `src/Shared/Data/Glossary.luau` (consistency with
  sibling Data modules) and add only the keys required by existing UI strings
  (no speculative keys):
  - existing: `GameTitle`, `HeroRole`, `PatronKit`, `Health`, `ClassResource`,
    `HealAbility`, `RevivePool`, `ReviveDebuff`, `SocialHub`, `Checkpoint`,
    `Currency`, `PityToken`
  - add keys for strings currently hardcoded in Layer 3, e.g. Surge ability label
    (`"Surge"`/`"SURGE"`), Dodge label, primary attack short label, Oath prefix,
    enemy slam warning (`"SLAM"`), Waystone label/banner, and any formatting
    fragments introduced in Phase 1.
- [x] **2.2 Move player-facing strings out of `UiConfig.luau`** so Data layout stays
  layout-only: `HeroTitleText` and the `label`/`key` text in `ThumbArcButtons`
  should be composed from `Glossary` at the widget layer (e.g., `ThumbArc` maps
  button `id` → `Glossary` label via a small local lookup table), leaving
  coordinates/ids in `UiConfig`.
- [x] **2.3 Replace hardcoded label literals** with `Glossary` lookups/formatters:
  - `src/Client/Hud/Widgets/ResourceBar.luau` (`FERVOR  %d / %d`)
  - `src/Client/Hud/Widgets/ThumbArc.luau` (`RALLY (%d)\n[F]`, button labels)
  - `src/Client/Hud/Widgets/HeroFrame.luau` (nameplate title from `Glossary`)
  - `src/Client/CombatHud.client.luau` (`-%d Vitality!`, `+%d Vitality`,
    `+1 Rally Charge!`; keep floating text formatting in one small helper)
  - `src/Server/Worlds/Dev/TestArena/WaystoneBuilder.luau` (Waystone banner label
    built from `Glossary.SocialHub` + `Glossary.Checkpoint`)
  - `src/Server/Combat/Rigs/MinotaurRig.luau` (`⚠ SLAM` label from `Glossary`)
- [x] **2.4 Keep worlds/TestArena palette handling untouched**; only string labels
  move to `Glossary`.
- [x] **2.5 Documentation sync:** update `src/Shared/Data/README.md` Glossary row and
  `docs/README.md` glossary section if new canonical keys are added.

### Verification

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1
```
Traceability greps (should only match `Glossary.luau`/config/docs, not Layer 3
format strings):
```powershell
rg -n '"Vitality|"Fervor|"Rally|Sanctuary|SLAM|OATHSWORN' src/Client src/Server
rg -n "Glossary" src/Client src/Server
```
The second grep must show active `require(...Data.Glossary)` consumers.

---

## Phase 3 — Stale comments, docs, and missing spec alignment

**Goal:** Remove comment/doc drift created by the earlier refactors and lock in
the remaining Core behavior test.

### Tasks

- [x] **3.1 Fix `src/Client/CombatHud.client.luau:65`** comment to reference
  `Movement/MovementInput.luau` (not `ClickMoveInput.luau`) as the RMB Surge owner.
- [x] **3.2 Fix `src/Shared/Data/ArenaConfig.luau:53`** comment: post-processing
  tuning is already consumed by `TempleLighting.luau` (drop "once wired in Phase 3").
- [x] **3.3 Fix `src/Shared/Core/README.md`:**
  - change the Mandatory Unit Tests rule to state `tests/run_all.luau` auto-discovers
    `*.spec.luau` alphabetically (no manual registration),
  - add/confirm a direct spec for `Behaviors/SlamBehavior.luau` so the "every module"
    wording is true: add `tests/SlamBehavior.spec.luau` covering `begin` forward
    offset, `stepWindup` countdown/clamp at impact, and `isHit` inside/outside the
    radius boundary; end with `return true`.
- [x] **3.4 Fix `docs/README.md` quality-gate section:** make the documented steps
  match `check.ps1` exactly (StyLua, `selene_core` on Data/Core, `selene` on src,
  Lune tests). Remove or correct the `luau-analyze` claim unless that command is
  actually added to `check.ps1` and `.git/hooks/pre-commit` in the same change.
- [x] **3.5 Sync project trees:** add `src/Shared/Data/Eras/` (README placeholders)
  to the structure blocks in `README.md` and `docs/README.md`; ensure every tracked
  module is represented.
- [x] **3.6 Review `docs/SESSION_HANDOFF_20261225.md`** for stale references
  (e.g., old HUD/input descriptions); mark historical or update only factual
  architecture pointers so docs do not contradict the current tree.

### Verification

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1   # now 6 Lune suites including SlamBehavior
```
Quick grep for known stale strings:
```powershell
rg -n "ClickMoveInput.luau|once wired in Phase 3|registered in .*run_all|luau-analyze" README.md docs src
```

---

## Phase 4 — Centralize remaining movement tuning in config/mapper

**Goal:** Close residual "zero magic numbers"/mapper gaps in the movement path
without changing gameplay values.

### Tasks

- [x] **4.1 Extend `src/Shared/Data/MovementConfig.luau`** with entries matching
  existing literals exactly:
  - `DefaultStopThreshold = 0.35` (from `MovementController.new` / `setMoveTarget`)
  - `EnemyStopRangeRatio = 0.85` (from `MovementController.setEnemyTarget`)
  - `MinVectorLength = 1e-5` (optional local invariant alternative; keep it config
    if treated as tuning)
  - `CameraFocusHeightOffset = 1.5` (from `IsometricCamera.update` line 74)
- [x] **4.2 Extend `MovementRulesMapper.luau`** to map a complete movement rules
  contract (either expand `StepConfig` with the new fields or add
  `getMovementSetup()` returning constructor args + step config) so
  `IsometricMovement.client.luau` no longer reads `MovementConfig.MaxDodgeCharges`,
  `DodgeRechargeSeconds`, `WalkSpeed`, or `DodgeSpeed` directly; it should consume
  mapper output only.
- [x] **4.3 Update `Shared/Core/MovementController.luau`** to take stop parameters
  from `StepConfig` (or constructor/rules input) instead of hardcoded `0.35`/`0.85`;
  keep local math invariants as module-top `UPPER_SNAKE_CASE` constants with
  comments. Preserve existing behavior exactly.
- [x] **4.4 Update `src/Client/Movement/IsometricCamera.luau`** to use
  `MovementConfig.CameraFocusHeightOffset` instead of `rootPos.Y + 1.5`.
- [x] **4.5 Update `tests/MovementController.spec.luau`** `STEP_CONFIG` and
  expectations for the new fields; keep existing test coverage and ensure tests
  explicitly override the config values they verify (so tests catch broken wiring).
- [x] **4.6 Update `src/Shared/Data/README.md`** descriptions for the added
  `MovementConfig` entries. No other presentation module refactors in this phase.

### Verification

```powershell
rojo sourcemap default.project.json -o sourcemap.json
./check.ps1
```
Hygiene check:
```powershell
rg -n "MovementConfig\." src/Client/IsometricMovement.client.luau
rg -n "0\.35|0\.85|1\.5" src/Shared/Core/MovementController.luau src/Client/Movement/IsometricCamera.luau
```
No direct config field reads should remain in the composition root outside the
mapper; no raw tuning literals in the named Layer 2/3 spots.

---

## Phase 5 — Final integration verification & hygiene lock-in

**Goal:** Confirm every finding is closed, gates are green, and docs/sourcemap
match the final tree.

### Tasks

- [x] **5.1 Regenerate sourcemap** from scratch and confirm it is tracked/clean.
- [x] **5.2 Run full gate suite** and confirm all Lune suites (including the new
  `SlamBehavior` spec) pass:
  ```powershell
  rojo sourcemap default.project.json -o sourcemap.json
  ./check.ps1
  ```
- [x] **5.3 Run final hygiene greps** from `PLAN.md` plus this plan:
  - no `Color3.fromRGB` numeric literals outside config-driven conversion helpers,
  - no `math.random` outside seeded contexts,
  - no remote folder/event name literals outside `CombatConfig`,
  - no player-facing term literals in `src/Client`/`src/Server` outside `Glossary`,
  - every `ThumbArc` button id exists and is bound/disabled explicitly,
  - no `MovementConfig.` direct reads in `IsometricMovement.client.luau`.
- [x] **5.4 Update `PLAN.md`/`PLAN_1.d` status checkboxes** (keep this file as the
  audit trail) and re-verify `README.md` + `docs/README.md` trees match `git ls-files`.
- [x] **5.5 Confirm clean diff scope** with `git status --porcelain` and a final
  manual Studio smoke check: WASD, click-to-move, enemy click chase/attack,
  Spacebar dodge, mobile Dodge/Surge/Rally buttons, Escape/tap target clear,
  floating combat labels sourced from Glossary.

### Exit criteria

- [x] F1–F5 all checked off.
- [x] `./check.ps1` green with 0 errors/warnings; sourcemap in sync.
- [x] No stale comments or docs flagged in Phase 3 remain.
- [x] `Glossary.luau` is actively consumed by all UI/world label sites.
- [x] PC and mobile HUD actions are symmetric and documented identically.

---

## Phase 5 verification summary

- **Sourcemap & gate:** `rojo sourcemap default.project.json -o sourcemap.json` regenerated cleanly
  with no diff drift; `./check.ps1` passed all four steps with 0 errors / 0 warnings (StyLua,
  `selene_core`, `selene`, and all 6 Lune suites: CombatController, EncounterState, EnemyController,
  MovementController, SlamBehavior, TargetingResolver).
- **Hygiene greps:** Every `Color3.fromRGB` call converts config fields via `UiStyle.rgb`/module-level
  config reads; no runtime `math.random` calls (only a config comment and fixed-seed `Random.new`);
  remote name literals appear only in `CombatConfig.luau`; no hardcoded player-facing terms in
  `src/Client`/`src/Server` (only code comments/README prose); every `ThumbArc` `buttons[...]` id
  (`PRIMARY`, `SURGE`, `DODGE`, `RALLY`) exists in `UiConfig.ThumbArcButtons` and is bound while
  `OATH_I–III` are explicitly `reserved = true`; zero `MovementConfig.` reads remain in
  `IsometricMovement.client.luau`.
- **Docs:** Root `README.md` and `docs/README.md` structure blocks now explicitly name every tracked
  source module (including Hud subpackages) and match `git ls-files`; refreshed `src/Shared/README.md`
  to cover both Data and Core with the 7-button Thumb Arc / Glossary wiring.
- **Diff scope:** Only `PLAN_1.d`, `README.md`, `docs/README.md`, and `src/Shared/README.md` changed;
  no source/config/test files were modified and `sourcemap.json` remains in sync.
- **Residual:** Automated verification is complete; the interactive Roblox Studio smoke check in
  5.5 (WASD, click/telegraph, touch buttons, Escape/tap clear) cannot run in this CLI environment
  and remains a manual pre-release step.

