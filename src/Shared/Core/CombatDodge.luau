--!strict
-- Layer 2 (Core - Single Responsibility): the server's own record of a hero's dodge. The
-- player's device moves the hero; only this decides whether a hit is ignored.

-- selene: allow(incorrect_standard_library_use)
local CombatTypes = require("./CombatTypes")
-- selene: allow(incorrect_standard_library_use)
local CombatIntents = require("./CombatIntents")
-- selene: allow(incorrect_standard_library_use)
local CombatResults = require("./CombatResults")
-- selene: allow(incorrect_standard_library_use)
local MovementDodge = require("./MovementDodge")

type CombatState = CombatTypes.CombatState
type CombatRules = CombatTypes.CombatRules
type ActionResult = CombatTypes.ActionResult

local CombatDodge = {}

-- Runs the protection window down and recharges spent charges.
function CombatDodge.step(state: CombatState, dt: number)
	state.dodgeProtectionRemaining = math.max(0, state.dodgeProtectionRemaining - dt)
	-- The same recharge the player's device runs; the field names match.
	MovementDodge.recharge(state :: any, dt)
end

-- Spends a charge and starts the protection window. A charge due within the grace period
-- counts, because a request can arrive slightly sooner than the one before it did.
function CombatDodge.tryDodge(state: CombatState, rules: CombatRules): ActionResult
	if state.dodgeCharges >= 1 then
		state.dodgeCharges -= 1
	elseif state.dodgeRechargeDuration - state.dodgeRechargeTimer <= rules.dodgeGraceSeconds then
		-- Take the nearly finished charge early; the debt keeps the long-run rate the same.
		state.dodgeRechargeTimer -= state.dodgeRechargeDuration
	else
		return CombatResults.fail(CombatIntents.DODGE, "NO_CHARGES")
	end
	state.dodgeProtectionRemaining = rules.dodgeProtectionSeconds
	return CombatResults.succeed(CombatIntents.DODGE)
end

function CombatDodge.isProtected(state: CombatState): boolean
	return state.dodgeProtectionRemaining > 0
end

return CombatDodge
