--!strict
-- Layer 2 (Core - Single Responsibility): charge-based Rally healing and the damage
-- that recharges it.

-- selene: allow(incorrect_standard_library_use)
local CombatTypes = require("./CombatTypes")
-- selene: allow(incorrect_standard_library_use)
local CombatIntents = require("./CombatIntents")
-- selene: allow(incorrect_standard_library_use)
local CombatResults = require("./CombatResults")

type CombatState = CombatTypes.CombatState
type CombatRules = CombatTypes.CombatRules
type ActionResult = CombatTypes.ActionResult

local CombatRally = {}

-- Credits damage dealt toward a spent charge; returns true when one is restored.
function CombatRally.recordDamage(state: CombatState, damage: number, rules: CombatRules): boolean
	if damage <= 0 or state.rallyCharges >= state.maxRallyCharges then
		return false
	end

	state.rallyDamageProgress += damage
	if state.rallyDamageProgress >= rules.rallyDamageRechargeGoal then
		state.rallyCharges += 1
		state.rallyDamageProgress -= rules.rallyDamageRechargeGoal
		if state.rallyCharges >= state.maxRallyCharges then
			state.rallyDamageProgress = 0
		end
		return true
	end

	return false
end

-- Validates and executes Rally (charge-based Vitality heal).
function CombatRally.tryRally(state: CombatState, rules: CombatRules): ActionResult
	if state.rallyCooldownRemaining > 0 then
		return CombatResults.fail(CombatIntents.RALLY, "ON_COOLDOWN")
	end
	if state.rallyCharges < 1 then
		return CombatResults.fail(CombatIntents.RALLY, "NO_CHARGES")
	end
	if state.vitality >= state.maxVitality then
		return CombatResults.fail(CombatIntents.RALLY, "FULL_VITALITY")
	end

	state.rallyCharges -= 1
	state.rallyCooldownRemaining = rules.rallyCooldownSeconds

	local healAmount = math.floor(state.maxVitality * rules.rallyHealPercent)
	local prevVitality = state.vitality
	state.vitality = math.min(state.maxVitality, state.vitality + healAmount)

	return {
		success = true,
		action = CombatIntents.RALLY,
		reason = nil,
		damageDealt = 0,
		healingDone = state.vitality - prevVitality,
		fervorDelta = 0,
		comboStepExecuted = nil,
		rallyChargeRestored = false,
	}
end

return CombatRally
