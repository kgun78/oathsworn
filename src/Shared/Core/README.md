# Layer 2: `src/Shared/Core/`

Deterministic, engine-agnostic gameplay simulation running on a 2D `(x, z)` planar coordinate system.

## Rules
* **Strict Typing & Isolation:** Every file begins with `--!strict` and contains **zero** Roblox globals (`game`, `workspace`, `Instance`, `Vector3`, `CFrame`, `task`). Enforced by `selene --config selene_core.toml`.
* **Event-Driven Output:** Return structured domain result tables rather than spawning VFX, UI, or audio directly.
* **Mandatory Unit Tests:** Every module here with logic (types-only files are exempt) must have a matching `<ModuleName>.spec.luau` file, including `Behaviors/TelegraphedStrikeBehavior.luau` -> `tests/TelegraphedStrikeBehavior.spec.luau`. `tests/run_all.luau` auto-discovers all `*.spec.luau` files alphabetically (no manual registration).

## Modules
* **`CombatController.luau`:** Player combat entry point: setup and cooldown timers.
* **`CombatAttacks.luau`:** 3-hit primary combo and Fervor-spending Surge.
* **`CombatRally.luau`:** Charge-based Rally healing and its damage recharge.
* **`CombatResults.luau` / `CombatTypes.luau`:** Blocked-action results and the shared combat contracts.
* **`EnemyController.luau`:** Enemy entry point: lifecycle, aggro, chase, leash and respawn.
* **`EnemyAttacks.luau` / `EnemyTypes.luau`:** Ordered attack windup and impact, and the enemy contracts.
* **`CombatIntents.luau`:** The command names shared by client, server and Core.
* **`PlanarMath.luau`:** Ground-plane distance and direction shared by Core modules, loaded with `require("./PlanarMath")`.
* **`HudBubbleController.luau` / `BubbleFillShapes.luau`:** Thumb arc fill levels, smoothing, spend threshold and fill gradient stops.
* **`HoldPressController.luau`:** Press-and-hold timer behind the ATK bubble's hold-to-Surge.
* **`HudPlacementShapes.luau`:** Keeps the bottom hero frame clear of the thumb arc at any screen width.
* **`EnemyRegistry.luau`:** Validates enemy and telegraph definitions.
* **`EncounterComposer.luau`:** Turns dungeon rules and a seed into enemy placements.
* **`TelegraphShapes.luau`:** Circle and line placement and hit tests.
* **`MovementController.luau`:** Movement entry point: per-frame step and camera lead.
* **`MovementAutoWalk.luau` / `MovementDodge.luau`:** Click-to-move and enemy chase; the dodge movement and its charges.
* **`MovementTypes.luau`:** Movement contracts.
* **`TargetingResolver.luau`:** Pure click/chase/arrive targeting state machine emitting structured resolution, movement, and intent commands; adapted by `Client/Movement/TargetingAdapter.luau`.
* **Rooms:** `RoomMapParser` reads a text map; `RoomMapRules` is the one entry point that checks it, using `RoomShapeRules` (size and outline), `RoomEdgeRules` (walls and doorways) and `RoomPathRules` (reachability); `RoomGeometryShapes` places squares in the world.
* **Walking:** `RoomWalkRules` is the walkable grid (open, slow, clear lines), `RoomSearchRules` finds squares round walls, and `RoomRouteRules` smooths them into a path and follows it.
* **Dungeon layout:** `DungeonLayoutComposer` chains rooms from a seed, using `RoomTurnShapes` (quarter turns and mirror images) and `DungeonJoinRules` (doorways meeting, no overlap); `DungeonMapShapes` joins the result into one map.
* **`MinQueue.luau`:** Lowest-score-first queue behind the path search.
* **`SeededRandom.luau`:** Repeatable rolls and shuffles for layouts and enemy placement.
* **`CombatDodge.luau`:** The server's dodge charges and protection window; `CombatController` re-exports it.
* **`KeyBindingController.luau`:** Which key does what; taking a used key swaps.
* **`KeyRepeatController.luau`:** Paces a held key's repeats.
* **`EncounterState.luau`:** Pure encounter-session store (player states, targets, enemy entries, last phases) with fallback defaults; adapted by `Server/Combat/EncounterStateAdapter.luau`.
* **`Behaviors/TelegraphedStrikeBehavior.luau`:** Telegraph, windup and impact for any shape.

## Models (`Models/`) — Typed Contract Stubs (ROADMAP Slice 5.5 / Phase 0.1)
Contract-only modules: exported Luau `type` interfaces with factory stubs returning `{ ok = false, code = "NOT_IMPLEMENTED" }`. Specs land with the first slice implementing real logic.
* **`ResultContract.luau`:** Canonical result envelope `ActionResult<T = any> = { ok, code?, data? }` imported by every other model.
* **`PlayerProfileModel.luau`:** Persisted player profile shape (schema version + safe default fallbacks).
* **`CharacterStatsModel.luau`:** Derived stat contract keyed by `Data/StatConfig` canonical stat keys.
* **`InventoryModel.luau`:** Inventory slot/item contract.
* **`QuestController.luau`:** Quest progression contract (server authority owns the state machine).
* **`AchievementController.luau`:** Achievement unlock/progress contract.
