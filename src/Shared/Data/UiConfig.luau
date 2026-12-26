--!strict
-- Layer 1 (Data): Pure primitive configuration table for Oathsworn's minimalist HUD.
-- Centralizes all layout dimensions, radial thumb-arc button coordinates, color palettes,
-- and accessibility UI scale multipliers (80% - 130%) to prevent refactoring later.

local UiConfig = {
	-- Master Accessibility UI Scale (matches PDF spec: 80% to 130% adjustable slider later)
	DefaultUiScale = 1.0,
	MinUiScale = 0.8,
	MaxUiScale = 1.3,

	-- Screen Edge Safe Margins (in pixels)
	EdgeMarginX = 18,
	EdgeMarginY = 16,

	-- 1. Top-Left Hero Portrait & Vitality Frame
	PortraitDiameter = 52, -- Circular portrait frame diameter
	TopLeftBarWidth = 178, -- Width of nameplate + Vitality bar next to portrait
	TopLeftNameHeight = 18,
	TopLeftVitalityHeight = 14,
	HeroTitleText = "OATHSWORN [Lv. 1]",

	-- 1b. Top-Center Boss Health Bar (Replaces floating 3D BillboardGui over Minotaur)
	BossBarWidth = 340,
	BossBarHeight = 16,
	BossEmblemSize = 36,

	-- 2. Bottom-Center Resource Pill (Fervor / Static Charge + Rally Charge Counter)
	CenterPillWidth = 250,
	CenterPillHeight = 20,
	CenterChargeBadgeWidth = 44,

	-- 3. Bottom-Right Compact 6-Button Thumb Arc
	-- Coordinates are offsets (dx, dy) from the bottom-right anchor point (0, 0).
	PrimaryButtonSize = 62, -- Large anchor button in bottom-right corner
	SecondaryButtonSize = 46, -- Compact satellite buttons curving around Primary
	ThumbArcButtons = {
		{ id = "PRIMARY", key = "LMB", label = "ATK", dx = 0, dy = 0, isPrimary = true },
		{ id = "DODGE", key = "SPC", label = "DODGE", dx = -74, dy = -4, isPrimary = false },
		{ id = "OATH_I", key = "Q", label = "OATH 1", dx = -68, dy = -56, isPrimary = false },
		{ id = "OATH_II", key = "E", label = "OATH 2", dx = -34, dy = -92, isPrimary = false },
		{ id = "OATH_III", key = "R", label = "OATH 3", dx = 14, dy = -82, isPrimary = false },
		{ id = "RALLY", key = "F", label = "RALLY", dx = -126, dy = -4, isPrimary = false },
	},

	-- Painterly Greek-Mythology Color Palette (Swappable per Divine Patron later)
	Palette = {
		PanelBgRGB = { r = 18, g = 22, b = 30 },
		PanelBgTransparency = 0.22,
		BarTrackRGB = { r = 28, g = 32, b = 42 },
		BronzeBorderRGB = { r = 198, g = 152, b = 78 },
		BronzeTrimRGB = { r = 145, g = 108, b = 52 },
		VitalityFillRGB = { r = 64, g = 188, b = 96 }, -- Crisp emerald green like PDF mockup
		VitalityLowRGB = { r = 215, g = 62, b = 62 }, -- Shifts crimson below 30% Vitality
		FervorFillRGB = { r = 238, g = 178, b = 48 }, -- Warm Zeus gold/amber
		SurgeReadyRGB = { r = 48, g = 135, b = 225 }, -- Electric storm-blue highlight when Fervor >= 35
		RallyReadyRGB = { r = 46, g = 128, b = 88 }, -- Emerald flask glow when Rally charges > 0
		ButtonIdleRGB = { r = 26, g = 32, b = 44 },
		ButtonDisabledRGB = { r = 20, g = 24, b = 32 },
		TextPrimaryRGB = { r = 245, g = 244, b = 238 },
		TextMutedRGB = { r = 175, g = 182, b = 196 },
	},
}

return UiConfig
