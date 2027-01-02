--!strict
-- Layer 2 (Core): mirrors a loaded room and turns it in quarter turns. It works on the grid, not the file's
-- text, so it does not matter how the room was drawn.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomEdgeRules = require("./RoomEdgeRules")
-- selene: allow(incorrect_standard_library_use)
local RoomMapRules = require("./RoomMapRules")

type RoomGrid = RoomMapParser.RoomGrid
export type Room = RoomMapRules.Room
export type Doorway = RoomEdgeRules.Doorway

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

-- Left becomes right.
local function mirror(grid: RoomGrid): RoomGrid
	local flipped: RoomGrid = { name = grid.name, width = grid.width, height = grid.height, cells = {}, marks = {} }
	for row = 1, grid.height do
		flipped.cells[row] = {}
		for col = 1, grid.width do
			flipped.cells[row][col] = grid.cells[row][grid.width - col + 1]
		end
	end
	for mark, spots in pairs(grid.marks) do
		local list = {}
		for index, spot in ipairs(spots) do
			list[index] = { col = grid.width - spot.col + 1, row = spot.row }
		end
		flipped.marks[mark] = list
	end
	return flipped
end

-- A copy of `room`, mirrored first if asked, then turned `turns` quarter turns clockwise,
-- with its doorways found again.
function RoomTurnShapes.turn(room: Room, turns: number, mirrored: boolean?): Room
	local grid = if mirrored then mirror(room.grid) else room.grid
	for _ = 1, turns % 4 do
		grid = turnOnce(grid)
	end
	local doorways = RoomEdgeRules.check(grid)
	-- A room that passed its checks still passes them when turned.
	assert(doorways, grid.name .. ": turning or mirroring broke the room")
	return { grid = grid, doorways = doorways }
end

return RoomTurnShapes
