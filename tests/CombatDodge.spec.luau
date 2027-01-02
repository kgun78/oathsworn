--!strict
-- Layer 2 unit tests: the protection window, charges, recharge, spam and the grace period.

local CombatController = require("../src/Shared/Core/CombatController")
local CombatDodge = require("../src/Shared/Core/CombatDodge")

-- Only the fields dodging reads; the rest of the rules do not matter here.
local RULES = {
	maxDodgeCharges = 1,
	dodgeRechargeSeconds = 4,
	dodgeProtectionSeconds = 0.4,
	dodgeGraceSeconds = 0.1,
	maxRallyCharges = 1,
	startingVitality = 100,
	maxVitality = 100,
	startingFervor = 0,
	maxFervor = 100,
} :: any

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testProtectionExpires()
	local state = CombatController.new(RULES)
	assertTrue(not CombatDodge.isProtected(state), "unprotected at rest")
	assertTrue(CombatDodge.tryDodge(state, RULES).success, "dodges")
	CombatController.step(state, 0.39)
	assertTrue(CombatDodge.isProtected(state), "still protected")
	CombatController.step(state, 0.02)
	assertTrue(not CombatDodge.isProtected(state), "then not")
end

local function testSpamGrantsNothing()
	local state = CombatController.new(RULES)
	CombatDodge.tryDodge(state, RULES)
	CombatController.step(state, 0.5)
	local result = CombatDodge.tryDodge(state, RULES)
	assertTrue(not result.success and result.reason == "NO_CHARGES", "no charge left")
	assertTrue(not CombatDodge.isProtected(state), "and no protection")
end

local function testRechargeAndGrace()
	local state = CombatController.new(RULES)
	CombatDodge.tryDodge(state, RULES)
	CombatController.step(state, 3.8)
	assertTrue(not CombatDodge.tryDodge(state, RULES).success, "0.2 seconds early is too early")
	CombatController.step(state, 0.15)
	assertTrue(CombatDodge.tryDodge(state, RULES).success, "0.05 seconds early is allowed")
	CombatController.step(state, 4)
	assertTrue(state.dodgeCharges == 0, "the early charge is paid back")
	CombatController.step(state, 0.06)
	assertTrue(state.dodgeCharges == 1, "then the next one arrives")
end

testProtectionExpires()
testSpamGrantsNothing()
testRechargeAndGrace()

print("ALL COMBAT DODGE TESTS PASSED!")
return true
