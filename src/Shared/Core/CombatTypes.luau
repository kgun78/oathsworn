--!strict
-- Layer 2 (Core - Types): state, result and rule contracts shared by the combat modules.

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
	dodgeCharges: number,
	maxDodgeCharges: number,
	dodgeRechargeTimer: number, -- Seconds toward the next charge
	dodgeRechargeDuration: number,
	dodgeProtectionRemaining: number, -- Seconds of immunity left from the last dodge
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
	maxDodgeCharges: number,
	dodgeRechargeSeconds: number,
	dodgeProtectionSeconds: number,
	dodgeGraceSeconds: number,
}

return {}
