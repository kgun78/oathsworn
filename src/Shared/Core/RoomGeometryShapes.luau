--!strict
-- Layer 2 (Core): the planar maths for building a room: where each square sits in the world,
-- which squares merge into one slab, and where a hero should start.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomMapRules = require("./RoomMapRules")

type RoomGrid = RoomMapParser.RoomGrid
type Room = RoomMapRules.Room
export type Run = { row: number, col: number, length: number }

-- How far inside a doorway a hero appears, in squares.
local START_DEPTH = 2

local RoomGeometryShapes = {}

-- World (x, z) of a square's centre, with the room centred on the origin. Row 1 is north (-z).
function RoomGeometryShapes.position(grid: RoomGrid, col: number, row: number, cell: number): (number, number)
	return (col - (grid.width + 1) / 2) * cell, (row - (grid.height + 1) / 2) * cell
end

-- Merges neighbouring squares in each row that match, so one part covers many squares.
function RoomGeometryShapes.runs(grid: RoomGrid, matches: (RoomMapParser.CellKind) -> boolean): { Run }
	local runs: { Run } = {}
	for row = 1, grid.height do
		local start = nil
		-- One past the end closes a run that reaches the last column.
		for col = 1, grid.width + 1 do
			local inside = col <= grid.width and matches(RoomMapParser.cellAt(grid, col, row))
			if inside and not start then
				start = col
			elseif not inside and start then
				table.insert(runs, { row = row, col = start, length = col - start })
				start = nil
			end
		end
	end
	return runs
end

-- The H square if the room has one, otherwise just inside the first doorway.
function RoomGeometryShapes.startSquare(room: Room): (number, number)
	local hero = room.grid.marks.hero
	if hero then
		return hero[1].col, hero[1].row
	end
	local doorway = room.doorways[1]
	local door = doorway.cells[1]
	return door.col - doorway.outX * START_DEPTH, door.row - doorway.outZ * START_DEPTH
end

return RoomGeometryShapes
