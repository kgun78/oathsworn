--!strict
-- Layer 3 (Client Adapter): maps Layer 1 config into the `HudBubbleController` rules.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local HudBubbleController = require(Shared.Core.HudBubbleController)

local HudBubbleRulesMapper = {}

function HudBubbleRulesMapper.getRules(): HudBubbleController.Rules
	-- Surge plus any Oath costs, so a new spender only needs a config entry.
	local costs = { CombatConfig.StaticSurgeFervorCost }
	for _, cost in ThumbArcConfig.OathFervorCosts do
		table.insert(costs, cost)
	end
	return { fervorCosts = costs, smoothingRate = ThumbArcConfig.FillSmoothingRate }
end

return HudBubbleRulesMapper
