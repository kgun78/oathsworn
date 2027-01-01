--!strict
-- Layer 3 (Client UI Component): the three kinds of row in the test menu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Data.DevMenuConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.Hud.UiStyle)
local LabelComponent = require(script.Parent.Parent.Hud.Components.LabelComponent)

local MenuRowComponent = {}

-- Full panel width, less a gap on each side.
local function place(row: GuiObject, y: number)
	row.Size = UDim2.new(1, -2 * Config.Gap, 0, Config.RowHeight)
	row.Position = UDim2.fromOffset(Config.Gap, y)
end

local function styleText(row: any, text: string)
	row.BackgroundColor3 = UiStyle.rgb(UiTheme.Palette.ButtonIdleRGB)
	row.TextColor3 = UiStyle.rgb(UiTheme.Palette.TextPrimaryRGB)
	row.Font = (Enum.Font :: any)[UiTheme.Fonts.Bold]
	row.TextSize = UiTheme.TextSize.ButtonLarge
	row.Text = text
	UiStyle.addCorner(row, UDim.new(0, UiTheme.CornerRadius))
end

function MenuRowComponent.button(parent: Instance, text: string, y: number): TextButton
	local button = Instance.new("TextButton")
	place(button, y)
	styleText(button, text)
	button.Parent = parent
	return button
end

function MenuRowComponent.input(parent: Instance, placeholder: string, y: number): TextBox
	local box = Instance.new("TextBox")
	place(box, y)
	styleText(box, "")
	box.PlaceholderText = placeholder
	box.ClearTextOnFocus = false
	box.Parent = parent
	return box
end

function MenuRowComponent.label(parent: GuiObject, text: string, y: number): TextLabel
	local label = LabelComponent.new(parent, { text = text, textSize = UiTheme.TextSize.ButtonLarge })
	place(label, y)
	label.TextWrapped = true
	return label
end

return MenuRowComponent
