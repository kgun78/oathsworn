--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders and updates the Bottom-Center Fervor (Static Charge) pill and Rally charge counter badge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local UiConfig = require(Shared.Data.UiConfig)
local UiStyle = require(script.Parent.Parent.UiStyle)

local ResourceBar = {}
ResourceBar.__index = ResourceBar

-- Single formatting helper so the Fervor label always reads from Glossary.ClassResource
-- (uppercased to match the compact pill typography) without duplicating format strings.
local function formatFervorLabel(fervor: number, maxFervor: number): string
	return string.format("%s  %d / %d", string.upper(Glossary.ClassResource), fervor, maxFervor)
end

export type ResourceBar = typeof(setmetatable(
	{} :: {
		fervorFill: Frame,
		fervorLabel: TextLabel,
		rallyBadgeLabel: TextLabel,
	},
	ResourceBar
))

-- Constructs the Bottom-Center Fervor pill and Rally charge badge.
function ResourceBar.new(parent: ScreenGui): ResourceBar
	local palette = UiConfig.Palette

	local container = Instance.new("Frame")
	container.Name = "BottomCenterResourceBar"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -UiConfig.EdgeMarginY)
	container.Size =
		UDim2.new(0, UiConfig.CenterPillWidth + UiConfig.CenterChargeBadgeWidth + 8, 0, UiConfig.CenterPillHeight)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local fervTrack = Instance.new("Frame")
	fervTrack.Size = UDim2.new(0, UiConfig.CenterPillWidth, 0, UiConfig.CenterPillHeight)
	fervTrack.BackgroundColor3 = UiStyle.rgb(palette.PanelBgRGB)
	fervTrack.BackgroundTransparency = 0.12
	fervTrack.BorderSizePixel = 0
	fervTrack.Parent = container
	UiStyle.addCorner(fervTrack, UDim.new(1, 0))
	UiStyle.addStroke(fervTrack, UiStyle.rgb(palette.BronzeBorderRGB), 1.5)

	local fervFill = Instance.new("Frame")
	fervFill.Size = UDim2.fromScale(CombatConfig.StartingFervor / CombatConfig.MaxFervor, 1)
	fervFill.BackgroundColor3 = UiStyle.rgb(palette.FervorFillRGB)
	fervFill.BorderSizePixel = 0
	fervFill.Parent = fervTrack
	UiStyle.addCorner(fervFill, UDim.new(1, 0))

	local fervLabel = Instance.new("TextLabel")
	fervLabel.Size = UDim2.fromScale(1, 1)
	fervLabel.BackgroundTransparency = 1
	fervLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	fervLabel.TextStrokeTransparency = 0.3
	fervLabel.Font = Enum.Font.GothamBold
	fervLabel.TextSize = 11
	fervLabel.Text = formatFervorLabel(CombatConfig.StartingFervor, CombatConfig.MaxFervor)
	fervLabel.ZIndex = 2
	fervLabel.Parent = fervTrack

	local rallyBadge = Instance.new("Frame")
	rallyBadge.Position = UDim2.new(0, UiConfig.CenterPillWidth + 8, 0, 0)
	rallyBadge.Size = UDim2.new(0, UiConfig.CenterChargeBadgeWidth, 0, UiConfig.CenterPillHeight)
	rallyBadge.BackgroundColor3 = UiStyle.rgb(palette.PanelBgRGB)
	rallyBadge.BackgroundTransparency = 0.12
	rallyBadge.Parent = container
	UiStyle.addCorner(rallyBadge, UDim.new(1, 0))
	UiStyle.addStroke(rallyBadge, UiStyle.rgb(palette.BronzeBorderRGB), 1.5)

	local rallyBadgeLabel = Instance.new("TextLabel")
	rallyBadgeLabel.Size = UDim2.fromScale(1, 1)
	rallyBadgeLabel.BackgroundTransparency = 1
	rallyBadgeLabel.TextColor3 = UiStyle.rgb(palette.TextPrimaryRGB)
	rallyBadgeLabel.Font = Enum.Font.GothamBlack
	rallyBadgeLabel.TextSize = 11
	rallyBadgeLabel.Text = string.format("%d/%d", CombatConfig.MaxRallyCharges, CombatConfig.MaxRallyCharges)
	rallyBadgeLabel.Parent = rallyBadge

	return setmetatable({
		fervorFill = fervFill,
		fervorLabel = fervLabel,
		rallyBadgeLabel = rallyBadgeLabel,
	}, ResourceBar)
end

-- Updates the Fervor bar fill and Rally charge counter badge.
function ResourceBar.update(
	self: ResourceBar,
	fervor: number,
	maxFervor: number,
	rallyCharges: number,
	maxRallyCharges: number
)
	local ratio = math.clamp(fervor / maxFervor, 0, 1)
	self.fervorFill.Size = UDim2.fromScale(ratio, 1)
	self.fervorLabel.Text = formatFervorLabel(fervor, maxFervor)
	self.rallyBadgeLabel.Text = string.format("%d/%d", rallyCharges, maxRallyCharges)
end

return ResourceBar
