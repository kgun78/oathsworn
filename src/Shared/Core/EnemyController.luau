--!strict
-- Layer 2 (Core - Universal Enemy Engine): Pure 2D (x, z) enemy AI lifecycle machine.
-- Delegates specific attack patterns to pluggable Behavior strategies (e.g., SlamBehavior)
-- so new enemy archetypes never bloat this core module.
-- Strictly avoids Roblox globals so `selene_core.toml` and Lune unit tests validate cleanly.

export type Vec2 = {
	x: number,
	z: number,
}

export type EnemyPhase = "IDLE" | "CHASE" | "TELEGRAPH" | "COOLDOWN" | "DEFEATED"

-- Pluggable attack strategy contract implemented by modules in `Shared/Core/Behaviors/`.
export type AttackBehavior = {
	begin: (attackerPos: Vec2, facing: Vec2, rules: any) -> any,
	stepWindup: (attackState: any, dt: number) -> (boolean, number),
	isHit: (attackState: any, targetPos: Vec2) -> boolean,
}

export type EnemyState = {
	pos: Vec2,
	spawnPos: Vec2,
	facing: Vec2,
	vitality: number,
	maxVitality: number,
	phase: EnemyPhase,
	phaseTimer: number,
	telegraphCenter: Vec2,
	telegraphRadius: number,
	activeAttack: any?,
}

export type EnemyStepEvent = {
	telegraphStarted: boolean,
	telegraphImpacted: boolean,
	respawned: boolean,
	telegraphProgress: number,
}

export type EnemyRules = {
	maxVitality: number,
	spawnPos: Vec2,
	aggroRange: number,
	leashRange: number,
	moveSpeed: number,
	attackTriggerRange: number,
	telegraphWindupSeconds: number,
	telegraphRadius: number,
	slamDamage: number,
	attackCooldownSeconds: number,
	respawnSeconds: number,
}

local MIN_VECTOR_LEN = 1e-5
local TELEGRAPH_FORWARD_OFFSET_RATIO = 0.45

local EnemyController = {}

-- Default built-in slam fallback so callers/tests without a behavior argument still work seamlessly.
local defaultSlamBehavior: AttackBehavior = {
	begin = function(attackerPos: Vec2, facing: Vec2, rules: EnemyRules)
		return {
			center = {
				x = attackerPos.x + facing.x * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
				z = attackerPos.z + facing.z * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
			},
			radius = rules.telegraphRadius,
			windupRemaining = rules.telegraphWindupSeconds,
			windupDuration = rules.telegraphWindupSeconds,
		}
	end,
	stepWindup = function(slam: any, dt: number): (boolean, number)
		slam.windupRemaining -= dt
		local elapsed = slam.windupDuration - math.max(0, slam.windupRemaining)
		local progress = math.max(0, math.min(1, elapsed / slam.windupDuration))
		return slam.windupRemaining <= 0, progress
	end,
	isHit = function(slam: any, targetPos: Vec2): boolean
		local dx = targetPos.x - slam.center.x
		local dz = targetPos.z - slam.center.z
		return math.sqrt(dx * dx + dz * dz) <= slam.radius
	end,
}

-- Helper: computes planar 2D distance between two ground points.
function EnemyController.distance2D(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Helper: updates `state.facing` toward `targetPos` and returns normalized (dirX, dirZ, dist).
local function faceTarget(state: EnemyState, targetPos: Vec2): (number, number, number)
	local dx = targetPos.x - state.pos.x
	local dz = targetPos.z - state.pos.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len > MIN_VECTOR_LEN then
		local dirX = dx / len
		local dirZ = dz / len
		state.facing.x = dirX
		state.facing.z = dirZ
		return dirX, dirZ, len
	end
	return 0, 0, len
end

-- Constructor: creates a fresh EnemyState initialized at `rules.spawnPos`.
function EnemyController.new(rules: EnemyRules): EnemyState
	return {
		pos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		spawnPos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		facing = { x = 0, z = 1 },
		vitality = rules.maxVitality,
		maxVitality = rules.maxVitality,
		phase = "IDLE",
		phaseTimer = 0,
		telegraphCenter = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		telegraphRadius = rules.telegraphRadius,
		activeAttack = nil,
	}
end

-- Applies damage to the enemy and transitions to DEFEATED when Vitality reaches 0.
function EnemyController.applyDamage(state: EnemyState, amount: number, rules: EnemyRules): boolean
	if state.phase == "DEFEATED" or amount <= 0 then
		return false
	end

	state.vitality = math.max(0, state.vitality - amount)
	if state.vitality == 0 then
		state.phase = "DEFEATED"
		state.phaseTimer = rules.respawnSeconds
		state.activeAttack = nil
		return true
	end

	return false
end

-- Returns true if `targetPos` lies inside the enemy's active attack telegraph zone.
function EnemyController.isInsideTelegraph(state: EnemyState, targetPos: Vec2, behavior: AttackBehavior?): boolean
	local strat = behavior or defaultSlamBehavior
	if state.activeAttack ~= nil then
		return strat.isHit(state.activeAttack, targetPos)
	end
	return EnemyController.distance2D(state.telegraphCenter, targetPos) <= state.telegraphRadius
end

-- Advances the enemy AI state machine by `dt` seconds, delegating attack windups to `behavior`.
function EnemyController.step(
	state: EnemyState,
	dt: number,
	playerPos: Vec2?,
	rules: EnemyRules,
	behavior: AttackBehavior?
): EnemyStepEvent
	local strat = behavior or defaultSlamBehavior
	local event: EnemyStepEvent = {
		telegraphStarted = false,
		telegraphImpacted = false,
		respawned = false,
		telegraphProgress = 0,
	}

	-- Handle defeated respawn countdown before processing active states.
	if state.phase == "DEFEATED" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.pos = { x = state.spawnPos.x, z = state.spawnPos.z }
			state.vitality = rules.maxVitality
			state.phase = "IDLE"
			state.phaseTimer = 0
			event.respawned = true
		end
		return event
	end

	-- Delegate active attack windup to the injected AttackBehavior strategy.
	if state.phase == "TELEGRAPH" then
		local attack = state.activeAttack or strat.begin(state.pos, state.facing, rules)
		state.activeAttack = attack
		local impacted, progress = strat.stepWindup(attack, dt)
		event.telegraphProgress = progress
		if impacted then
			event.telegraphImpacted = true
			state.phase = "COOLDOWN"
			state.phaseTimer = rules.attackCooldownSeconds
		end
		return event
	end

	-- Wait out post-attack recovery cooldown before re-evaluating targets.
	if state.phase == "COOLDOWN" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.phase = "IDLE"
			state.phaseTimer = 0
			state.activeAttack = nil
		end
		return event
	end

	-- Return to idle when no living players are present.
	if playerPos == nil then
		state.phase = "IDLE"
		return event
	end

	-- Leash back to spawn and restore Vitality if pulled beyond `leashRange`.
	if EnemyController.distance2D(state.pos, state.spawnPos) > rules.leashRange then
		state.pos = { x = state.spawnPos.x, z = state.spawnPos.z }
		state.vitality = rules.maxVitality
		state.phase = "IDLE"
		state.activeAttack = nil
		return event
	end

	local dirX, dirZ, distToPlayer = faceTarget(state, playerPos)

	-- Begin attack telegraph when target enters trigger range.
	if distToPlayer <= rules.attackTriggerRange then
		local attack = strat.begin(state.pos, state.facing, rules)
		state.activeAttack = attack
		if attack.center and attack.radius then
			state.telegraphCenter = attack.center
			state.telegraphRadius = attack.radius
		end
		state.phase = "TELEGRAPH"
		state.phaseTimer = rules.telegraphWindupSeconds
		event.telegraphStarted = true
		return event
	end

	-- Chase target if inside aggro radius; otherwise idle.
	if distToPlayer <= rules.aggroRange then
		state.phase = "CHASE"
		state.pos.x += dirX * rules.moveSpeed * dt
		state.pos.z += dirZ * rules.moveSpeed * dt
	else
		state.phase = "IDLE"
	end

	return event
end

return EnemyController
