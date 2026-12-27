--!strict
-- Layer 2 (Core) unit tests for Behaviors/SlamBehavior pure circular slam strategy.
-- Imports zero Roblox engine globals so `lune run tests/run_all.luau` runs offline.
-- Auto-discovered alphabetically by `tests/run_all.luau` (no manual registration).
-- Covers `begin` forward-offset center math, `stepWindup` countdown/progress/impact,
-- and `isHit` inside/outside/exact-boundary radius checks.

local SlamBehavior = require("../src/Shared/Core/Behaviors/SlamBehavior")

-- Shared test fixture: 8-stud radius, 1.5s windup matches the production telegraph tuning shape.
local RULES: SlamBehavior.SlamRules = {
	telegraphWindupSeconds = 1.5,
	telegraphRadius = 8.0,
}

-- Numeric comparison tolerance for planar offset math (avoids brittle float equality).
local EPSILON = 1e-6

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- Test 1: begin() locks the slam center ahead of the attacker along its facing vector.
local function testBeginForwardOffsetCenter()
	-- Arrange: attacker at (10, 20) facing +Z; expected offset is radius * 0.45 = 3.6 studs.
	local attackerPos: SlamBehavior.Vec2 = { x = 10, z = 20 }
	local facing: SlamBehavior.Vec2 = { x = 0, z = 1 }

	-- Act
	local slam = SlamBehavior.begin(attackerPos, facing, RULES)

	-- Assert
	assertTrue(math.abs(slam.center.x - 10) < EPSILON, "Center keeps attacker X when facing +Z")
	assertTrue(math.abs(slam.center.z - 23.6) < EPSILON, "Center shifts forward by radius * 0.45")
	assertTrue(slam.radius == RULES.telegraphRadius, "Radius copies rule value")
	assertTrue(slam.windupRemaining == RULES.telegraphWindupSeconds, "Remaining windup starts at duration")
	assertTrue(slam.windupDuration == RULES.telegraphWindupSeconds, "Duration copies rule value")

	-- Diagonal facing exercises both planar axes of the offset computation.
	local diagonal = SlamBehavior.begin({ x = 0, z = 0 }, { x = 1, z = -1 }, RULES)
	assertTrue(math.abs(diagonal.center.x - 3.6) < EPSILON, "Diagonal X offset scales by facing X")
	assertTrue(math.abs(diagonal.center.z - -3.6) < EPSILON, "Diagonal Z offset scales by facing Z")
end

-- Test 2: stepWindup() decrements remaining time, clamps progress to 0..1, and impacts at <= 0.
local function testStepWindupCountdownProgressAndImpact()
	-- Arrange
	local slam = SlamBehavior.begin({ x = 0, z = 0 }, { x = 0, z = 1 }, RULES)

	-- Act + Assert: partial steps report normalized progress while remaining time counts down.
	local impactedEarly, progressEarly = SlamBehavior.stepWindup(slam, 0.5)
	assertTrue(impactedEarly == false, "No impact before windup finishes")
	assertTrue(math.abs(slam.windupRemaining - 1.0) < EPSILON, "Remaining windup decrements by dt")
	assertTrue(math.abs(progressEarly - (0.5 / 1.5)) < EPSILON, "Progress reflects elapsed fraction")

	local impactedMid, progressMid = SlamBehavior.stepWindup(slam, 0.5)
	assertTrue(impactedMid == false, "Still winding up before duration elapses")
	assertTrue(math.abs(progressMid - (1.0 / 1.5)) < EPSILON, "Progress advances on later steps")

	-- Landing exactly on zero must trigger impact and clamp progress to 1.0.
	local impactedAtZero, progressAtZero = SlamBehavior.stepWindup(slam, 0.5)
	assertTrue(impactedAtZero == true, "Impact triggers when windupRemaining reaches 0")
	assertTrue(progressAtZero == 1.0, "Impact progress clamps exactly to 1.0")

	-- Overshooting past zero must also report impact and clamped full progress.
	local overshoot = SlamBehavior.begin({ x = 0, z = 0 }, { x = 0, z = 1 }, RULES)
	local impactedOvershoot, progressOvershoot = SlamBehavior.stepWindup(overshoot, 3.0)
	assertTrue(impactedOvershoot == true, "Impact still triggers when dt overshoots windup")
	assertTrue(progressOvershoot == 1.0, "Overshoot progress clamps to 1.0")
end

-- Test 3: isHit() includes the center, exact radius boundary, and excludes points outside.
local function testIsHitInsideOutsideAndBoundary()
	-- Arrange: center at (0, 3.6) with radius 8.0 (from the shared rules).
	local slam = SlamBehavior.begin({ x = 0, z = 0 }, { x = 0, z = 1 }, RULES)

	-- Assert: point at the slam center counts as a hit.
	assertTrue(SlamBehavior.isHit(slam, { x = slam.center.x, z = slam.center.z }) == true, "Center is hit")

	-- Assert: a point inside the circle counts as a hit.
	assertTrue(
		SlamBehavior.isHit(slam, { x = slam.center.x + 4, z = slam.center.z }) == true,
		"Point inside radius is hit"
	)

	-- Assert: exact boundary (distance == radius) is inclusive because hit test uses <=.
	assertTrue(
		SlamBehavior.isHit(slam, { x = slam.center.x + RULES.telegraphRadius, z = slam.center.z }) == true,
		"Exact radius boundary is hit"
	)

	-- Assert: a point just past the boundary (distance > radius) is safe.
	assertTrue(
		SlamBehavior.isHit(slam, { x = slam.center.x + RULES.telegraphRadius + 0.01, z = slam.center.z }) == false,
		"Point outside radius is safe"
	)
	assertTrue(SlamBehavior.isHit(slam, { x = 30, z = -30 }) == false, "Far point is safe")
end

testBeginForwardOffsetCenter()
testStepWindupCountdownProgressAndImpact()
testIsHitInsideOutsideAndBoundary()

print("ALL SLAM BEHAVIOR TESTS PASSED!")
return true
