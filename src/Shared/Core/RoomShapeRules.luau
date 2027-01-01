--!strict
-- Layer 2 (Core): does a parsed room match the outline and size of the shape it names?

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")

type RoomGrid = RoomMapParser.RoomGrid

local RoomShapeRules = {}

-- Bounds and count of the blank (outside) squares.
local function blankArea(grid: RoomGrid): (number, number, number, number, number)
	local count, minCol, maxCol, minRow, maxRow = 0, grid.width + 1, 0, grid.height + 1, 0
	for row = 1, grid.height do
		for col = 1, grid.width do
			if RoomMapParser.cellAt(grid, col, row) == "void" then
				count += 1
				minCol, maxCol = math.min(minCol, col), math.max(maxCol, col)
				minRow, maxRow = math.min(minRow, row), math.max(maxRow, row)
			end
		end
	end
	return count, minCol, maxCol, minRow, maxRow
end

local function rectangleProblem(grid: RoomGrid, shape: any): string?
	local asDrawn = grid.width == shape.Width and grid.height == shape.Height
	local turned = grid.width == shape.Height and grid.height == shape.Width
	if not asDrawn and not turned then
		return string.format(
			"the map is %dx%d, but this shape is %dx%d",
			grid.width,
			grid.height,
			shape.Width,
			shape.Height
		)
	end
	if blankArea(grid) > 0 then
		return "only L-shaped rooms may have blank squares"
	end
	return nil
end

-- An L is a box with exactly one rectangular corner left blank.
local function lProblem(grid: RoomGrid, shape: any, minArm: number): string?
	if grid.width > shape.Width or grid.height > shape.Height then
		return string.format("the map must fit inside %dx%d", shape.Width, shape.Height)
	end
	local count, minCol, maxCol, minRow, maxRow = blankArea(grid)
	local blankWidth, blankHeight = maxCol - minCol + 1, maxRow - minRow + 1
	local inCorner = (minCol == 1 or maxCol == grid.width) and (minRow == 1 or maxRow == grid.height)
	if count == 0 or count ~= blankWidth * blankHeight or not inCorner then
		return "an L shape needs exactly one blank rectangle, in one corner"
	end
	if grid.width - blankWidth < minArm or grid.height - blankHeight < minArm then
		return string.format("each arm of an L must be at least %d squares wide", minArm)
	end
	return nil
end

-- `config` is RoomShapeConfig. Returns a description of the problem, or nil.
function RoomShapeRules.problem(grid: RoomGrid, shapeName: string, config: any): string?
	local shape = config.Shapes[shapeName]
	if not shape then
		return "unknown shape " .. tostring(shapeName)
	end
	if shape.Form == "L" then
		return lProblem(grid, shape, config.MinArmSquares)
	end
	return rectangleProblem(grid, shape)
end

return RoomShapeRules
