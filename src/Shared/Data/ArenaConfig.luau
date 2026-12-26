--!strict
-- Layer 1 (Data - Single Responsibility):
-- Pure primitive constants for the Greek Temple courtyard geometry, Waystone checkpoint,
-- and golden-hour Mediterranean lighting. Strictly avoids Roblox runtime globals.

local ArenaConfig = {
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

	-- Golden-hour Mediterranean Lighting & Atmosphere
	SunClockTime = 16.6,
	SunGeographicLatitude = 38.0,
	Brightness = 2.6,
	AmbientRGB = { r = 92, g = 88, b = 98 },
	OutdoorAmbientRGB = { r = 128, g = 118, b = 112 },
	SunColorRGB = { r = 255, g = 220, b = 175 },
	AtmosphereDensity = 0.24,
	AtmosphereHaze = 1.4,
}

return ArenaConfig
