--!strict
-- Layer 2 unit tests: a held key repeats at its pace and stops on release.

local KeyRepeatController = require("../src/Shared/Core/KeyRepeatController")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testHeldKeyRepeats()
	local state = KeyRepeatController.new(1)
	assertTrue(KeyRepeatController.press(state), "acts at once")
	assertTrue(not KeyRepeatController.step(state, 0.5, true), "not yet")
	assertTrue(KeyRepeatController.step(state, 0.5, true), "then again")
end

local function testReleaseStops()
	local state = KeyRepeatController.new(1)
	KeyRepeatController.press(state)
	assertTrue(not KeyRepeatController.step(state, 2, false), "released")
	assertTrue(not KeyRepeatController.step(state, 2, true), "stays released until pressed")
end

local function testTappingCannotBeatThePace()
	local state = KeyRepeatController.new(1)
	KeyRepeatController.press(state)
	KeyRepeatController.step(state, 0.2, false)
	assertTrue(not KeyRepeatController.press(state), "too soon")
	assertTrue(KeyRepeatController.step(state, 0.8, true), "acts when due")
end

testHeldKeyRepeats()
testReleaseStops()
testTappingCannotBeatThePace()

print("ALL KEY REPEAT TESTS PASSED!")
return true
