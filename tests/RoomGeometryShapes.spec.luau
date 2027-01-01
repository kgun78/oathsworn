--!strict
-- Layer 2 unit tests: square positions, merged runs and the hero's start square.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomGeometryShapes = require("../src/Shared/Core/RoomGeometryShapes")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local grid = assert(RoomMapParser.parse("T", { Levels = { { "##.", "...", "..#" } } }).data)

local function testPositionIsCentred()
	local x, z = RoomGeometryShapes.position(grid, 2, 2, 4)
	assertTrue(x == 0 and z == 0, "middle square is the origin")
	x, z = RoomGeometryShapes.position(grid, 1, 1, 4)
	assertTrue(x == -4 and z == -4, "row 1 is north-west")
end

local function testRunsMerge()
	local runs = RoomGeometryShapes.runs(grid, function(kind)
		return kind == "wall"
	end)
	assertTrue(#runs == 2 and runs[1].length == 2, "neighbours merge")
	assertTrue(runs[2].col == 3 and runs[2].length == 1, "a run may end at the edge")
end

local function testStartSquare()
	local doorway = { cells = { { col = 10, row = 1 } }, outX = 0, outZ = -1 }
	local col, row = RoomGeometryShapes.startSquare({ grid = grid, doorways = { doorway } })
	assertTrue(col == 10 and row == 3, "two squares inside the door")
end

testPositionIsCentred()
testRunsMerge()
testStartSquare()

print("ALL ROOM GEOMETRY TESTS PASSED!")
return true
