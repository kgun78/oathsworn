--!strict
-- Layer 3 (Client UI Component): a horizontal fill bar (track, fill and centered readout).
-- Used for Vitality, enemy health and Fervor; widgets only feed it ratios and text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)
local LabelComponent = require(script.Parent.LabelComponent)
local PlateComponent = require(script.Parent.PlateComponent)
local UiStyle = require(script.Parent.Parent.UiStyle)

export type BarProps = {
	size: UDim2,
	position: UDim2?,
	trackColor: { r: number, g: number, b: number },
	trackTransparency: number?,
	fillColor: { r: number, g: number, b: number },
	corner: UDim,
	strokeColor: { r: number, g: number, b: number },
	strokeWidth: number,
	textSize: number,
	outline: number,
}

export type BarComponent = {
	setRatio: (self: BarComponent, ratio: number) -> (),
	setText: (self: BarComponent, text: string) -> (),
	setFillColor: (self: BarComponent, color: { r: number, g: number, b: number }) -> (),
	track: Frame,
	fill: Frame,
	label: TextLabel,
}

local BarComponent = {}
BarComponent.__index = BarComponent

function BarComponent.new(parent: GuiObject, props: BarProps): BarComponent
	local track = PlateComponent.new(parent, {
		size = props.size,
		position = props.position,
		color = props.trackColor,
		transparency = props.trackTransparency,
		corner = props.corner,
		strokeColor = props.strokeColor,
		strokeWidth = props.strokeWidth,
		borderless = true,
	})

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = UiStyle.rgb(props.fillColor)
	fill.BorderSizePixel = 0
	fill.Parent = track
	UiStyle.addCorner(fill, props.corner)

	local label = LabelComponent.new(track, {
		textSize = props.textSize,
		outline = props.outline,
		color = UiTheme.Palette.TextPrimaryRGB,
		zIndex = 2,
	})

	return (setmetatable({ track = track, fill = fill, label = label }, BarComponent) :: any) :: BarComponent
end

-- Sets the filled fraction, clamped so bad data cannot overflow the track.
function BarComponent.setRatio(self: BarComponent, ratio: number)
	self.fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
end

function BarComponent.setText(self: BarComponent, text: string)
	self.label.Text = text
end

function BarComponent.setFillColor(self: BarComponent, color: { r: number, g: number, b: number })
	self.fill.BackgroundColor3 = UiStyle.rgb(color)
end

return BarComponent
