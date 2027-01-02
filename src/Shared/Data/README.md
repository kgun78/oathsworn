# Layer 1: Pure Configuration Data (`Shared/Data/`)
**Intent:** Centralizes all game balance numbers, layout dimensions, color palettes, and world constants as pure primitive Luau tables (zero Roblox types or globals).
**Current Files:**
- `StatConfig.luau` — Canonical stat keys (`MaxVitality`, `MaxFervor`, `AttackPower`, `AbilityPower`, `Armor`, `MoveSpeed`, `CooldownHaste`, `CritChance`) matching `docs/GAME_OVERVIEW.md`; typed contract stub only until stat formulas land.
- `AudioConfig.luau` — Audio cue key registry (telegraphs, abilities, UI); cues are always paired with visual cues, never color-alone signals.
- `MovementConfig.luau` — Global walk speed, ground/enemy stop thresholds (`StopThreshold`, `DefaultStopThreshold`, `EnemyStopRangeRatio`), dodge charges, speed and protection time, 45° isometric camera settings, default camera FOV, hero turn lerp sharpness, and camera focus height offset (`CameraFocusHeightOffset`).
- `Ui/` — `UiTheme` (colors, fonts, icons), `HudLayoutConfig`, `ThumbArcConfig`, `FloatingTextConfig`, `WorldIndicatorConfig`, `KeyBindingPanelConfig`.
- `Telegraphs/` — one file per telegraph (shape, size, warning time, colors, icon): `CircleSlamTelegraph` and `LineStrikeTelegraph`.
- `DungeonConfig.luau` — active era and dungeon.
- `Rooms/` — one text map per room; `RoomShapeConfig.luau` holds the shapes and sizes (see `docs/ROOM_GUIDE.md`).
- `KeyBindingConfig.luau` — rebindable keyboard actions, starting keys and reserved keys.
- `DungeonLayoutConfig.luau` — room order, shapes by party size and search limits.
- `RoomBuildConfig.luau` — square size, wall heights and placeholder room colors.
- `DevMenuConfig.luau` — the Studio-only test menu: on/off, text and layout.
- `CombatConfig.luau` — Vitality, Fervor, Rally healing, 3-hit primary combo, Static Surge tuning, Waystone recovery rate, and shared remote instance names.
- `ArenaConfig.luau` — Courtyard dimensions, Waystone coordinates, golden-hour lighting, TestArena material/brazier/Waystone-label palette, and atmosphere/bloom/color-correction tuning.
- `PersistenceConfig.luau` — DataStore retry/backoff tuning (`MaxAttempts`, `BaseDelaySec`, `MaxDelaySec`) and logger warn-throttle window (`WarnCooldownSec`) consumed by `Server/Persistence/SafeStore` and `Server/Shared/Logger`.
- `Glossary.luau` — `--!strict` pure-primitive single source of truth for player-facing terms: world/economy nouns (Vitality, Fervor, Rally, Sanctuary, Waystone, etc.), ability/action labels (Surge, Dodge, primary `ATK`, Oath prefix), telegraph/reserved tags (`SLAM`, `LOCKED`), floating-text fragments (`Charge`, `Hit`), and PC key hints shown on mobile buttons.
**Reserved Pack Folders (README placeholders, ROADMAP Slice 5.5):** `Oaths/` (oath/faction definition packs), `Items/` (item definition packs), `Quests/` (quest definition packs), `Achievements/` (achievement definition packs), `Events/` (world-event config packs).

**Era content (`Eras/`):** enemy names, enemies and dungeons per era; see `Eras/README.md`.
