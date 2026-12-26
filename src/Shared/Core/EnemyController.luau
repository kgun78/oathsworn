--!strict
-- Layer 2 (Core - Single Responsibility): Pure 2D (x, z) enemy AI and telegraphed slam state machine.
-- Strictly avoids Roblox globals so `selene_core.toml` and Lune unit tests validate cleanly.

export type Vec2 = {
	x: number,
	z: number,
}

export type EnemyPhase = "IDLE" | "CHASE" | "TELEGRAPH" | "COOLDOWN" | "DEFEATED"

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
		return true
	end

	return false
end

-- Returns true if `targetPos` lies inside the enemy's locked circular slam telegraph.
function EnemyController.isInsideTelegraph(state: EnemyState, targetPos: Vec2): boolean
	return EnemyController.distance2D(state.telegraphCenter, targetPos) <= state.telegraphRadius
end

-- Advances the enemy AI state machine by `dt` seconds given the nearest player's 2D position.
function EnemyController.step(state: EnemyState, dt: number, playerPos: Vec2?, rules: EnemyRules): EnemyStepEvent
	local event: EnemyStepEvent = {
		telegraphStarted = false,
		telegraphImpacted = false,
		respawned = false,
		telegraphProgress = 0,
	}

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

	if state.phase == "TELEGRAPH" then
		state.phaseTimer -= dt
		local elapsed = rules.telegraphWindupSeconds - math.max(0, state.phaseTimer)
		event.telegraphProgress = math.max(0, math.min(1, elapsed / rules.telegraphWindupSeconds))
		if state.phaseTimer <= 0 then
			event.telegraphImpacted = true
			state.phase = "COOLDOWN"
			state.phaseTimer = rules.attackCooldownSeconds
		end
		return event
	end

	if state.phase == "COOLDOWN" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.phase = "IDLE"
			state.phaseTimer = 0
		end
		return event
	end

	if playerPos == nil then
		state.phase = "IDLE"
		return event
	end

	-- Leash back to spawn and restore Vitality if pulled beyond `leashRange`.
	if EnemyController.distance2D(state.pos, state.spawnPos) > rules.leashRange then
		state.pos = { x = state.spawnPos.x, z = state.spawnPos.z }
		state.vitality = rules.maxVitality
		state.phase = "IDLE"
		return event
	end

	local dirX, dirZ, distToPlayer = faceTarget(state, playerPos)

	if distToPlayer <= rules.attackTriggerRange then
		state.telegraphCenter = {
			x = state.pos.x + state.facing.x * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
			z = state.pos.z + state.facing.z * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
		}
		state.telegraphRadius = rules.telegraphRadius
		state.phase = "TELEGRAPH"
		state.phaseTimer = rules.telegraphWindupSeconds
		event.telegraphStarted = true
		return event
	end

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
