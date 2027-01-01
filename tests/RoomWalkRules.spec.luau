--!strict
-- Layer 2 unit tests: world points to squares, what is open or slow, and straight lines.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomWalkRules = require("../src/Shared/Core/RoomWalkRules")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- 7x5 room with a wall block in the middle and mud on the right.
local ROWS = { "#######", "#...,.#", "#.#.,.#", "#...,.#", "#######" }
local walk = RoomWalkRules.new(assert(RoomMapParser.parse("T", { Levels = { ROWS } }).data), 4)

local function testSquares()
	local centre = RoomWalkRules.centre(walk, 2, 2)
	local col, row = RoomWalkRules.cellOf(walk, centre.x + 1, centre.z - 1)
	assertTrue(col == 2 and row == 2, "a point maps back to its square")
	assertTrue(not RoomWalkRules.isOpen(walk, 3, 3), "the block is closed")
	local mud = RoomWalkRules.centre(walk, 5, 2)
	assertTrue(RoomWalkRules.isSlowAt(walk, mud.x, mud.z), "mud is slow")
end

local function testLinesAndNearest()
	local left, right = RoomWalkRules.centre(walk, 2, 3), RoomWalkRules.centre(walk, 4, 3)
	assertTrue(not RoomWalkRules.lineClear(walk, left, right, 1.5, true), "the block is in the way")
	local top = RoomWalkRules.centre(walk, 2, 2)
	local far = RoomWalkRules.centre(walk, 6, 2)
	assertTrue(RoomWalkRules.lineClear(walk, top, far, 1.5, true), "the top row is clear")
	assertTrue(not RoomWalkRules.lineClear(walk, top, far, 1.5, false), "unless mud counts")
	local block = RoomWalkRules.centre(walk, 3, 3)
	local moved = RoomWalkRules.nearestOpen(walk, block, 1.5)
	assertTrue(RoomWalkRules.isClear(walk, moved.x, moved.z, 1.5), "a blocked point moves out")
end

testSquares()
testLinesAndNearest()

print("ALL ROOM WALK RULES TESTS PASSED!")
return true
