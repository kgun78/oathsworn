--!strict
-- Automated unit test executed via the `lune` CLI outside of Roblox Studio.

-- Loads the pure Core module using a relative file path.
local ZeusStaticSurge = require("../src/Shared/Core/ZeusStaticSurge")

-- Helper function that throws an error (failing the test run) if `actual` does not match `expected`.
local function assertEqual(actual: any, expected: any, label: string)
	if actual ~= expected then
		error(string.format("[FAIL] %s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

-- Test Case 1: Happy Path
-- Casts from (0, 0) to (10, 0) with 100 Fervor and a 1.5x Attunement multiplier.
local state = { fervor = 100, maxFervor = 100, cooldownRemaining = 0 }
local res = ZeusStaticSurge.execute({ x = 0, z = 0 }, { x = 10, z = 0 }, state, 1.5)

assertEqual(res.success, true, "Valid strike succeeds")
assertEqual(res.damageDealt, 180, "Damage scales by Attunement (120 * 1.5)")
assertEqual(state.fervor, 65, "Fervor deducted (100 - 35)")

-- Test Case 2: Out-of-Range Validation
-- Casts at a target 30 studs away (exceeding MAX_RANGE of 18) and verifies no Fervor is wasted.
local farState = { fervor = 100, maxFervor = 100, cooldownRemaining = 0 }
local farRes = ZeusStaticSurge.execute({ x = 0, z = 0 }, { x = 30, z = 0 }, farState, 1.0)

assertEqual(farRes.success, false, "Out of range blocked")
assertEqual(farRes.reason, "OUT_OF_RANGE", "Correct failure reason")
assertEqual(farState.fervor, 100, "No Fervor spent on failed cast")

-- If neither assertion threw an error, print confirmation to the terminal.
print("ALL ZEUS STATIC SURGE TESTS PASSED!")
return true
