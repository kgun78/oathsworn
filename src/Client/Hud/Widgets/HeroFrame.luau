--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders and updates the Top-Left Hero Portrait medallion, Nameplate, and Vitality bar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local UiConfig = require(Shared.Data.UiConfig)
local UiStyle = require(script.Parent.Parent.UiStyle)

local HeroFrame = {}
HeroFrame.__index = HeroFrame

export type HeroFrame = typeof(setmetatable(
	{} :: {
		vitalityFill: Frame,
		vitalityLabel: TextLabel,
	},
	HeroFrame
))

-- Constructs the Top-Left Hero Portrait and Vitality bar inside the parent ScreenGui.
function HeroFrame.new(parent: ScreenGui): HeroFrame
	local palette = UiConfig.Palette

	local container = Instance.new("Frame")
	container.Name = "TopLeftHeroFrame"
	container.Position = UDim2.new(0, UiConfig.EdgeMarginX, 0, UiConfig.EdgeMarginY)
	container.Size =
		UDim2.new(0, UiConfig.PortraitDiameter + UiConfig.TopLeftBarWidth + 10, 0, UiConfig.PortraitDiameter)
	container.BackgroundTransparency = 1
	container.Parent = parent

	-- Circular bronze-framed hero portrait medallion
	local portrait = Instance.new("Frame")
	portrait.Name = "PortraitCircle"
	portrait.Size = UDim2.new(0, UiConfig.PortraitDiameter, 0, UiConfig.PortraitDiameter)
	portrait.BackgroundColor3 = UiStyle.rgb(palette.PanelBgRGB)
	portrait.Parent = container
	UiStyle.addCorner(portrait, UDim.new(1, 0))
	UiStyle.addStroke(portrait, UiStyle.rgb(palette.BronzeBorderRGB), 2.5)

	local glyph = Instance.new("TextLabel")
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.BackgroundTransparency = 1
	glyph.TextColor3 = UiStyle.rgb(palette.BronzeBorderRGB)
	glyph.Font = Enum.Font.GothamBlack
	glyph.TextSize = 20
	glyph.Text = "⚡"
	glyph.Parent = portrait

	-- Nameplate banner: game title sourced from Glossary with the fixed Level 1 suffix
	local nameBanner = Instance.new("Frame")
	nameBanner.Position = UDim2.new(0, UiConfig.PortraitDiameter + 8, 0, 6)
	nameBanner.Size = UDim2.new(0, UiConfig.TopLeftBarWidth, 0, UiConfig.TopLeftNameHeight)
	nameBanner.BackgroundColor3 = UiStyle.rgb(palette.PanelBgRGB)
	nameBanner.BackgroundTransparency = palette.PanelBgTransparency
	nameBanner.Parent = container
	UiStyle.addCorner(nameBanner, UDim.new(0, 4))
	UiStyle.addStroke(nameBanner, UiStyle.rgb(palette.BronzeTrimRGB), 1)

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -12, 1, 0)
	nameLabel.Position = UDim2.new(0, 6, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 11
	nameLabel.Text = string.format("%s [Lv. 1]", Glossary.GameTitle)
	nameLabel.Parent = nameBanner

	-- Sleek Vitality bar beneath the nameplate
	local vitTrack = Instance.new("Frame")
	vitTrack.Position = UDim2.new(0, UiConfig.PortraitDiameter + 8, 0, 6 + UiConfig.TopLeftNameHeight + 4)
	vitTrack.Size = UDim2.new(0, UiConfig.TopLeftBarWidth, 0, UiConfig.TopLeftVitalityHeight)
	vitTrack.BackgroundColor3 = UiStyle.rgb(palette.BarTrackRGB)
	vitTrack.BorderSizePixel = 0
	vitTrack.Parent = container
	UiStyle.addCorner(vitTrack, UDim.new(0, 4))
	UiStyle.addStroke(vitTrack, UiStyle.rgb(palette.BronzeTrimRGB), 1)

	local vitFill = Instance.new("Frame")
	vitFill.Size = UDim2.fromScale(1, 1)
	vitFill.BackgroundColor3 = UiStyle.rgb(palette.VitalityFillRGB)
	vitFill.BorderSizePixel = 0
	vitFill.Parent = vitTrack
	UiStyle.addCorner(vitFill, UDim.new(0, 4))

	local vitLabel = Instance.new("TextLabel")
	vitLabel.Size = UDim2.fromScale(1, 1)
	vitLabel.BackgroundTransparency = 1
	vitLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	vitLabel.TextStrokeTransparency = 0.35
	vitLabel.Font = Enum.Font.GothamBold
	vitLabel.TextSize = 10
	vitLabel.Text = string.format("%d / %d", CombatConfig.StartingVitality, CombatConfig.MaxVitality)
	vitLabel.ZIndex = 2
	vitLabel.Parent = vitTrack

	return setmetatable({
		vitalityFill = vitFill,
		vitalityLabel = vitLabel,
	}, HeroFrame)
end

-- Updates the Vitality fill bar width, low-health color threshold, and numeric text.
function HeroFrame.update(self: HeroFrame, vitality: number, maxVitality: number)
	local palette = UiConfig.Palette
	local ratio = math.clamp(vitality / maxVitality, 0, 1)
	self.vitalityFill.Size = UDim2.fromScale(ratio, 1)
	self.vitalityFill.BackgroundColor3 = if ratio <= 0.3
		then UiStyle.rgb(palette.VitalityLowRGB)
		else UiStyle.rgb(palette.VitalityFillRGB)
	self.vitalityLabel.Text = string.format("%d / %d", math.floor(vitality + 0.5), maxVitality)
end

return HeroFrame
