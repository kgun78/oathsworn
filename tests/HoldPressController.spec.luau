--!strict
-- Unit tests for the press-and-hold timer.

local HoldPressController = require("../src/Shared/Core/HoldPressController")

local function testTapNeverBecomesAHold()
	local state = HoldPressController.new(0.4)
	HoldPressController.press(state)
	assert(not HoldPressController.step(state, 0.2), "Short press is not a hold")
	HoldPressController.release(state)
	assert(not HoldPressController.step(state, 1), "Released press stays quiet")
end

local function testHoldFiresOnceAtTheThreshold()
	local state = HoldPressController.new(0.4)
	HoldPressController.press(state)
	assert(not HoldPressController.step(state, 0.25), "Below the threshold")
	assert(HoldPressController.step(state, 0.25), "Crossing the threshold fires")
	assert(not HoldPressController.step(state, 1), "Keeps quiet while still held")
end

local function testNewPressStartsOver()
	local state = HoldPressController.new(0.4)
	HoldPressController.press(state)
	HoldPressController.step(state, 0.3)
	HoldPressController.release(state)
	HoldPressController.press(state)
	assert(not HoldPressController.step(state, 0.3), "Time does not carry over")
	assert(HoldPressController.step(state, 0.1), "Second press fires on its own time")
end

local function testIdleTimerDoesNothing()
	local state = HoldPressController.new(0.4)
	assert(not HoldPressController.step(state, 5), "No press, no hold")
end

testTapNeverBecomesAHold()
testHoldFiresOnceAtTheThreshold()
testNewPressStartsOver()
testIdleTimerDoesNothing()

print("ALL HOLD PRESS TESTS PASSED!")
return true
