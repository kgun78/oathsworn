--!strict
-- Layer 2 (Core - Single Responsibility): builds the results combat actions report.

-- selene: allow(incorrect_standard_library_use)
local CombatTypes = require("./CombatTypes")

local CombatResults = {}

-- A blocked action: nothing dealt, healed or spent, with the reason code.
function CombatResults.fail(action: string, reason: string): CombatTypes.ActionResult
	return {
		success = false,
		action = action,
		reason = reason,
		damageDealt = 0,
		healingDone = 0,
		fervorDelta = 0,
		comboStepExecuted = nil,
		rallyChargeRestored = false,
	}
end

return CombatResults
