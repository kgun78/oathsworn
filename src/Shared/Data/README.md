# Layer 1: Pure Configuration Data (`Shared/Data/`)
**Intent:** Centralizes all game balance numbers, layout dimensions, color palettes, and world constants as pure primitive Luau tables (zero Roblox types or globals).
**Current Files:**
- `MovementConfig.luau` — Global walk speed, 2-charge dodge, 45° isometric camera settings, default camera FOV, and hero turn lerp sharpness.
- `UiConfig.luau` — Minimalist HUD layout coordinates (including reserved thumb-arc button flags), accessibility scale bounds, default palette (including target-bar + floating combat text colors), shared selection-ring color, floating combat text layout, and Minotaur rig/telegraph colors.
- `CombatConfig.luau` — Vitality, Fervor, Rally healing, 3-hit primary combo, Static Surge tuning, Waystone recovery rate, and shared remote instance names.
- `EnemyConfig.luau` — Enemy stats, aggro/leash ranges, and ground slam telegraph tuning.
- `ArenaConfig.luau` — Courtyard dimensions, Waystone coordinates, golden-hour lighting, TestArena material/brazier/Waystone-label palette, and atmosphere/bloom/color-correction tuning.
- `Glossary.luau` — Single source of truth for player-facing terms (Vitality, Fervor, Rally, Waystone, etc.).
**Future Expansion (`Eras/`):** Era-specific configs (`HubConfig`, `DungeonConfig`, `QuestConfig`, `EnemyConfig`, `ArenaConfig`) move into `Data/Eras/<Era>/` as new eras (`Roman/`, `Norse/`) are added.
