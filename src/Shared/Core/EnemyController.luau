--!strict
-- Layer 2 (Core - Universal Enemy Engine): pure 2D (x, z) enemy lifecycle machine.
-- Each enemy rule lists attacks; an attack pairs a behavior (how) with a telegraph (where).
-- Attacks are used in order and repeat.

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

local MIN_VECTOR_LEN = 1e-5

-- This Selene version predates string requires, so allow this line only.
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

local EnemyController = {}

-- Public alias so Layer 3 callers keep one entry point; the math lives in PlanarMath.
EnemyController.distance2D = PlanarMath.distance2D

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

-- Returns true if `targetPos` is inside the active attack's telegraph.
function EnemyController.isInsideTelegraph(state: EnemyState, targetPos: Vec2, rules: EnemyRules): boolean
	if state.activeAttack == nil then
		return false
	end
	return rules.attacks[state.attackIndex].behavior.isHit(state.activeAttack, targetPos)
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

local function startAttack(state: EnemyState, rules: EnemyRules)
	state.attackIndex = state.nextAttackIndex
	state.nextAttackIndex = state.attackIndex % #rules.attacks + 1
	local attack = rules.attacks[state.attackIndex]
	state.activeAttack = attack.behavior.begin(state.pos, state.facing, attack.telegraph)
	state.phase = "TELEGRAPH"
	state.phaseTimer = attack.telegraph.windupSeconds
end

local function stepTelegraph(state: EnemyState, dt: number, rules: EnemyRules, event: EnemyStepEvent)
	local attack = rules.attacks[state.attackIndex]
	local impacted, progress = attack.behavior.stepWindup(state.activeAttack, dt)
	event.telegraphProgress = progress
	if impacted then
		event.telegraphImpacted = true
		event.damage = attack.damage
		state.phase = "COOLDOWN"
		state.phaseTimer = attack.cooldownSeconds
	end
end

-- Leash, face, then attack, chase or idle depending on distance to the target.
local function engage(state: EnemyState, dt: number, playerPos: Vec2, rules: EnemyRules, event: EnemyStepEvent)
	if EnemyController.distance2D(state.pos, state.spawnPos) > rules.leashRange then
		resetToSpawn(state, rules)
		return
	end

	local dirX, dirZ, distance = faceTarget(state, playerPos)
	if distance <= rules.attackTriggerRange then
		startAttack(state, rules)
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
		stepTelegraph(state, dt, rules, event)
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
