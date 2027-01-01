--!strict
-- Layer 2 (Core): turns a loaded room in quarter turns. It works on the grid, not the file's
-- text, so it does not matter how the room was drawn.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomEdgeRules = require("./RoomEdgeRules")
-- selene: allow(incorrect_standard_library_use)
local RoomMapRules = require("./RoomMapRules")

type RoomGrid = RoomMapParser.RoomGrid
type Room = RoomMapRules.Room

local RoomTurnShapes = {}

-- One quarter turn clockwise: the west side becomes the north side.
local function turnOnce(grid: RoomGrid): RoomGrid
	local turned: RoomGrid = { name = grid.name, width = grid.height, height = grid.width, cells = {}, marks = {} }
	for row = 1, turned.height do
		turned.cells[row] = {}
		for col = 1, turned.width do
			turned.cells[row][col] = grid.cells[grid.height - col + 1][row]
		end
	end
	for mark, spots in pairs(grid.marks) do
		local list = {}
		for index, spot in ipairs(spots) do
			list[index] = { col = grid.height - spot.row + 1, row = spot.col }
		end
		turned.marks[mark] = list
	end
	return turned
end

-- A copy of `room` turned `turns` quarter turns clockwise, with its doorways found again.
function RoomTurnShapes.turn(room: Room, turns: number): Room
	local grid = room.grid
	for _ = 1, turns % 4 do
		grid = turnOnce(grid)
	end
	local doorways = RoomEdgeRules.check(grid)
	-- A room that passed its checks still passes them when turned.
	assert(doorways, grid.name .. ": turning broke the room")
	return { grid = grid, doorways = doorways }
end

return RoomTurnShapes
