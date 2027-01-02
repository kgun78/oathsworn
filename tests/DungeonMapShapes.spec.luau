--!strict
-- Layer 2 unit tests: the joined map is closed and every open square can be walked to.

local DungeonLayoutComposer = require("../src/Shared/Core/DungeonLayoutComposer")
local DungeonMapShapes = require("../src/Shared/Core/DungeonMapShapes")
local RoomPathRules = require("../src/Shared/Core/RoomPathRules")
local RoomMapParser = require("../src/Shared/Core/RoomMapParser")
local CONFIG =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").layout(require("../src/Shared/Data/DungeonLayoutConfig"))
local Fixtures = require("./helpers/DungeonFixtures")

local SEEDS = 20
local LIBRARY = Fixtures.library()

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- No floor, mud or pit may touch the outside.
local function isClosed(map: any): boolean
	for row = 1, map.height do
		for col = 1, map.width do
			local kind = RoomMapParser.cellAt(map, col, row)
			if kind ~= "void" and kind ~= "wall" then
				for dz = -1, 1 do
					for dx = -1, 1 do
						if RoomMapParser.cellAt(map, col + dx, row + dz) == "void" then
							return false
						end
					end
				end
			end
		end
	end
	return true
end

local function testDungeonsAreClosedAndWalkable()
	for _, party in ipairs({ 1, 4 }) do
		for seed = 1, SEEDS do
			local layout = assert(DungeonLayoutComposer.compose(LIBRARY, seed, party, CONFIG).data)
			local map = DungeonMapShapes.merge(layout)
			local label = string.format("seed %d, party %d", seed, party)
			local problem = RoomPathRules.problem(map)
			assertTrue(problem == nil, label .. ": " .. tostring(problem))
			assertTrue(isClosed(map), label .. " has a hole to the outside")
			assertTrue(#map.marks.hero == 1 and #map.marks.rest == 1, label .. " keeps its marks")
		end
	end
end

testDungeonsAreClosedAndWalkable()

print("ALL DUNGEON MAP TESTS PASSED!")
return true
