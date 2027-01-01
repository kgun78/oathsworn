--!strict
-- Layer 2 unit tests: a 2x2 body must be able to reach every open square.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomPathRules = require("../src/Shared/Core/RoomPathRules")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function problem(rows: { string }): string?
	return RoomPathRules.problem(assert(RoomMapParser.parse("T", { Levels = { rows } }).data))
end

local function testOpenRoomPasses()
	assertTrue(problem({ "#DD#", "#..#", "#..#", "####" }) == nil, "all reachable")
end

local function testNarrowGapFails()
	assertTrue(problem({ "#DD###", "#..#.#", "#....#", "######" }) ~= nil, "1-wide nook")
	assertTrue(problem({ "######", "#....#", "######" }) ~= nil, "no doorway")
end

testOpenRoomPasses()
testNarrowGapFails()

print("ALL ROOM PATH RULES TESTS PASSED!")
return true
