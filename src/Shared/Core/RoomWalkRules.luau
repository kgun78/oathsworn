--!strict
-- Layer 2 (Core): the walkable grid of a built room, in world units. Server and client build
-- it from the same room file, so they always agree on what is open, slow or blocked.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomPathRules = require("./RoomPathRules")
-- selene: allow(incorrect_standard_library_use)
local RoomGeometryShapes = require("./RoomGeometryShapes")

export type Vec2 = { x: number, z: number }
export type Walk = { grid: RoomMapParser.RoomGrid, cell: number }

-- A body is checked at its centre and at eight points around its edge.
local DIAGONAL = 0.7071
local PROBES = {
	{ 0, 0 },
	{ 1, 0 },
	{ -1, 0 },
	{ 0, 1 },
	{ 0, -1 },
	{ DIAGONAL, DIAGONAL },
	{ -DIAGONAL, DIAGONAL },
	{ DIAGONAL, -DIAGONAL },
	{ -DIAGONAL, -DIAGONAL },
}
-- Gap between the points tested along a straight line, in studs.
local LINE_STEP = 0.5

local RoomWalkRules = {}

function RoomWalkRules.new(grid: RoomMapParser.RoomGrid, cellSize: number): Walk
	return { grid = grid, cell = cellSize }
end

-- The square (col, row) under a world point.
function RoomWalkRules.cellOf(walk: Walk, x: number, z: number): (number, number)
	local col = math.floor(x / walk.cell + (walk.grid.width + 1) / 2 + 0.5)
	local row = math.floor(z / walk.cell + (walk.grid.height + 1) / 2 + 0.5)
	return col, row
end

function RoomWalkRules.centre(walk: Walk, col: number, row: number): Vec2
	local x, z = RoomGeometryShapes.position(walk.grid, col, row, walk.cell)
	return { x = x, z = z }
end

function RoomWalkRules.isOpen(walk: Walk, col: number, row: number): boolean
	return RoomPathRules.isWalkable(walk.grid, col, row)
end

function RoomWalkRules.isSlowAt(walk: Walk, x: number, z: number): boolean
	local col, row = RoomWalkRules.cellOf(walk, x, z)
	return RoomMapParser.cellAt(walk.grid, col, row) == "slow"
end

-- True when a body of `radius` can stand at (x, z).
function RoomWalkRules.isClear(walk: Walk, x: number, z: number, radius: number): boolean
	for _, probe in ipairs(PROBES) do
		local col, row = RoomWalkRules.cellOf(walk, x + probe[1] * radius, z + probe[2] * radius)
		if not RoomWalkRules.isOpen(walk, col, row) then
			return false
		end
	end
	return true
end

-- True when the body can walk straight from `from` to `to`. Slow ground counts as in the
-- way unless `allowSlow`, so a shortcut never drags a path back into the mud.
function RoomWalkRules.lineClear(walk: Walk, from: Vec2, to: Vec2, radius: number, allowSlow: boolean): boolean
	local dx, dz = to.x - from.x, to.z - from.z
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / LINE_STEP))
	for step = 0, steps do
		local x, z = from.x + dx * step / steps, from.z + dz * step / steps
		if not RoomWalkRules.isClear(walk, x, z, radius) then
			return false
		end
		if not allowSlow and RoomWalkRules.isSlowAt(walk, x, z) then
			return false
		end
	end
	return true
end

-- The open square centre on the ring `ring` squares out that is closest to `point`.
local function closestOnRing(walk: Walk, point: Vec2, col: number, row: number, ring: number): (Vec2?, number)
	local best: Vec2?, bestDist = nil, math.huge
	for dz = -ring, ring do
		-- Only the ring's edge: every column on the top and bottom rows, two on the others.
		local step = if math.abs(dz) == ring then 1 else ring * 2
		for dx = -ring, ring, math.max(1, step) do
			if RoomWalkRules.isOpen(walk, col + dx, row + dz) then
				local centre = RoomWalkRules.centre(walk, col + dx, row + dz)
				local dist = (centre.x - point.x) ^ 2 + (centre.z - point.z) ^ 2
				if dist < bestDist then
					best, bestDist = centre, dist
				end
			end
		end
	end
	return best, bestDist
end

-- `point` if a body fits there, otherwise the centre of the closest open square.
function RoomWalkRules.nearestOpen(walk: Walk, point: Vec2, radius: number): Vec2
	if RoomWalkRules.isClear(walk, point.x, point.z, radius) then
		return { x = point.x, z = point.z }
	end
	local col, row = RoomWalkRules.cellOf(walk, point.x, point.z)
	local best, bestDist = { x = point.x, z = point.z }, math.huge
	for ring = 0, math.max(walk.grid.width, walk.grid.height) do
		-- Nothing further out can beat the best once the ring itself is farther away.
		if ((ring - 1) * walk.cell) ^ 2 > bestDist then
			break
		end
		local found, dist = closestOnRing(walk, point, col, row, ring)
		if found and dist < bestDist then
			best, bestDist = found, dist
		end
	end
	return best
end

return RoomWalkRules
