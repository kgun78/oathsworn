--!strict
-- Layer 3 (Client View): a circular bottom-to-top fill inside a round button. Draws only;
-- the level and stop positions come from Core.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BubbleFillShapes = require(Shared.Core.BubbleFillShapes)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local UiStyle = require(script.Parent.Parent.UiStyle)

-- Gradient rotation that runs from the bottom of the button to the top.
local BOTTOM_TO_TOP_DEGREES = -90

local BubbleFillView = {}
BubbleFillView.__index = BubbleFillView

export type BubbleFillView = typeof(setmetatable({} :: { gradient: UIGradient, level: number? }, BubbleFillView))

-- Children draw over their parent's text, so the label moves to a child above the fill.
local function liftLabel(button: TextButton)
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = button.Font
	label.TextSize = button.TextSize
	label.TextColor3 = button.TextColor3
	label.TextStrokeTransparency = UiTheme.TextOutline.Strong
	label.Text = button.Text
	label.ZIndex = 2
	label.Parent = button
	button.Text = ""
end

function BubbleFillView.new(button: TextButton, color: { r: number, g: number, b: number }): BubbleFillView
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = UiStyle.rgb(color)
	fill.Parent = button
	UiStyle.addRound(fill)

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = BOTTOM_TO_TOP_DEGREES
	gradient.Parent = fill

	liftLabel(button)
	return setmetatable({ gradient = gradient, level = nil }, BubbleFillView)
end

function BubbleFillView.setLevel(self: BubbleFillView, level: number)
	-- Skip rebuilding the sequence on the many frames where nothing moved.
	if self.level == level then
		return
	end
	self.level = level
	local keypoints = {}
	for _, stop in BubbleFillShapes.stops(level) do
		table.insert(keypoints, NumberSequenceKeypoint.new(stop.time, if stop.isFilled then 0 else 1))
	end
	self.gradient.Transparency = NumberSequence.new(keypoints)
end

return BubbleFillView
