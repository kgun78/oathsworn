# Era Content Packs (`Shared/Data/Eras/`)
**Intent:** One folder per mythological era. Every era follows the same layout so shared engines run it without special cases.

- `<Era>Strings.luau` — player-facing names for the era's content.
- `Enemies/` — one `<Name>Enemy.luau` per enemy: stats, attacks and look.
- `Dungeons/` — one `<Name>Dungeon.luau` per dungeon: rooms with fixed or random spawns.

Telegraphs are shared by all eras and live in `Data/Telegraphs/`.
