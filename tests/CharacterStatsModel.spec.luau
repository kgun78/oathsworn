--!strict
-- `CharacterStatsModel` is still a contract-only placeholder. This pins that it says so, and must be
-- replaced by real behaviour tests when the module is implemented.

local CharacterStatsModel = require("../src/Shared/Core/Models/CharacterStatsModel")

local function testPlaceholderReportsNotImplemented()
	local result = CharacterStatsModel.compute({ baseStats = {}, passiveBonuses = {}, achievementBonuses = {} })
	assert(result.ok == false and result.code == "NOT_IMPLEMENTED", "Placeholder says it is not ready")
	assert(result.data == nil, "Placeholder returns no data")
end

testPlaceholderReportsNotImplemented()

print("ALL CHARACTER STATS MODEL TESTS PASSED!")
return true
