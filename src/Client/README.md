# Layer 3: `src/Client/`

Client-side isometric camera, input handling, and accessible HUD widgets.

## Rules
* **Multi-Cue Accessibility:** Never convey boss telegraphs or status alerts by color alone—always pair shapes, icons, and text labels with colors from `Data/Ui/UiTheme.luau`.
* **Camera Priority:** Bind isometric camera updates to `Enum.RenderPriority.Camera.Value + 1` so Roblox's default `CameraModule` never overrides the 45° lock.
* **Single-Responsibility Input Flow:** `MovementInput` acquires keyboard/pointer/HUD-bridge intents, `ClickMoveInput` translates screen points to world coordinates, `TargetingAdapter` owns chase/attack state, and `MovementIndicatorAdapter` shows it.

## Structure
* **`IsometricMovement.client.luau` -> `Movement/`:**
  * `Input/`: `KeyBindingStore.luau` (this player's bindings), `KeyBindingPanel.luau` (the Keys panel) and `KeyRowComponent.luau`.
  * `Hud/KeyRepeatAdapter.luau`: Repeats an action while its key is held (attack).
  * `HeroMovementAdapter.luau`: Runs the movement simulation for the local character each frame.
  * `MovementIntentAdapter.luau`: Routes dodge, Surge and click or tap intents to movement, targeting and the server.
  * `IsometricCamera.luau`: Fixed-angle 45° isometric camera follow with smooth velocity lead, consuming `MovementConfig.CameraDefaultFOV`.
  * `MovementRulesMapper.luau`: Layer 1 `MovementConfig` (PascalCase) -> Layer 2 `MovementController.StepConfig` (camelCase) adapter.
  * `MovementInput.luau`: Sole input-acquisition module. Reads `WASD`/Arrow axis, Spacebar dodge (plus HUD Dodge bridge requests), RMB `CAST_Q`, and LMB/Touch pointer taps, emitting structured intent tables only (no raycasts or scene reads).
  * `DodgeRequestBridge.luau`: Stateless ModuleScript bridge that lets the HUD `DODGE` button request the movement input pipeline without duplicating dodge charges/timers; `MovementInput` subscribes and emits the same `DODGE` intent as Spacebar.
  * `DodgeStatusBridge.luau`: Shares dodge charges and recharge progress with the HUD for drawing only.
  * `RoomWalkAdapter.luau`: In a drawn room, gives movement its paths (`StepConfig.steer`) and slow-ground speed.
  * `ClickMoveInput.luau`: Screen-point -> world-coordinate raycast translation with cached `RaycastParams` (pure input-to-geometry math).
  * `TargetingAdapter.luau`: Thin Roblox adapter over Core `TargetingResolver`—reads world enemy hits, applies movement commands, and forwards `TARGET_SELECT` / `PRIMARY_ATTACK` intents.
  * `MovementIndicatorAdapter.luau`: Shows move destinations and chased enemies using the `WorldIndicators/` views.
* **`CombatHud.client.luau` -> `Hud/`:**
  * `Components/`: reusable building blocks (`BarComponent`, `PlateComponent`, `LabelComponent`, `CircleButtonComponent`, `ArcButtonComponent`).
  * `UiStyle.luau`: Turns theme data into colors, strokes and rounded corners.
  * `Widgets/`: `HeroFrameWidget`, `TargetBarWidget`, `ThumbArcWidget`, and `AttackBubbleWidget` (ATK's tap, hold, hint and ready outline). The hero frame sits bottom-center and `HudPlacementMapper.luau` feeds the Core rule that keeps it clear of the arc. Fervor fills the ATK bubble, whose outline turns blue and thicker when a spender is affordable; Rally and Dodge fill by charges. Tapping ATK attacks at once and holding it casts Surge (`HoldPressAdapter.luau` feeds the Core `HoldPressController`; `Effects/HoldHintView.luau` shows "HOLD SURGE" when affordable); R or right-click also casts Surge on PC. Bound arc buttons: `PRIMARY` (the attack key or LMB), `DODGE`, `RALLY` (each shows the player's bound key). Reserved `OATH_I–III` (`OATH 1–3 [Q/E/V]`) render visibly disabled (`LOCKED` text tag) with no handlers and no enabled dead controls.
  * `Targeting/TargetSelector.luau`: Cyan diamond-frame 3D selection indicator with server target sync.
  * `Effects/FloatingTextView.luau`: World-space popups; `Effects/CombatPopupAdapter.luau` turns server snapshots into them.
  * `Effects/BubbleFillView.luau`: Circular bottom-to-top fill; `HudBubbleRulesMapper.luau` feeds its Core rules.
* **`WorldIndicators/`:** `SelectionDiamondView`, `MoveMarkerView`, and their shared `IndicatorPartView`.

* **`TestMenu.client.luau` -> `DevMenu/`:** Studio-only test menu (`TestMenuPanel`, `MenuRowComponent`, `DropdownComponent`); plain buttons for mouse and touch.

## Reserved Feature Folders (README placeholders, ROADMAP Slice 5.5 / Phase 0.1)
* **`Panels/`:** Quest, character, and inventory panel composition roots (mobile + PC touch parity required).
* **`Animation/`:** Rig animation controllers.
* **`Audio/`:** Cue player and audio settings consuming `Shared/Data/AudioConfig.luau`; every cue paired with a visual cue.
