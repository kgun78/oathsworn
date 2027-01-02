--!strict
-- Layer 3 (Server Loader): builds a dungeon's map from every room file, a seed and a party
-- size. If a seed cannot be chained, the next one is used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DungeonLayoutConfig = require(Shared.Data.DungeonLayoutConfig)
local DungeonLayoutComposer = require(Shared.Core.DungeonLayoutComposer)
local DungeonMapShapes = require(Shared.Core.DungeonMapShapes)

local RoomLoader = require(script.Parent.RoomLoader)
local LayoutRulesMapper = require(script.Parent.LayoutRulesMapper)
local Logger = require(script.Parent.Parent.Parent.Shared.Logger)

export type Dungeon = { grid: any, doorways: { any } }
export type Result = { ok: boolean, data: Dungeon?, seed: number?, message: string? }

local LAYOUT_RULES = LayoutRulesMapper.layout(DungeonLayoutConfig)

local DungeonLoader = {}

-- Every room that passes its checks, in name order so a seed always means the same dungeon.
local function library(): { DungeonLayoutComposer.Entry }
	local names = {}
	for _, module in ipairs((Shared.Data :: any).Rooms:GetChildren()) do
		table.insert(names, module.Name)
	end
	table.sort(names)
	local entries: { DungeonLayoutComposer.Entry } = {}
	for _, name in ipairs(names) do
		local result = RoomLoader.load(name)
		if result.data then
			local file = (require :: any)((Shared.Data :: any).Rooms:FindFirstChild(name))
			table.insert(entries, { name = name, kind = file.Kind, shape = file.Shape, room = result.data })
		else
			Logger.warnThrottled("DungeonLoader", name, 0, "room left out", { reason = result.message })
		end
	end
	return entries
end

function DungeonLoader.load(seed: number, partySize: number): Result
	local rooms = library()
	for attempt = 0, DungeonLayoutConfig.SeedRetries do
		local layout = DungeonLayoutComposer.compose(rooms, seed + attempt, partySize, LAYOUT_RULES).data
		if layout then
			-- The joined map has no way outside, so there are no exits to block.
			local dungeon = { grid = DungeonMapShapes.merge(layout), doorways = {} }
			return { ok = true, data = dungeon, seed = seed + attempt }
		end
	end
	return { ok = false, message = "no dungeon could be built from these rooms" }
end

return DungeonLoader
