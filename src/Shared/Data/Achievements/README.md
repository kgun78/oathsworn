# Achievement Content Packs (`Shared/Data/Achievements/`)

**Intent:** Reserves the namespace for achievement definition rows (future slices).
**Planned Schema:** Pure primitive rows: achievement id, trigger event, goal threshold, permanent micro-bonus (stat deltas keyed by `StatConfig.StatKey`), title reward string via `Glossary.luau`.
**Design Rule:** Achievement bonuses feed `CharacterStatsModel` as data-only deltas; progress state machines live in `Shared/Core/Models/AchievementController`.