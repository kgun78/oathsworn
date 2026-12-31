--!strict
-- Intent Validation Integration Tests
-- Tests intent routing and validation logic

local IntentRouter = require(game.ServerScriptService.Shared.Core.Combat.IntentRouter)
local CombatUtils = require(game.ServerScriptService.Shared.Core.Combat.Utils)
local CoreUtils = require(game.ServerScriptService.Shared.Core.Utils)

-- Mock dependencies
local mockPlayer = {}
mockPlayer.GetUserId = function(self)
	return 123456
end

-- Test fixtures
local validIntents = {
	"attack",
	"heal",
	"use_item",
	"defend",
}

local invalidIntents = {
	"invalid_action",
	"cheat",
	"debug",
}

-- Test 1: Intent validation
describe("Intent Validation", function()
	it("should validate valid intents", function()
		for _, intent in ipairs(validIntents) do
			local isValid, err = IntentRouter.validateIntent(intent, mockPlayer)
			assert.is_true(isValid)
			assert.is_nil(err)
		end
	end)

	it("should reject invalid intents", function()
		for _, intent in ipairs(invalidIntents) do
			local isValid, err = IntentRouter.validateIntent(intent, mockPlayer)
			assert.is_false(isValid)
			assert.is_not_nil(err)
		end
	end)
end)

-- Test 2: Intent routing
describe("Intent Routing", function()
	it("should route valid intents correctly", function()
		for _, intent in ipairs(validIntents) do
			local handler = IntentRouter.getHandler(intent)
			assert.is_not_nil(handler)
			assert.is_function(handler)
		end
	end)
end)
