--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders and updates the Bottom-Right circular 6-Button Thumb Arc driven by UiConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local UiConfig = require(Shared.Data.UiConfig)
local UiStyle = require(script.Parent.Parent.UiStyle)

local ThumbArc = {}
ThumbArc.__index = ThumbArc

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
		btn.Text = if isReserved
			then string.format("%s\n[%s]\n%s", def.label, def.key, UiConfig.ReservedButtonTag)
			else string.format("%s\n[%s]", def.label, def.key)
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
		self.rallyButton.Text = string.format("RALLY (%d)\n[F]", rallyCharges)
		self.rallyButton.BackgroundColor3 = if rallyCharges > 0
			then UiStyle.rgb(palette.RallyReadyRGB)
			else UiStyle.rgb(palette.ButtonDisabledRGB)
	end
end

return ThumbArc
