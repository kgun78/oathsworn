--!strict
-- Layer 2 (Core) unit tests for MovementController.
-- Covers constructor defaults, ground-move snap/stop guards, direct input cancellation,
-- 2-charge dodge blocking/recharge rules, enemy-chase stop ranges, and camera lead smoothing.
-- Uses only explicit deterministic dt increments and zero Roblox globals so Lune runs it offline.

local MovementController = require("../src/Shared/Core/MovementController")

local STEP_CONFIG: MovementController.StepConfig = {
	walkSpeed = 18,
	stopThreshold = 0.35,
	defaultStopThreshold = 0.35,
	enemyStopRangeRatio = 0.85,
	dodgeSpeed = 48,
	dodgeDuration = 0.22,
	cameraLeadDistance = 3.5,
	cameraLeadSmoothSpeed = 5,
}

-- Builds a movement state with the standard test config's stop parameters injected,
-- mirroring how the client composition root feeds mapper output into the controller.
local function newTestState(posX: number, posZ: number): MovementController.MovementState
	return MovementController.new(
		{ x = posX, z = posZ },
		2,
		6.0,
		STEP_CONFIG.defaultStopThreshold,
		STEP_CONFIG.enemyStopRangeRatio
	)
end

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function assertNear(actual: number, expected: number, label: string, tolerance: number?)
	local eps = tolerance or 1e-4
	if math.abs(actual - expected) > eps then
		error(string.format("[FAIL] %s (expected %s, got %s)", label, tostring(expected), tostring(actual)))
	end
end

-- Test 1: Constructor seeds full charges and safe idle defaults.
local function testConstructorDefaults()
	local state = newTestState(1, 2)
	assertNear(state.pos.x, 1, "Starts at requested x")
	assertNear(state.pos.z, 2, "Starts at requested z")
	assertTrue(state.facing.x == 0 and state.facing.z == -1, "Default facing is -Z")
	assertNear(state.stopDistance, STEP_CONFIG.defaultStopThreshold, "Seeds configured default stop distance")
	assertTrue(state.targetPos == nil and state.isChasingEnemy == false, "Starts with no active target")
	assertTrue(state.dodgeCharges == 2 and state.maxDodgeCharges == 2, "Starts with 2 dodge charges")
	assertTrue(state.dodgeRemaining == 0 and state.dodgeRechargeTimer == 0, "Dodge timers start at zero")
end

-- Test 2: Ground move walks deterministically, snaps on arrival, and respects StopThreshold.
local function testGroundMoveSnapAndStopThreshold()
	local state = newTestState(0, 0)
	MovementController.setMoveTarget(state, { x = 5, z = 0 }, STEP_CONFIG.stopThreshold)

	local stepDir = MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertNear(state.pos.x, 1.8, "Walks 18 * 0.1 studs toward ground destination")
	assertTrue(stepDir.x == 1 and stepDir.z == 0, "Emits normalized movement direction")
	assertTrue(state.targetPos ~= nil, "Keeps target until reached")

	local arrivalDir = MovementController.step(state, 1.0, { x = 0, z = 0 }, STEP_CONFIG)
	assertNear(state.pos.x, 5, "Snaps exactly onto far ground target on long frame")
	assertTrue(state.targetPos == nil, "Clears ground target after snapping")
	assertTrue(arrivalDir.x == 0 and arrivalDir.z == 0, "Emits zero direction on snap frame")

	local nearState = newTestState(0, 0)
	MovementController.setMoveTarget(nearState, { x = 0.2, z = 0 }, STEP_CONFIG.stopThreshold)
	MovementController.step(nearState, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(nearState.targetPos == nil and nearState.pos.x == 0, "Within StopThreshold arrives without moving")
end

-- Test 3: Direct WASD/thumbstick input overrides and cancels both ground moves and enemy chase.
local function testDirectInputCancelsAutoMoveAndChase()
	local state = newTestState(0, 0)
	MovementController.setMoveTarget(state, { x = 10, z = 0 }, STEP_CONFIG.stopThreshold)
	MovementController.step(state, 0.1, { x = 0, z = 1 }, STEP_CONFIG)
	assertTrue(state.targetPos == nil, "Direct input cancels click-to-move target")
	assertNear(state.pos.z, 1.8, "Direct input moves along held axis")
	assertTrue(state.isChasingEnemy == false, "Ground-target step stays non-chasing")

	MovementController.setEnemyTarget(state, { x = 0, z = 10 }, 9.0)
	assertTrue(state.isChasingEnemy == true, "Enemy target flags chase mode")
	MovementController.step(state, 0.1, { x = -1, z = 0 }, STEP_CONFIG)
	assertTrue(state.targetPos == nil and state.isChasingEnemy == false, "Direct input cancels enemy chase")
	assertNear(state.pos.x, -1.8, "Direct input overrides enemy chase direction")
end

-- Test 4: Dodge guard clauses block mid-dodge/zero-charge attempts and cancel targeting on success.
local function testDodgeGuardsAndBlockedStates()
	local state = newTestState(0, 0)
	MovementController.setEnemyTarget(state, { x = 10, z = 0 }, 9.0)

	assertTrue(MovementController.tryDodge(state, { x = 0, z = 0 }, 0.22) == true, "First dodge succeeds")
	assertTrue(state.dodgeCharges == 1 and state.dodgeRemaining == 0.22, "Spends 1 charge and starts burst")
	assertTrue(state.dodgeDir.x == 0 and state.dodgeDir.z == -1, "Zero input dodges along facing")
	assertTrue(state.targetPos == nil and state.isChasingEnemy == false, "Dodge cancels move/chase target")

	assertTrue(MovementController.tryDodge(state, { x = 1, z = 0 }, 0.22) == false, "Blocks dodge while active")
	assertTrue(state.dodgeCharges == 1 and state.dodgeDir.x == 0, "Blocked dodge spends no charge or retarget")

	MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertNear(state.dodgeRemaining, 0.12, "Dodge timer counts down by dt")
	assertNear(state.pos.z, -4.8, "Active dodge moves at DodgeSpeed")
	MovementController.step(state, 0.12, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.dodgeRemaining == 0, "Dodge expires after remaining dt")

	assertTrue(MovementController.tryDodge(state, { x = 1, z = 0 }, 0.22) == true, "Second charge dodge succeeds")
	assertTrue(state.dodgeCharges == 0 and state.dodgeDir.x == 1, "Second dodge locks new direction")
	MovementController.step(state, 0.22, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(
		MovementController.tryDodge(state, { x = -1, z = 0 }, 0.22) == false,
		"Blocks dodge with zero charges remaining"
	)
	assertTrue(state.dodgeDir.x == 1, "Zero-charge guard preserves previous dodge direction")
end

-- Test 5: Dodge charges recharge sequentially one at a time at the configured duration.
local function testDodgeRechargeSequentialAndClamped()
	local state = newTestState(0, 0)
	MovementController.tryDodge(state, { x = 1, z = 0 }, 0.22)
	MovementController.step(state, 0.22, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.dodgeCharges == 1 and state.dodgeRechargeTimer == 0.22, "Recharge timer accumulates dt")

	MovementController.step(state, 5.7, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.dodgeCharges == 1, "No charge before full recharge duration")
	assertNear(state.dodgeRechargeTimer, 5.92, "Timer remains below threshold")

	MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.dodgeCharges == 2, "Restores 1 charge after 6.0s total")
	assertTrue(state.dodgeRechargeTimer == 0, "Timer clamps to zero at max charges")

	MovementController.step(state, 1.0, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.dodgeRechargeTimer == 0, "Full charges do not accumulate recharge timer")
end

-- Test 6: Enemy chase stops inside attack range without snapping onto the enemy position.
local function testEnemyChaseStopsInsideAttackRange()
	local state = newTestState(0, 0)
	MovementController.setEnemyTarget(state, { x = 10, z = 0 }, 9.0)
	assertNear(state.stopDistance, 7.65, "Enemy stop distance is 85% of attack range")
	assertTrue(state.isChasingEnemy == true, "Enemy target enables chase mode")

	MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertNear(state.pos.x, 3.6, "Chases enemy at walk speed")
	assertTrue(state.targetPos ~= nil, "Still chasing while outside stop distance")

	MovementController.step(state, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(state.targetPos == nil, "Clears enemy target once inside stop distance")
	assertNear(state.pos.x, 3.6, "Does not snap onto enemy or overshoot on arrival frame")

	local adjacent = newTestState(0, 0)
	MovementController.setEnemyTarget(adjacent, { x = 5, z = 0 }, 9.0)
	local guardDir = MovementController.step(adjacent, 0.1, { x = 0, z = 0 }, STEP_CONFIG)
	assertTrue(adjacent.targetPos == nil and adjacent.pos.x == 0, "Already-in-range enemy click blocks movement")
	assertTrue(guardDir.x == 0 and guardDir.z == 0, "Blocked arrival emits zero movement")
	assertTrue(adjacent.facing.x == 1, "Still faces the enemy on blocked arrival")
end

-- Test 7: Camera lead smoothly interpolates toward movement direction with clamped alpha.
local function testCameraLeadSmoothing()
	local state = newTestState(0, 0)
	MovementController.step(state, 0.1, { x = 1, z = 0 }, STEP_CONFIG)
	assertNear(state.cameraLead.x, 1.75, "Camera lead lerps 50% toward desired offset")
	assertNear(state.cameraLead.z, 0, "Camera lead keeps zero Z when moving on X")
	MovementController.step(state, 1.0, { x = 1, z = 0 }, STEP_CONFIG)
	assertNear(state.cameraLead.x, 3.5, "Clamped alpha reaches desired lead on long frame")
end

-- Test 8: Stop threshold/ratio come from injected config values, not hardcoded literals.
local function testStopConfigWiring()
	-- Deliberately override every stop tuning value away from the production defaults so
	-- any controller fallback to hardcoded 0.35/0.85/0.5 would fail these assertions.
	local customConfig: MovementController.StepConfig = {
		walkSpeed = 18,
		stopThreshold = 0.6,
		defaultStopThreshold = 0.4,
		enemyStopRangeRatio = 0.75,
		dodgeSpeed = 48,
		dodgeDuration = 0.22,
		cameraLeadDistance = 3.5,
		cameraLeadSmoothSpeed = 5,
	}
	local state = MovementController.new(
		{ x = 0, z = 0 },
		2,
		6.0,
		customConfig.defaultStopThreshold,
		customConfig.enemyStopRangeRatio
	)
	assertNear(state.stopDistance, 0.4, "Constructor seeds configured default stop threshold")
	assertNear(state.defaultStopThreshold, 0.4, "State stores configured default stop threshold")
	assertNear(state.enemyStopRangeRatio, 0.75, "State stores configured enemy stop ratio")

	MovementController.setMoveTarget(state, { x = 1, z = 0 })
	assertNear(state.stopDistance, 0.4, "setMoveTarget omitted threshold uses configured default")

	MovementController.setEnemyTarget(state, { x = 10, z = 0 }, 8.0)
	assertNear(state.stopDistance, 6.0, "Enemy stop distance applies configured ratio (8 * 0.75)")

	local floorState = MovementController.new(
		{ x = 0, z = 0 },
		2,
		6.0,
		customConfig.defaultStopThreshold,
		customConfig.enemyStopRangeRatio
	)
	MovementController.setEnemyTarget(floorState, { x = 0, z = 0.1 }, 0.5)
	assertNear(floorState.stopDistance, 0.5, "Tiny attack range still respects minimum enemy stop floor")

	-- Ground-step stop threshold is read from the supplied StepConfig, not the state default.
	local groundState = MovementController.new(
		{ x = 0, z = 0 },
		2,
		6.0,
		customConfig.defaultStopThreshold,
		customConfig.enemyStopRangeRatio
	)
	MovementController.setMoveTarget(groundState, { x = 0.55, z = 0 })
	MovementController.step(groundState, 0.1, { x = 0, z = 0 }, customConfig)
	assertTrue(
		groundState.targetPos == nil and groundState.pos.x == 0,
		"Configured step threshold arrives without moving"
	)
end

testConstructorDefaults()
testGroundMoveSnapAndStopThreshold()
testDirectInputCancelsAutoMoveAndChase()
testDodgeGuardsAndBlockedStates()
testDodgeRechargeSequentialAndClamped()
testEnemyChaseStopsInsideAttackRange()
testCameraLeadSmoothing()
testStopConfigWiring()

print("ALL MOVEMENT CONTROLLER TESTS PASSED!")
return true
