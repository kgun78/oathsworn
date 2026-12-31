--!strict
-- Layer 3 (Client View): swaps a bubble's label for a "HOLD SURGE" prompt while the hold
-- ability is affordable. Words carry the cue, so it does not rely on color.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Glossary = require(Shared.Data.Glossary)
local UiTheme = require(Shared.Data.Ui.UiTheme)

local HoldHintView = {}
HoldHintView.__index = HoldHintView

export type HoldHintView = typeof(setmetatable(
	{} :: { label: TextLabel, idleText: string, idleTextSize: number },
	HoldHintView
))

local HINT_TEXT = string.format(
	"%s\n%s\n%s",
	string.upper(Glossary.PrimaryAttack),
	string.upper(Glossary.Hold),
	string.upper(Glossary.SurgeAbility)
)

-- `label` is the lifted "Label" child that `BubbleFillView` creates.
function HoldHintView.new(label: TextLabel): HoldHintView
	return setmetatable({ label = label, idleText = label.Text, idleTextSize = label.TextSize }, HoldHintView)
end

function HoldHintView.setShown(self: HoldHintView, isShown: boolean)
	self.label.Text = if isShown then HINT_TEXT else self.idleText
	self.label.TextSize = if isShown then UiTheme.TextSize.Small else self.idleTextSize
end

return HoldHintView
