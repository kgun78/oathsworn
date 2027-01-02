# Layer 3: `src/Server/`

Authoritative server composition roots and domain adapters bridging Roblox Services to `Shared/Core/`.

## Rules
* **Intent-Only Networking:** Clients send action intents (`TARGET_SELECT`, `TARGET_CLEAR`, `PRIMARY_ATTACK`, `CAST_Q`, `RALLY`) and never damage numbers or cooldown overrides; the server validates range, cooldowns, and resources via `Shared/Core/` before mutating state.
* **Explicit Rule Mapping:** Translate `PascalCase` `Shared/Data/` configs into `camelCase` `Shared/Core/` contracts via dedicated mapper modules (`CombatRulesMapper`, `DungeonRulesMapper`).
* **RemoteRegistry Split (Server Creates / Client Consumes):** `Combat/RemoteRegistry.luau` is the only code that creates the `Remotes` folder plus the `CombatIntent` (client → server) and `CombatFeedback` (server → client) `RemoteEvent` instances. Every instance name is read from `Shared/Data/CombatConfig.luau` (`RemotesFolderName`, `CombatIntentName`, `CombatFeedbackName`), and `Client/CombatHud.client.luau` waits for the same config-sourced names, so renaming a remote in one config place keeps both sides in sync.
* **Rate-Limited Diagnostics:** Untrusted remote rejections in `IntentRouter` are logged through `Shared/Logger.warnThrottled` (tagged `[Oathsworn][IntentRouter]`) with `userId`, `action`, and `reason` context, throttled per player over `PersistenceConfig.WarnCooldownSec` to prevent log flooding.

## Structure
* **`ArenaBuilder.server.luau` → `Worlds/Dev/TestArena/`:**
  * `ArenaAccessService.luau`: Builds the arena in a published game for the owner when `ArenaConfig.LoadForOwnerWhenPublished` is on. In Studio the test menu builds it instead (set `DevMenuConfig.Enabled` to false for the old behaviour).
  * `CourtyardScene.luau`: Builds or removes the whole courtyard.
  * `CourtyardGeometry.luau`: Builds the Greek marble plaza floor, balustrades and bronze inlays.
  * `CourtyardPerimeter.luau` / `CourtyardPalette.luau`: Perimeter columns and braziers; colors from `ArenaConfig`.
  * `WaystoneBuilder.luau`: Builds the bobbing Sanctuary Waystone checkpoint from `ArenaConfig` coordinates and palette entries; disconnects its animation on zone destroy.
  * `PartFactory.luau`: Shared anchored-`Part` constructor (smoothing, collision, and shape defaults) consumed by both TestArena builders.
  * `TempleLighting.luau`: Applies golden-hour `Lighting`, `Atmosphere`, `BloomEffect`, and `ColorCorrectionEffect` values sourced from `ArenaConfig`.
* **`CombatServer.server.luau` → `Combat/`:**
  * `CombatRulesMapper.luau`: Maps `CombatConfig` into `Core` rule structs.
  * `EncounterService.luau`: Orchestrator that wires player sessions, enemy registration, the heartbeat, snapshot broadcasts and intent dispatch.
  * `EnemyStepService.luau`: One heartbeat of enemy behaviour and the hits their attacks land.
  * `EncounterStateAdapter.luau`: Thin Roblox `Player`-keyed adapter over Core `EncounterState`.
  * `SnapshotBuilder.luau`: Builds authoritative HUD/combat feedback payloads from encounter state without firing remotes.
  * `WaystoneService.luau`: Applies Sanctuary Waystone recovery ticks using `CombatConfig.WaystoneHealPerSecond` and `ArenaConfig` aura bounds.
  * `IntentRouter.luau`: Validates client intents and routes them; handles targeting and dodge, and logs rejected payloads at a rate-limited cadence.
  * `ActionService.luau`: Carries out attacks, Surge and Rally and applies the results.
  * `RemoteRegistry.luau`: Creates the shared `Remotes` folder and combat `RemoteEvent`s using `CombatConfig` names.
* **`CombatServer.server.luau` → `Enemies/`:**
  * `ContentLoader.luau`: Loads and validates enemy, telegraph and dungeon files.
  * `DungeonRulesMapper.luau`: Maps content data into `Core` rules.
  * `EnemySpawner.luau`: Composes the active dungeon from a logged seed and registers its enemies.
  * `EnemyView.luau`: Builds and animates any enemy from its definition.
  * `TelegraphViews/`: Ground markers with icon and text labels (`CircleTelegraphView`, `LineTelegraphView`, sharing `TelegraphMarkerView`).

* **Studio test menu (`Dev/`, started by `CombatServer`):**
  * `DevMenuService.luau`: Creates the menu remote in Studio only and validates requests.
  * `TestSceneService.luau`: Swaps between the courtyard and a room, clearing enemies.
  * `HeroPlacer.luau`: Moves heroes to the scene's start.
* **`Worlds/Rooms/`:** `RoomLoader.luau` (reads and checks a room file), `DungeonLoader.luau` (chains every room from a seed) `RoomView.luau` (builds parts for a room or dungeon) and `LayoutRulesMapper.luau` (room shape and layout tables into `Core/` rules).

## Reserved Feature Folders (README placeholders, ROADMAP Slice 5.5 / Phase 0.1)
* **`Persistence/`:**
  * `SafeStore.luau`: DataStore wrapper adding `pcall` retry with exponential backoff (tuning from `Shared/Data/PersistenceConfig.luau`) and deterministic sleep injection for tests; never writes on every hit.
* **`Shared/`:**
  * `Logger.luau`: Tagged, throttled diagnostics helper (`warnThrottled`, `setVerbose`, `runGuarded`) so per-frame loops and untrusted-client floods can't spam output.
* **`Economy/`:** Currency and loot authority.
* **`Quests/`:** Server-side quest progression authority (state machine per `Shared/Core/Models/QuestController` contract).
* **`Social/`:** Party, friend, and guild services.
* **`Worlds/Hubs/`:** Shared hub worlds.
* **`Worlds/Greek/`:** Greek mythos world pack content.
