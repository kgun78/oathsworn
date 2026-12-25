--!strict
-- Layer 2 (Core): Pure 2D (x, z) enemy AI and telegraphed attack state machine.
-- Strictly avoids Roblox globals (`Vector3`, `CFrame`, `Workspace`) so `selene` and `lune` can test it.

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
	phaseTimer: number, -- Countdown timer for TELEGRAPH windup, COOLDOWN recovery, or DEFEATED respawn
	telegraphCenter: Vec2, -- Locked ground center of the active slam telegraph
	telegraphRadius: number,
}

-- Structured events emitted each `step()` so the Server adapter can update visuals and apply damage.
export type EnemyStepEvent = {
	telegraphStarted: boolean,
	telegraphImpacted: boolean,
	respawned: boolean,
	telegraphProgress: number, -- 0.0 to 1.0 fill progress during TELEGRAPH phase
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

local EnemyController = {}

-- Helper function: computes planar 2D distance between two ground points.
function EnemyController.distance2D(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Constructor: creates a fresh EnemyState at `rules.spawnPos`.
function EnemyController.new(rules: EnemyRules): EnemyState
	return {
		pos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		spawnPos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		facing = { x = 0, z = 1 }, -- Faces south toward player spawn
		vitality = rules.maxVitality,
		maxVitality = rules.maxVitality,
		phase = "IDLE",
		phaseTimer = 0,
		telegraphCenter = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		telegraphRadius = rules.telegraphRadius,
	}
end

-- Applies damage to the enemy and transitions to DEFEATED if Vitality hits 0.
function EnemyController.applyDamage(state: EnemyState, amount: number, rules: EnemyRules): boolean
	if state.phase == "DEFEATED" or amount <= 0 then
		return false
	end

	state.vitality = math.max(0, state.vitality - amount)
	if state.vitality == 0 then
		state.phase = "DEFEATED"
		state.phaseTimer = rules.respawnSeconds
		return true -- Enemy defeated
	end

	return false
end

-- Returns true if `targetPos` is inside the enemy's locked circular telegraph zone.
function EnemyController.isInsideTelegraph(state: EnemyState, targetPos: Vec2): boolean
	return EnemyController.distance2D(state.telegraphCenter, targetPos) <= state.telegraphRadius
end

-- Advances the enemy AI state machine by `dt` seconds given the nearest player's 2D position (`playerPos`).
function EnemyController.step(state: EnemyState, dt: number, playerPos: Vec2?, rules: EnemyRules): EnemyStepEvent
	local event: EnemyStepEvent = {
		telegraphStarted = false,
		telegraphImpacted = false,
		respawned = false,
		telegraphProgress = 0,
	}

	-- 1. Handle DEFEATED respawn timer.
	if state.phase == "DEFEATED" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.pos.x = state.spawnPos.x
			state.pos.z = state.spawnPos.z
			state.vitality = rules.maxVitality
			state.phase = "IDLE"
			state.phaseTimer = 0
			event.respawned = true
		end
		return event
	end

	-- 2. Handle active TELEGRAPH windup (committed slam—enemy plants its feet and locks target area).
	if state.phase == "TELEGRAPH" then
		state.phaseTimer -= dt
		local elapsed = rules.telegraphWindupSeconds - math.max(0, state.phaseTimer)
		event.telegraphProgress = math.max(0, math.min(1, elapsed / rules.telegraphWindupSeconds))

		if state.phaseTimer <= 0 then
			-- Windup complete: emit impact event and transition to post-slam recovery COOLDOWN.
			event.telegraphImpacted = true
			state.phase = "COOLDOWN"
			state.phaseTimer = rules.attackCooldownSeconds
		end
		return event
	end

	-- 3. Handle post-attack COOLDOWN recovery pause.
	if state.phase == "COOLDOWN" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.phase = "IDLE"
			state.phaseTimer = 0
		end
		return event
	end

	-- 4. No valid player target: return to IDLE at spawn.
	if playerPos == nil then
		state.phase = "IDLE"
		return event
	end

	local distToPlayer = EnemyController.distance2D(state.pos, playerPos)
	local distFromSpawn = EnemyController.distance2D(state.pos, state.spawnPos)

	-- 5. Leash check: if pulled too far from spawn, reset back to spawn and heal.
	if distFromSpawn > rules.leashRange then
		state.pos.x = state.spawnPos.x
		state.pos.z = state.spawnPos.z
		state.vitality = rules.maxVitality
		state.phase = "IDLE"
		return event
	end

	-- 6. Check if player is within attack trigger range -> start committed 1.5s TELEGRAPH slam!
	if distToPlayer <= rules.attackTriggerRange then
		local dx = playerPos.x - state.pos.x
		local dz = playerPos.z - state.pos.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 1e-5 then
			state.facing.x = dx / len
			state.facing.z = dz / len
		end

		-- Lock the circular ground telegraph centered slightly ahead of the enemy toward the player.
		state.telegraphCenter = {
			x = state.pos.x + state.facing.x * (rules.telegraphRadius * 0.45),
			z = state.pos.z + state.facing.z * (rules.telegraphRadius * 0.45),
		}
		state.telegraphRadius = rules.telegraphRadius
		state.phase = "TELEGRAPH"
		state.phaseTimer = rules.telegraphWindupSeconds
		event.telegraphStarted = true
		return event
	end

	-- 7. Check if player is within AggroRange -> CHASE toward player.
	if distToPlayer <= rules.aggroRange then
		state.phase = "CHASE"
		local dx = playerPos.x - state.pos.x
		local dz = playerPos.z - state.pos.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 1e-5 then
			local dirX = dx / len
			local dirZ = dz / len
			state.facing.x = dirX
			state.facing.z = dirZ
			state.pos.x += dirX * rules.moveSpeed * dt
			state.pos.z += dirZ * rules.moveSpeed * dt
		end
	else
		state.phase = "IDLE"
	end

	return event
end

return EnemyController
