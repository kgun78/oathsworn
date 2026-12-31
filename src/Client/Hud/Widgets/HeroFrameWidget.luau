--!strict
-- Layer 3 (Client HUD Widget): bottom-center portrait, nameplate and Vitality bar, kept clear of the
-- thumb arc on any screen width.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local HudPlacementShapes = require(Shared.Core.HudPlacementShapes)
local BarComponent = require(script.Parent.Parent.Components.BarComponent)
local LabelComponent = require(script.Parent.Parent.Components.LabelComponent)
local PlateComponent = require(script.Parent.Parent.Components.PlateComponent)
local HudPlacementMapper = require(script.Parent.Parent.HudPlacementMapper)

local LAYOUT = HudLayoutConfig.HeroFrame
local PALETTE = UiTheme.Palette
local BAR_LEFT = LAYOUT.PortraitDiameter + LAYOUT.Gap

local HeroFrameWidget = {}
HeroFrameWidget.__index = HeroFrameWidget

export type HeroFrameWidget = typeof(setmetatable(
	{} :: { root: Frame, vitalityBar: BarComponent.BarComponent, resizeConnection: RBXScriptConnection? },
	HeroFrameWidget
))

local function createContainer(parent: ScreenGui): Frame
	local container = Instance.new("Frame")
	container.Name = "BottomCenterHeroFrame"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Size =
		UDim2.new(0, LAYOUT.PortraitDiameter + LAYOUT.BarWidth + LAYOUT.WidthPadding, 0, LAYOUT.PortraitDiameter)
	container.BackgroundTransparency = 1
	container.Parent = parent
	return container
end

-- Circular bronze-framed portrait medallion.
local function createPortrait(container: Frame)
	local portrait = PlateComponent.new(container, {
		name = "PortraitCircle",
		size = UDim2.new(0, LAYOUT.PortraitDiameter, 0, LAYOUT.PortraitDiameter),
		color = PALETTE.PanelBgRGB,
		corner = UDim.new(1, 0),
		strokeColor = PALETTE.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Portrait,
	})
	LabelComponent.new(portrait, {
		text = UiTheme.Icons.HeroPortrait,
		textSize = UiTheme.TextSize.Glyph,
		font = "Heavy",
		color = PALETTE.BronzeBorderRGB,
	})
end

local function createNameplate(container: Frame)
	local banner = PlateComponent.new(container, {
		position = UDim2.new(0, BAR_LEFT, 0, LAYOUT.NameTop),
		size = UDim2.new(0, LAYOUT.BarWidth, 0, LAYOUT.NameHeight),
		color = PALETTE.PanelBgRGB,
		transparency = PALETTE.PanelBgTransparency,
		corner = UDim.new(0, UiTheme.CornerRadius),
		strokeColor = PALETTE.BronzeTrimRGB,
		strokeWidth = UiTheme.Stroke.Thin,
	})
	LabelComponent.new(banner, {
		text = string.format("%s [%s %d]", Glossary.GameTitle, Glossary.LevelAbbreviation, LAYOUT.PlaceholderLevel),
		textSize = UiTheme.TextSize.Body,
		size = UDim2.new(1, -2 * LAYOUT.NamePaddingX, 1, 0),
		position = UDim2.new(0, LAYOUT.NamePaddingX, 0, 0),
		alignLeft = true,
	})
end

local function createVitalityBar(container: Frame): BarComponent.BarComponent
	local bar = BarComponent.new(container, {
		position = UDim2.new(0, BAR_LEFT, 0, LAYOUT.NameTop + LAYOUT.NameHeight + LAYOUT.BarSpacing),
		size = UDim2.new(0, LAYOUT.BarWidth, 0, LAYOUT.VitalityHeight),
		trackColor = PALETTE.BarTrackRGB,
		fillColor = PALETTE.VitalityFillRGB,
		corner = UDim.new(0, UiTheme.CornerRadius),
		strokeColor = PALETTE.BronzeTrimRGB,
		strokeWidth = UiTheme.Stroke.Thin,
		textSize = UiTheme.TextSize.Small,
		outline = UiTheme.TextOutline.Soft,
	})
	bar:setText(string.format("%d / %d", CombatConfig.StartingVitality, CombatConfig.MaxVitality))
	return bar
end

function HeroFrameWidget.new(parent: ScreenGui): HeroFrameWidget
	local container = createContainer(parent)
	createPortrait(container)
	createNameplate(container)
	return setmetatable({ root = container, vitalityBar = createVitalityBar(container) }, HeroFrameWidget)
end

-- Places the frame now and again whenever the screen changes size.
function HeroFrameWidget.start(self: HeroFrameWidget, screenGui: ScreenGui)
	local spec = HudPlacementMapper.getHeroFrameSpec()
	local function place()
		local uiScale = screenGui:FindFirstChildOfClass("UIScale")
		local scale = if uiScale then uiScale.Scale else 1
		local offset = HudPlacementShapes.heroFrame(screenGui.AbsoluteSize.X, scale, spec)
		self.root.Position = UDim2.new(0.5, offset.x, 1, offset.y)
	end
	self.resizeConnection = screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

-- Updates fill width, low-health color and numeric readout.
function HeroFrameWidget.update(self: HeroFrameWidget, vitality: number, maxVitality: number)
	local ratio = math.clamp(vitality / maxVitality, 0, 1)
	self.vitalityBar:setRatio(ratio)
	self.vitalityBar:setFillColor(
		if ratio <= LAYOUT.LowVitalityRatio then PALETTE.VitalityLowRGB else PALETTE.VitalityFillRGB
	)
	self.vitalityBar:setText(string.format("%d / %d", math.floor(vitality + 0.5), maxVitality))
end

function HeroFrameWidget.destroy(self: HeroFrameWidget)
	if self.resizeConnection then
		self.resizeConnection:Disconnect()
	end
	self.root:Destroy()
end

return HeroFrameWidget
