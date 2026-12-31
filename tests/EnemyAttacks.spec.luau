-- Unit tests for Core/EnemyAttacks.

local EnemyAttacks = require("../src/Shared/Core/EnemyAttacks")

-- A behavior that lands on the second step and hits only the origin.
local behavior = {
	begin = function()
		return { steps = 0 }
	end,
	stepWindup = function(attack)
		attack.steps += 1
		return attack.steps >= 2, attack.steps / 2
	end,
	isHit = function(_, target)
		return target.x == 0
	end,
}

local RULES =
	{ attacks = {
		{ behavior = behavior, telegraph = { windupSeconds = 1 }, damage = 12, cooldownSeconds = 3 },
	} }

local function newState()
	return { pos = { x = 0, z = 0 }, facing = { x = 0, z = 1 }, phase = "IDLE", phaseTimer = 0, nextAttackIndex = 1 }
end

local function testStartEntersWindup()
	local state = newState()

	EnemyAttacks.start(state, RULES)

	assert(
		state.phase == "TELEGRAPH" and state.phaseTimer == 1 and state.nextAttackIndex == 1,
		"Winding up, order wraps"
	)
end

local function testImpactDealsDamageThenCoolsDown()
	local state, event = newState(), { damage = 0 }
	EnemyAttacks.start(state, RULES)

	EnemyAttacks.stepWindup(state, 0.5, RULES, event)
	assert(event.damage == 0 and state.phase == "TELEGRAPH", "Not yet")
	EnemyAttacks.stepWindup(state, 0.5, RULES, event)

	assert(event.telegraphImpacted and event.damage == 12, "Lands")
	assert(state.phase == "COOLDOWN" and state.phaseTimer == 3, "Recovers")
end

local function testNoAttackNoHit()
	local state = newState()

	assert(EnemyAttacks.isInsideTelegraph(state, { x = 0, z = 0 }, RULES) == false, "Nothing active")
end

testStartEntersWindup()
testImpactDealsDamageThenCoolsDown()
testNoAttackNoHit()

print("ALL ENEMY ATTACK TESTS PASSED!")
return true
