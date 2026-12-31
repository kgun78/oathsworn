--!strict
-- Layer 3 (Server Mapper): converts PascalCase dungeon, enemy and telegraph data into the
-- camelCase rules used by Core.

local DungeonRulesMapper = {}

local function mapTelegraph(definition: any): any
	return {
		id = definition.Id,
		shape = definition.Shape,
		windupSeconds = definition.WindupSeconds,
		radius = definition.Radius,
		forwardOffsetRatio = definition.ForwardOffsetRatio,
		length = definition.Length,
		width = definition.Width,
	}
end

function DungeonRulesMapper.getEnemyRules(content: any, enemyId: string, spawnPos: any): any
	local definition = content.enemies[enemyId]
	local attacks = {}
	for _, attack in ipairs(definition.Attacks) do
		table.insert(attacks, {
			behavior = content.behaviors[attack.Behavior],
			telegraph = mapTelegraph(content.telegraphs[attack.Telegraph]),
			damage = attack.Damage,
			cooldownSeconds = attack.CooldownSeconds,
		})
	end
	return {
		maxVitality = definition.MaxVitality,
		spawnPos = { x = spawnPos.x, z = spawnPos.z },
		aggroRange = definition.AggroRange,
		leashRange = definition.LeashRange,
		moveSpeed = definition.MoveSpeed,
		attackTriggerRange = definition.AttackTriggerRange,
		respawnSeconds = definition.RespawnSeconds,
		attacks = attacks,
	}
end

function DungeonRulesMapper.getDungeonRules(definition: any): any
	local rooms = {}
	for _, room in ipairs(definition.Rooms) do
		local spawns = {}
		for _, spawn in ipairs(room.Spawns) do
			table.insert(spawns, {
				enemyId = spawn.Enemy,
				position = spawn.Position,
				pool = spawn.Pool,
				count = spawn.Count,
				positions = spawn.Positions,
				boss = spawn.Boss,
			})
		end
		table.insert(rooms, { id = room.Id, spawns = spawns })
	end
	return { id = definition.Id, rooms = rooms }
end

return DungeonRulesMapper
