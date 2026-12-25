--!strict
-- Layer 2 (Core): Pure Luau combat state machine for Primary 3-Hit Combos, Fervor, Rally, and Oath Abilities.
-- Strictly avoids Roblox globals (`Vector3`, `CFrame`, `Workspace`, `task`) so `selene` and `lune` can test it.

export type Vec2 = {
	x: number,
	z: number,
}

-- Holds all mutable combat stats, timers, and charges for one Oathsworn character.
export type CombatState = {
	vitality: number,
	maxVitality: number,
	fervor: number,
	maxFervor: number,
	attunementMultiplier: number,

	-- Rally charge-based healing state
	rallyCharges: number,
	maxRallyCharges: number,
	rallyCooldownRemaining: number,
	rallyDamageProgress: number, -- Accumulates damage dealt toward recharging a spent Rally charge

	-- 3-Hit Primary Combo state
	comboStep: number, -- Current step (0 = ready for Hit 1, 1 = just did Hit 1, 2 = just did Hit 2)
	comboResetTimer: number, -- Countdown until combo resets back to 0
	primaryCooldownRemaining: number,

	-- Q Ability (Static Surge) cooldown
	qCooldownRemaining: number,
}

-- Structured outcome returned to the Server adapter after validating and executing a combat intent.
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

-- Configuration table passed into CombatController functions (mirrors CombatConfig).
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

local CombatController = {}

-- Helper function: computes planar 2D distance between two ground points.
function CombatController.distance2D(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Helper function: credits damage dealt toward recharging a spent Rally charge.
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

-- Constructor: creates a fresh CombatState initialized from `rules`.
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

-- Advances all combat cooldowns and combo reset windows by `dt` seconds.
function CombatController.step(state: CombatState, dt: number)
	if state.primaryCooldownRemaining > 0 then
		state.primaryCooldownRemaining = math.max(0, state.primaryCooldownRemaining - dt)
	end

	if state.qCooldownRemaining > 0 then
		state.qCooldownRemaining = math.max(0, state.qCooldownRemaining - dt)
	end

	if state.rallyCooldownRemaining > 0 then
		state.rallyCooldownRemaining = math.max(0, state.rallyCooldownRemaining - dt)
	end

	-- Reset the 3-hit combo chain back to Hit 1 if the player pauses longer than `comboResetWindow`.
	if state.comboStep > 0 then
		state.comboResetTimer -= dt
		if state.comboResetTimer <= 0 then
			state.comboStep = 0
			state.comboResetTimer = 0
		end
	end
end

-- Validates and executes the next step in the 3-Hit Primary Weapon Combo.
-- Generates Fervor on hit and counts damage toward recharging spent Rally charges.
function CombatController.tryPrimaryAttack(
	state: CombatState,
	attackerPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.primaryCooldownRemaining > 0 then
		return {
			success = false,
			action = "PRIMARY_ATTACK",
			reason = "ON_COOLDOWN",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	if CombatController.distance2D(attackerPos, targetPos) > rules.primaryRange then
		return {
			success = false,
			action = "PRIMARY_ATTACK",
			reason = "OUT_OF_RANGE",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	-- Advance combo step (1 -> 2 -> 3 -> wraps back to 1).
	local nextStep = (state.comboStep % #rules.comboStepDamage) + 1
	local baseDmg = rules.comboStepDamage[nextStep]
	local fervorGain = rules.comboStepFervorGain[nextStep]

	local finalDamage = math.floor(baseDmg * state.attunementMultiplier)
	local prevFervor = state.fervor
	state.fervor = math.min(state.maxFervor, state.fervor + fervorGain)

	-- Update cooldowns and combo window.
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

-- Validates and executes Zeus Static Surge (Q Ability), spending Fervor for burst ranged damage.
function CombatController.tryCastStaticSurge(
	state: CombatState,
	casterPos: Vec2,
	targetPos: Vec2,
	rules: CombatRules
): ActionResult
	if state.qCooldownRemaining > 0 then
		return {
			success = false,
			action = "CAST_Q",
			reason = "ON_COOLDOWN",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	if state.fervor < rules.staticSurgeFervorCost then
		return {
			success = false,
			action = "CAST_Q",
			reason = "INSUFFICIENT_FERVOR",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	if CombatController.distance2D(casterPos, targetPos) > rules.staticSurgeRange then
		return {
			success = false,
			action = "CAST_Q",
			reason = "OUT_OF_RANGE",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	-- Deduct Fervor cost and start cooldown.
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

-- Validates and executes Rally (charge-based self-heal restoring Vitality).
function CombatController.tryRally(state: CombatState, rules: CombatRules): ActionResult
	if state.rallyCooldownRemaining > 0 then
		return {
			success = false,
			action = "RALLY",
			reason = "ON_COOLDOWN",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	if state.rallyCharges < 1 then
		return {
			success = false,
			action = "RALLY",
			reason = "NO_CHARGES",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
	end

	if state.vitality >= state.maxVitality then
		return {
			success = false,
			action = "RALLY",
			reason = "FULL_VITALITY",
			damageDealt = 0,
			healingDone = 0,
			fervorDelta = 0,
			comboStepExecuted = nil,
			rallyChargeRestored = false,
		}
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
