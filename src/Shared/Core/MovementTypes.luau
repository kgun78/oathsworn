--!strict
-- Layer 2 (Core - Types): movement state and per-step tuning contracts.

export type Vec2 = {
	x: number,
	z: number,
}

export type MovementState = {
	pos: Vec2, -- Current planar position on the ground
	facing: Vec2, -- Last non-zero normalized direction the character faced
	targetPos: Vec2?, -- Destination set by Click/Tap-to-Move (`nil` when not auto-walking)
	stopDistance: number, -- Distance (in studs) from `targetPos` at which to stop (DefaultStopThreshold for ground, attack-range ratio for enemies)
	defaultStopThreshold: number, -- Configured fallback ground stop distance (in studs) when setMoveTarget omits an override
	enemyStopRangeRatio: number, -- Configured fraction of enemy attack range used as the chase stop distance
	isChasingEnemy: boolean, -- True when `targetPos` is an enemy the player left-clicked to attack
	dodgeCharges: number, -- Current available dodge charges
	maxDodgeCharges: number, -- Maximum dodge charges allowed
	dodgeRechargeTimer: number, -- Elapsed seconds toward recovering the next dodge charge
	dodgeRechargeDuration: number, -- Total seconds needed to recover 1 dodge charge
	dodgeRemaining: number, -- Remaining seconds in the current active dodge burst
	dodgeDir: Vec2, -- Locked direction vector of the current dodge burst
	cameraLead: Vec2, -- Current smoothed look-ahead offset for the isometric camera
}

export type StepConfig = {
	walkSpeed: number,
	stopThreshold: number,
	defaultStopThreshold: number, -- Fallback ground stop distance seeded into MovementState by MovementController.new
	enemyStopRangeRatio: number, -- Fraction of enemy attack range used by MovementController.setEnemyTarget
	dodgeSpeed: number,
	dodgeDuration: number,
	cameraLeadDistance: number,
	cameraLeadSmoothSpeed: number,
	-- Set in rooms with walls: returns (next point to head for, where the walk ends).
	steer: ((from: Vec2, to: Vec2) -> (Vec2, Vec2))?,
}

return {}
