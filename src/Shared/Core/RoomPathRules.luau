--!strict
-- Layer 2 (Core): can every open square be reached, with gaps at least 2 squares wide?
-- It slides a 2x2 body around the room; a square no body position covers is either cut off
-- or down a passage that is too narrow.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")

type RoomGrid = RoomMapParser.RoomGrid
type Spot = RoomMapParser.Spot

local STEPS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local RoomPathRules = {}

function RoomPathRules.isWalkable(grid: RoomGrid, col: number, row: number): boolean
	local kind = RoomMapParser.cellAt(grid, col, row)
	return kind == "floor" or kind == "slow" or kind == "door"
end

-- True when the 2x2 block whose top-left square is (col, row) is entirely open.
local function fits(grid: RoomGrid, col: number, row: number): boolean
	return RoomPathRules.isWalkable(grid, col, row)
		and RoomPathRules.isWalkable(grid, col + 1, row)
		and RoomPathRules.isWalkable(grid, col, row + 1)
		and RoomPathRules.isWalkable(grid, col + 1, row + 1)
end

local function key(grid: RoomGrid, col: number, row: number): number
	return (row - 1) * grid.width + col
end

-- Flood-fills every body position reachable from `start` and returns the squares covered.
local function covered(grid: RoomGrid, start: Spot): { [number]: boolean }
	local seen, squares = { [key(grid, start.col, start.row)] = true }, {}
	local queue = { start }
	while #queue > 0 do
		local spot = table.remove(queue) :: Spot
		for dx = 0, 1 do
			for dz = 0, 1 do
				squares[key(grid, spot.col + dx, spot.row + dz)] = true
			end
		end
		for _, step in ipairs(STEPS) do
			local col, row = spot.col + step[1], spot.row + step[2]
			if fits(grid, col, row) and not seen[key(grid, col, row)] then
				seen[key(grid, col, row)] = true
				table.insert(queue, { col = col, row = row })
			end
		end
	end
	return squares
end

-- The first open 2x2 block that touches a doorway.
local function startBlock(grid: RoomGrid): Spot?
	for row = 1, grid.height do
		for col = 1, grid.width do
			if RoomMapParser.cellAt(grid, col, row) == "door" then
				for dx = -1, 0 do
					for dz = -1, 0 do
						if fits(grid, col + dx, row + dz) then
							return { col = col + dx, row = row + dz }
						end
					end
				end
			end
		end
	end
	return nil
end

function RoomPathRules.problem(grid: RoomGrid): string?
	local start = startBlock(grid)
	if not start then
		return "no doorway leads into open floor at least 2 squares wide"
	end
	local squares = covered(grid, start)
	for row = 1, grid.height do
		for col = 1, grid.width do
			if RoomPathRules.isWalkable(grid, col, row) and not squares[key(grid, col, row)] then
				return string.format("row %d, column %d is cut off, or in a gap only 1 square wide", row, col)
			end
		end
	end
	return nil
end

return RoomPathRules
