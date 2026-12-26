# Layer 1: Pure Configuration Data (`Shared/Data/`)
**Intent:** Centralizes all game balance numbers, layout dimensions, color palettes, and world constants as pure primitive Luau tables.
**Current Files:**
- `MovementConfig.luau` — Global walk speed, 2-charge dodge, and 45° isometric camera settings.
- `UiConfig.luau` — Minimalist HUD layout coordinates, accessibility scale bounds, and default palette.
- `CombatConfig.luau` — Vitality, Fervor, Rally healing, 3-hit primary combo, and Static Surge tuning.
- `EnemyConfig.luau` — Enemy stats, aggro/leash ranges, and ground slam telegraph tuning.
- `ArenaConfig.luau` — Courtyard dimensions, Waystone coordinates, and golden-hour lighting constants.
**Future Expansion (`Eras/`):** Era-specific configs (`HubConfig`, `DungeonConfig`, `QuestConfig`, `EnemyConfig`, `ArenaConfig`) move into `Data/Eras/<Era>/` as new eras (`Roman/`, `Norse/`) are added.
