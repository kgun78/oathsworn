--!strict
-- Layer 2 unit tests: rebinding, swapping, reserved keys and reset.

local KeyBindingController = require("../src/Shared/Core/KeyBindingController")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function new()
	return KeyBindingController.new({ { id = "Attack", key = "F" }, { id = "Rally", key = "G" } }, { "Escape" })
end

local function testRebindAndReset()
	local state = new()
	assertTrue(KeyBindingController.rebind(state, "Attack", "T").ok, "rebinds")
	assertTrue(state.keys.Attack == "T" and state.keys.Rally == "G", "only that action")
	KeyBindingController.reset(state)
	assertTrue(state.keys.Attack == "F", "reset")
end

local function testTakenKeySwaps()
	local state = new()
	KeyBindingController.rebind(state, "Attack", "G")
	assertTrue(state.keys.Attack == "G" and state.keys.Rally == "F", "swapped")
end

local function testRefusals()
	local state = new()
	assertTrue(KeyBindingController.rebind(state, "Attack", "Escape").reason == "RESERVED_KEY", "reserved")
	assertTrue(KeyBindingController.rebind(state, "Jump", "J").reason == "UNKNOWN_ACTION", "unknown")
	assertTrue(state.keys.Attack == "F", "unchanged")
end

testRebindAndReset()
testTakenKeySwaps()
testRefusals()

print("ALL KEY BINDING TESTS PASSED!")
return true
