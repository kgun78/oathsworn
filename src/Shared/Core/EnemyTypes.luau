--!strict
-- Layer 2 (Core - Types): state, rule, event and behavior contracts for enemies.

export type Vec2 = {
	x: number,
	z: number,
}

export type EnemyPhase = "IDLE" | "CHASE" | "TELEGRAPH" | "COOLDOWN" | "DEFEATED"

-- Strategy contract implemented by modules in `Shared/Core/Behaviors/`.
export type AttackBehavior = {
	begin: (attackerPos: Vec2, facing: Vec2, telegraph: any) -> any,
	stepWindup: (attackState: any, dt: number) -> (boolean, number),
	isHit: (attackState: any, targetPos: Vec2) -> boolean,
}

export type AttackRules = {
	behavior: AttackBehavior,
	telegraph: any,
	damage: number,
	cooldownSeconds: number,
}

export type EnemyState = {
	pos: Vec2,
	spawnPos: Vec2,
	facing: Vec2,
	vitality: number,
	maxVitality: number,
	phase: EnemyPhase,
	phaseTimer: number,
	attackIndex: number, -- Attack currently winding up or recovering
	nextAttackIndex: number,
	activeAttack: any?,
}

export type EnemyStepEvent = {
	telegraphStarted: boolean,
	telegraphImpacted: boolean,
	respawned: boolean,
	telegraphProgress: number,
	damage: number, -- Damage of the attack that impacted, else 0
}

export type EnemyRules = {
	maxVitality: number,
	spawnPos: Vec2,
	aggroRange: number,
	leashRange: number,
	moveSpeed: number,
	attackTriggerRange: number,
	respawnSeconds: number,
	attacks: { AttackRules },
}

return {}
