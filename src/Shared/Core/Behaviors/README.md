# Layer 2: Pure Game Rules & State Machines (`Shared/Core/`)
**Intent:** Deterministic, engine-agnostic simulation logic for player combat, talent resolution, movement, enemy AI, and quest progression.
**Current Modules:**
- `CombatController.luau` — 3-hit primary weapon combo, Fervor generation, Zeus Static Surge, and Rally charges.
- `EnemyController.luau` — Universal enemy lifecycle engine (idle, chase, leash, telegraph windup, cooldown, defeat/respawn).
- `MovementController.luau` — Planar 2D movement, smart click-to-move / enemy-chase, 2-charge dodge, and camera lead.
**Planned Modules:**
- `TalentResolver.luau` — Pure function applying 3-tree deity talent ranks to base `CombatRules` and slotted `Q`/`E`/`R` abilities.
- `QuestTracker.luau` — Pure Luau quest objective progress, kill-credit matching, and unlock state machine.
