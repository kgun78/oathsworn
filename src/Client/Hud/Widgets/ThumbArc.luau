--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders and updates the Bottom-Right circular 6-Button Thumb Arc driven by UiConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local Glossary = require(Shared.Data.Glossary)
local UiConfig = require(Shared.Data.UiConfig)
local UiStyle = require(script.Parent.Parent.UiStyle)

local ThumbArc = {}
ThumbArc.__index = ThumbArc

-- Compose player-facing button labels and PC key hints from Glossary at the widget layer.
-- UiConfig only owns canonical ids and arc coordinates, so renaming a term in Glossary
-- updates every button and updateStates label without touching layout data.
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

export type ThumbArc = typeof(setmetatable(
	{} :: {
		surgeButton: TextButton?,
		rallyButton: TextButton?,
	},
	ThumbArc
))

-- Constructs the Bottom-Right 6-Button Thumb Arc and binds tap/click callbacks.
function ThumbArc.new(parent: ScreenGui, callbacks: ThumbArcCallbacks): ThumbArc
	local palette = UiConfig.Palette

	local anchor = Instance.new("Frame")
	anchor.Name = "BottomRightThumbArc"
	anchor.AnchorPoint = Vector2.new(1, 1)
	anchor.Position = UDim2.new(1, -UiConfig.EdgeMarginX, 1, -UiConfig.EdgeMarginY)
	anchor.Size = UDim2.new(0, 180, 0, 150)
	anchor.BackgroundTransparency = 1
	anchor.Parent = parent

	local buttons: { [string]: TextButton } = {}
	for _, def in ipairs(UiConfig.ThumbArcButtons) do
		local isReserved = def.reserved == true
		local diameter = if def.isPrimary then UiConfig.PrimaryButtonSize else UiConfig.SecondaryButtonSize

		local btn = Instance.new("TextButton")
		btn.Name = "Btn_" .. def.id
		btn.AnchorPoint = Vector2.new(1, 1)
		btn.Size = UDim2.new(0, diameter, 0, diameter)
		btn.Position = UDim2.new(1, def.dx, 1, def.dy)
		-- Reserved buttons use the disabled palette plus muted text and an appended
		-- "LOCKED" line so disabled state is never conveyed by color alone.
		btn.BackgroundColor3 = UiStyle.rgb(if isReserved then palette.ButtonDisabledRGB else palette.ButtonIdleRGB)
		btn.BackgroundTransparency = 0.1
		btn.TextColor3 = UiStyle.rgb(if isReserved then palette.TextMutedRGB else palette.TextPrimaryRGB)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = if isReserved then UiConfig.ReservedButtonTextSize elseif def.isPrimary then 12 else 10
		-- Fall back to the canonical id only if a future button is added to UiConfig without a
		-- matching Glossary mapping, so layout edits never crash the HUD at startup.
		local label = BUTTON_LABELS[def.id] or def.id
		local key = BUTTON_KEYS[def.id] or def.id
		btn.Text = if isReserved
			then string.format("%s\n[%s]\n%s", label, key, Glossary.ReservedButtonTag)
			else string.format("%s\n[%s]", label, key)
		btn.Parent = anchor
		UiStyle.addCorner(btn, UDim.new(1, 0))

		if isReserved then
			-- Reserve-only slots stay visible but inert: no Activated binding is attached,
			-- and Active/AutoButtonColor off prevents hover/press affordances or taps.
			btn.Active = false
			btn.AutoButtonColor = false
		end

		local strokeColor = if def.isPrimary
			then UiStyle.rgb(palette.BronzeBorderRGB)
			else UiStyle.rgb(palette.BronzeTrimRGB)
		local strokeWidth = if def.isPrimary then 2.2 else 1.5
		UiStyle.addStroke(btn, strokeColor, strokeWidth)

		buttons[def.id] = btn
	end

	-- Bind every enabled arc button to its callback; lookup guards keep the widget safe
	-- if future layout edits remove a button definition.
	if buttons["PRIMARY"] then
		buttons["PRIMARY"].Activated:Connect(callbacks.onPrimaryAttack)
	end
	if buttons["SURGE"] then
		buttons["SURGE"].Activated:Connect(callbacks.onCastSurge)
	end
	if buttons["DODGE"] then
		buttons["DODGE"].Activated:Connect(callbacks.onDodge)
	end
	if buttons["RALLY"] then
		buttons["RALLY"].Activated:Connect(callbacks.onRally)
	end

	return setmetatable({
		surgeButton = buttons["SURGE"],
		rallyButton = buttons["RALLY"],
	}, ThumbArc)
end

-- Highlights Surge when Fervor >= 35 and updates the Rally button's remaining charge count.
function ThumbArc.updateStates(self: ThumbArc, fervor: number, rallyCharges: number)
	local palette = UiConfig.Palette

	if self.surgeButton then
		self.surgeButton.BackgroundColor3 = if fervor >= CombatConfig.StaticSurgeFervorCost
			then UiStyle.rgb(palette.SurgeReadyRGB)
			else UiStyle.rgb(palette.ButtonIdleRGB)
	end

	if self.rallyButton then
		self.rallyButton.Text =
			string.format("%s (%d)\n[%s]", string.upper(Glossary.HealAbility), rallyCharges, Glossary.RallyKey)
		self.rallyButton.BackgroundColor3 = if rallyCharges > 0
			then UiStyle.rgb(palette.RallyReadyRGB)
			else UiStyle.rgb(palette.ButtonDisabledRGB)
	end
end

return ThumbArc
