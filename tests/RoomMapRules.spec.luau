--!strict
-- Layer 2 unit tests: every rule that can reject a room, each by breaking one good room.

local RoomMapRules = require("../src/Shared/Core/RoomMapRules")
local CONFIG =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").shapes(require("../src/Shared/Data/RoomShapeConfig"))

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- A valid small square combat room: doorways north and south, three enemy spots.
local function goodRows(): { string }
	local rows = { "#########DD#########" }
	for _ = 2, 19 do
		table.insert(rows, "#..................#")
	end
	table.insert(rows, "#########DD#########")
	rows[5] = "#..M...M...R.......#"
	return rows
end

local function load(rows: { string }, kind: string?, shape: string?)
	local room = { Shape = shape or "SquareSmall", Kind = kind or "Combat", Levels = { rows } }
	return RoomMapRules.load("T", room, CONFIG)
end

-- Replaces one row and expects a message containing `expected`.
local function expectProblem(row: number, text: string, expected: string)
	local rows = goodRows()
	rows[row] = text
	local result = load(rows)
	assertTrue(not result.ok, "should reject: " .. expected)
	assertTrue(string.find(result.message :: string, expected, 1, true) ~= nil, tostring(result.message))
end

local function testAcceptsGoodRoom()
	local result = load(goodRows())
	assertTrue(result.ok, tostring(result.message))
	assertTrue(#(result.data :: any).doorways == 2, "both doorways are found")
end

local function testEdgesAndDoorways()
	expectProblem(3, "...................#", "outer edge")
	expectProblem(1, "####################", "at least 2 doorways")
	expectProblem(1, "#########D##########", "at least 2 squares wide")
	expectProblem(1, "DD##################", "straight outer wall")
end

local function testPathsAndContents()
	expectProblem(8, "####################", "cut off")
	expectProblem(8, "#########.##########", "cut off")
	expectProblem(5, "#..M...M...........#", "needs 3 enemy spots")
	expectProblem(6, "#......H...........#", "exactly one H")
	expectProblem(6, "#......*...........#", "rest room")
	expectProblem(6, "#..................", "row 6 is 19 wide")
end

local function testShapes()
	assertTrue(not load(goodRows(), "Combat", "SquareMedium").ok, "wrong size")
	assertTrue(not load(goodRows(), "Combat", "Triangle").ok, "unknown shape")
	assertTrue(not load(goodRows(), "Combat", "LMedium").ok, "an L needs a blank corner")
	assertTrue(not load(goodRows(), "Puzzle").ok, "unknown kind")
end

testAcceptsGoodRoom()
testEdgesAndDoorways()
testPathsAndContents()
testShapes()

print("ALL ROOM MAP RULES TESTS PASSED!")
return true
