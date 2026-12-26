# Era Content Packs (`Shared/Data/Eras/`)
**Intent:** Groups era-specific configuration data by historical/mythological setting (`Greek/`, `Roman/`, `Norse/`).
**Design Rule:** Every era folder follows the same data schema (`HubConfig`, `DungeonConfig`, `QuestConfig`, `EnemyConfig`) so shared engines in `Shared/Core/` and `Server/` run any era without special-case code.
