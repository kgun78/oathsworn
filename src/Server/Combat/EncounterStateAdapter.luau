--!strict
-- Layer 3 (Server Combat State Adapter - Single Responsibility):
-- Adapts the pure Layer 2 `Core/EncounterState` store to Roblox `Player` keys and injects
-- the concrete Core controller dependencies. Keeps the Server combat package
-- on a stable typed API while all deterministic table logic is verified offline in Lune.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)
local EncounterStateCore = require(Shared.Core.EncounterState)

-- Default attunement multiplier when no patron bonus has been persisted for a player.
local DEFAULT_ATTUNEMENT_MULTIPLIER = 1.0

export type EnemyEntry = EncounterStateCore.EnemyEntry
export type EncounterState = EncounterStateCore.EncounterState

local EncounterStateAdapter = {}

-- Creates an empty encounter state container; constructors never touch engine services.
function EncounterStateAdapter.new(): EncounterState
	return EncounterStateCore.new()
end

-- Registers a fresh player combat session from mapped camelCase combat rules.
function EncounterStateAdapter.addPlayer(
	state: EncounterState,
	player: Player,
	combatRules: CombatController.CombatRules
): CombatController.CombatState
	local playerState = CombatController.new(combatRules, DEFAULT_ATTUNEMENT_MULTIPLIER)
	EncounterStateCore.addPlayer(state, player, playerState)
	return playerState
end

-- Resets a player's pools on character spawn, reusing an existing state table when present.
function EncounterStateAdapter.resetPlayerOnSpawn(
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
function EncounterStateAdapter.removePlayer(state: EncounterState, player: Player)
	EncounterStateCore.removePlayer(state, player)
end

-- Registers a new enemy instance.
function EncounterStateAdapter.registerEnemy(
	state: EncounterState,
	id: string,
	name: string,
	rules: EnemyController.EnemyRules,
	rig: any
): EnemyEntry
	local enemyState = EnemyController.new(rules)
	return EncounterStateCore.registerEnemy(state, id, name, rules, rig, enemyState)
end

-- Forgets every enemy and target; the caller destroys the models first.
function EncounterStateAdapter.clearEnemies(state: EncounterState)
	EncounterStateCore.clearEnemies(state)
end

-- Selects a living enemy target for `player`; returns false for unknown or defeated enemies.
function EncounterStateAdapter.selectTarget(state: EncounterState, player: Player, enemyId: string): boolean
	return EncounterStateCore.selectTarget(state, player, enemyId)
end

-- Clears the player's active enemy target.
function EncounterStateAdapter.clearTarget(state: EncounterState, player: Player)
	EncounterStateCore.clearTarget(state, player)
end

-- Resolves a player's active living enemy target, clearing selection if defeated.
function EncounterStateAdapter.getActiveTarget(state: EncounterState, player: Player): EnemyEntry?
	return EncounterStateCore.getActiveTarget(state, player)
end

-- Finds the closest living enemy to `pos` for Attack-to-Target auto-locking.
function EncounterStateAdapter.findNearestLivingEnemy(state: EncounterState, pos: EnemyController.Vec2): EnemyEntry?
	return EncounterStateCore.findNearestLivingEnemy(state, pos)
end

return EncounterStateAdapter
