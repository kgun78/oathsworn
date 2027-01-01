--!strict
-- Layer 2 (Core): repeatable random numbers. The same seed always gives the same sequence,
-- so a dungeon and its enemies can be rebuilt on any machine.

-- Park-Miller minimal standard generator; the products stay exact in doubles.
local MODULUS = 2147483647
local MULTIPLIER = 48271
local WARMUP_STEPS = 3 -- Decorrelates nearby seeds

-- Returns an integer from 1 to `count`.
export type Roll = (count: number) -> number

local SeededRandom = {}

function SeededRandom.new(seed: number): Roll
	local state = math.floor(math.abs(seed)) % (MODULUS - 1) + 1
	for _ = 1, WARMUP_STEPS do
		state = (state * MULTIPLIER) % MODULUS
	end
	return function(count: number): number
		state = (state * MULTIPLIER) % MODULUS
		return state % count + 1
	end
end

-- A shuffled copy; the original is left alone.
function SeededRandom.shuffled<T>(list: { T }, roll: Roll): { T }
	local copy: { T } = { unpack(list) }
	for index = #copy, 2, -1 do
		local other = roll(index)
		copy[index], copy[other] = copy[other], copy[index]
	end
	return copy
end

return SeededRandom
