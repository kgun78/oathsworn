--!strict
-- Layer 2 (Core): Pure deterministic encounter-state store.
-- Owns player combat-state tables, active target ids, registered enemy entries, and
-- last-seen enemy phases with safe fallback defaults. Contains zero Roblox globals or
-- engine types so `selene_core.toml` and Lune tests can validate it offline.
-- Layer 3 `src/Server/Combat/EncounterState.luau` adapts this store to Roblox `Player`
-- keys and injects the concrete Core controller/behavior dependencies.

export type Vec2 = {
	x: number,
	z: number,
}

-- Enemy entry stored inside the encounter; nested controller tables are intentionally
-- structural (`any`) so this pure store never imports engine-adjacent Layer 3 modules.
export type EnemyEntry = {
	id: string,
	name: string,
	state: any,
	rules: any,
	rig: any,
}

-- Encounter container keyed by opaque player-session keys (userId/Player in Layer 3).
export type EncounterState = {
	playerStates: { [any]: any },
	playerTargets: { [any]: string? },
	enemies: { [string]: EnemyEntry },
	lastPhases: { [string]: string },
}

-- Fallback phase for legacy or partially persisted enemy entries missing `phase`.
local FALLBACK_ENEMY_PHASE = "IDLE"

local EncounterStateStore = {}

-- Pure planar distance helper; avoids importing EnemyController into the state store.
local function distance2D(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Creates an empty encounter state container; constructors never touch engine services.
function EncounterStateStore.new(): EncounterState
	return { playerStates = {}, playerTargets = {}, enemies = {}, lastPhases = {} }
end

-- Stores a caller-created combat state for `playerKey` and clears any stale target id.
function EncounterStateStore.addPlayer(state: EncounterState, playerKey: any, playerState: any): any
	state.playerStates[playerKey] = playerState
	state.playerTargets[playerKey] = nil
	return playerState
end

-- Resets a player's pools on character spawn, reusing an existing state table when present.
-- `createPlayerState` is injected by Layer 3 so Core stays free of controller dependencies.
function EncounterStateStore.resetPlayerOnSpawn(
	state: EncounterState,
	playerKey: any,
	combatRules: any,
	createPlayerState: (any) -> any
): any
	local playerState = state.playerStates[playerKey]
	if not playerState then
		playerState = EncounterStateStore.addPlayer(state, playerKey, createPlayerState(combatRules))
	end
	-- Safe `or` fallbacks protect against future profile schemas that omit pool maxima.
	playerState.vitality = playerState.maxVitality or combatRules.maxVitality
	playerState.rallyCharges = playerState.maxRallyCharges or combatRules.maxRallyCharges
	playerState.rallyCooldownRemaining = 0
	playerState.dodgeCharges = playerState.maxDodgeCharges or combatRules.maxDodgeCharges
	playerState.dodgeRechargeTimer = 0
	playerState.dodgeProtectionRemaining = 0
	state.playerTargets[playerKey] = nil
	return playerState
end

-- Clears all per-player session data on disconnect so stale references cannot linger.
function EncounterStateStore.removePlayer(state: EncounterState, playerKey: any)
	state.playerStates[playerKey] = nil
	state.playerTargets[playerKey] = nil
end

-- Registers an enemy entry with caller-created enemy state already
-- built by Layer 3, seeding `lastPhases` with a safe persisted-phase fallback.
function EncounterStateStore.registerEnemy(
	state: EncounterState,
	id: string,
	name: string,
	rules: any,
	rig: any,
	enemyState: any
): EnemyEntry
	local entry: EnemyEntry = {
		id = id,
		name = name,
		state = enemyState,
		rules = rules,
		rig = rig,
	}
	state.enemies[id] = entry
	state.lastPhases[id] = enemyState.phase or FALLBACK_ENEMY_PHASE
	return entry
end

-- Forgets every enemy, its last phase and every player's target.
function EncounterStateStore.clearEnemies(state: EncounterState)
	state.enemies = {}
	state.lastPhases = {}
	state.playerTargets = {}
end

-- Selects a living enemy target for `playerKey`; returns false for unknown or defeated enemies.
function EncounterStateStore.selectTarget(state: EncounterState, playerKey: any, enemyId: string): boolean
	local entry = state.enemies[enemyId]
	if entry and entry.state.phase ~= "DEFEATED" then
		state.playerTargets[playerKey] = entry.id
		return true
	end
	return false
end

-- Clears the player's active enemy target.
function EncounterStateStore.clearTarget(state: EncounterState, playerKey: any)
	state.playerTargets[playerKey] = nil
end

-- Resolves a player's active living enemy target, clearing selection if defeated or missing.
function EncounterStateStore.getActiveTarget(state: EncounterState, playerKey: any): EnemyEntry?
	local targetId = state.playerTargets[playerKey]
	if not targetId then
		return nil
	end
	local entry = state.enemies[targetId]
	if not entry or entry.state.phase == "DEFEATED" then
		state.playerTargets[playerKey] = nil
		return nil
	end
	return entry
end

-- Finds the closest living enemy to `pos` for Attack-to-Target auto-locking.
function EncounterStateStore.findNearestLivingEnemy(state: EncounterState, pos: Vec2): EnemyEntry?
	local best: EnemyEntry? = nil
	local bestDist = math.huge
	for _, entry in pairs(state.enemies) do
		if entry.state.phase ~= "DEFEATED" then
			local dist = distance2D(pos, entry.state.pos)
			if dist < bestDist then
				bestDist = dist
				best = entry
			end
		end
	end
	return best
end

return EncounterStateStore
