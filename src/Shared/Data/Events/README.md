# World Event Content Packs (`Shared/Data/Events/`)

**Intent:** Reserves the namespace for world event schedule definition rows (future slices).
**Planned Schema:** Pure primitive rows: event id, cadence/schedule, era scope, affected stats/spawns, display strings via `Glossary.luau`.
**Design Rule:** Events are declarative data only; scheduling/timer logic is deterministic Layer 2 code driven by explicit `dt` (never unseeded `math.random`).