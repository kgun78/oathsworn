# Quest Content Packs (`Shared/Data/Quests/`)

**Intent:** Reserves the namespace for quest/bounty definition rows (future Slice 23).
**Planned Schema:** Pure primitive rows: quest id, era scope (foldered under `Eras/`), objectives (types + thresholds), reward table, display strings via `Glossary.luau`.
**Design Rule:** Quest rows are data only; state machines live in `Shared/Core/Models/QuestController`. Era-scoped so the engine runs any era without special-case code.