--!strict
-- Layer 3 (Server Combat State - Single Responsibility):
-- Owns the mutable encounter tables (player combat states, active targets, registered
-- enemies, and last-seen enemy phases) with explicit Luau types and safe fallbacks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)
local SlamBehavior = require(Shared.Core.Behaviors.SlamBehavior)
-- Default attunement multiplier when no patron bonus has been persisted for a player.
local DEFAULT_ATTUNEMENT_MULTIPLIER = 1.0
-- Fallback phase string if a legacy or partially persisted enemy state has no phase.
local FALLBACK_ENEMY_PHASE = "IDLE"
export type EnemyEntry = {
	id: string,
	name: string,
	state: EnemyController.EnemyState,
	rules: EnemyController.EnemyRules,
	behavior: EnemyController.AttackBehavior,
	rig: any,
}
export type EncounterState = {
	playerStates: { [Player]: CombatController.CombatState },
	playerTargets: { [Player]: string? },
	enemies: { [string]: EnemyEntry },
	lastPhases: { [string]: string },
}
local EncounterState = {}
-- Creates an empty encounter state container; constructors never touch engine services.
function EncounterState.new(): EncounterState
	return { playerStates = {}, playerTargets = {}, enemies = {}, lastPhases = {} }
end
-- Registers a fresh player combat session from mapped camelCase combat rules.
function EncounterState.addPlayer(
	state: EncounterState,
	player: Player,
	combatRules: CombatController.CombatRules
): CombatController.CombatState
	local playerState = CombatController.new(combatRules, DEFAULT_ATTUNEMENT_MULTIPLIER)
	state.playerStates[player] = playerState
	state.playerTargets[player] = nil
	return playerState
end
-- Resets a player's pools on character spawn, reusing an existing state table when present.
function EncounterState.resetPlayerOnSpawn(
	state: EncounterState,
	player: Player,
	combatRules: CombatController.CombatRules
): CombatController.CombatState
	local playerState = state.playerStates[player] or EncounterState.addPlayer(state, player, combatRules)
	-- Safe `or` fallbacks protect against future profile schemas that omit pool maxima.
	playerState.vitality = playerState.maxVitality or combatRules.maxVitality
	playerState.rallyCharges = playerState.maxRallyCharges or combatRules.maxRallyCharges
	playerState.rallyCooldownRemaining = 0
	state.playerTargets[player] = nil
	return playerState
end
-- Clears all per-player session data on disconnect so stale references cannot linger.
function EncounterState.removePlayer(state: EncounterState, player: Player)
	state.playerStates[player] = nil
	state.playerTargets[player] = nil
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
	local entry: EnemyEntry = {
		id = id,
		name = name,
		state = enemyState,
		rules = rules,
		behavior = behavior or SlamBehavior,
		rig = rig,
	}
	state.enemies[id] = entry
	state.lastPhases[id] = enemyState.phase or FALLBACK_ENEMY_PHASE
	return entry
end
-- Selects a living enemy target for `player`; returns false for unknown or defeated enemies.
function EncounterState.selectTarget(state: EncounterState, player: Player, enemyId: string): boolean
	local entry = state.enemies[enemyId]
	if entry and entry.state.phase ~= "DEFEATED" then
		state.playerTargets[player] = entry.id
		return true
	end
	return false
end
-- Clears the player's active enemy target.
function EncounterState.clearTarget(state: EncounterState, player: Player)
	state.playerTargets[player] = nil
end
-- Resolves a player's active living enemy target, clearing selection if defeated.
function EncounterState.getActiveTarget(state: EncounterState, player: Player): EnemyEntry?
	local targetId = state.playerTargets[player]
	if not targetId then
		return nil
	end
	local entry = state.enemies[targetId]
	if not entry or entry.state.phase == "DEFEATED" then
		state.playerTargets[player] = nil
		return nil
	end
	return entry
end
-- Finds the closest living enemy to `pos` for Attack-to-Target auto-locking.
function EncounterState.findNearestLivingEnemy(state: EncounterState, pos: EnemyController.Vec2): EnemyEntry?
	local best: EnemyEntry? = nil
	local bestDist = math.huge
	for _, entry in pairs(state.enemies) do
		if entry.state.phase ~= "DEFEATED" then
			local dist = EnemyController.distance2D(pos, entry.state.pos)
			if dist < bestDist then
				bestDist = dist
				best = entry
			end
		end
	end
	return best
end
return EncounterState
