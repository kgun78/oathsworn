--!strict
-- Layer 2 (Core): Pure deterministic targeting/chase state machine for the local hero.
-- Owns only gameplay targeting state (`chasedEnemyId`, `pendingAttackOnArrive`) and turns
-- world-hit descriptions into structured Resolution/Outcome tables. Contains zero Roblox
-- globals or engine types so `selene_core.toml` and Lune tests can validate it offline.

export type Vec2 = {
	x: number,
	z: number,
}

-- Mutable targeting state owned by one local hero. `chasedEnemyId` stays nil for ground moves.
export type TargetingState = {
	chasedEnemyId: string?,
	pendingAttackOnArrive: boolean,
}

-- World-resolved enemy descriptor; Layer 3 reads this from the scene before calling Core.
export type WorldTarget = {
	enemyId: string,
	position: Vec2,
}

-- Outcome category consumed by presentation code to show/hide targeting visuals.
export type ResolutionKind = "NONE" | "CLEARED" | "MOVE" | "CHASE" | "ATTACK"

export type Resolution = {
	kind: ResolutionKind,
	position: Vec2?,
	enemyId: string?,
}

-- Server intent command emitted by the state machine; Layer 3 forwards it via RemoteEvent.
export type IntentCommand = {
	action: string,
	arg: string?,
}

-- Movement command telling Layer 3 which MovementController target setter to call.
export type MoveCommand =
	{ kind: "GROUND", position: Vec2 }
	| { kind: "ENEMY", position: Vec2, attackRange: number }
	| { kind: "CLEAR" }

-- Complete pure-logic output for one click or per-frame sync.
export type Outcome = {
	resolution: Resolution,
	intents: { IntentCommand },
	move: MoveCommand?,
}

-- Protocol action labels kept as named constants rather than inline magic strings.
local INTENT_TARGET_SELECT = "TARGET_SELECT"
local INTENT_PRIMARY_ATTACK = "PRIMARY_ATTACK"
-- Floating-point tolerance for inclusive range boundary comparisons.
local RANGE_EPSILON = 1e-5

local TargetingResolver = {}

-- Computes planar Euclidean distance between two ground points.
local function planarDistance(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Returns true when `target` carries a non-empty enemy identifier.
local function isValidTarget(target: WorldTarget?): boolean
	return target ~= nil and type(target.enemyId) == "string" and target.enemyId ~= ""
end

-- Builds an empty Outcome with a copy of a resolution and no side effects.
local function makeOutcome(kind: ResolutionKind, position: Vec2?, enemyId: string?): Outcome
	return {
		resolution = { kind = kind, position = position, enemyId = enemyId },
		intents = {},
		move = nil,
	}
end

-- Constructor: initializes idle targeting state with no active chase or queued attack.
function TargetingResolver.new(): TargetingState
	return { chasedEnemyId = nil, pendingAttackOnArrive = false }
end

-- Clears all targeting state, used on activation and teardown.
function TargetingResolver.reset(state: TargetingState)
	state.chasedEnemyId = nil
	state.pendingAttackOnArrive = false
end

-- Resolves a translated world click.
-- `target` is nil for ground clicks (or untagged hits), which cancels any chase and emits MOVE.
-- Clicking an enemy within `primaryRange` fires TARGET_SELECT + PRIMARY_ATTACK immediately;
-- otherwise it queues one auto-attack for arrival and emits CHASE.
function TargetingResolver.handleWorldClick(
	state: TargetingState,
	target: WorldTarget?,
	destination: Vec2,
	actorPos: Vec2,
	primaryRange: number
): Outcome
	-- Guard clause: invalid enemy data falls back to a ground move instead of chasing a ghost.
	if not isValidTarget(target) or not target then
		TargetingResolver.reset(state)
		local outcome = makeOutcome("MOVE", { x = destination.x, z = destination.z }, nil)
		outcome.move = { kind = "GROUND", position = { x = destination.x, z = destination.z } }
		return outcome
	end

	state.chasedEnemyId = target.enemyId
	local position = { x = target.position.x, z = target.position.z }
	local outcome = makeOutcome("CHASE", position, target.enemyId)
	outcome.move = { kind = "ENEMY", position = position, attackRange = primaryRange }
	table.insert(outcome.intents, { action = INTENT_TARGET_SELECT, arg = target.enemyId })

	-- Inclusive range check with epsilon so exact-boundary clicks count as in reach.
	if planarDistance(actorPos, target.position) <= primaryRange + RANGE_EPSILON then
		state.pendingAttackOnArrive = false
		outcome.resolution.kind = "ATTACK"
		table.insert(outcome.intents, { action = INTENT_PRIMARY_ATTACK, arg = nil })
		return outcome
	end

	state.pendingAttackOnArrive = true
	return outcome
end

-- Advances the chase/arrive state machine one frame.
-- `isChasingEnemy` mirrors the movement state flag; `enemy` is the live lookup for the chased id.
-- Fires the queued attack exactly once when entering range and clears stale targets on despawn.
function TargetingResolver.sync(
	state: TargetingState,
	isChasingEnemy: boolean,
	enemy: WorldTarget?,
	actorPos: Vec2,
	primaryRange: number
): Outcome
	if isChasingEnemy and state.chasedEnemyId then
		-- Guard clause: a missing, invalid, or mismatched enemy means the chase went stale.
		if not isValidTarget(enemy) or not enemy or enemy.enemyId ~= state.chasedEnemyId then
			TargetingResolver.reset(state)
			local outcome = makeOutcome("CLEARED", nil, nil)
			outcome.move = { kind = "CLEAR" }
			return outcome
		end

		local position = { x = enemy.position.x, z = enemy.position.z }
		local outcome = makeOutcome("CHASE", position, enemy.enemyId)
		outcome.move = { kind = "ENEMY", position = position, attackRange = primaryRange }

		if state.pendingAttackOnArrive and planarDistance(actorPos, enemy.position) <= primaryRange + RANGE_EPSILON then
			state.pendingAttackOnArrive = false
			outcome.resolution.kind = "ATTACK"
			table.insert(outcome.intents, { action = INTENT_PRIMARY_ATTACK, arg = nil })
		end
		return outcome
	end

	-- Direct input or ground clicks cancel chase; report transition once so visuals hide.
	local hadChase = state.chasedEnemyId ~= nil
	TargetingResolver.reset(state)
	return makeOutcome(if hadChase then "CLEARED" else "NONE", nil, nil)
end

-- Resets gameplay targeting on teardown; returns true when a chase was active so Layer 3
-- knows to clear the movement controller's enemy target.
function TargetingResolver.destroy(state: TargetingState): boolean
	local hadChase = state.chasedEnemyId ~= nil
	TargetingResolver.reset(state)
	return hadChase
end

return TargetingResolver
