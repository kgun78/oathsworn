-- Unit tests for Core/CombatAttacks.

local CombatAttacks = require("../src/Shared/Core/CombatAttacks")

local RULES = {
	primaryRange = 8,
	primaryAttackCooldown = 0.4,
	comboResetWindow = 1,
	comboStepDamage = { 10, 20 },
	comboStepFervorGain = { 5, 7 },
	staticSurgeFervorCost = 30,
	staticSurgeBaseDamage = 40,
	staticSurgeRange = 12,
	staticSurgeCooldown = 3,
}
local HERE, FAR = { x = 0, z = 0 }, { x = 100, z = 0 }

local function newState()
	return {
		fervor = 30,
		maxFervor = 100,
		attunementMultiplier = 1,
		rallyCharges = 2,
		maxRallyCharges = 2,
		comboStep = 0,
		comboResetTimer = 0,
		primaryCooldownRemaining = 0,
		qCooldownRemaining = 0,
	}
end

local function testPrimaryStartsCombo()
	local state = newState()

	local result = CombatAttacks.tryPrimaryAttack(state, HERE, HERE, RULES)

	assert(result.success and result.damageDealt == 10 and state.fervor == 35, "First step")
	assert(state.comboStep == 1 and state.primaryCooldownRemaining == 0.4, "Combo advances")
end

local function testSurgeSpendsFervor()
	local state = newState()

	local result = CombatAttacks.tryCastStaticSurge(state, HERE, HERE, RULES)

	assert(result.success and result.damageDealt == 40 and state.fervor == 0, "Spends the cost")
end

local function testOutOfRangeChangesNothing()
	local state = newState()

	assert(CombatAttacks.tryPrimaryAttack(state, HERE, FAR, RULES).reason == "OUT_OF_RANGE", "Primary blocked")
	assert(CombatAttacks.tryCastStaticSurge(state, HERE, FAR, RULES).reason == "OUT_OF_RANGE", "Surge blocked")
	assert(state.fervor == 30 and state.comboStep == 0, "State untouched")
end

testPrimaryStartsCombo()
testSurgeSpendsFervor()
testOutOfRangeChangesNothing()

print("ALL COMBAT ATTACK TESTS PASSED!")
return true
