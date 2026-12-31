--!strict
-- Layer 3 (Client HUD Widget): bottom-right thumb arc driven by `ThumbArcConfig`. The ATK,
-- Dodge and Rally bubbles show their resource as a fill computed by `HudBubbleController`.
-- ATK attacks on press and casts Surge when held.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local HudBubbleController = require(Shared.Core.HudBubbleController)
local DodgeStatusBridge = require(script.Parent.Parent.Parent.Movement.DodgeStatusBridge)
local ArcButtonComponent = require(script.Parent.Parent.Components.ArcButtonComponent)
local BubbleFillView = require(script.Parent.Parent.Effects.BubbleFillView)
local HoldHintView = require(script.Parent.Parent.Effects.HoldHintView)
local HoldPressAdapter = require(script.Parent.Parent.HoldPressAdapter)
local HudBubbleRulesMapper = require(script.Parent.Parent.HudBubbleRulesMapper)
local UiStyle = require(script.Parent.Parent.UiStyle)

local ThumbArcWidget = {}
ThumbArcWidget.__index = ThumbArcWidget

export type ThumbArcCallbacks = {
	onPrimaryAttack: () -> (),
	onSurge: () -> (),
	onDodge: () -> (),
	onRally: () -> (),
}

export type ThumbArcWidget = typeof(setmetatable(
	{} :: {
		root: Frame,
		bubbles: HudBubbleController.State,
		fills: { [string]: BubbleFillView.BubbleFillView },
		attackOutline: UIStroke,
		attackPress: HoldPressAdapter.HoldPressAdapter,
		surgeHint: HoldHintView.HoldHintView,
		connections: { RBXScriptConnection },
	},
	ThumbArcWidget
))

local function createAnchor(parent: ScreenGui): Frame
	local anchor = Instance.new("Frame")
	anchor.Name = "BottomRightThumbArc"
	anchor.AnchorPoint = Vector2.new(1, 1)
	anchor.Position = UDim2.new(1, -HudLayoutConfig.EdgeMarginX, 1, -HudLayoutConfig.EdgeMarginY)
	anchor.Size = UDim2.new(0, ThumbArcConfig.FrameWidth, 0, ThumbArcConfig.FrameHeight)
	anchor.BackgroundTransparency = 1
	anchor.Parent = parent
	return anchor
end

-- Binds the single-action buttons; ATK uses `HoldPressAdapter` and reserved buttons stay unbound.
local function bindButtons(buttons: { [string]: TextButton }, callbacks: ThumbArcCallbacks): { RBXScriptConnection }
	local handlers = {
		DODGE = callbacks.onDodge,
		RALLY = callbacks.onRally,
	}
	local connections = {}
	for id, handler in pairs(handlers) do
		if buttons[id] then
			table.insert(connections, buttons[id].Activated:Connect(handler))
		end
	end
	return connections
end

-- Seeds the bubbles with the values a fresh hero has, before the first server snapshot.
local function createBubbles(): HudBubbleController.State
	local bubbles = HudBubbleController.new(HudBubbleRulesMapper.getRules())
	HudBubbleController.setFervor(bubbles, CombatConfig.StartingFervor, CombatConfig.MaxFervor)
	HudBubbleController.setRally(bubbles, CombatConfig.MaxRallyCharges, CombatConfig.MaxRallyCharges)
	HudBubbleController.setDodge(bubbles, 1, 1, 0)
	HudBubbleController.snap(bubbles)
	return bubbles
end

local function render(self: ThumbArcWidget)
	local palette = UiTheme.Palette
	local ready = self.bubbles.isSpendReady
	self.fills.PRIMARY:setLevel(self.bubbles.attack.level)
	self.fills.DODGE:setLevel(self.bubbles.dodge.level)
	self.fills.RALLY:setLevel(self.bubbles.rally.level)
	-- Thickness changes with color so the ready cue is not color-only.
	self.attackOutline.Color = UiStyle.rgb(if ready then palette.SpendReadyRGB else palette.BronzeBorderRGB)
	self.attackOutline.Thickness = if ready then UiTheme.Stroke.Ready else UiTheme.Stroke.Primary
end

-- The hint follows Surge's own cost, not other spenders that share the ready outline.
local function showSurgeHint(self: ThumbArcWidget, fervor: number)
	self.surgeHint:setShown(HudBubbleController.canSpend(fervor, { CombatConfig.StaticSurgeFervorCost }))
end

function ThumbArcWidget.new(parent: ScreenGui, callbacks: ThumbArcCallbacks): ThumbArcWidget
	local anchor = createAnchor(parent)
	local buttons: { [string]: TextButton } = {}
	for _, def in ipairs(ThumbArcConfig.Buttons) do
		buttons[def.id] = ArcButtonComponent.new(anchor, def)
	end
	local palette = UiTheme.Palette
	local self = setmetatable({
		root = anchor,
		bubbles = createBubbles(),
		fills = {
			PRIMARY = BubbleFillView.new(buttons.PRIMARY, palette.FervorFillRGB),
			DODGE = BubbleFillView.new(buttons.DODGE, palette.DodgeFillRGB),
			RALLY = BubbleFillView.new(buttons.RALLY, palette.RallyReadyRGB),
		},
		attackOutline = buttons.PRIMARY:FindFirstChildOfClass("UIStroke") :: UIStroke,
		connections = bindButtons(buttons, callbacks),
		attackPress = HoldPressAdapter.new(
			buttons.PRIMARY,
			ThumbArcConfig.SurgeHoldSeconds,
			callbacks.onPrimaryAttack,
			callbacks.onSurge
		),
	}, ThumbArcWidget)
	self.surgeHint = HoldHintView.new(buttons.PRIMARY:FindFirstChild("Label") :: TextLabel)
	render(self)
	showSurgeHint(self, CombatConfig.StartingFervor)
	return self
end

-- Begins easing the fills every frame.
function ThumbArcWidget.start(self: ThumbArcWidget)
	table.insert(
		self.connections,
		RunService.RenderStepped:Connect(function(dt: number)
			local dodge = DodgeStatusBridge.read()
			if dodge then
				HudBubbleController.setDodge(self.bubbles, dodge.charges, dodge.maxCharges, dodge.rechargeRatio)
			end
			self.attackPress:step(dt)
			HudBubbleController.step(self.bubbles, dt)
			render(self)
		end)
	)
end

-- Takes the authoritative values from a server snapshot.
function ThumbArcWidget.updateStates(
	self: ThumbArcWidget,
	fervor: number,
	maxFervor: number,
	rallyCharges: number,
	maxRallyCharges: number
)
	HudBubbleController.setFervor(self.bubbles, fervor, maxFervor)
	HudBubbleController.setRally(self.bubbles, rallyCharges, maxRallyCharges)
	render(self)
	showSurgeHint(self, fervor)
end

function ThumbArcWidget.destroy(self: ThumbArcWidget)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self.attackPress:destroy()
	self.root:Destroy()
end

return ThumbArcWidget
