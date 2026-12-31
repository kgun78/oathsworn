--!strict
-- Layer 2 (Core - Single Responsibility): Pure Luau combat state machine for Primary 3-Hit Combos,
-- Fervor generation, Zeus Static Surge, and charge-based Rally healing.
-- Strictly avoids Roblox globals so `selene_core.toml` and Lune unit tests validate cleanly.

export type Vec2 = {
	x: number,
	z: number,
}

export type CombatState = {
	vitality: number,
	maxVitality: number,
	fervor: number,
	maxFervor: number,
	attunementMultiplier: number,
	rallyCharges: number,
	maxRallyCharges: number,
	rallyCooldownRemaining: number,
	rallyDamageProgress: number,
	comboStep: number,
	comboResetTimer: number,
	primaryCooldownRemaining: number,
	qCooldownRemaining: number,
}

export type ActionResult = {
	success: boolean,
	action: string,
	reason: string?,
	damageDealt: number,
	healingDone: number,
	fervorDelta: number,
	comboStepExecuted: number?,
	rallyChargeRestored: boolean,
}

export type CombatRules = {
	maxVitality: number,
	startingVitality: number,
	maxFervor: number,
	startingFervor: number,
	maxRallyCharges: number,
	rallyHealPercent: number,
	rallyCooldownSeconds: number,
	rallyDamageRechargeGoal: number,
	primaryRange: number,
	primaryAttackCooldown: number,
	comboResetWindow: number,
	comboStepDamage: { number },
	comboStepFervorGain: { number },
	staticSurgeFervorCost: number,
	staticSurgeBaseDamage: number,
	staticSurgeRange: number,
	staticSurgeCooldown: number,
}

-- This Selene version predates string requires, so allow this line only.
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

local CombatController = {}

-- Helper: builds a standardized failure ActionResult for early guard clauses.
local function failResult(action: string, reason: string): ActionResult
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

-- Public alias so Layer 3 callers keep one entry point; the math lives in PlanarMath.
CombatController.distance2D = PlanarMath.distance2D

-- Helper: credits damage dealt toward recharging a spent Rally charge.
local function recordDamageForRally(state: CombatState, damage: number, rules: CombatRules): boolean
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

-- Constructor: initializes a fresh CombatState from `rules`.
function CombatController.new(rules: CombatRules, attunementMultiplier: number?): CombatState
	return {
		vitality = rules.startingVitality,
		maxVitality = rules.maxVitality,
		fervor = rules.startingFervor,
		maxFervor = rules.maxFervor,
		attunementMultiplier = attunementMultiplier or 1.0,
		rallyCharges = rules.maxRallyCharges,
		maxRallyCharges = rules.maxRallyCharges,
		rallyCooldownRemaining = 0,
		rallyDamageProgress = 0,
		comboStep = 0,
		comboResetTimer = 0,
		primaryCooldownRemaining = 0,
		qCooldownRemaining = 0,
	}
end

-- Advances active combat cooldowns and combo reset timers by `dt` seconds.
function CombatController.step(state: CombatState, dt: number)
	state.primaryCooldownRemaining = math.max(0, state.primaryCooldownRemaining - dt)
	state.qCooldownRemaining = math.max(0, state.qCooldownRemaining - dt)
	state.rallyCooldownRemaining = math.max(0, state.rallyCooldownRemaining - dt)

	if state.comboStep > 0 then
		state.comboResetTimer -= dt
		if state.comboResetTimer <= 0 then
			state.comboStep = 0
			state.comboResetTimer = 0
		end
	end
end

-- Validates and executes the next step in the 3-Hit Primary Weapon Combo.
function CombatController.tryPrimaryAttack(
	state: CombatState,
	attackerPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.primaryCooldownRemaining > 0 then
		return failResult("PRIMARY_ATTACK", "ON_COOLDOWN")
	end
	if CombatController.distance2D(attackerPos, targetPos) > rules.primaryRange then
		return failResult("PRIMARY_ATTACK", "OUT_OF_RANGE")
	end

	local nextStep = (state.comboStep % #rules.comboStepDamage) + 1
	local finalDamage = math.floor(rules.comboStepDamage[nextStep] * state.attunementMultiplier)
	local prevFervor = state.fervor
	state.fervor = math.min(state.maxFervor, state.fervor + rules.comboStepFervorGain[nextStep])

	state.primaryCooldownRemaining = rules.primaryAttackCooldown
	state.comboStep = if nextStep >= #rules.comboStepDamage then 0 else nextStep
	state.comboResetTimer = if state.comboStep > 0 then rules.comboResetWindow else 0

	local restoredCharge = recordDamageForRally(state, finalDamage, rules)

	return {
		success = true,
		action = "PRIMARY_ATTACK",
		reason = nil,
		damageDealt = finalDamage,
		healingDone = 0,
		fervorDelta = state.fervor - prevFervor,
		comboStepExecuted = nextStep,
		rallyChargeRestored = restoredCharge,
	}
end

-- Validates and executes Zeus Static Surge (Q Ability), spending Fervor for burst damage.
function CombatController.tryCastStaticSurge(
	state: CombatState,
	casterPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.qCooldownRemaining > 0 then
		return failResult("CAST_Q", "ON_COOLDOWN")
	end
	if state.fervor < rules.staticSurgeFervorCost then
		return failResult("CAST_Q", "INSUFFICIENT_FERVOR")
	end
	if CombatController.distance2D(casterPos, targetPos) > rules.staticSurgeRange then
		return failResult("CAST_Q", "OUT_OF_RANGE")
	end

	state.fervor -= rules.staticSurgeFervorCost
	state.qCooldownRemaining = rules.staticSurgeCooldown

	local finalDamage = math.floor(rules.staticSurgeBaseDamage * state.attunementMultiplier)
	local restoredCharge = recordDamageForRally(state, finalDamage, rules)

	return {
		success = true,
		action = "CAST_Q",
		reason = nil,
		damageDealt = finalDamage,
		healingDone = 0,
		fervorDelta = -rules.staticSurgeFervorCost,
		comboStepExecuted = nil,
		rallyChargeRestored = restoredCharge,
	}
end

-- Validates and executes Rally (charge-based Vitality heal).
function CombatController.tryRally(state: CombatState, rules: CombatRules): ActionResult
	if state.rallyCooldownRemaining > 0 then
		return failResult("RALLY", "ON_COOLDOWN")
	end
	if state.rallyCharges < 1 then
		return failResult("RALLY", "NO_CHARGES")
	end
	if state.vitality >= state.maxVitality then
		return failResult("RALLY", "FULL_VITALITY")
	end

	state.rallyCharges -= 1
	state.rallyCooldownRemaining = rules.rallyCooldownSeconds

	local healAmount = math.floor(state.maxVitality * rules.rallyHealPercent)
	local prevVitality = state.vitality
	state.vitality = math.min(state.maxVitality, state.vitality + healAmount)

	return {
		success = true,
		action = "RALLY",
		reason = nil,
		damageDealt = 0,
		healingDone = state.vitality - prevVitality,
		fervorDelta = 0,
		comboStepExecuted = nil,
		rallyChargeRestored = false,
	}
end

return CombatController
