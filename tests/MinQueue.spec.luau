--!strict
-- Layer 2 unit tests: items come back lowest score first.

local MinQueue = require("../src/Shared/Core/MinQueue")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testLowestFirst()
	local queue = MinQueue.new() :: MinQueue.Queue<number>
	for _, value in ipairs({ 5, 2, 9, 1, 7, 3, 8, 4, 6, 2 }) do
		MinQueue.push(queue, value, value)
	end
	local last = 0
	for _ = 1, 10 do
		local value = assert(MinQueue.pop(queue))
		assertTrue(value >= last, "in order")
		last = value
	end
	assertTrue(MinQueue.pop(queue) == nil, "then empty")
end

testLowestFirst()

print("ALL MIN QUEUE TESTS PASSED!")
return true
