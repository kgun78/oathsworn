--!strict
-- Layer 3 (Server Combat State Adapter - Single Responsibility):
-- Adapts the pure Layer 2 `Core/EncounterState` store to Roblox `Player` keys and injects
-- the concrete Core controller and behavior dependencies. Keeps the Server combat package
-- on a stable typed API while all deterministic table logic is verified offline in Lune.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)
local EncounterStateCore = require(Shared.Core.EncounterState)
local SlamBehavior = require(Shared.Core.Behaviors.SlamBehavior)

-- Default attunement multiplier when no patron bonus has been persisted for a player.
local DEFAULT_ATTUNEMENT_MULTIPLIER = 1.0

export type EnemyEntry = EncounterStateCore.EnemyEntry
export type EncounterState = EncounterStateCore.EncounterState

local EncounterState = {}

-- Creates an empty encounter state container; constructors never touch engine services.
function EncounterState.new(): EncounterState
	return EncounterStateCore.new()
end

-- Registers a fresh player combat session from mapped camelCase combat rules.
function EncounterState.addPlayer(
	state: EncounterState,
	player: Player,
	combatRules: CombatController.CombatRules
): CombatController.CombatState
	local playerState = CombatController.new(combatRules, DEFAULT_ATTUNEMENT_MULTIPLIER)
	EncounterStateCore.addPlayer(state, player, playerState)
	return playerState
end

-- Resets a player's pools on character spawn, reusing an existing state table when present.
function EncounterState.resetPlayerOnSpawn(
	state: EncounterState,
	player: Player,
	combatRules: CombatController.CombatRules
): CombatController.CombatState
	local playerState = EncounterStateCore.resetPlayerOnSpawn(
		state,
		player,
		combatRules,
		-- Factory keeps Core decoupled from CombatController while preserving attunement defaults.
		function(rules: CombatController.CombatRules)
			return CombatController.new(rules, DEFAULT_ATTUNEMENT_MULTIPLIER)
		end
	)
	return playerState :: CombatController.CombatState
end

-- Clears all per-player session data on disconnect so stale references cannot linger.
function EncounterState.removePlayer(state: EncounterState, player: Player)
	EncounterStateCore.removePlayer(state, player)
end

-- Registers a new enemy instance; missing behaviors fall back to the shared SlamBehavior.
function EncounterState.registerEnemy(
	state: EncounterState,
	id: string,
	name: string,
	rules: EnemyController.EnemyRules,
	rig: any,
	behavior: EnemyController.AttackBehavior?
): EnemyEntry
	local enemyState = EnemyController.new(rules)
	return EncounterStateCore.registerEnemy(state, id, name, rules, rig, enemyState, behavior or SlamBehavior)
end

-- Selects a living enemy target for `player`; returns false for unknown or defeated enemies.
function EncounterState.selectTarget(state: EncounterState, player: Player, enemyId: string): boolean
	return EncounterStateCore.selectTarget(state, player, enemyId)
end

-- Clears the player's active enemy target.
function EncounterState.clearTarget(state: EncounterState, player: Player)
	EncounterStateCore.clearTarget(state, player)
end

-- Resolves a player's active living enemy target, clearing selection if defeated.
function EncounterState.getActiveTarget(state: EncounterState, player: Player): EnemyEntry?
	return EncounterStateCore.getActiveTarget(state, player)
end

-- Finds the closest living enemy to `pos` for Attack-to-Target auto-locking.
function EncounterState.findNearestLivingEnemy(state: EncounterState, pos: EnemyController.Vec2): EnemyEntry?
	return EncounterStateCore.findNearestLivingEnemy(state, pos)
end

return EncounterState
