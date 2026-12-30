# Layer 3: `src/Client/`

Client-side isometric camera, input handling, and accessible HUD widgets.

## Rules
* **Multi-Cue Accessibility:** Never convey boss telegraphs or status alerts by color alone—always pair shapes, icons, and text labels with palette colors from `UiConfig.luau`.
* **Camera Priority:** Bind isometric camera updates to `Enum.RenderPriority.Camera.Value + 1` so Roblox's default `CameraModule` never overrides the 45° lock.
* **Single-Responsibility Input Flow:** `MovementInput` acquires keyboard/pointer/HUD-bridge intents, `ClickMoveInput` translates screen points to world coordinates, `TargetingResolver` owns chase/attack state, and `ClickMoveTargeter` renders visuals.

## Structure
* **`IsometricMovement.client.luau` -> `Movement/`:**
  * `IsometricCamera.luau`: Fixed-angle 45° isometric camera follow with smooth velocity lead, consuming `MovementConfig.CameraDefaultFOV`.
  * `MovementRulesMapper.luau`: Layer 1 `MovementConfig` (PascalCase) -> Layer 2 `MovementController.StepConfig` (camelCase) adapter.
  * `MovementInput.luau`: Sole input-acquisition module. Reads `WASD`/Arrow axis, Spacebar dodge (plus HUD Dodge bridge requests), RMB `CAST_Q`, and LMB/Touch pointer taps, emitting structured intent tables only (no raycasts or scene reads).
  * `DodgeRequestBridge.luau`: Stateless ModuleScript bridge that lets the HUD `DODGE` button request the movement input pipeline without duplicating dodge charges/timers; `MovementInput` subscribes and emits the same `DODGE` intent as Spacebar.
  * `ClickMoveInput.luau`: Screen-point -> world-coordinate raycast translation with cached `RaycastParams` (pure input-to-geometry math).
  * `TargetingResolver.luau`: Thin Roblox adapter over Core `TargetingResolver`—reads world enemy hits, applies movement commands, and forwards `TARGET_SELECT` / `PRIMARY_ATTACK` intents.
  * `ClickMoveTargeter.luau`: Visual-only feedback—cyan circular destination ring and distinct cyan diamond chase frame using `UiConfig.SelectionRingRGB` (shape paired with color).
* **`CombatHud.client.luau` -> `Hud/`:**
  * `Widgets/`: `HeroFrame`, `TargetBar`, `ResourceBar`, and `ThumbArc`. Bound arc buttons: `PRIMARY` (`ATK [LMB]`), `SURGE` (`SURGE [RMB]`), `DODGE` (`DODGE [SPC]`), `RALLY` (`RALLY [F]`). Reserved `OATH_I–III` (`OATH 1–3 [Q/E/R]`) render visibly disabled (`LOCKED` text tag) with no handlers and no enabled dead controls.
  * `Targeting/TargetSelector.luau`: Cyan diamond-frame 3D selection indicator using `UiConfig.SelectionRingRGB` and server target sync.
  * `Effects/FloatingText.luau`: World-space damage, Surge, and Rally healing popups.

## Reserved Feature Folders (README placeholders, ROADMAP Slice 5.5 / Phase 0.1)
* **`Panels/`:** Quest, character, and inventory panel composition roots (mobile + PC touch parity required).
* **`Animation/`:** Rig animation controllers.
* **`Audio/`:** Cue player and audio settings consuming `Shared/Data/AudioConfig.luau`; every cue paired with a visual cue.
