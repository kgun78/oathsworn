--!strict
-- Layer 2 (Core - Single Responsibility): the Primary 3-Hit Combo and Static Surge.

-- selene: allow(incorrect_standard_library_use)
local CombatTypes = require("./CombatTypes")
-- selene: allow(incorrect_standard_library_use)
local CombatIntents = require("./CombatIntents")
-- selene: allow(incorrect_standard_library_use)
local CombatResults = require("./CombatResults")
-- selene: allow(incorrect_standard_library_use)
local CombatRally = require("./CombatRally")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

type Vec2 = CombatTypes.Vec2
type CombatState = CombatTypes.CombatState
type CombatRules = CombatTypes.CombatRules
type ActionResult = CombatTypes.ActionResult

local CombatAttacks = {}

-- Validates and executes the next step in the 3-Hit Primary Weapon Combo.
function CombatAttacks.tryPrimaryAttack(
	state: CombatState,
	attackerPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.primaryCooldownRemaining > 0 then
		return CombatResults.fail(CombatIntents.PRIMARY_ATTACK, "ON_COOLDOWN")
	end
	if PlanarMath.distance2D(attackerPos, targetPos) > rules.primaryRange then
		return CombatResults.fail(CombatIntents.PRIMARY_ATTACK, "OUT_OF_RANGE")
	end

	local nextStep = (state.comboStep % #rules.comboStepDamage) + 1
	local finalDamage = math.floor(rules.comboStepDamage[nextStep] * state.attunementMultiplier)
	local prevFervor = state.fervor
	state.fervor = math.min(state.maxFervor, state.fervor + rules.comboStepFervorGain[nextStep])

	state.primaryCooldownRemaining = rules.primaryAttackCooldown
	state.comboStep = if nextStep >= #rules.comboStepDamage then 0 else nextStep
	state.comboResetTimer = if state.comboStep > 0 then rules.comboResetWindow else 0

	local restoredCharge = CombatRally.recordDamage(state, finalDamage, rules)

	return {
		success = true,
		action = CombatIntents.PRIMARY_ATTACK,
		reason = nil,
		damageDealt = finalDamage,
		healingDone = 0,
		fervorDelta = state.fervor - prevFervor,
		comboStepExecuted = nextStep,
		rallyChargeRestored = restoredCharge,
	}
end

-- Validates and executes Static Surge (the hero's basic spender), spending Fervor for burst damage.
function CombatAttacks.tryCastStaticSurge(
	state: CombatState,
	casterPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.qCooldownRemaining > 0 then
		return CombatResults.fail(CombatIntents.SURGE, "ON_COOLDOWN")
	end
	if state.fervor < rules.staticSurgeFervorCost then
		return CombatResults.fail(CombatIntents.SURGE, "INSUFFICIENT_FERVOR")
	end
	if PlanarMath.distance2D(casterPos, targetPos) > rules.staticSurgeRange then
		return CombatResults.fail(CombatIntents.SURGE, "OUT_OF_RANGE")
	end

	state.fervor -= rules.staticSurgeFervorCost
	state.qCooldownRemaining = rules.staticSurgeCooldown

	local finalDamage = math.floor(rules.staticSurgeBaseDamage * state.attunementMultiplier)
	local restoredCharge = CombatRally.recordDamage(state, finalDamage, rules)

	return {
		success = true,
		action = CombatIntents.SURGE,
		reason = nil,
		damageDealt = finalDamage,
		healingDone = 0,
		fervorDelta = -rules.staticSurgeFervorCost,
		comboStepExecuted = nil,
		rallyChargeRestored = restoredCharge,
	}
end

return CombatAttacks
