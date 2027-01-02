--!strict
-- Layer 2 unit tests: rectangle sizes in either orientation, and L outlines.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomShapeRules = require("../src/Shared/Core/RoomShapeRules")
local CONFIG =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").shapes(require("../src/Shared/Data/RoomShapeConfig"))

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- A box of floor with a blank rectangle cut from its top-right corner.
local function grid(width: number, height: number, blankWidth: number, blankHeight: number)
	local rows = {}
	for row = 1, height do
		local blank = if row <= blankHeight then blankWidth else 0
		table.insert(rows, string.rep(".", width - blank) .. string.rep(" ", blank))
	end
	return assert(RoomMapParser.parse("T", { Levels = { rows } }).data)
end

local function testRectanglesMayBeTurned()
	assertTrue(RoomShapeRules.problem(grid(20, 25, 0, 0), "RectangleShort", CONFIG) == nil, "tall")
	assertTrue(RoomShapeRules.problem(grid(25, 20, 0, 0), "RectangleShort", CONFIG) == nil, "wide")
end

local function testLShapes()
	assertTrue(RoomShapeRules.problem(grid(25, 25, 13, 11), "LMedium", CONFIG) == nil, "good L")
	assertTrue(RoomShapeRules.problem(grid(25, 25, 18, 11), "LMedium", CONFIG) ~= nil, "arm too thin")
	assertTrue(RoomShapeRules.problem(grid(26, 25, 13, 11), "LMedium", CONFIG) ~= nil, "too big")
end

testRectanglesMayBeTurned()
testLShapes()

print("ALL ROOM SHAPE RULES TESTS PASSED!")
return true
