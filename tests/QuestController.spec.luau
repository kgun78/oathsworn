--!strict
-- `QuestController` is still a contract-only placeholder. This pins that it says so, and must be
-- replaced by real behaviour tests when the module is implemented.

local QuestController = require("../src/Shared/Core/Models/QuestController")

local function testPlaceholderReportsNotImplemented()
	local result = QuestController.createEmptyLedger()
	assert(result.ok == false and result.code == "NOT_IMPLEMENTED", "Placeholder says it is not ready")
	assert(result.data == nil, "Placeholder returns no data")
end

testPlaceholderReportsNotImplemented()

print("ALL QUEST CONTROLLER TESTS PASSED!")
return true
