--!strict
-- Layer 3 (Client UI Component): a transparent themed TextLabel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.UiStyle)

export type LabelProps = {
	text: string?,
	textSize: number,
	font: string?, -- Key of UiTheme.Fonts; defaults to Bold
	color: { r: number, g: number, b: number }?, -- Defaults to primary text
	size: UDim2?, -- Defaults to filling the parent
	position: UDim2?,
	outline: number?, -- TextStrokeTransparency
	alignLeft: boolean?,
	zIndex: number?,
}

local LabelComponent = {}

function LabelComponent.new(parent: GuiObject, props: LabelProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = props.size or UDim2.fromScale(1, 1)
	if props.position then
		label.Position = props.position
	end
	label.BackgroundTransparency = 1
	label.TextColor3 = UiStyle.rgb(props.color or UiTheme.Palette.TextPrimaryRGB)
	label.Font = (Enum.Font :: any)[(UiTheme.Fonts :: any)[props.font or "Bold"]]
	label.TextSize = props.textSize
	if props.text then
		label.Text = props.text
	end
	if props.outline then
		label.TextStrokeTransparency = props.outline
	end
	if props.alignLeft then
		label.TextXAlignment = Enum.TextXAlignment.Left
	end
	if props.zIndex then
		label.ZIndex = props.zIndex
	end
	label.Parent = parent
	return label
end

return LabelComponent
