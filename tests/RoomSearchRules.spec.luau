--!strict
-- Layer 2 unit tests: the square search goes round walls and prefers dry ground.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomWalkRules = require("../src/Shared/Core/RoomWalkRules")
local RoomSearchRules = require("../src/Shared/Core/RoomSearchRules")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function build(rows: { string })
	return RoomWalkRules.new(assert(RoomMapParser.parse("T", { Levels = { rows } }).data), 4)
end

local function search(walk: any, fromCol: number, toCol: number)
	local from, to = RoomWalkRules.centre(walk, fromCol, 3), RoomWalkRules.centre(walk, toCol, 3)
	return RoomSearchRules.find(walk, from, to, 2)
end

local function testGoesRoundAWall()
	local walk = build({ "#######", "#.....#", "#..#..#", "#..#..#", "#######" })
	local squares = assert(search(walk, 3, 5))
	local usedTop = false
	for _, point in ipairs(squares) do
		local col, row = RoomWalkRules.cellOf(walk, point.x, point.z)
		assertTrue(RoomWalkRules.isOpen(walk, col, row), "never through the wall")
		usedTop = usedTop or row == 2
	end
	assertTrue(usedTop, "it goes over the top")
end

local function testAvoidsMudWhenItCan()
	local walk = build({ "#######", "#.....#", "#.,,,.#", "#.....#", "#######" })
	for _, point in ipairs(assert(search(walk, 2, 6))) do
		assertTrue(not RoomWalkRules.isSlowAt(walk, point.x, point.z), "stays dry")
	end
end

local function testNoWayThrough()
	local walk = build({ "#######", "#..#..#", "#..#..#", "#..#..#", "#######" })
	assertTrue(search(walk, 2, 6) == nil, "sealed off")
end

testGoesRoundAWall()
testAvoidsMudWhenItCan()
testNoWayThrough()

print("ALL ROOM SEARCH RULES TESTS PASSED!")
return true
