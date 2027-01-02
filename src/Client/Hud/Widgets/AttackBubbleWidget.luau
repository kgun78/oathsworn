--!strict
-- Layer 3 (Client HUD Widget): what makes the ATK bubble special. It attacks on press,
-- casts Surge when held, shows the hold hint and draws the "ready to spend" outline.
-- `ThumbArcWidget` creates the button and its fill; this adds the behaviour on top.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local HudBubbleController = require(Shared.Core.HudBubbleController)
local HoldHintView = require(script.Parent.Parent.Effects.HoldHintView)
local HoldPressAdapter = require(script.Parent.Parent.HoldPressAdapter)
local UiStyle = require(script.Parent.Parent.UiStyle)

local AttackBubbleWidget = {}
AttackBubbleWidget.__index = AttackBubbleWidget

export type AttackBubbleWidget = typeof(setmetatable(
	{} :: {
		outline: UIStroke,
		press: HoldPressAdapter.HoldPressAdapter,
		hint: HoldHintView.HoldHintView,
	},
	AttackBubbleWidget
))

-- `button` must already carry its fill, which creates the "Label" child the hint rewrites.
function AttackBubbleWidget.new(button: TextButton, onAttack: () -> (), onSurge: () -> ()): AttackBubbleWidget
	return setmetatable({
		outline = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		press = HoldPressAdapter.new(button, ThumbArcConfig.SurgeHoldSeconds, onAttack, onSurge),
		hint = HoldHintView.new(button:FindFirstChild("Label") :: TextLabel),
	}, AttackBubbleWidget)
end

-- Thickness changes with color so the ready cue is not color-only.
function AttackBubbleWidget.setSpendReady(self: AttackBubbleWidget, isReady: boolean)
	local palette = UiTheme.Palette
	self.outline.Color = UiStyle.rgb(if isReady then palette.SpendReadyRGB else palette.BronzeBorderRGB)
	self.outline.Thickness = if isReady then UiTheme.Stroke.Ready else UiTheme.Stroke.Primary
end

-- The hint follows Surge's own cost, not other spenders that share the ready outline.
function AttackBubbleWidget.setFervor(self: AttackBubbleWidget, fervor: number)
	self.hint:setShown(HudBubbleController.canSpend(fervor, { CombatConfig.StaticSurgeFervorCost }))
end

function AttackBubbleWidget.setLabel(self: AttackBubbleWidget, text: string)
	self.hint:setIdleText(text)
end

function AttackBubbleWidget.step(self: AttackBubbleWidget, dt: number)
	self.press:step(dt)
end

-- Only disconnects input; the arc that owns the button destroys it.
function AttackBubbleWidget.destroy(self: AttackBubbleWidget)
	self.press:destroy()
end

return AttackBubbleWidget
