-- Unit tests for Core/CombatResults.

local CombatResults = require("../src/Shared/Core/CombatResults")

local function testFailureDoesNothing()
	local result = CombatResults.fail("RALLY", "NO_CHARGES")

	assert(result.success == false and result.action == "RALLY" and result.reason == "NO_CHARGES", "Says why")
	assert(result.damageDealt == 0 and result.healingDone == 0 and result.fervorDelta == 0, "Changes nothing")
	assert(result.rallyChargeRestored == false, "Restores no charge")
end

testFailureDoesNothing()

print("ALL COMBAT RESULT TESTS PASSED!")
return true
