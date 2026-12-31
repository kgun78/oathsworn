-- Unit tests for Core/MovementDodge.

local MovementDodge = require("../src/Shared/Core/MovementDodge")

local function newState()
	return {
		facing = { x = 0, z = -1 },
		dodgeDir = { x = 0, z = -1 },
		dodgeCharges = 2,
		maxDodgeCharges = 2,
		dodgeRechargeTimer = 0,
		dodgeRechargeDuration = 6,
		dodgeRemaining = 0,
		isChasingEnemy = true,
	}
end

local function testDodgeSpendsACharge()
	local state = newState()

	assert(MovementDodge.tryDodge(state, { x = 3, z = 0 }, 0.2), "Dodges")
	assert(state.dodgeCharges == 1 and state.dodgeDir.x == 1 and not state.isChasingEnemy, "Spends and cancels")
	assert(not MovementDodge.tryDodge(state, { x = 0, z = 1 }, 0.2), "Blocked while dodging")
end

local function testRecharge()
	local state = newState()
	state.dodgeCharges = 0

	MovementDodge.recharge(state, 7)

	assert(state.dodgeCharges == 1 and state.dodgeRechargeTimer == 1, "One charge, overflow kept")
end

testDodgeSpendsACharge()
testRecharge()

print("ALL MOVEMENT DODGE TESTS PASSED!")
return true
