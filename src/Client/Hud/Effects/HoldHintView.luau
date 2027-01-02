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
	{} :: { label: TextLabel, idleText: string, idleTextSize: number, isShown: boolean },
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
	local self = { label = label, idleText = label.Text, idleTextSize = label.TextSize, isShown = false }
	return setmetatable(self, HoldHintView)
end

-- The text shown when there is no hint, such as after the key changes.
function HoldHintView.setIdleText(self: HoldHintView, text: string)
	self.idleText = text
	self:setShown(self.isShown)
end

function HoldHintView.setShown(self: HoldHintView, isShown: boolean)
	self.isShown = isShown
	self.label.Text = if isShown then HINT_TEXT else self.idleText
	self.label.TextSize = if isShown then UiTheme.TextSize.Small else self.idleTextSize
end

return HoldHintView
