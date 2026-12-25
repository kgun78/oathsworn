--!strict
-- Automated unit tests for MovementController, executed via `lune` outside Roblox Studio.

local MovementController = require("../src/Shared/Core/MovementController")

-- Sample configuration values for deterministic test math.
local cfg = {
	walkSpeed = 20,
	stopThreshold = 0.5,
	dodgeSpeed = 50,
	dodgeDuration = 0.2,
	cameraLeadDistance = 4,
	cameraLeadSmoothSpeed = 10,
}

-- Helper assertion: stops the test script with a clear error message if `cond` is false.
local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- Test Case 1: Click-to-Move destination walking and arrival snap
-- At 20 studs/sec, walking 10 studs takes 0.5 seconds (two 0.25s steps).
local state = MovementController.new({ x = 0, z = 0 }, 2, 6.0)
MovementController.setMoveTarget(state, { x = 10, z = 0 })

MovementController.step(state, 0.25, { x = 0, z = 0 }, cfg)
assertTrue(math.abs(state.pos.x - 5) < 0.01, "Moves 5 studs in 0.25s at 20 speed")

MovementController.step(state, 0.25, { x = 0, z = 0 }, cfg)
assertTrue(state.targetPos == nil and math.abs(state.pos.x - 10) < 0.01, "Arrives and clears targetPos")

-- Test Case 2: Direct WASD input overrides active Click-to-Move
MovementController.setMoveTarget(state, { x = 50, z = 0 })
MovementController.step(state, 0.1, { x = 0, z = 1 }, cfg)
assertTrue(state.targetPos == nil, "Direct WASD input cancels Click-to-Move target")

-- Test Case 3: 2-Charge Dodge consumption, lockout at 0 charges, and 6-second recharge
local dState = MovementController.new({ x = 0, z = 0 }, 2, 6.0)
assertTrue(MovementController.tryDodge(dState, { x = 1, z = 0 }, 0.2) == true, "First dodge succeeds")
assertTrue(dState.dodgeCharges == 1, "1 charge remaining")

-- Advance time by 0.25s so the 0.20s first dodge finishes before triggering the second dodge.
MovementController.step(dState, 0.25, { x = 0, z = 0 }, cfg)
assertTrue(MovementController.tryDodge(dState, { x = 1, z = 0 }, 0.2) == true, "Second dodge succeeds")
assertTrue(dState.dodgeCharges == 0, "0 charges remaining")
assertTrue(MovementController.tryDodge(dState, { x = 1, z = 0 }, 0.2) == false, "Third dodge blocked when empty")

-- Advance time by 6.0s to verify 1 dodge charge regenerates.
MovementController.step(dState, 6.0, { x = 0, z = 0 }, cfg)
assertTrue(dState.dodgeCharges == 1, "Recharges 1 charge after 6s")

print("ALL MOVEMENT CONTROLLER TESTS PASSED!")
return true
