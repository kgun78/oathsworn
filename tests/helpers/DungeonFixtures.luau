--!strict
-- Test helper: the real combat rooms plus plain start, rest and boss rooms, ready to chain.

local RoomMapRules = require("../../src/Shared/Core/RoomMapRules")
local SHAPES =
	require("../../src/Server/Worlds/Rooms/LayoutRulesMapper").shapes(require("../../src/Shared/Data/RoomShapeConfig"))

local COMBAT_ROOMS = {
	"AgoraRoom",
	"BarracksRoom",
	"BentCorridorRoom",
	"ColumnCourtRoom",
	"CrossingHallRoom",
	"CrossroadsRoom",
	"FloodedRoom",
	"LongGalleryRoom",
	"LongHallRoom",
	"MarshRoom",
	"MoatRoom",
	"PillarHallRoom",
	"PitCornerRoom",
	"TwoLaneRoom",
}

local DungeonFixtures = {}

-- A square of floor with a two-wide doorway in the north wall, and south too if `doors` is 2.
local function plainRows(size: number, doors: number, mark: string?): { string }
	local half = (size - 2) / 2
	local doored = string.rep("#", half) .. "DD" .. string.rep("#", half)
	local rows = { doored }
	for _ = 2, size - 1 do
		table.insert(rows, "#" .. string.rep(".", size - 2) .. "#")
	end
	table.insert(rows, if doors == 2 then doored else string.rep("#", size))
	if mark then
		rows[5] = "#..." .. mark .. string.rep(".", size - 6) .. "#"
	end
	return rows
end

local function entry(name: string, room: any): any
	local result = RoomMapRules.load(name, room, SHAPES)
	assert(result.data, result.message)
	return { name = name, kind = room.Kind, shape = room.Shape, room = result.data }
end

function DungeonFixtures.library(): { any }
	local library = {
		entry("Start", { Shape = "SquareSmall", Kind = "Start", Levels = { plainRows(20, 1, "H") } }),
		entry("Rest", { Shape = "SquareSmall", Kind = "Rest", Levels = { plainRows(20, 2, "*") } }),
		entry("Boss", { Shape = "SquareLarge", Kind = "Boss", Levels = { plainRows(30, 1) } }),
	}
	for _, name in ipairs(COMBAT_ROOMS) do
		table.insert(library, entry(name, (require :: any)("../../src/Shared/Data/Rooms/" .. name)))
	end
	return library
end

return DungeonFixtures
