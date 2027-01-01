--!strict
-- Layer 3 (Client UI Component): a button that opens a scrolling list of choices. Plain
-- taps and drag-to-scroll, so it works the same with a mouse or a finger.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Data.DevMenuConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.Hud.UiStyle)
local MenuRowComponent = require(script.Parent.MenuRowComponent)

export type Choice = { label: string, value: any }

-- Draws the open list over the rows below it.
local LIST_ZINDEX = 5
local ROW_STEP = Config.RowHeight + Config.Gap

local DropdownComponent = {}

-- A list tall enough for a few rows; the rest scroll.
local function createList(parent: Instance, y: number, count: number): ScrollingFrame
	local shown = math.min(count, Config.MaxListRows)
	local list = Instance.new("ScrollingFrame")
	list.Name = "SceneList"
	list.Position = UDim2.fromOffset(0, y + ROW_STEP)
	list.Size = UDim2.new(1, 0, 0, Config.Gap + shown * ROW_STEP)
	list.CanvasSize = UDim2.fromOffset(0, Config.Gap + count * ROW_STEP)
	list.BackgroundColor3 = UiStyle.rgb(UiTheme.Palette.PanelBgRGB)
	list.ScrollBarThickness = Config.Gap
	list.Visible = false
	list.ZIndex = LIST_ZINDEX
	list.Parent = parent
	UiStyle.addStroke(list, UiStyle.rgb(UiTheme.Palette.BronzeBorderRGB), UiTheme.Stroke.Medium)
	return list
end

-- The arrow shows whether the list is open; the button names the last choice.
function DropdownComponent.new(
	parent: Instance,
	placeholder: string,
	y: number,
	choices: { Choice },
	onPick: (value: any) -> ()
): TextButton
	local button = MenuRowComponent.button(parent, "", y)
	button.Name = "SceneDropdown"
	local list = createList(parent, y, #choices)
	local current = placeholder

	local function render()
		button.Text = string.format("%s %s", current, if list.Visible then "▲" else "▼")
	end
	button.Activated:Connect(function()
		list.Visible = not list.Visible
		render()
	end)
	for index, choice in ipairs(choices) do
		local row = MenuRowComponent.button(list, choice.label, Config.Gap + (index - 1) * ROW_STEP)
		row.ZIndex = LIST_ZINDEX
		row.Activated:Connect(function()
			current = choice.label
			list.Visible = false
			render()
			onPick(choice.value)
		end)
	end
	render()
	return button
end

return DropdownComponent
