--!strict
-- Layer 3 (Client UI Component): the Keys button, its panel and the rows inside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Layout = require(Shared.Data.Ui.KeyBindingPanelConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.Hud.UiStyle)
local PlateComponent = require(script.Parent.Parent.Hud.Components.PlateComponent)

local KeyRowComponent = {}

local function button(parent: Instance, name: string): TextButton
	local made = Instance.new("TextButton")
	made.Name = name
	made.BackgroundColor3 = UiStyle.rgb(UiTheme.Palette.ButtonIdleRGB)
	made.TextColor3 = UiStyle.rgb(UiTheme.Palette.TextPrimaryRGB)
	made.Font = (Enum.Font :: any)[UiTheme.Fonts.Bold]
	made.TextSize = UiTheme.TextSize.ButtonLarge
	UiStyle.addCorner(made, UDim.new(0, UiTheme.CornerRadius))
	made.Parent = parent
	return made
end

function KeyRowComponent.openButton(parent: Instance, text: string): TextButton
	local open = button(parent, "Btn_KEYS")
	open.AnchorPoint = Vector2.new(1, 0)
	open.Position = UDim2.new(1, -Layout.Margin, 0, Layout.TopOffset)
	open.Size = UDim2.fromOffset(Layout.OpenButtonWidth, Layout.RowHeight)
	open.Text = text
	return open
end

-- A plate under the open button, tall enough for `rows` rows.
function KeyRowComponent.panel(parent: ScreenGui, rows: number): Frame
	local step = Layout.RowHeight + Layout.Gap
	local panel = PlateComponent.new(parent, {
		name = "KeyBindings",
		size = UDim2.fromOffset(Layout.Width, Layout.Gap + rows * step),
		position = UDim2.new(1, -Layout.Margin - Layout.Width, 0, Layout.TopOffset + step),
		color = UiTheme.Palette.PanelBgRGB,
		transparency = UiTheme.Palette.PanelBgTransparency,
		corner = UDim.new(0, UiTheme.CornerRadius),
		strokeColor = UiTheme.Palette.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Medium,
	})
	panel.Active = true -- Clicks on the panel never reach the world behind it
	return panel
end

function KeyRowComponent.row(panel: Frame, index: number, name: string): TextButton
	local row = button(panel, name)
	row.Size = UDim2.new(1, -2 * Layout.Gap, 0, Layout.RowHeight)
	row.Position = UDim2.fromOffset(Layout.Gap, Layout.Gap + (index - 1) * (Layout.RowHeight + Layout.Gap))
	return row
end

return KeyRowComponent
