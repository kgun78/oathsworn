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

-- Test 1: 3-Hit Combo progression builds Fervor and wraps back to Hit 1
local state = CombatController.new(rules, 1.0)
local origin = { x = 0, z = 0 }
local dummy = { x = 0, z = -5 }

local hit1 = CombatController.tryPrimaryAttack(state, origin, dummy, rules)
assertTrue(hit1.success and hit1.comboStepExecuted == 1 and hit1.damageDealt == 25, "Hit 1 deals 25 damage")
assertTrue(state.fervor == 15, "Hit 1 builds 15 Fervor")

CombatController.step(state, 0.6)
local hit2 = CombatController.tryPrimaryAttack(state, origin, dummy, rules)
assertTrue(hit2.success and hit2.comboStepExecuted == 2 and hit2.damageDealt == 35, "Hit 2 deals 35 damage")
assertTrue(state.fervor == 35, "Hit 2 builds Fervor to 35")

-- Test 2: Cast Zeus Static Surge (Q) once Fervor reaches 35
local surge = CombatController.tryCastStaticSurge(state, origin, dummy, rules)
assertTrue(surge.success and surge.damageDealt == 120, "Static Surge deals 120 damage")
assertTrue(state.fervor == 0, "Static Surge spends 35 Fervor")

-- Test 3: Rally heals Vitality, spends a charge, and recharges after dealing 100+ damage
local rally = CombatController.tryRally(state, rules)
assertTrue(rally.success and rally.healingDone == 70, "Rally heals 35% of 200 (70 Vitality)")
assertTrue(state.vitality == 170 and state.rallyCharges == 1, "Vitality is 170 and 1 Rally charge remains")

-- Advance cooldowns and land Hit 3 (50 dmg) + Hit 1 (25 dmg) + Hit 2 (35 dmg) = 110 dmg -> restores Rally charge!
CombatController.step(state, 1.0)
local hit3 = CombatController.tryPrimaryAttack(state, origin, dummy, rules)
assertTrue(hit3.comboStepExecuted == 3 and hit3.damageDealt == 50, "Hit 3 finisher deals 50 damage")

CombatController.step(state, 1.0)
CombatController.tryPrimaryAttack(state, origin, dummy, rules) -- +25 dmg (75/100)
CombatController.step(state, 1.0)
local rechargeHit = CombatController.tryPrimaryAttack(state, origin, dummy, rules) -- +35 dmg (110/100 -> recharge!)
assertTrue(
	rechargeHit.rallyChargeRestored == true and state.rallyCharges == 2,
	"Dealing 100+ damage restores Rally charge"
)

print("ALL COMBAT CONTROLLER TESTS PASSED!")
return true
