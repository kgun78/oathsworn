# Layer 1: Pure Configuration Data (`Shared/Data/`)
**Intent:** Centralizes all game balance numbers, layout dimensions, color palettes, and world constants as pure primitive Luau tables (zero Roblox types or globals).
**Current Files:**
- `MovementConfig.luau` — Global walk speed, ground/enemy stop thresholds (`StopThreshold`, `DefaultStopThreshold`, `EnemyStopRangeRatio`), 2-charge dodge, 45° isometric camera settings, default camera FOV, hero turn lerp sharpness, and camera focus height offset (`CameraFocusHeightOffset`).
- `UiConfig.luau` — Minimalist HUD layout coordinates (including reserved thumb-arc button flags), accessibility scale bounds, default palette (including target-bar + floating combat text colors), shared selection-ring color, floating combat text layout, and Minotaur rig/telegraph colors. Layout-only: button labels/keys and player-facing tags are composed from `Glossary.luau` at the widget layer.
- `CombatConfig.luau` — Vitality, Fervor, Rally healing, 3-hit primary combo, Static Surge tuning, Waystone recovery rate, and shared remote instance names.
- `EnemyConfig.luau` — Enemy stats, aggro/leash ranges, and ground slam telegraph tuning.
- `ArenaConfig.luau` — Courtyard dimensions, Waystone coordinates, golden-hour lighting, TestArena material/brazier/Waystone-label palette, and atmosphere/bloom/color-correction tuning.
- `Glossary.luau` — `--!strict` pure-primitive single source of truth for player-facing terms: world/economy nouns (Vitality, Fervor, Rally, Sanctuary, Waystone, etc.), ability/action labels (Surge, Dodge, primary `ATK`, Oath prefix), telegraph/reserved tags (`SLAM`, `LOCKED`), floating-text fragments (`Charge`, `Hit`), and PC key hints shown on mobile buttons.
**Future Expansion (`Eras/`):** Era-specific configs (`HubConfig`, `DungeonConfig`, `QuestConfig`, `EnemyConfig`, `ArenaConfig`) move into `Data/Eras/<Era>/` as new eras (`Roman/`, `Norse/`) are added.
