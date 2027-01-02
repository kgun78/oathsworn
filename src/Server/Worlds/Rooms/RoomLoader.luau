--!strict
-- Layer 3 (Server Loader): reads a room file from `Shared/Data/Rooms` and checks it. A new
-- room is picked up from its file alone; there is no index to edit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local RoomShapeConfig = require(Shared.Data.RoomShapeConfig)
local RoomMapRules = require(Shared.Core.RoomMapRules)
local LayoutRulesMapper = require(script.Parent.LayoutRulesMapper)

local SHAPE_RULES = LayoutRulesMapper.shapes(RoomShapeConfig)

local RoomLoader = {}

-- A broken room returns a message instead of erroring, so the others stay usable.
function RoomLoader.load(name: string): RoomMapRules.Result
	local module = (Shared.Data :: any).Rooms:FindFirstChild(name)
	if not module then
		return { ok = false, message = name .. ": there is no room with this name" }
	end
	local ran, room = pcall(require :: any, module)
	if not ran then
		return { ok = false, message = name .. ": the file has a Luau error: " .. tostring(room) }
	end
	return RoomMapRules.load(name, room, SHAPE_RULES)
end

return RoomLoader
