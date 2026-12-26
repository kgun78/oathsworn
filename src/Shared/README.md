# Layer 1: `src/Shared/Data/`

Pure primitive Luau configuration tables mirroring JSON schemas.

## Rules
* **Zero Roblox Types or Globals:** Do not reference `Vector3`, `CFrame`, `Color3`, `Instance`, `game`, or `workspace`.
* **Primitive Values Only:** Store numbers, strings, booleans, RGB arrays (`{ r, g, b }`), and plain nested tables.

## Modules
* **`ArenaConfig.luau`:** Courtyard dimensions, Waystone coordinates, spawn points, and dummy/boss placements.
* **`CombatConfig.luau`:** Vitality, Primary 3-hit combo multipliers, Fervor generation/Surge costs, and Rally charge tuning.
* **`EnemyConfig.luau`:** Enemy stats, leash/aggro radii, and slam telegraph windup/radius parameters.
* **`MovementConfig.luau`:** Walk speed, click-stop threshold, 2-charge dodge tuning, and 45° isometric camera angles/distance.
* **`UiConfig.luau`:** Accessible color palette, HUD scale bounds, and 6-button Thumb Arc layout definitions.
