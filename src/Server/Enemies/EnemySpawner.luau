--!strict
-- Layer 3 (Server Spawner): composes a dungeon from a seed and registers each enemy, with its
-- view, into the encounter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EncounterComposer = require(ReplicatedStorage.Shared.Core.EncounterComposer)
local DungeonRulesMapper = require(script.Parent.DungeonRulesMapper)
local EnemyView = require(script.Parent.EnemyView)

local EnemySpawner = {}

-- Returns the number of enemies spawned. Errors on an invalid dungeon.
function EnemySpawner.spawnDungeon(encounter: any, content: any, dungeonId: string, seed: number): number
	local dungeon = content.dungeons[dungeonId]
	if not dungeon then
		error("[Oathsworn][EnemySpawner] unknown dungeon " .. dungeonId)
	end
	local result = EncounterComposer.compose(DungeonRulesMapper.getDungeonRules(dungeon), seed, function(id)
		return content.enemies[id] ~= nil
	end)
	local placements = result.data
	if not placements then
		error("[Oathsworn][EnemySpawner] " .. tostring(result.message))
	end

	for _, placement in ipairs(placements) do
		local enemyId = placement.enemyId
		local rules = DungeonRulesMapper.getEnemyRules(content, enemyId, placement.position)
		local visual = content.enemies[enemyId].Visual
		local view = EnemyView.new(placement.instanceId, visual, rules, content.telegraphs)
		encounter:registerEnemy(placement.instanceId, content.enemyNames[enemyId], rules, view)
	end
	return #placements
end

return EnemySpawner
