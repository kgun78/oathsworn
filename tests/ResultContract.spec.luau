--!strict
-- Unit tests for the canonical Result envelope contract (`src/Shared/Core/Models/ResultContract.luau`).
-- Arrange-Act-Assert structure: each local function covers one behavior
-- (happy path, guard state, ErrorCodes constant stability). Pure Luau — runs
-- headless under Lune with zero engine globals.

local ResultContract = require("../src/Shared/Core/Models/ResultContract")

-- Happy path: ok() builds a successful envelope with a payload.
local function testOkEnvelope()
	local result = ResultContract.ok({ value = 42 })
	assert(result.ok == true, "ok envelope must be marked ok")
	assert(result.code == nil, "ok envelope must not carry a failure code")
	assert(result.data ~= nil and result.data.value == 42, "ok envelope must carry the payload")
end
testOkEnvelope()

-- Guard state: fail() builds a failed envelope carrying the machine-readable code.
local function testFailEnvelope()
	local result = ResultContract.fail("ON_COOLDOWN")
	assert(result.ok == false, "fail envelope must be marked not-ok")
	assert(result.code == "ON_COOLDOWN", "fail envelope must carry the failure code")
	assert(result.data == nil, "fail envelope allows a nil payload")
end
testFailEnvelope()

-- ErrorCodes table: canonical constants exist and mirror their key names exactly,
-- so a rename that breaks the key <-> string contract is caught at test time.
local function testErrorCodesStability()
	local codes = ResultContract.ErrorCodes
	assert(codes ~= nil, "ErrorCodes table must be exported")

	-- Every canonical failure code required by ROADMAP Slice 5.6 must exist.
	local requiredCodes = {
		"INVALID_INPUT",
		"ON_COOLDOWN",
		"INSUFFICIENT_RESOURCE",
		"DEAD",
		"STORE_FAILURE",
		"RATE_LIMITED",
		"UNRECOGNIZED_INTENT",
		"INTERNAL_ERROR",
	}
	for _, name in ipairs(requiredCodes) do
		local value = codes[name]
		assert(typeof(value) == "string", "ErrorCodes." .. name .. " must be a string")
		assert(value == name, "ErrorCodes." .. name .. " must mirror its key name")
	end
end
testErrorCodesStability()

-- fail() must round-trip through ErrorCodes constants without string drift.
local function testFailWithErrorCode()
	local result = ResultContract.fail(ResultContract.ErrorCodes.STORE_FAILURE)
	assert(result.ok == false, "fail envelope built from ErrorCodes must be not-ok")
	assert(result.code == "STORE_FAILURE", "code must match the ErrorCodes constant value")
end
testFailWithErrorCode()

return true
