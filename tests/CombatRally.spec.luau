-- Unit tests for Core/CombatRally.

local CombatRally = require("../src/Shared/Core/CombatRally")

local RULES = { rallyDamageRechargeGoal = 100, rallyCooldownSeconds = 5, rallyHealPercent = 0.25 }

local function newState()
	return {
		vitality = 50,
		maxVitality = 200,
		rallyCharges = 1,
		maxRallyCharges = 2,
		rallyCooldownRemaining = 0,
		rallyDamageProgress = 0,
	}
end

local function testDamageRestoresACharge()
	local state = newState()

	assert(CombatRally.recordDamage(state, 60, RULES) == false, "Below the goal")
	assert(CombatRally.recordDamage(state, 60, RULES) == true, "Goal reached")
	assert(state.rallyCharges == 2 and state.rallyDamageProgress == 0, "Full charges drop the overflow")
end

local function testRallyHealsAndSpends()
	local state = newState()

	local result = CombatRally.tryRally(state, RULES)

	assert(result.success and result.healingDone == 50 and state.vitality == 100, "Heals a quarter")
	assert(state.rallyCharges == 0 and state.rallyCooldownRemaining == 5, "Spends and cools down")
end

local function testRallyBlockedWithoutCharges()
	local state = newState()
	state.rallyCharges = 0

	assert(CombatRally.tryRally(state, RULES).reason == "NO_CHARGES", "Blocked")
	assert(state.vitality == 50, "No healing")
end

testDamageRestoresACharge()
testRallyHealsAndSpends()
testRallyBlockedWithoutCharges()

print("ALL COMBAT RALLY TESTS PASSED!")
return true
