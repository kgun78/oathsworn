--!strict
-- Layer 3 (Server Service): reads the content folders and validates them. A new enemy,
-- telegraph or dungeon is picked up from its file alone; there is no index to edit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EnemyRegistry = require(Shared.Core.EnemyRegistry)
local TelegraphShapes = require(Shared.Core.TelegraphShapes)
local TelegraphedStrikeBehavior = require(Shared.Core.Behaviors.TelegraphedStrikeBehavior)

-- Behaviors an enemy attack may name.
local BEHAVIORS: { [string]: any } = {
	TelegraphedStrike = TelegraphedStrikeBehavior.new(TelegraphShapes),
}

local ContentLoader = {}

export type Content = {
	enemies: { [string]: any },
	telegraphs: { [string]: any },
	dungeons: { [string]: any },
	enemyNames: { [string]: string },
	behaviors: { [string]: any },
}

-- Requires every module in a folder, in name order so results are stable.
local function loadFolder(folder: Instance): { any }
	local children = folder:GetChildren()
	table.sort(children, function(a: Instance, b: Instance)
		return a.Name < b.Name
	end)
	local definitions: { any } = {}
	for _, child in ipairs(children) do
		if child:IsA("ModuleScript") then
			local definition: any = (require :: any)(child)
			table.insert(definitions, definition)
		end
	end
	return definitions
end

-- Loads one era. Errors on invalid content so it is caught in testing, not mid-fight.
function ContentLoader.load(eraName: string): Content
	local data = Shared.Data
	local era = (data.Eras :: any)[eraName]
	local strings = (require :: any)(era[eraName .. "Strings"])
	local result = EnemyRegistry.build(loadFolder(era.Enemies), loadFolder((data :: any).Telegraphs), {
		hasShape = TelegraphShapes.has,
		hasBehavior = function(id)
			return BEHAVIORS[id] ~= nil
		end,
		hasName = function(id)
			return strings.EnemyNames[id] ~= nil
		end,
	})
	local library = result.data
	if not library then
		error("[Oathsworn][ContentLoader] " .. tostring(result.message))
	end

	local dungeons = {}
	for _, dungeon in ipairs(loadFolder(era.Dungeons)) do
		dungeons[dungeon.Id] = dungeon
	end
	return {
		enemies = library.enemies,
		telegraphs = library.telegraphs,
		dungeons = dungeons,
		enemyNames = strings.EnemyNames,
		behaviors = BEHAVIORS,
	}
end

return ContentLoader
