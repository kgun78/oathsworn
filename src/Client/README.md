# Layer 3: `src/Client/`

Client-side isometric camera, input handling, and accessible HUD widgets.

## Rules
* **Multi-Cue Accessibility:** Never convey boss telegraphs or status alerts by color alone—always pair shapes, icons, and text labels with palette colors from `UiConfig.luau`.
* **Camera Priority:** Bind isometric camera updates to `Enum.RenderPriority.Camera.Value + 1` so Roblox's default `CameraModule` never overrides the 45° lock.
* **Single-Responsibility Input Flow:** `MovementInput` acquires keyboard/pointer intents, `ClickMoveInput` translates screen points to world coordinates, `TargetingResolver` owns chase/attack state, and `ClickMoveTargeter` renders visuals.

## Structure
* **`IsometricMovement.client.luau` -> `Movement/`:**
  * `IsometricCamera.luau`: Fixed-angle 45° isometric camera follow with smooth velocity lead, consuming `MovementConfig.CameraDefaultFOV`.
  * `MovementRulesMapper.luau`: Layer 1 `MovementConfig` (PascalCase) -> Layer 2 `MovementController.StepConfig` (camelCase) adapter.
  * `MovementInput.luau`: Sole input-acquisition module. Reads `WASD`/Arrow axis, Spacebar dodge, RMB `CAST_Q`, and LMB/Touch pointer taps, emitting structured intent tables only (no raycasts or scene reads).
  * `ClickMoveInput.luau`: Screen-point -> world-coordinate raycast translation with cached `RaycastParams` (pure input-to-geometry math).
  * `TargetingResolver.luau`: Mutable gameplay targeting state (`chasedEnemyId`, `pendingAttackOnArrive`) and deterministic chase/arrive/auto-attack state machine, emitting `TARGET_SELECT` / `PRIMARY_ATTACK` intents.
  * `ClickMoveTargeter.luau`: Visual-only feedback—cyan circular destination ring and distinct cyan diamond chase frame using `UiConfig.SelectionRingRGB` (shape paired with color).
* **`CombatHud.client.luau` -> `Hud/`:**
  * `Widgets/`: `HeroFrame`, `TargetBar`, `ResourceBar`, and `ThumbArc` (`STRIKE [LMB]`, `SURGE [RMB]`, `RALLY [F]`, `OATH 1–3 [Q/E/R]`).
  * `Targeting/TargetSelector.luau`: Cyan diamond-frame 3D selection indicator using `UiConfig.SelectionRingRGB` and server target sync.
  * `Effects/FloatingText.luau`: World-space damage, Surge, and Rally healing popups.
