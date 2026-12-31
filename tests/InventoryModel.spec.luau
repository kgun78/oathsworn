--!strict
-- `InventoryModel` is still a contract-only placeholder. This pins that it says so, and must be
-- replaced by real behaviour tests when the module is implemented.

local InventoryModel = require("../src/Shared/Core/Models/InventoryModel")

local function testPlaceholderReportsNotImplemented()
	local result = InventoryModel.createEmpty()
	assert(result.ok == false and result.code == "NOT_IMPLEMENTED", "Placeholder says it is not ready")
	assert(result.data == nil, "Placeholder returns no data")
end

testPlaceholderReportsNotImplemented()

print("ALL INVENTORY MODEL TESTS PASSED!")
return true
