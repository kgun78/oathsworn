--!strict
-- Layer 3 (Client HUD Widget): top-center selected enemy bar, hidden without a target.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local BarComponent = require(script.Parent.Parent.Components.BarComponent)
local LabelComponent = require(script.Parent.Parent.Components.LabelComponent)
local PlateComponent = require(script.Parent.Parent.Components.PlateComponent)

local LAYOUT = HudLayoutConfig.TargetBar
local PALETTE = UiTheme.Palette
local BAR_LEFT = LAYOUT.EmblemSize + LAYOUT.Gap

local TargetBarWidget = {}
TargetBarWidget.__index = TargetBarWidget

export type TargetSnapshot = {
	id: string,
	name: string,
	phase: string,
	vitality: number,
	maxVitality: number,
}

export type TargetBarWidget = typeof(setmetatable(
	{} :: { root: Frame, nameLabel: TextLabel, healthBar: BarComponent.BarComponent },
	TargetBarWidget
))

local function createContainer(parent: ScreenGui): Frame
	local frame = Instance.new("Frame")
	frame.Name = "TopCenterTargetFrame"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, HudLayoutConfig.EdgeMarginY)
	frame.Size = UDim2.new(0, LAYOUT.BarWidth + BAR_LEFT, 0, LAYOUT.Height)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = parent
	return frame
end

local function createEmblem(container: Frame)
	local emblem = PlateComponent.new(container, {
		size = UDim2.new(0, LAYOUT.EmblemSize, 0, LAYOUT.EmblemSize),
		position = UDim2.new(0, 0, 0, LAYOUT.EmblemTop),
		color = PALETTE.PanelBgRGB,
		corner = UDim.new(1, 0),
		strokeColor = PALETTE.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Bold,
	})
	LabelComponent.new(emblem, {
		text = UiTheme.Icons.Target,
		textSize = UiTheme.TextSize.Icon,
		font = "Heavy",
		color = PALETTE.TargetIconRGB,
	})
end

local function createHealthBar(container: Frame): BarComponent.BarComponent
	return BarComponent.new(container, {
		position = UDim2.new(0, BAR_LEFT, 0, LAYOUT.BarTop),
		size = UDim2.new(0, LAYOUT.BarWidth, 0, LAYOUT.BarHeight),
		trackColor = PALETTE.BarTrackRGB,
		fillColor = PALETTE.TargetHealthFillRGB,
		corner = UDim.new(0, UiTheme.CornerRadius),
		strokeColor = PALETTE.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Medium,
		textSize = UiTheme.TextSize.Small,
		outline = UiTheme.TextOutline.Strong,
	})
end

function TargetBarWidget.new(parent: ScreenGui): TargetBarWidget
	local container = createContainer(parent)
	createEmblem(container)
	local nameLabel = LabelComponent.new(container, {
		position = UDim2.new(0, BAR_LEFT, 0, 0),
		size = UDim2.new(0, LAYOUT.BarWidth, 0, LAYOUT.NameHeight),
		textSize = UiTheme.TextSize.Body,
		outline = UiTheme.TextOutline.Soft,
		alignLeft = true,
	})
	return setmetatable(
		{ root = container, nameLabel = nameLabel, healthBar = createHealthBar(container) },
		TargetBarWidget
	)
end

-- Shows the target's health and phase, or hides the bar for no target / defeated target.
function TargetBarWidget.update(self: TargetBarWidget, target: TargetSnapshot?)
	if not target or target.phase == "DEFEATED" then
		self.root.Visible = false
		return
	end
	self.root.Visible = true
	self.healthBar:setRatio(target.vitality / target.maxVitality)
	self.healthBar:setText(string.format("%d / %d", math.floor(target.vitality + 0.5), target.maxVitality))
	self.nameLabel.Text = string.format("%s  [%s]", string.upper(target.name), target.phase)
end

function TargetBarWidget.destroy(self: TargetBarWidget)
	self.root:Destroy()
end

return TargetBarWidget
