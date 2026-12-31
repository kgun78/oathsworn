--!strict
-- Layer 2 (Core - Universal Enemy Engine): pure 2D (x, z) enemy lifecycle and chasing.
-- Each enemy rule lists attacks, used in order and repeating; EnemyAttacks runs them.

-- selene: allow(incorrect_standard_library_use)
local EnemyTypes = require("./EnemyTypes")
-- selene: allow(incorrect_standard_library_use)
local EnemyAttacks = require("./EnemyAttacks")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

-- Re-exported so callers only ever need this module for enemy types.
export type Vec2 = EnemyTypes.Vec2
export type EnemyPhase = EnemyTypes.EnemyPhase
export type AttackBehavior = EnemyTypes.AttackBehavior
export type AttackRules = EnemyTypes.AttackRules
export type EnemyState = EnemyTypes.EnemyState
export type EnemyStepEvent = EnemyTypes.EnemyStepEvent
export type EnemyRules = EnemyTypes.EnemyRules

local MIN_VECTOR_LEN = 1e-5

local EnemyController = {}

-- Public aliases: callers keep one entry point while the logic lives in its own module.
EnemyController.distance2D = PlanarMath.distance2D
EnemyController.isInsideTelegraph = EnemyAttacks.isInsideTelegraph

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

-- Constructor: creates a fresh EnemyState at `rules.spawnPos`.
function EnemyController.new(rules: EnemyRules): EnemyState
	return {
		pos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		spawnPos = { x = rules.spawnPos.x, z = rules.spawnPos.z },
		facing = { x = 0, z = 1 },
		vitality = rules.maxVitality,
		maxVitality = rules.maxVitality,
		phase = "IDLE",
		phaseTimer = 0,
		attackIndex = 1,
		nextAttackIndex = 1,
		activeAttack = nil,
	}
end

-- Applies damage and transitions to DEFEATED at 0 Vitality.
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

-- Restores the enemy to its spawn point at full Vitality with its attack order reset.
local function resetToSpawn(state: EnemyState, rules: EnemyRules)
	state.pos = { x = state.spawnPos.x, z = state.spawnPos.z }
	state.vitality = rules.maxVitality
	state.phase = "IDLE"
	state.phaseTimer = 0
	state.activeAttack = nil
	state.nextAttackIndex = 1
end

-- Leash, face, then attack, chase or idle depending on distance to the target.
local function engage(state: EnemyState, dt: number, playerPos: Vec2, rules: EnemyRules, event: EnemyStepEvent)
	if EnemyController.distance2D(state.pos, state.spawnPos) > rules.leashRange then
		resetToSpawn(state, rules)
		return
	end

	local dirX, dirZ, distance = faceTarget(state, playerPos)
	if distance <= rules.attackTriggerRange then
		EnemyAttacks.start(state, rules)
		event.telegraphStarted = true
	elseif distance <= rules.aggroRange then
		state.phase = "CHASE"
		state.pos.x += dirX * rules.moveSpeed * dt
		state.pos.z += dirZ * rules.moveSpeed * dt
	else
		state.phase = "IDLE"
	end
end

-- Advances the enemy state machine by `dt` seconds.
function EnemyController.step(state: EnemyState, dt: number, playerPos: Vec2?, rules: EnemyRules): EnemyStepEvent
	local event: EnemyStepEvent = {
		telegraphStarted = false,
		telegraphImpacted = false,
		respawned = false,
		telegraphProgress = 0,
		damage = 0,
	}

	if state.phase == "DEFEATED" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			resetToSpawn(state, rules)
			event.respawned = true
		end
	elseif state.phase == "TELEGRAPH" then
		EnemyAttacks.stepWindup(state, dt, rules, event)
	elseif state.phase == "COOLDOWN" then
		state.phaseTimer -= dt
		if state.phaseTimer <= 0 then
			state.phase = "IDLE"
			state.phaseTimer = 0
			state.activeAttack = nil
		end
	elseif playerPos == nil then
		state.phase = "IDLE"
	else
		engage(state, dt, playerPos, rules, event)
	end
	return event
end

return EnemyController
