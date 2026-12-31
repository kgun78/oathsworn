--!strict
-- Layer 2 (Core - Single Responsibility): starting, winding up and landing enemy attacks.

-- selene: allow(incorrect_standard_library_use)
local EnemyTypes = require("./EnemyTypes")

type Vec2 = EnemyTypes.Vec2
type EnemyState = EnemyTypes.EnemyState
type EnemyStepEvent = EnemyTypes.EnemyStepEvent
type EnemyRules = EnemyTypes.EnemyRules

local EnemyAttacks = {}

-- Returns true if `targetPos` is inside the active attack's telegraph.
function EnemyAttacks.isInsideTelegraph(state: EnemyState, targetPos: Vec2, rules: EnemyRules): boolean
	if state.activeAttack == nil then
		return false
	end
	return rules.attacks[state.attackIndex].behavior.isHit(state.activeAttack, targetPos)
end

-- Begins the next attack in order and enters the windup.
function EnemyAttacks.start(state: EnemyState, rules: EnemyRules)
	state.attackIndex = state.nextAttackIndex
	state.nextAttackIndex = state.attackIndex % #rules.attacks + 1
	local attack = rules.attacks[state.attackIndex]
	state.activeAttack = attack.behavior.begin(state.pos, state.facing, attack.telegraph)
	state.phase = "TELEGRAPH"
	state.phaseTimer = attack.telegraph.windupSeconds
end

-- Advances the windup; on impact reports damage and starts the cooldown.
function EnemyAttacks.stepWindup(state: EnemyState, dt: number, rules: EnemyRules, event: EnemyStepEvent)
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

return EnemyAttacks
