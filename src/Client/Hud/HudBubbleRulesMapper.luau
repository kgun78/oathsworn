--!strict
-- Layer 3 (Client Adapter): maps Layer 1 config into the `HudBubbleController` rules.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local HudBubbleController = require(Shared.Core.HudBubbleController)

local HudBubbleRulesMapper = {}

function HudBubbleRulesMapper.getRules(): HudBubbleController.Rules
	-- Surge plus any Oath costs, so a new spender only needs a config entry.
	local costs = { CombatConfig.StaticSurgeFervorCost }
	-- The list is empty until the first Oath ships, so its type has to be stated.
	for _, cost in ThumbArcConfig.OathFervorCosts :: { number } do
		table.insert(costs, cost)
	end
	return { fervorCosts = costs, smoothingRate = ThumbArcConfig.FillSmoothingRate }
end

-- Bubbles holding what a fresh hero has, shown before the first server snapshot.
function HudBubbleRulesMapper.createState(): HudBubbleController.State
	local bubbles = HudBubbleController.new(HudBubbleRulesMapper.getRules())
	HudBubbleController.setFervor(bubbles, CombatConfig.StartingFervor, CombatConfig.MaxFervor)
	HudBubbleController.setRally(bubbles, CombatConfig.MaxRallyCharges, CombatConfig.MaxRallyCharges)
	HudBubbleController.setDodge(bubbles, MovementConfig.MaxDodgeCharges, MovementConfig.MaxDodgeCharges, 0)
	HudBubbleController.snap(bubbles)
	return bubbles
end

return HudBubbleRulesMapper
