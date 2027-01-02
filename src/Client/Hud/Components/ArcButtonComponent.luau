--!strict
-- Layer 3 (Client UI Component): one thumb arc button built from a `ThumbArcConfig` entry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Glossary = require(Shared.Data.Glossary)
local ThumbArcConfig = require(Shared.Data.Ui.ThumbArcConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local CircleButtonComponent = require(script.Parent.CircleButtonComponent)
local KeyBindingStore = require(script.Parent.Parent.Parent.Input.KeyBindingStore)

-- Labels and key hints come from Glossary so renaming a term updates every button.
local BUTTON_LABELS: { [string]: string } = {
	PRIMARY = string.upper(Glossary.PrimaryAttack),
	DODGE = string.upper(Glossary.Dodge),
	OATH_I = string.format("%s 1", string.upper(Glossary.PatronKit)),
	OATH_II = string.format("%s 2", string.upper(Glossary.PatronKit)),
	OATH_III = string.format("%s 3", string.upper(Glossary.PatronKit)),
	RALLY = string.upper(Glossary.HealAbility),
}

-- Rebindable buttons show the player's key; the Oath slots are not built yet.
local BOUND_ACTIONS: { [string]: string } = { PRIMARY = "Attack", DODGE = "Dodge", RALLY = "Rally" }
local OATH_KEYS: { [string]: string } = {
	OATH_I = Glossary.OathOneKey,
	OATH_II = Glossary.OathTwoKey,
	OATH_III = Glossary.OathThreeKey,
}

local function keyHint(id: string): string
	local action = BOUND_ACTIONS[id]
	if not action then
		return OATH_KEYS[id] or id
	end
	local key = KeyBindingStore.nameFor(action)
	-- The attack is on the left mouse button too.
	return if id == "PRIMARY" then key .. "/" .. Glossary.PrimaryAttackMouse else key
end

local ArcButtonComponent = {}

-- Reserved slots get an extra "LOCKED" line so disabled state is not color-only.
function ArcButtonComponent.textFor(id: string, isReserved: boolean): string
	local text = string.format("%s\n[%s]", BUTTON_LABELS[id] or id, keyHint(id))
	return if isReserved then string.format("%s\n%s", text, Glossary.ReservedButtonTag) else text
end

function ArcButtonComponent.new(anchor: GuiObject, def: any): TextButton
	local sizes = UiTheme.TextSize
	return CircleButtonComponent.new(anchor, {
		name = "Btn_" .. def.id,
		text = ArcButtonComponent.textFor(def.id, def.reserved),
		diameter = if def.isPrimary then ThumbArcConfig.PrimaryButtonSize else ThumbArcConfig.SecondaryButtonSize,
		position = UDim2.new(1, def.dx, 1, def.dy),
		textSize = if def.reserved then sizes.Tiny elseif def.isPrimary then sizes.ButtonLarge else sizes.Small,
		transparency = ThumbArcConfig.ButtonTransparency,
		strokeColor = if def.isPrimary then UiTheme.Palette.BronzeBorderRGB else UiTheme.Palette.BronzeTrimRGB,
		strokeWidth = if def.isPrimary then UiTheme.Stroke.Primary else UiTheme.Stroke.Medium,
		disabled = def.reserved,
	})
end

return ArcButtonComponent
