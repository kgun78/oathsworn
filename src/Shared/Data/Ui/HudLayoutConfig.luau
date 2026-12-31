--!strict
-- Layer 1 (Data): sizes and offsets (pixels) for the fixed HUD widgets, plus their
-- display thresholds. Colors and fonts come from `UiTheme`.

local HudLayoutConfig = {
	-- Accessibility UI scale bounds (80%-130%)
	DefaultUiScale = 1.0,
	MinUiScale = 0.8,
	MaxUiScale = 1.3,

	-- Screen edge safe margins
	EdgeMarginX = 18,
	EdgeMarginY = 16,

	-- Bottom-center portrait, nameplate and Vitality bar
	HeroFrame = {
		ArcClearance = 12, -- Minimum space kept between this frame and the thumb arc
		PortraitDiameter = 52,
		BarWidth = 178,
		NameHeight = 18,
		VitalityHeight = 14,
		WidthPadding = 10, -- Extra container width beyond portrait + bar
		Gap = 8, -- Portrait to bar spacing
		NameTop = 6,
		BarSpacing = 4, -- Nameplate to Vitality bar spacing
		NamePaddingX = 6,
		LowVitalityRatio = 0.3, -- At or below this fraction the bar turns to the warning color
		PlaceholderLevel = 1, -- Shown until player levels exist
	},

	-- Top-center selected enemy bar
	TargetBar = {
		-- Y offset from the HUD's top edge, which sits below Roblox's top bar (about 58 px).
		-- Negative lifts the bar into the empty middle of that top bar; lower is higher.
		TopOffset = -44,
		BarWidth = 340,
		BarHeight = 16,
		EmblemSize = 36,
		EmblemTop = 2,
		Gap = 8,
		Height = 40,
		NameHeight = 16,
		BarTop = 18,
	},
}

return HudLayoutConfig
