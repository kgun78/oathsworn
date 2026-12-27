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

	-- 3. Bottom-Right Compact 7-Button Thumb Arc
	-- Coordinates are offsets (dx, dy) from the bottom-right anchor point (0, 0).
	-- `reserved = true` marks declared-but-unimplemented buttons (Oath 1-3) that render
	-- visibly disabled with an explicit text tag; they never bind tap handlers.
	PrimaryButtonSize = 62, -- Large anchor button in bottom-right corner
	SecondaryButtonSize = 46, -- Compact satellite buttons curving around Primary
	ReservedButtonTag = "LOCKED", -- Text cue paired with disabled colors (never color alone)
	ReservedButtonTextSize = 8, -- Smaller font so 3-line reserved labels fit the circle
	ThumbArcButtons = {
		{ id = "PRIMARY", key = "LMB", label = "ATK", dx = 0, dy = 0, isPrimary = true, reserved = false },
		-- Surge sits above Rally on the left arc (inside the 180x150 frame, disjoint from
		-- RALLY and OATH_I) so RMB Fervor Surge has an explicit mobile touch equivalent.
		{ id = "SURGE", key = "RMB", label = "SURGE", dx = -126, dy = -56, isPrimary = false, reserved = false },
		{ id = "DODGE", key = "SPC", label = "DODGE", dx = -74, dy = -4, isPrimary = false, reserved = false },
		{ id = "OATH_I", key = "Q", label = "OATH 1", dx = -68, dy = -56, isPrimary = false, reserved = true },
		{ id = "OATH_II", key = "E", label = "OATH 2", dx = -34, dy = -92, isPrimary = false, reserved = true },
		{ id = "OATH_III", key = "R", label = "OATH 3", dx = 14, dy = -82, isPrimary = false, reserved = true },
		{ id = "RALLY", key = "F", label = "RALLY", dx = -126, dy = -4, isPrimary = false, reserved = false },
	},

	-- 4. 3D World Targeting & World-Space Feedback Visuals
	-- Shared cyan ring color used for click-to-move destination markers (and available to the
	-- enemy selection ring) so both targeting visuals stay visually consistent. Accessibility
	-- note: pair this color with a distinct ring shape/icon at call sites; never color alone.
	SelectionRingRGB = { r = 90, g = 225, b = 255 },

	-- Floating 3D combat text popups (damage/heal numbers above enemies and the hero).
	-- A fixed-seed RNG + discrete rise steps keeps the original ~0.6s popup timing and
	-- +/-1.5 stud horizontal jitter while avoiding global unseeded math.random state.
	FloatingText = {
		AnchorSize = 0.2, -- Invisible anchor Part dimensions (studs)
		SpawnHeightOffset = 3.5, -- Vertical offset above the target's world position (studs)
		JitterBound = 15, -- Horizontal jitter bound in tenths of a stud
		JitterScale = 0.1, -- Converts JitterBound into studs (15 * 0.1 = 1.5 studs)
		RandomSeed = 1729, -- Fixed seed for reproducible popup jitter across playtests
		BillboardWidth = 160, -- BillboardGui width in pixels
		BillboardHeight = 40, -- BillboardGui height in pixels
		TextSize = 20, -- Label text size
		TextStrokeTransparency = 0.2, -- Dark outline transparency behind popup text
		RiseDistance = 2.88, -- Total upward travel in studs (24 steps * 0.12 studs)
		RiseSteps = 24, -- Number of discrete upward position updates
		LifetimeSeconds = 0.6, -- Total lifetime before the anchor is destroyed (24 * 0.025s)
	},

	-- Floating 3D combat text popup colors consumed by `Client/CombatHud.client.luau`.
	FloatingTextPalette = {
		IncomingDamageRGB = { r = 255, g = 75, b = 75 }, -- Hero takes slam damage
		StaticSurgeRGB = { r = 95, g = 215, b = 255 }, -- CAST_Q damage popup tint
		PrimaryDamageRGB = { r = 255, g = 225, b = 110 }, -- Primary combo hit damage tint
		HealingRGB = { r = 90, g = 240, b = 130 }, -- Rally Vitality restore popup
		RallyChargeRGB = { r = 255, g = 210, b = 80 }, -- Rally charge restored popup
	},

	-- Minotaur 3D rig & telegraph colors (sourced by Server/Combat/Rigs/MinotaurRig.luau).
	MinotaurTorsoRGB = { r = 165, g = 65, b = 55 },
	MinotaurCrestRGB = { r = 255, g = 165, b = 55 },
	HitFlashRGB = { r = 255, g = 225, b = 130 },
	TelegraphOuterRingRGB = { r = 255, g = 85, b = 55 },
	TelegraphInnerFillRGB = { r = 255, g = 190, b = 60 },
	TelegraphWarnRGB = { r = 255, g = 235, b = 120 },

	-- Painterly Greek-Mythology Color Palette (Swappable per Divine Patron later)
	Palette = {
		PanelBgRGB = { r = 18, g = 22, b = 30 },
		PanelBgTransparency = 0.22,
		BarTrackRGB = { r = 28, g = 32, b = 42 },
		BronzeBorderRGB = { r = 198, g = 152, b = 78 },
		BronzeTrimRGB = { r = 145, g = 108, b = 52 },
		VitalityFillRGB = { r = 64, g = 188, b = 96 }, -- Crisp emerald green like PDF mockup
		VitalityLowRGB = { r = 215, g = 62, b = 62 }, -- Shifts crimson below 30% Vitality
		TargetIconRGB = { r = 235, g = 95, b = 75 }, -- Boss bar crosshair emblem tint
		TargetHealthFillRGB = { r = 198, g = 56, b = 52 }, -- Selected enemy health fill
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
