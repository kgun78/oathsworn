--!strict
-- Layer 3 (Client Adapter): maps Layer 1 layout config into the `HudPlacementShapes` spec.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local HudPlacementShapes = require(Shared.Core.HudPlacementShapes)

local HudPlacementMapper = {}

function HudPlacementMapper.getHeroFrameSpec(): HudPlacementShapes.Spec
	local hero = HudLayoutConfig.HeroFrame
	return {
		edgeMarginX = HudLayoutConfig.EdgeMarginX,
		edgeMarginY = HudLayoutConfig.EdgeMarginY,
		clearance = hero.ArcClearance,
		heroWidth = hero.PortraitDiameter + hero.BarWidth + hero.WidthPadding,
		arcWidth = ThumbArcConfig.FrameWidth,
		arcHeight = ThumbArcConfig.FrameHeight,
	}
end

return HudPlacementMapper
