--!strict
-- Layer 3 (Client HUD Widget): bottom-right thumb arc driven by `ThumbArcConfig`. The ATK,
-- Dodge and Rally bubbles show their resource as a fill computed by `HudBubbleController`.
-- ATK's press, hold and outline behaviour lives in `AttackBubbleWidget`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local HudBubbleController = require(Shared.Core.HudBubbleController)
local KeyBindingStore = require(script.Parent.Parent.Parent.Input.KeyBindingStore)
local DodgeStatusBridge = require(script.Parent.Parent.Parent.Movement.DodgeStatusBridge)
local ArcButtonComponent = require(script.Parent.Parent.Components.ArcButtonComponent)
local BubbleFillView = require(script.Parent.Parent.Effects.BubbleFillView)
local HudBubbleRulesMapper = require(script.Parent.Parent.HudBubbleRulesMapper)
local AttackBubbleWidget = require(script.Parent.AttackBubbleWidget)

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
		attack: AttackBubbleWidget.AttackBubbleWidget,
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

-- Binds the single-action buttons; ATK binds itself and reserved buttons stay unbound.
local function bindButtons(buttons: { [string]: TextButton }, callbacks: ThumbArcCallbacks): { RBXScriptConnection }
	-- `Activated` passes arguments that these handlers ignore, hence the variadic type.
	local handlers: { [string]: (...any) -> () } = {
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

local function render(self: ThumbArcWidget)
	self.fills.PRIMARY:setLevel(self.bubbles.attack.level)
	self.fills.DODGE:setLevel(self.bubbles.dodge.level)
	self.fills.RALLY:setLevel(self.bubbles.rally.level)
	self.attack:setSpendReady(self.bubbles.isSpendReady)
end

-- Rewrites the buttons whose key the player can change.
local function relabel(self: ThumbArcWidget, buttons: { [string]: TextButton })
	self.attack:setLabel(ArcButtonComponent.textFor("PRIMARY", false))
	for _, id in ipairs({ "DODGE", "RALLY" }) do
		local label = buttons[id]:FindFirstChild("Label") :: TextLabel
		label.Text = ArcButtonComponent.textFor(id, false)
	end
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
		bubbles = HudBubbleRulesMapper.createState(),
		fills = {
			PRIMARY = BubbleFillView.new(buttons.PRIMARY, palette.FervorFillRGB),
			DODGE = BubbleFillView.new(buttons.DODGE, palette.DodgeFillRGB),
			RALLY = BubbleFillView.new(buttons.RALLY, palette.RallyReadyRGB),
		},
		connections = bindButtons(buttons, callbacks),
	}, ThumbArcWidget)
	-- Built after the fills: the hint rewrites the label that the fill lifts.
	self.attack = AttackBubbleWidget.new(buttons.PRIMARY, callbacks.onPrimaryAttack, callbacks.onSurge)
	self.attack:setFervor(CombatConfig.StartingFervor)
	render(self)
	KeyBindingStore.onChanged(function()
		relabel(self, buttons)
	end)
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
			self.attack:step(dt)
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
	self.attack:setFervor(fervor)
end

function ThumbArcWidget.destroy(self: ThumbArcWidget)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self.attack:destroy()
	self.root:Destroy()
end

return ThumbArcWidget
