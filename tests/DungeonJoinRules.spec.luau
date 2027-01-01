--!strict
-- Layer 2 unit tests: doorways meeting, mismatched widths and overlap.

local DungeonJoinRules = require("../src/Shared/Core/DungeonJoinRules")
local RoomMapParser = require("../src/Shared/Core/RoomMapParser")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- A three-wide doorway facing east and a two-wide one facing west.
local EAST = { cells = { { col = 10, row = 4 }, { col = 10, row = 5 }, { col = 10, row = 6 } }, outX = 1, outZ = 0 }
local WEST = { cells = { { col = 1, row = 2 }, { col = 1, row = 3 } }, outX = -1, outZ = 0 }

local function testDoorwaysMeet()
	local join = assert(DungeonJoinRules.join(EAST, { col = 0, row = 0 }, WEST))
	assertTrue(join.origin.col == 10 and join.origin.row == 2, "placed wall to wall, lined up")
	assertTrue(#join.exit == 2 and #join.entry == 2, "the narrower width wins")
	assertTrue(DungeonJoinRules.join(EAST, { col = 0, row = 0 }, EAST) == nil, "must face each other")
end

local function testOverlap()
	local grid = assert(RoomMapParser.parse("T", { Levels = { { "## ", "###" } } }).data)
	local occupied = {}
	DungeonJoinRules.mark(occupied, grid, { col = 0, row = 0 }, true)
	assertTrue(not DungeonJoinRules.fits(occupied, grid, { col = 1, row = 0 }), "overlap is refused")
	assertTrue(DungeonJoinRules.fits(occupied, grid, { col = 3, row = 0 }), "side by side is fine")
	DungeonJoinRules.mark(occupied, grid, { col = 0, row = 0 }, false)
	assertTrue(next(occupied) == nil, "squares are freed")
end

testDoorwaysMeet()
testOverlap()

print("ALL DUNGEON JOIN TESTS PASSED!")
return true
