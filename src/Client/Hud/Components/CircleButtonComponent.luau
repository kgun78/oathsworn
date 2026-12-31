--!strict
-- Layer 3 (Client UI Component): a round touch/click button. Disabled buttons are inert and
-- use muted colors; callers add a text tag so the state is never color-only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.UiStyle)

export type CircleButtonProps = {
	name: string,
	text: string,
	diameter: number,
	position: UDim2,
	textSize: number,
	transparency: number,
	strokeColor: { r: number, g: number, b: number },
	strokeWidth: number,
	disabled: boolean,
}

local CircleButtonComponent = {}

function CircleButtonComponent.new(parent: GuiObject, props: CircleButtonProps): TextButton
	local palette = UiTheme.Palette
	local button = Instance.new("TextButton")
	button.Name = props.name
	button.AnchorPoint = Vector2.new(1, 1)
	button.Size = UDim2.new(0, props.diameter, 0, props.diameter)
	button.Position = props.position
	button.BackgroundColor3 = UiStyle.rgb(if props.disabled then palette.ButtonDisabledRGB else palette.ButtonIdleRGB)
	button.BackgroundTransparency = props.transparency
	button.TextColor3 = UiStyle.rgb(if props.disabled then palette.TextMutedRGB else palette.TextPrimaryRGB)
	button.Font = (Enum.Font :: any)[UiTheme.Fonts.Bold]
	button.TextSize = props.textSize
	button.Text = props.text
	button.Parent = parent
	UiStyle.addRound(button)

	if props.disabled then
		button.Active = false
		button.AutoButtonColor = false
	end
	UiStyle.addStroke(button, UiStyle.rgb(props.strokeColor), props.strokeWidth)
	return button
end

return CircleButtonComponent
