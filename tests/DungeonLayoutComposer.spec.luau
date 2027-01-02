--!strict
-- Layer 2 unit tests: many seeds, solo and party, each give a full chain without repeats.

local DungeonLayoutComposer = require("../src/Shared/Core/DungeonLayoutComposer")
local CONFIG =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").layout(require("../src/Shared/Data/DungeonLayoutConfig"))
local Fixtures = require("./helpers/DungeonFixtures")

local SEEDS = 60
local LIBRARY = Fixtures.library()

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function describe(layout: { any }): string
	local parts = {}
	for _, placement in ipairs(layout) do
		local origin = placement.origin
		table.insert(
			parts,
			string.format(
				"%s/%d%s@%d,%d",
				placement.name,
				placement.turns,
				tostring(placement.mirrored),
				origin.col,
				origin.row
			)
		)
	end
	return table.concat(parts, " ")
end

local function testEverySeedGivesAFullDungeon()
	for _, party in ipairs({ 1, 4 }) do
		for seed = 1, SEEDS do
			local result = DungeonLayoutComposer.compose(LIBRARY, seed, party, CONFIG)
			local layout =
				assert(result.data, string.format("seed %d, party %d: %s", seed, party, tostring(result.message)))
			assertTrue(#layout == #CONFIG.sequence, "one room per step")
			assertTrue(layout[1].name == "Start" and layout[#layout].name == "Boss", "starts and ends right")
			local seen = {}
			for index, placement in ipairs(layout) do
				assertTrue(not seen[placement.name], "no repeats")
				seen[placement.name] = true
				assertTrue((index == 1) == (#placement.entry == 0), "every later room has a way in")
				assertTrue((index == #layout) == (#placement.exit == 0), "every earlier room has a way on")
			end
		end
	end
end

local function testSizesFollowTheParty()
	local solo = assert(DungeonLayoutComposer.compose(LIBRARY, 3, 1, CONFIG).data)
	for _, placement in ipairs(solo) do
		assertTrue(placement.name ~= "AgoraRoom" and placement.name ~= "MarshRoom", "solo has no big rooms")
	end
end

-- Every combat room should turn up somewhere, solo or in a party, sometimes mirrored.
local function testEveryRoomAndMirrorAppear()
	local seen, mirrored = {}, false
	for seed = 1, SEEDS do
		for _, party in ipairs({ 1, 4 }) do
			for _, placement in ipairs(assert(DungeonLayoutComposer.compose(LIBRARY, seed, party, CONFIG).data)) do
				seen[placement.name] = true
				mirrored = mirrored or placement.mirrored
			end
		end
	end
	for _, item in ipairs(LIBRARY) do
		assertTrue(seen[item.name], item.name .. " never appears")
	end
	assertTrue(mirrored, "mirror images are used")
end

local function testSeedsRepeatAndVary()
	local first = describe(assert(DungeonLayoutComposer.compose(LIBRARY, 11, 1, CONFIG).data))
	local again = describe(assert(DungeonLayoutComposer.compose(LIBRARY, 11, 1, CONFIG).data))
	local other = describe(assert(DungeonLayoutComposer.compose(LIBRARY, 12, 1, CONFIG).data))
	assertTrue(first == again, "same seed, same dungeon")
	assertTrue(first ~= other, "another seed differs")
end

local function testTooFewRoomsIsReported()
	local result = DungeonLayoutComposer.compose({ LIBRARY[1] }, 1, 1, CONFIG)
	assertTrue(not result.ok and result.code == "NO_LAYOUT", "reports instead of looping")
end

testEverySeedGivesAFullDungeon()
testSizesFollowTheParty()
testEveryRoomAndMirrorAppear()
testSeedsRepeatAndVary()
testTooFewRoomsIsReported()

print("ALL DUNGEON LAYOUT TESTS PASSED!")
return true
