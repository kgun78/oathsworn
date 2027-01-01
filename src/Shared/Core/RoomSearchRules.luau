--!strict
-- Layer 2 (Core): A* search over a room's open squares. Returns the squares to walk through;
-- `RoomRouteRules` turns them into a smooth path.

-- selene: allow(incorrect_standard_library_use)
local RoomWalkRules = require("./RoomWalkRules")

type Walk = RoomWalkRules.Walk
type Vec2 = RoomWalkRules.Vec2
type Node = { col: number, row: number, cost: number, score: number, from: any }

local DIAGONAL_COST = 1.4142
local MOVES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }

local RoomSearchRules = {}

-- Diagonal steps may not clip the corner of a blocked square.
local function canStep(walk: Walk, node: Node, dx: number, dz: number): boolean
	if not RoomWalkRules.isOpen(walk, node.col + dx, node.row + dz) then
		return false
	end
	if dx == 0 or dz == 0 then
		return true
	end
	return RoomWalkRules.isOpen(walk, node.col + dx, node.row) and RoomWalkRules.isOpen(walk, node.col, node.row + dz)
end

-- Removes and returns the most promising node.
local function takeBest(open: { Node }): Node
	local bestIndex = 1
	for index = 2, #open do
		if open[index].score < open[bestIndex].score then
			bestIndex = index
		end
	end
	local node = open[bestIndex]
	open[bestIndex] = open[#open]
	table.remove(open)
	return node
end

-- Square centres from just after the start to the end node.
local function trace(walk: Walk, node: Node): { Vec2 }
	local points: { Vec2 } = {}
	local current: Node = node
	while current.from do
		table.insert(points, 1, RoomWalkRules.centre(walk, current.col, current.row))
		current = current.from
	end
	return points
end

-- `slowCost` makes a slow square count as longer. Returns nil when there is no way through.
function RoomSearchRules.find(walk: Walk, from: Vec2, to: Vec2, slowCost: number): { Vec2 }?
	local startCol, startRow = RoomWalkRules.cellOf(walk, from.x, from.z)
	local goalCol, goalRow = RoomWalkRules.cellOf(walk, to.x, to.z)
	local width = walk.grid.width
	local open: { Node } = { { col = startCol, row = startRow, cost = 0, score = 0, from = nil } }
	local best: { [number]: number } = { [startRow * width + startCol] = 0 }

	while #open > 0 do
		local node = takeBest(open)
		if node.col == goalCol and node.row == goalRow then
			return trace(walk, node)
		end
		for _, move in ipairs(MOVES) do
			local dx, dz = move[1], move[2]
			if canStep(walk, node, dx, dz) then
				local col, row = node.col + dx, node.row + dz
				local centre = RoomWalkRules.centre(walk, col, row)
				local weight = if RoomWalkRules.isSlowAt(walk, centre.x, centre.z) then slowCost else 1
				local cost = node.cost + (if dx ~= 0 and dz ~= 0 then DIAGONAL_COST else 1) * weight
				local key = row * width + col
				if cost < (best[key] or math.huge) then
					best[key] = cost
					local left = math.sqrt((goalCol - col) ^ 2 + (goalRow - row) ^ 2)
					table.insert(open, { col = col, row = row, cost = cost, score = cost + left, from = node })
				end
			end
		end
	end
	return nil
end

return RoomSearchRules
