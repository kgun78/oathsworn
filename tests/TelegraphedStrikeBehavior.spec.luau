--!strict
-- Unit tests for TelegraphedStrikeBehavior: windup progress, impact and area lock.

local TelegraphShapes = require("../src/Shared/Core/TelegraphShapes")
local TelegraphedStrikeBehavior = require("../src/Shared/Core/Behaviors/TelegraphedStrikeBehavior")

local behavior = TelegraphedStrikeBehavior.new(TelegraphShapes)
local TELEGRAPH = { id = "c", shape = "Circle", windupSeconds = 1.5, radius = 8, forwardOffsetRatio = 0 }

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testProgressAndImpact()
	local strike = behavior.begin({ x = 0, z = 0 }, { x = 0, z = 1 }, TELEGRAPH)

	local early, progress = behavior.stepWindup(strike, 0.5)
	assertTrue(not early and math.abs(progress - 1 / 3) < 1e-6, "Progress follows elapsed time")
	local impacted, full = behavior.stepWindup(strike, 5)
	assertTrue(impacted and full == 1, "Overshoot impacts at full progress")
end

local function testAreaStaysWhereItStarted()
	local attacker = { x = 0, z = 0 }
	local strike = behavior.begin(attacker, { x = 0, z = 1 }, TELEGRAPH)

	attacker.x = 100

	assertTrue(behavior.isHit(strike, { x = 0, z = 0 }), "Area does not follow the attacker")
end

testProgressAndImpact()
testAreaStaysWhereItStarted()

print("ALL TELEGRAPHED STRIKE TESTS PASSED!")
return true
