--!strict
-- Layer 1 (Data - Single Responsibility):
-- Pure primitive constants for the Greek Temple courtyard geometry, Waystone checkpoint,
-- and golden-hour Mediterranean lighting. Strictly avoids Roblox runtime globals.

local ArenaConfig = {
	-- Studio always loads the arena. Turn this on to also load it in your published game
	-- (owner only) for testing on a real device, and keep that game private.
	LoadForOwnerWhenPublished = false,

	-- Courtyard floor & perimeter balustrade dimensions (studs)
	CourtyardSize = 220,
	FloorThickness = 4,

	-- Flush bronze & marble floor inlays
	OuterArenaRingRadius = 72,
	CenterMedallionRadius = 18,

	-- Perimeter Doric column ring
	ColumnCount = 16,
	PerimeterColumnRadius = 92,
	ColumnDiameter = 4.2,
	ColumnHeight = 24,

	-- Sanctuary Waystone checkpoint & passive recovery aura
	WaystonePos = { x = 0, z = 58 },
	WaystoneHealRadius = 14,

	-- TestArena world material palette (shared by CourtyardGeometry and WaystoneBuilder)
	IvoryMarbleRGB = { r = 224, g = 216, b = 202 },
	WarmLimestoneRGB = { r = 192, g = 180, b = 162 },
	GildedBronzeRGB = { r = 186, g = 142, b = 74 },
	DarkSlateTrimRGB = { r = 64, g = 68, b = 78 },
	WaystoneCyanRGB = { r = 70, g = 225, b = 255 },
	WaystoneLabelRGB = { r = 145, g = 240, b = 255 },
	BrazierEmberRGB = { r = 255, g = 145, b = 45 },
	BrazierFireRGB = { r = 255, g = 165, b = 55 },
	BrazierFireSecondaryRGB = { r = 255, g = 85, b = 25 },
	BrazierLightRGB = { r = 255, g = 175, b = 85 },

	-- Golden-hour Mediterranean Lighting & Atmosphere
	SunClockTime = 16.6,
	SunGeographicLatitude = 38.0,
	Brightness = 2.6,
	AmbientRGB = { r = 92, g = 88, b = 98 },
	OutdoorAmbientRGB = { r = 128, g = 118, b = 112 },
	SunColorRGB = { r = 255, g = 220, b = 175 },
	EnvironmentDiffuseScale = 0.85,
	EnvironmentSpecularScale = 0.9,
	AtmosphereDensity = 0.24,
	AtmosphereOffset = 0.2,
	AtmosphereColorRGB = { r = 245, g = 215, b = 175 },
	AtmosphereDecayRGB = { r = 165, g = 130, b = 115 },
	AtmosphereGlare = 0.35,
	AtmosphereHaze = 1.4,

	-- Post-processing tuning (consumed by TempleLighting)
	BloomIntensity = 0.45,
	BloomSize = 24,
	BloomThreshold = 1.15,
	ColorCorrectionBrightness = 0.03,
	ColorCorrectionContrast = 0.14,
	ColorCorrectionSaturation = 0.16,
	ColorCorrectionTintRGB = { r = 255, g = 248, b = 238 },
}

return ArenaConfig
