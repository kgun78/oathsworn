--!strict
-- Layer 3 (Client HUD Widget): bottom-right thumb arc driven by `ThumbArcConfig`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local HudLayoutConfig = require(Shared.Data.Ui.HudLayoutConfig)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local CircleButtonComponent = require(script.Parent.Parent.Components.CircleButtonComponent)
local UiStyle = require(script.Parent.Parent.UiStyle)

local ThumbArcWidget = {}
ThumbArcWidget.__index = ThumbArcWidget

-- Labels and key hints come from Glossary so renaming a term updates every button.
local BUTTON_LABELS: { [string]: string } = {
	PRIMARY = string.upper(Glossary.PrimaryAttack),
	SURGE = string.upper(Glossary.SurgeAbility),
	DODGE = string.upper(Glossary.Dodge),
	OATH_I = string.format("%s 1", string.upper(Glossary.PatronKit)),
	OATH_II = string.format("%s 2", string.upper(Glossary.PatronKit)),
	OATH_III = string.format("%s 3", string.upper(Glossary.PatronKit)),
	RALLY = string.upper(Glossary.HealAbility),
}

local BUTTON_KEYS: { [string]: string } = {
	PRIMARY = Glossary.PrimaryAttackKey,
	SURGE = Glossary.SurgeKey,
	DODGE = Glossary.DodgeKey,
	OATH_I = Glossary.OathOneKey,
	OATH_II = Glossary.OathTwoKey,
	OATH_III = Glossary.OathThreeKey,
	RALLY = Glossary.RallyKey,
}

export type ThumbArcCallbacks = {
	onPrimaryAttack: () -> (),
	onCastSurge: () -> (),
	onDodge: () -> (),
	onRally: () -> (),
}

export type ThumbArcWidget = typeof(setmetatable(
	{} :: {
		root: Frame,
		surgeButton: TextButton?,
		rallyButton: TextButton?,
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

-- Reserved slots get an extra "LOCKED" line so disabled state is not color-only.
local function buttonText(id: string, isReserved: boolean): string
	local text = string.format("%s\n[%s]", BUTTON_LABELS[id] or id, BUTTON_KEYS[id] or id)
	return if isReserved then string.format("%s\n%s", text, Glossary.ReservedButtonTag) else text
end

local function createButton(anchor: Frame, def: any): TextButton
	local sizes = UiTheme.TextSize
	return CircleButtonComponent.new(anchor, {
		name = "Btn_" .. def.id,
		text = buttonText(def.id, def.reserved),
		diameter = if def.isPrimary then ThumbArcConfig.PrimaryButtonSize else ThumbArcConfig.SecondaryButtonSize,
		position = UDim2.new(1, def.dx, 1, def.dy),
		textSize = if def.reserved then sizes.Tiny elseif def.isPrimary then sizes.ButtonLarge else sizes.Small,
		transparency = ThumbArcConfig.ButtonTransparency,
		strokeColor = if def.isPrimary then UiTheme.Palette.BronzeBorderRGB else UiTheme.Palette.BronzeTrimRGB,
		strokeWidth = if def.isPrimary then UiTheme.Stroke.Primary else UiTheme.Stroke.Medium,
		disabled = def.reserved,
	})
end

-- Binds each enabled button to its callback; reserved buttons stay unbound.
local function bindButtons(buttons: { [string]: TextButton }, callbacks: ThumbArcCallbacks): { RBXScriptConnection }
	local handlers = {
		PRIMARY = callbacks.onPrimaryAttack,
		SURGE = callbacks.onCastSurge,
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

function ThumbArcWidget.new(parent: ScreenGui, callbacks: ThumbArcCallbacks): ThumbArcWidget
	local anchor = createAnchor(parent)
	local buttons: { [string]: TextButton } = {}
	for _, def in ipairs(ThumbArcConfig.Buttons) do
		buttons[def.id] = createButton(anchor, def)
	end
	return setmetatable({
		root = anchor,
		surgeButton = buttons["SURGE"],
		rallyButton = buttons["RALLY"],
		connections = bindButtons(buttons, callbacks),
	}, ThumbArcWidget)
end

-- Highlights Surge when affordable and shows the remaining Rally charges.
function ThumbArcWidget.updateStates(self: ThumbArcWidget, fervor: number, rallyCharges: number)
	local palette = UiTheme.Palette
	if self.surgeButton then
		self.surgeButton.BackgroundColor3 = UiStyle.rgb(
			if fervor >= CombatConfig.StaticSurgeFervorCost then palette.SurgeReadyRGB else palette.ButtonIdleRGB
		)
	end
	if self.rallyButton then
		self.rallyButton.Text =
			string.format("%s (%d)\n[%s]", string.upper(Glossary.HealAbility), rallyCharges, Glossary.RallyKey)
		self.rallyButton.BackgroundColor3 =
			UiStyle.rgb(if rallyCharges > 0 then palette.RallyReadyRGB else palette.ButtonDisabledRGB)
	end
end

function ThumbArcWidget.destroy(self: ThumbArcWidget)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self.root:Destroy()
end

return ThumbArcWidget
