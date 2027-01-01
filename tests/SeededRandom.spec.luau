--!strict
-- Layer 2 unit tests: repeatable rolls and shuffles.

local SeededRandom = require("../src/Shared/Core/SeededRandom")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testSameSeedSameRolls()
	local first, second = SeededRandom.new(42), SeededRandom.new(42)
	for _ = 1, 50 do
		local value = first(6)
		assertTrue(value == second(6), "rolls repeat")
		assertTrue(value >= 1 and value <= 6, "rolls stay in range")
	end
end

local function testShuffleKeepsEveryItem()
	local list = { 1, 2, 3, 4, 5 }
	local shuffled = SeededRandom.shuffled(list, SeededRandom.new(7))
	local total = 0
	for _, value in ipairs(shuffled) do
		total += value
	end
	assertTrue(#shuffled == 5 and total == 15, "nothing lost")
	assertTrue(list[1] == 1 and list[5] == 5, "original untouched")
end

testSameSeedSameRolls()
testShuffleKeepsEveryItem()

print("ALL SEEDED RANDOM TESTS PASSED!")
return true
