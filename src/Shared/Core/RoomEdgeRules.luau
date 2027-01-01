--!strict
-- Layer 2 (Core): is the room closed, and are its doorways well formed?

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")

type RoomGrid = RoomMapParser.RoomGrid
export type Doorway = { cells: { RoomMapParser.Spot }, outX: number, outZ: number }

local MIN_DOOR_SQUARES = 2
local SIDES = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

local RoomEdgeRules = {}

local function isOutside(grid: RoomGrid, col: number, row: number): boolean
	return RoomMapParser.cellAt(grid, col, row) == "void"
end

-- Floor, slow ground and pits may not touch the outside, even at a corner.
local function leaks(grid: RoomGrid, col: number, row: number): boolean
	local kind = RoomMapParser.cellAt(grid, col, row)
	if kind ~= "floor" and kind ~= "slow" and kind ~= "pit" then
		return false
	end
	for dz = -1, 1 do
		for dx = -1, 1 do
			if isOutside(grid, col + dx, row + dz) then
				return true
			end
		end
	end
	return false
end

-- The single direction in which a door square faces outward, if there is exactly one.
local function outward(grid: RoomGrid, col: number, row: number): { number }?
	local found: { number }? = nil
	for _, side in ipairs(SIDES) do
		if isOutside(grid, col + side[1], row + side[2]) then
			if found then
				return nil
			end
			found = side
		end
	end
	return found
end

-- Walks along the wall from the first square of a doorway and collects the whole run.
local function readDoorway(grid: RoomGrid, col: number, row: number, side: { number }): (Doorway?, string?)
	local alongX, alongZ = math.abs(side[2]), math.abs(side[1])
	if RoomMapParser.cellAt(grid, col - alongX, row - alongZ) ~= "wall" then
		return nil, "a doorway must have wall on both sides, so it cannot sit in a corner"
	end
	local cells = {}
	local c, r = col, row
	while RoomMapParser.cellAt(grid, c, r) == "door" do
		table.insert(cells, { col = c, row = r })
		c, r = c + alongX, r + alongZ
	end
	if RoomMapParser.cellAt(grid, c, r) ~= "wall" then
		return nil, "a doorway must have wall on both sides, so it cannot sit in a corner"
	end
	if #cells < MIN_DOOR_SQUARES then
		return nil, string.format("a doorway must be at least %d squares wide", MIN_DOOR_SQUARES)
	end
	return { cells = cells, outX = side[1], outZ = side[2] }, nil
end

-- Returns the doorways, or the first problem found.
function RoomEdgeRules.check(grid: RoomGrid): ({ Doorway }?, string?)
	local doorways: { Doorway } = {}
	local claimed: { [string]: boolean } = {}
	for row = 1, grid.height do
		for col = 1, grid.width do
			local where = string.format("row %d, column %d: ", row, col)
			if leaks(grid, col, row) then
				return nil, where .. "the outer edge must be wall or doorway"
			end
			if RoomMapParser.cellAt(grid, col, row) == "door" and not claimed[col .. ":" .. row] then
				local side = outward(grid, col, row)
				if not side then
					return nil, where .. "a doorway must be in a straight outer wall"
				end
				local doorway, problem = readDoorway(grid, col, row, side)
				if not doorway then
					return nil, where .. tostring(problem)
				end
				for _, cell in ipairs(doorway.cells) do
					claimed[cell.col .. ":" .. cell.row] = true
				end
				table.insert(doorways, doorway)
			end
		end
	end
	return doorways, nil
end

return RoomEdgeRules
