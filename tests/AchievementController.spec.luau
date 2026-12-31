--!strict
-- `AchievementController` is still a contract-only placeholder. This pins that it says so, and must be
-- replaced by real behaviour tests when the module is implemented.

local AchievementController = require("../src/Shared/Core/Models/AchievementController")

local function testPlaceholderReportsNotImplemented()
	local result = AchievementController.createEmptyLedger()
	assert(result.ok == false and result.code == "NOT_IMPLEMENTED", "Placeholder says it is not ready")
	assert(result.data == nil, "Placeholder returns no data")
end

testPlaceholderReportsNotImplemented()

print("ALL ACHIEVEMENT CONTROLLER TESTS PASSED!")
return true
