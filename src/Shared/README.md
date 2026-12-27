# Layer 1 & 2: `src/Shared/`

Shared pure-Luau configuration (`Data/`) and deterministic simulation (`Core/`) packages consumed by
both Layer 3 roots (`src/Server/` and `src/Client/`).

## Rules
* **Layer 1 (`Data/`) — Zero Roblox Types or Globals:** Do not reference `Vector3`, `CFrame`, `Color3`,
  `Instance`, `game`, or `workspace`.
* **Primitive Values Only:** Store numbers, strings, booleans, and plain nested tables.
* **Layer 2 (`Core/`) — Engine-Free & Deterministic:** Every module starts with `--!strict`, stays
  free of Roblox globals, steps explicitly via `dt`/seeded RNG, and returns structured result tables
  without printing. See `Core/README.md` for the module inventory and test rules.
* **Player-Facing Terms:** Read every player-facing noun, action label, and key hint from
  `Data/Glossary.luau` so Layer 3 UI/world labels stay traceable to one source of truth.

## Modules
* **`Data/ArenaConfig.luau`:** Courtyard dimensions, Waystone placement, golden-hour lighting, world
  palette, and atmosphere/post-processing tuning.
* **`Data/CombatConfig.luau`:** Vitality, Fervor, Rally healing, 3-hit primary combo, Static Surge
  tuning, Waystone recovery rate, and shared remote instance names.
* **`Data/EnemyConfig.luau`:** Enemy stats, leash/aggro radii, and slam telegraph windup/radius tuning.
* **`Data/Glossary.luau`:** `--!strict` canonical player-facing terminology (nouns, ability labels,
  telegraph/reserved tags, floating-text fragments, and PC key hints).
* **`Data/MovementConfig.luau`:** Walk/dodge tuning, stop thresholds, 45° isometric camera settings,
  and camera focus height offset.
* **`Data/UiConfig.luau`:** Accessible color palette, HUD scale bounds, and 7-button Thumb Arc layout
  definitions (including reserved Oath slots; labels/keys are composed from `Glossary` in `ThumbArc`).
* **`Data/Eras/`:** Era content pack placeholders (`Greek/`).
* **`Core/`:** Deterministic gameplay simulation modules and pluggable enemy behaviors (see `Core/README.md`).
