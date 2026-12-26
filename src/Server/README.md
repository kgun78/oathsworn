# Layer 3: `src/Server/`

Authoritative server composition roots and domain adapters bridging Roblox Services to `Shared/Core/`.

## Rules
* **Intent-Only Networking:** Clients send action intents (`PRIMARY_ATTACK`, `CAST_Q`, `RALLY`, `TARGET_SELECT`); the server validates range, cooldowns, and resources via `Shared/Core/` before mutating state.
* **Explicit Rule Mapping:** Translate `PascalCase` `Shared/Data/` configs into `camelCase` `Shared/Core/` contracts via dedicated mapper modules.

## Structure
* **`ArenaBuilder.server.luau` -> `Worlds/Dev/TestArena/`:** Builds the Greek courtyard geometry, Waystone checkpoint, training dummies, and Temple Minotaur spawn.
* **`CombatServer.server.luau` -> `Combat/`:**
  * `CombatRulesMapper.luau`: Maps `CombatConfig` and `EnemyConfig` into `Core` rule structs.
  * `IntentRouter.luau`: Validates and dispatches client `CombatIntent` remote calls.
  * `EnemyDirector.luau`: Steps enemy AI, drives 3D rig movement/telegraphs, and replicates `CombatFeedback`.
