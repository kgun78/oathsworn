--!strict
-- Layer 3 (Server Service): one heartbeat of enemy behaviour for an encounter, and the hits
-- their attacks land. Rules stay in `Core/`; this carries the results into the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local CombatIntents = require(Shared.Core.CombatIntents)
local CombatResults = require(Shared.Core.CombatResults)
local EnemyController = require(Shared.Core.EnemyController)

export type LivingPlayer = {
	player: Player,
	state: CombatController.CombatState,
	pos: EnemyController.Vec2,
	humanoid: Humanoid,
}

local EnemyStepService = {}

-- Damages every living player inside the enemy's telegraph at impact, unless dodging.
local function strikePlayers(encounter: any, entry: any, damage: number, livingPlayers: { LivingPlayer })
	if encounter.isInvincible then
		return
	end
	for _, playerEntry in ipairs(livingPlayers) do
		if not EnemyController.isInsideTelegraph(entry.state, playerEntry.pos, entry.rules) then
			continue
		end
		if CombatController.isDodging(playerEntry.state) then
			encounter:sendSnapshot(playerEntry.player, CombatResults.succeed(CombatIntents.DODGE), 0, nil)
		else
			playerEntry.state.vitality = math.max(0, playerEntry.state.vitality - damage)
			playerEntry.humanoid.Health = playerEntry.state.vitality
			encounter:sendSnapshot(playerEntry.player, nil, damage, nil)
		end
	end
end

-- Advances each enemy, syncs its rig, broadcasts phase changes, and resolves slam impacts.
function EnemyStepService.step(encounter: any, dt: number, livingPlayers: { LivingPlayer })
	for id, entry in pairs(encounter.state.enemies) do
		local nearestPos: EnemyController.Vec2? = nil
		local nearestDist = math.huge
		for _, playerEntry in ipairs(livingPlayers) do
			local dist = EnemyController.distance2D(entry.state.pos, playerEntry.pos)
			if dist < nearestDist then
				nearestDist = dist
				nearestPos = playerEntry.pos
			end
		end
		local stepEvent = EnemyController.step(entry.state, dt, nearestPos, entry.rules)
		entry.rig:sync(entry.state, stepEvent.telegraphProgress)
		if entry.state.phase ~= encounter.state.lastPhases[id] then
			encounter.state.lastPhases[id] = entry.state.phase
			for player in pairs(encounter.state.playerStates) do
				encounter:sendSnapshot(player, nil, 0, nil)
			end
		end
		if stepEvent.telegraphImpacted then
			strikePlayers(encounter, entry, stepEvent.damage, livingPlayers)
		end
	end
end

return EnemyStepService
