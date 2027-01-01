--!strict
-- Layer 2 unit tests: reading a text map into cells and marks.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testRowsRoundTrip()
	local rows = { "#D~", ".,#", "  #" }
	local grid = assert(RoomMapParser.parse("T", { Levels = { rows } }).data)
	local again = RoomMapParser.rows(grid)
	assertTrue(again[1] == rows[1] and again[2] == rows[2] and again[3] == rows[3], "rows survive")
end

local function testReadsCellsAndMarks()
	local result = RoomMapParser.parse("T", { Levels = { { "#D~", ".MR" } } })
	local grid = assert(result.data, result.message)
	assertTrue(grid.width == 3 and grid.height == 2, "size comes from the rows")
	assertTrue(RoomMapParser.cellAt(grid, 2, 1) == "door", "D is a door")
	assertTrue(RoomMapParser.cellAt(grid, 3, 1) == "pit", "~ is a pit")
	assertTrue(grid.marks.melee[1].col == 2 and grid.marks.ranged[1].col == 3, "spawns are marked")
	assertTrue(RoomMapParser.cellAt(grid, 9, 9) == "void", "off the map is outside")
end

local function testLegendLetters()
	local room = { Legend = { B = { Blocks = true } }, Levels = { { ".B" } } }
	local grid = assert(RoomMapParser.parse("T", room).data)
	assertTrue(RoomMapParser.cellAt(grid, 2, 1) == "wall", "a blocking legend letter is a wall")
end

local function testRejectsBadMaps()
	local unknown = RoomMapParser.parse("T", { Levels = { { ".Z" } } })
	assertTrue(not unknown.ok and string.find(unknown.message :: string, "column 2") ~= nil, "names the place")
	assertTrue(not RoomMapParser.parse("T", { Levels = { { "..", "." } } }).ok, "uneven rows")
	assertTrue(not RoomMapParser.parse("T", { Levels = {} }).ok, "no map")
end

testRowsRoundTrip()
testReadsCellsAndMarks()
testLegendLetters()
testRejectsBadMaps()

print("ALL ROOM MAP PARSER TESTS PASSED!")
return true
