--!strict
-- `PlayerProfileModel` is still a contract-only placeholder. This pins that it says so, and must be
-- replaced by real behaviour tests when the module is implemented.

local PlayerProfileModel = require("../src/Shared/Core/Models/PlayerProfileModel")

local function testPlaceholderReportsNotImplemented()
	local result = PlayerProfileModel.createEmpty(1)
	assert(result.ok == false and result.code == "NOT_IMPLEMENTED", "Placeholder says it is not ready")
	assert(result.data == nil, "Placeholder returns no data")
end

testPlaceholderReportsNotImplemented()

print("ALL PLAYER PROFILE MODEL TESTS PASSED!")
return true
