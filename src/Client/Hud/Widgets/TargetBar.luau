--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders and updates the Top-Center Selected Enemy Health Bar (hidden when no target is selected).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local UiConfig = require(Shared.Data.UiConfig)
local UiStyle = require(script.Parent.Parent.UiStyle)

local TargetBar = {}
TargetBar.__index = TargetBar

export type TargetSnapshot = {
	id: string,
	name: string,
	phase: string,
	vitality: number,
	maxVitality: number,
}

export type TargetBar = typeof(setmetatable(
	{} :: {
		frame: Frame,
		nameLabel: TextLabel,
		healthFill: Frame,
		hpLabel: TextLabel,
	},
	TargetBar
))

-- Constructs the Top-Center Selected Enemy bar (hidden by default until an enemy is targeted).
function TargetBar.new(parent: ScreenGui): TargetBar
	local palette = UiConfig.Palette

	local frame = Instance.new("Frame")
	frame.Name = "TopCenterTargetFrame"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, UiConfig.EdgeMarginY)
	frame.Size = UDim2.new(0, UiConfig.BossBarWidth + UiConfig.BossEmblemSize + 8, 0, 40)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = parent

	local emblem = Instance.new("Frame")
	emblem.Size = UDim2.new(0, UiConfig.BossEmblemSize, 0, UiConfig.BossEmblemSize)
	emblem.Position = UDim2.new(0, 0, 0, 2)
	emblem.BackgroundColor3 = UiStyle.rgb(palette.PanelBgRGB)
	emblem.Parent = frame
	UiStyle.addCorner(emblem, UDim.new(1, 0))
	UiStyle.addStroke(emblem, UiStyle.rgb(palette.BronzeBorderRGB), 2)

	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.fromScale(1, 1)
	icon.BackgroundTransparency = 1
	icon.TextColor3 = UiStyle.rgb(palette.TargetIconRGB)
	icon.Font = Enum.Font.GothamBlack
	icon.TextSize = 16
	icon.Text = "🎯"
	icon.Parent = emblem

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Position = UDim2.new(0, UiConfig.BossEmblemSize + 8, 0, 0)
	nameLabel.Size = UDim2.new(0, UiConfig.BossBarWidth, 0, 16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	nameLabel.TextStrokeTransparency = 0.35
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 11
	nameLabel.Parent = frame

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, UiConfig.BossEmblemSize + 8, 0, 18)
	track.Size = UDim2.new(0, UiConfig.BossBarWidth, 0, UiConfig.BossBarHeight)
	track.BackgroundColor3 = UiStyle.rgb(palette.BarTrackRGB)
	track.BorderSizePixel = 0
	track.Parent = frame
	UiStyle.addCorner(track, UDim.new(0, 4))
	UiStyle.addStroke(track, UiStyle.rgb(palette.BronzeBorderRGB), 1.5)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = UiStyle.rgb(palette.TargetHealthFillRGB)
	fill.BorderSizePixel = 0
	fill.Parent = track
	UiStyle.addCorner(fill, UDim.new(0, 4))

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.BackgroundTransparency = 1
	hpLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	hpLabel.TextStrokeTransparency = 0.3
	hpLabel.Font = Enum.Font.GothamBold
	hpLabel.TextSize = 10
	hpLabel.ZIndex = 2
	hpLabel.Parent = track

	return setmetatable({
		frame = frame,
		nameLabel = nameLabel,
		healthFill = fill,
		hpLabel = hpLabel,
	}, TargetBar)
end

-- Updates the bar with the active target's health/phase, or hides it when target is nil or defeated.
function TargetBar.update(self: TargetBar, target: TargetSnapshot?)
	if target and target.phase ~= "DEFEATED" then
		self.frame.Visible = true
		local ratio = math.clamp(target.vitality / target.maxVitality, 0, 1)
		self.healthFill.Size = UDim2.fromScale(ratio, 1)
		self.nameLabel.Text = string.format("%s  [%s]", string.upper(target.name), target.phase)
		self.hpLabel.Text = string.format("%d / %d", math.floor(target.vitality + 0.5), target.maxVitality)
	else
		self.frame.Visible = false
	end
end

return TargetBar
