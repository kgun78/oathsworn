# Layer 3: `src/Client/`

Client-side isometric camera, input handling, and accessible HUD widgets.

## Rules
* **Multi-Cue Accessibility:** Never convey boss telegraphs or status alerts by color alone—always pair shapes, icons, and text labels with palette colors from `UiConfig.luau`.
* **Camera Priority:** Bind isometric camera updates to `Enum.RenderPriority.Camera.Value + 1` so Roblox's default `CameraModule` never overrides the 45° lock.

## Structure
* **`IsometricMovement.client.luau` -> `Movement/`:**
  * `IsometricCamera.luau`: Fixed-angle 45° isometric camera follow with smooth velocity lead.
  * `ClickMoveInput.luau`: Keyboard (`WASD`, `Space` dodge) and pointer (`LMB`, `RMB` Surge) input router.
  * `ClickMoveTargeter.luau`: World raycasting, cyan destination ring, and enemy chase/auto-attack triggers.
* **`CombatHud.client.luau` -> `Hud/`:**
  * `Widgets/`: `HeroFrame`, `TargetBar`, `ResourceBar`, and `ThumbArc` (`STRIKE [LMB]`, `SURGE [RMB]`, `RALLY [F]`, `OATH 1–3 [Q/E/R]`).
  * `Targeting/TargetSelector.luau`: 3D ground selection ring and server target sync.
  * `Effects/FloatingText.luau`: World-space damage, Surge, and Rally healing popups.
