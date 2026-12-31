--!strict
-- Automated unit tests for CombatController (3-hit combo, Fervor, Static Surge, and Rally charges).

local CombatController = require("../src/Shared/Core/CombatController")

local rules = {
	maxVitality = 200,
	startingVitality = 100,
	maxFervor = 100,
	startingFervor = 0,
	maxRallyCharges = 2,
	rallyHealPercent = 0.35,
	rallyCooldownSeconds = 1.5,
	rallyDamageRechargeGoal = 100,
	primaryRange = 9.0,
	primaryAttackCooldown = 0.5,
	comboResetWindow = 1.5,
	comboStepDamage = { 25, 35, 50 },
	comboStepFervorGain = { 15, 20, 25 },
	staticSurgeFervorCost = 35,
	staticSurgeBaseDamage = 120,
	staticSurgeRange = 18.0,
	staticSurgeCooldown = 4.0,
}

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local ORIGIN = { x = 0, z = 0 }
local DUMMY = { x = 0, z = -5 }

-- Each test starts from its own fresh hero so none depends on another's leftovers.
local function newState()
	return CombatController.new(rules, 1.0)
end

-- Waits out the attack cooldown (still inside the combo window) and swings.
local function swingAfter(state, seconds: number)
	CombatController.step(state, seconds)
	return CombatController.tryPrimaryAttack(state, ORIGIN, DUMMY, rules)
end

local function testComboBuildsFervor()
	local state = newState()
	local hit1 = CombatController.tryPrimaryAttack(state, ORIGIN, DUMMY, rules)
	assertTrue(hit1.success and hit1.comboStepExecuted == 1 and hit1.damageDealt == 25, "Hit 1 deals 25 damage")
	assertTrue(state.fervor == 15, "Hit 1 builds 15 Fervor")
	local hit2 = swingAfter(state, 0.6)
	assertTrue(hit2.success and hit2.comboStepExecuted == 2 and hit2.damageDealt == 35, "Hit 2 deals 35 damage")
	assertTrue(state.fervor == 35, "Hit 2 builds Fervor to 35")
end

local function testSurgeSpendsFervor()
	local state = newState()
	state.fervor = 35
	local surge = CombatController.tryCastStaticSurge(state, ORIGIN, DUMMY, rules)
	assertTrue(surge.success and surge.damageDealt == 120, "Static Surge deals 120 damage")
	assertTrue(state.fervor == 0, "Static Surge spends 35 Fervor")
end

local function testRallyHealsAndSpendsACharge()
	local state = newState()
	local rally = CombatController.tryRally(state, rules)
	assertTrue(rally.success and rally.healingDone == 70, "Rally heals 35% of 200 (70 Vitality)")
	assertTrue(state.vitality == 170 and state.rallyCharges == 1, "Vitality is 170 and 1 Rally charge remains")
end

-- The three combo hits deal 25 + 35 + 50 = 110, past the 100 recharge goal.
local function testDamageRestoresARallyCharge()
	local state = newState()
	CombatController.tryRally(state, rules)
	swingAfter(state, 0)
	swingAfter(state, 1.0)
	local finisher = swingAfter(state, 1.0)
	assertTrue(finisher.comboStepExecuted == 3 and finisher.damageDealt == 50, "Hit 3 finisher deals 50 damage")
	assertTrue(
		finisher.rallyChargeRestored == true and state.rallyCharges == 2,
		"Dealing 100+ damage restores Rally charge"
	)
end

testComboBuildsFervor()
testSurgeSpendsFervor()
testRallyHealsAndSpendsACharge()
testDamageRestoresARallyCharge()

print("ALL COMBAT CONTROLLER TESTS PASSED!")
return true
