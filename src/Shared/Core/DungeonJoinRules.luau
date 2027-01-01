--!strict
-- Layer 2 (Core): fits one room against another's doorway, and keeps rooms from overlapping.
-- Rooms sit wall to wall, so an opening is two squares deep.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomEdgeRules = require("./RoomEdgeRules")

type Spot = RoomMapParser.Spot
type Doorway = RoomEdgeRules.Doorway
type RoomGrid = RoomMapParser.RoomGrid

-- `col` and `row` are added to a room's own squares to place it in the dungeon.
export type Origin = { col: number, row: number }
export type Join = { origin: Origin, exit: { Spot }, entry: { Spot } }
export type Occupied = { [string]: boolean }

local DungeonJoinRules = {}

-- The middle `count` squares of a doorway.
local function middle(cells: { Spot }, count: number): { Spot }
	local skip = math.floor((#cells - count) / 2)
	local chosen: { Spot } = {}
	for index = 1, count do
		chosen[index] = cells[skip + index]
	end
	return chosen
end

-- Places a room so `entry` meets the doorway `exit` of a room at `exitOrigin`. Returns nil
-- unless the two face each other. The opening takes the narrower width.
function DungeonJoinRules.join(exit: Doorway, exitOrigin: Origin, entry: Doorway): Join?
	if entry.outX ~= -exit.outX or entry.outZ ~= -exit.outZ then
		return nil
	end
	local width = math.min(#exit.cells, #entry.cells)
	local from, to = middle(exit.cells, width), middle(entry.cells, width)
	return {
		origin = {
			col = exitOrigin.col + from[1].col + exit.outX - to[1].col,
			row = exitOrigin.row + from[1].row + exit.outZ - to[1].row,
		},
		exit = from,
		entry = to,
	}
end

local function eachSquare(grid: RoomGrid, origin: Origin, visit: (string) -> ())
	for row = 1, grid.height do
		for col = 1, grid.width do
			if grid.cells[row][col] ~= "void" then
				visit((origin.col + col) .. ":" .. (origin.row + row))
			end
		end
	end
end

-- True when no square of the room is already taken. Blank squares of an L may be shared.
function DungeonJoinRules.fits(occupied: Occupied, grid: RoomGrid, origin: Origin): boolean
	local free = true
	eachSquare(grid, origin, function(key)
		free = free and not occupied[key]
	end)
	return free
end

-- Takes (or, with `taken` false, frees) the room's squares.
function DungeonJoinRules.mark(occupied: Occupied, grid: RoomGrid, origin: Origin, taken: boolean)
	eachSquare(grid, origin, function(key)
		occupied[key] = if taken then true else nil
	end)
end

return DungeonJoinRules
