--!strict
-- Pins the wire values: client and server must keep agreeing on them.

local CombatIntents = require("../src/Shared/Core/CombatIntents")

local function testWireValues()
	assert(CombatIntents.PRIMARY_ATTACK == "PRIMARY_ATTACK", "Primary attack")
	assert(CombatIntents.SURGE == "CAST_Q", "Surge")
	assert(CombatIntents.RALLY == "RALLY", "Rally")
	assert(CombatIntents.TARGET_SELECT == "TARGET_SELECT", "Target select")
	assert(CombatIntents.TARGET_CLEAR == "TARGET_CLEAR", "Target clear")
end

testWireValues()

print("ALL COMBAT INTENT TESTS PASSED!")
return true
