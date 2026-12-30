# Item Content Packs (`Shared/Data/Items/`)

**Intent:** Reserves the namespace for item definition rows (future slices).
**Planned Schema:** Pure primitive rows: item id, rarity, stat modifiers keyed by `StatConfig.StatKey`, display name sourced from `Glossary.luau`.
**Design Rule:** Items reference canonical stat keys only — never duplicate tuning numbers. Equipment slot definitions live alongside as plain tables.