-- Unit tests for Core/MovementAutoWalk.

local MovementAutoWalk = require("../src/Shared/Core/MovementAutoWalk")

local CONFIG = { walkSpeed = 10, stopThreshold = 0.5 }

local function newState()
	return {
		pos = { x = 0, z = 0 },
		facing = { x = 0, z = -1 },
		defaultStopThreshold = 0.5,
		enemyStopRangeRatio = 0.5,
		isChasingEnemy = false,
	}
end

local function testWalksTowardGroundTarget()
	local state = newState()
	MovementAutoWalk.setMoveTarget(state, { x = 20, z = 0 })

	local x, z, arrived = MovementAutoWalk.advance(state, 0.1, CONFIG)

	assert(x == 1 and z == 0 and not arrived, "Heads east")
end

local function testSnapsOnFinalStep()
	local state = newState()
	MovementAutoWalk.setMoveTarget(state, { x = 1, z = 0 })

	local _, _, arrived = MovementAutoWalk.advance(state, 1, CONFIG)

	assert(arrived and state.pos.x == 1 and state.targetPos == nil, "Lands on target")
end

local function testStopsShortOfEnemy()
	local state = newState()
	MovementAutoWalk.setEnemyTarget(state, { x = 3, z = 0 }, 8)

	local _, _, arrived = MovementAutoWalk.advance(state, 0.1, CONFIG)

	assert(arrived and state.pos.x == 0 and state.facing.x == 1, "In range: faces without moving")
end

testWalksTowardGroundTarget()
testSnapsOnFinalStep()
testStopsShortOfEnemy()

print("ALL MOVEMENT AUTO WALK TESTS PASSED!")
return true
