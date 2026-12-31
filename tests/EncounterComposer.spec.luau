--!strict
-- Unit tests for EncounterComposer: fixed spawns, seeded pools and dungeon errors.

local EncounterComposer = require("../src/Shared/Core/EncounterComposer")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function isEnemy(id: string): boolean
	return id == "A" or id == "B" or id == "Boss"
end

local function newDungeon(): EncounterComposer.DungeonRules
	local positions = {}
	for i = 1, 8 do
		positions[i] = { x = i, z = 0 }
	end
	return {
		id = "D",
		rooms = {
			{ id = "One", spawns = { { pool = { "A", "B" }, count = 8, positions = positions } } },
			{ id = "Two", spawns = { { enemyId = "Boss", position = { x = 0, z = 9 }, boss = true } } },
		},
	}
end

-- Joins the chosen enemy ids so two runs can be compared.
local function roster(seed: number): string
	local result = EncounterComposer.compose(newDungeon(), seed, isEnemy)
	local ids = {}
	for _, placement in ipairs(result.data or {}) do
		table.insert(ids, placement.enemyId)
	end
	return table.concat(ids, ",")
end

local function testSameSeedSameDungeon()
	assertTrue(roster(42) == roster(42), "Seed reproduces the roster")
end

local function testSeedsVaryThePool()
	local seen = {}
	local variants = 0
	for seed = 1, 20 do
		local value = roster(seed)
		if not seen[value] then
			seen[value] = true
			variants += 1
		end
	end
	assertTrue(variants > 10, "Nearby seeds give different rosters")
end

local function testBossIsFixedAndIdsUnique()
	local placements = EncounterComposer.compose(newDungeon(), 7, isEnemy).data or {}
	local ids = {}
	for _, placement in ipairs(placements) do
		assertTrue(not ids[placement.instanceId], "Instance ids are unique")
		ids[placement.instanceId] = true
	end
	local last = placements[#placements]
	assertTrue(#placements == 9 and last.enemyId == "Boss" and last.boss, "Boss is always last room")
end

local function testBadSpawnIsReported()
	local dungeon = newDungeon()
	dungeon.rooms[1].spawns[1].count = 99

	local result = EncounterComposer.compose(dungeon, 1, isEnemy)

	assertTrue(not result.ok and result.code == "INVALID_DUNGEON", "Too few positions is rejected")
end

testSameSeedSameDungeon()
testSeedsVaryThePool()
testBossIsFixedAndIdsUnique()
testBadSpawnIsReported()

print("ALL ENCOUNTER COMPOSER TESTS PASSED!")
return true
