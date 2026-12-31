--!strict
-- Layer 3 (Client HUD Widget): bottom-center Fervor pill and Rally charge badge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local BarComponent = require(script.Parent.Parent.Components.BarComponent)
local LabelComponent = require(script.Parent.Parent.Components.LabelComponent)
local PlateComponent = require(script.Parent.Parent.Components.PlateComponent)

local LAYOUT = HudLayoutConfig.ResourceBar
local PALETTE = UiTheme.Palette

local ResourceBarWidget = {}
ResourceBarWidget.__index = ResourceBarWidget

export type ResourceBarWidget = typeof(setmetatable(
	{} :: { root: Frame, fervorBar: BarComponent.BarComponent, rallyBadgeLabel: TextLabel },
	ResourceBarWidget
))

local function formatFervorLabel(fervor: number, maxFervor: number): string
	return string.format("%s  %d / %d", string.upper(Glossary.ClassResource), fervor, maxFervor)
end

local function createContainer(parent: ScreenGui): Frame
	local container = Instance.new("Frame")
	container.Name = "BottomCenterResourceBar"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -HudLayoutConfig.EdgeMarginY)
	container.Size = UDim2.new(0, LAYOUT.PillWidth + LAYOUT.BadgeWidth + LAYOUT.Gap, 0, LAYOUT.PillHeight)
	container.BackgroundTransparency = 1
	container.Parent = parent
	return container
end

local function createFervorBar(container: Frame): BarComponent.BarComponent
	local bar = BarComponent.new(container, {
		size = UDim2.new(0, LAYOUT.PillWidth, 0, LAYOUT.PillHeight),
		trackColor = PALETTE.PanelBgRGB,
		trackTransparency = PALETTE.PanelBgSolidTransparency,
		fillColor = PALETTE.FervorFillRGB,
		corner = UDim.new(1, 0),
		strokeColor = PALETTE.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Medium,
		textSize = UiTheme.TextSize.Body,
		outline = UiTheme.TextOutline.Strong,
	})
	bar:setRatio(CombatConfig.StartingFervor / CombatConfig.MaxFervor)
	bar:setText(formatFervorLabel(CombatConfig.StartingFervor, CombatConfig.MaxFervor))
	return bar
end

local function createRallyBadge(container: Frame): TextLabel
	local badge = PlateComponent.new(container, {
		position = UDim2.new(0, LAYOUT.PillWidth + LAYOUT.Gap, 0, 0),
		size = UDim2.new(0, LAYOUT.BadgeWidth, 0, LAYOUT.PillHeight),
		color = PALETTE.PanelBgRGB,
		transparency = PALETTE.PanelBgSolidTransparency,
		corner = UDim.new(1, 0),
		strokeColor = PALETTE.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Medium,
	})
	return LabelComponent.new(badge, {
		text = string.format("%d/%d", CombatConfig.MaxRallyCharges, CombatConfig.MaxRallyCharges),
		textSize = UiTheme.TextSize.Body,
		font = "Heavy",
	})
end

function ResourceBarWidget.new(parent: ScreenGui): ResourceBarWidget
	local container = createContainer(parent)
	return setmetatable({
		root = container,
		fervorBar = createFervorBar(container),
		rallyBadgeLabel = createRallyBadge(container),
	}, ResourceBarWidget)
end

function ResourceBarWidget.update(
	self: ResourceBarWidget,
	fervor: number,
	maxFervor: number,
	rallyCharges: number,
	maxRallyCharges: number
)
	self.fervorBar:setRatio(fervor / maxFervor)
	self.fervorBar:setText(formatFervorLabel(fervor, maxFervor))
	self.rallyBadgeLabel.Text = string.format("%d/%d", rallyCharges, maxRallyCharges)
end

function ResourceBarWidget.destroy(self: ResourceBarWidget)
	self.root:Destroy()
end

return ResourceBarWidget
