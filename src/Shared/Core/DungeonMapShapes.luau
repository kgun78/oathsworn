--!strict
-- Layer 2 (Core): joins a layout's rooms into one map, so walking and building treat the
-- whole dungeon like one large room. Doorways that lead nowhere become wall.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local DungeonLayoutComposer = require("./DungeonLayoutComposer")

type RoomGrid = RoomMapParser.RoomGrid
type Placement = DungeonLayoutComposer.Placement

local DungeonMapShapes = {}

-- The far corners of the layout, in dungeon squares.
local function bounds(layout: { Placement }): (number, number, number, number)
	local minCol: number, minRow: number = math.huge, math.huge
	local maxCol: number, maxRow: number = -math.huge, -math.huge
	for _, placement in ipairs(layout) do
		local origin = placement.origin
		local grid: RoomGrid = placement.room.grid
		minCol, minRow = math.min(minCol, origin.col + 1), math.min(minRow, origin.row + 1)
		maxCol = math.max(maxCol, origin.col + grid.width)
		maxRow = math.max(maxRow, origin.row + grid.height)
	end
	-- The casts settle a type the checker loses inside the loop.
	return minCol :: number, minRow :: number, maxCol :: number, maxRow :: number
end

local function copyRoom(map: RoomGrid, placement: Placement, shiftCol: number, shiftRow: number)
	local grid = placement.room.grid
	local open: { [string]: boolean } = {}
	for _, cells in ipairs({ placement.entry, placement.exit }) do
		for _, cell in ipairs(cells) do
			open[cell.col .. ":" .. cell.row] = true
		end
	end
	for row = 1, grid.height do
		for col = 1, grid.width do
			local kind: RoomMapParser.CellKind = grid.cells[row][col]
			if kind == "door" and not open[col .. ":" .. row] then
				kind = "wall" :: RoomMapParser.CellKind
			end
			if kind ~= "void" then
				map.cells[row + shiftRow][col + shiftCol] = kind
			end
		end
	end
	for mark, spots in pairs(grid.marks) do
		map.marks[mark] = map.marks[mark] or {}
		for _, spot in ipairs(spots) do
			table.insert(map.marks[mark], { col = spot.col + shiftCol, row = spot.row + shiftRow })
		end
	end
end

function DungeonMapShapes.merge(layout: { Placement }): RoomGrid
	local minCol, minRow, maxCol, maxRow = bounds(layout)
	local map: RoomGrid = {
		name = "Dungeon",
		width = maxCol - minCol + 1,
		height = maxRow - minRow + 1,
		cells = {},
		marks = {},
	}
	for row = 1, map.height do
		map.cells[row] = {}
		for col = 1, map.width do
			map.cells[row][col] = "void"
		end
	end
	for _, placement in ipairs(layout) do
		copyRoom(map, placement, placement.origin.col - minCol + 1, placement.origin.row - minRow + 1)
	end
	return map
end

return DungeonMapShapes
