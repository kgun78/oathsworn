--!strict
-- Layer 2 unit tests: closed walls and which way each doorway faces.

local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local RoomEdgeRules = require("../src/Shared/Core/RoomEdgeRules")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function check(rows: { string })
	return RoomEdgeRules.check(assert(RoomMapParser.parse("T", { Levels = { rows } }).data))
end

local function testDoorwayDirection()
	local doorways = assert(check({ "####", "#..D", "#..D", "####" }))
	assertTrue(#doorways == 1 and #doorways[1].cells == 2, "one doorway of two squares")
	assertTrue(doorways[1].outX == 1 and doorways[1].outZ == 0, "it faces east")
end

local function testDiagonalLeak()
	local _, problem = check({ "#### ", "#..# ", "#..##", "#...#", "#####" })
	assertTrue(problem == nil, "a closed L is fine")
	local _, leak = check({ "#### ", "#..# ", "#...#", "#...#", "#####" })
	assertTrue(leak ~= nil, "a corner gap is a leak")
end

testDoorwayDirection()
testDiagonalLeak()

print("ALL ROOM EDGE RULES TESTS PASSED!")
return true
